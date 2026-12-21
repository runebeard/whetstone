import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/form_condition_state.dart';
import 'package:whetstone/models/form_hit_points.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/turn_movement.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/turn_movement_card.dart';
import 'character_origins_test.dart' as origins;
import 'companion_hp_maximum_test.dart' as companions;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'additional_beast_forms_test.dart' as beasts;

Finder get speedField => find.byKey(const ValueKey('turn-walking-speed'));
Future<void> edit(WidgetTester t, String value) async {
  await helpers.tap(t, find.text('Edit turn walking Speed'));
  await t.enterText(speedField, value);
}

void allowance(int feet) =>
    expect(find.text('Walking allowance this turn: $feet ft.'), findsOneWidget);
Future<void> dash(WidgetTester t, int speed) =>
    helpers.tap(t, find.text('Dash +$speed ft.'));

void main() {
  testWidgets('Thief Second-Story Work grants climbing and Dexterity jumps', (
    tester,
  ) async {
    final base = seedCharacters.first;
    final character = base.copyWith(
      characterClass: 'Rogue',
      level: 3,
      subclasses: {'Rogue': 'Thief'},
      walkingSpeedOverride: 30,
      abilityScores: {
        ...base.abilityScores,
        Ability.strength: 8,
        Ability.dexterity: 18,
      },
    );
    expect(character.hasSecondStoryWork, isTrue);
    expect(character.copyWith(level: 2).hasSecondStoryWork, isFalse);
    var session = lucky.sessionFor(character, combat: true);
    await lucky.show(
      tester,
      character,
      session,
      RecordedDice([]),
      (value) => session = value,
    );
    expect(find.text('Climb Speed: 30 ft.'), findsOneWidget);
    final record = find.widgetWithText(OutlinedButton, 'Record movement');
    final save = find.widgetWithText(FilledButton, 'Save movement');
    Future<void> mode(String label) async {
      await helpers.tap(tester, record);
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<MovementMode>),
      );
      await helpers.tap(tester, find.text(label).last);
    }

    await mode('Climbing');
    await tester.enterText(find.byType(TextField), '10');
    await helpers.tap(tester, save);
    expect(session.turnMovement!.spentFeet, 10);
    await mode('Long Jump');
    expect(find.text('Maximum standard jump: 9 ft.'), findsOneWidget);
    await helpers.tap(
      tester,
      find.text('At least 10 ft. on foot immediately before jumping'),
    );
    expect(find.text('Maximum standard jump: 18 ft.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '18');
    await helpers.tap(tester, save);
    expect(session.turnMovement!.spentFeet, 28);
    expect(
      CharacterSession.fromJson(session.toJson()).turnMovement!.spentFeet,
      28,
    );
  });

  testWidgets(
    'Upcast Gaseous Form can end on the caster and keep concentration',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Gaseous Form',
        id: 'mist-shared',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 7,
        spells: [spell],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          concentrationSpellId: spell.id,
          concentrationTarget: 'Self',
          concentrationTurnsRemaining: 599,
          concentrationSlotLevel: 4,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(
        tester,
        character,
        session,
        RecordedDice([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.byTooltip('Concentration: Gaseous Form'));
      await helpers.tap(tester, find.text('End form on yourself'));
      expect(session.characterState.hasSelfGaseousFormFor(character), isFalse);
      expect(session.characterState.concentrationTarget, 'Other creatures');
      expect(session.characterState.concentrationTurnsRemaining, 599);
      expect(session.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'Gaseous Form uses only flight while preserving normal movement',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Gaseous Form',
        id: 'mist-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        walkingSpeedOverride: 30,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(
        session.characterState.classResistancesFor(character),
        containsAll([
          IncomingDamageType.bludgeoning,
          IncomingDamageType.piercing,
          IncomingDamageType.slashing,
        ]),
      );
      allowance(0);
      expect(
        find.text('Flying remaining: 10 ft. (10 ft. Speed)'),
        findsOneWidget,
      );
      expect(find.text('Record a fall'), findsNothing);
      await helpers.tap(tester, find.text('Next Turn'));
      await dash(tester, 10);
      expect(
        find.text('Flying remaining: 20 ft. (10 ft. Speed)'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Record movement'));
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<MovementMode>),
      );
      expect(find.text('Walking'), findsNothing);
      expect(find.text('Swimming'), findsNothing);
      await helpers.tap(tester, find.text('Flying').last);
      await helpers.tap(tester, find.text('Cancel'));
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      expect(
        find.text('Flying remaining: 20 ft. (10 ft. Speed)'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.byTooltip('Concentration: Gaseous Form'));
      await helpers.tap(tester, find.text('End Concentration'));
      allowance(60);
      expect(
        find.text('Flying remaining: 20 ft. (10 ft. Speed)'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Self Levitate shares movement and preserves its vertical allowance',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Levitate',
        id: 'levitate-self',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 3,
        walkingSpeedOverride: 30,
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(
        tester,
        character,
        session,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Self'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(session.characterState.concentrationTarget, 'Self');
      final concentration = find.byTooltip('Concentration: Levitate');
      final move = find.widgetWithText(TextButton, 'Change altitude');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await tester.enterText(find.byType(TextField), '-12');
      await helpers.tap(tester, find.text('Save'));
      expect(session.turnMovement?.spentFeet, 12);
      expect(session.turnMovement?.levitateFeet, 12);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.timeline.first.title, 'Levitate · Lowered 12 ft.');

      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await helpers.tap(tester, find.text('Save'));
      expect(session.turnMovement?.levitateFeet, 20);
      expect(session.turnMovement?.spentFeet, 20);
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(move).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.turnMovement?.levitateFeet ?? 0, 0);
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(move).onPressed, isNotNull);
    },
  );

  testWidgets(
    'Levitate requires a failed save and a later Magic action to move another creature',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Levitate',
        id: 'levitate-other',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 3,
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(
        tester,
        character,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Unwilling creature'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(
        find.textContaining('DC ${character.spellSaveDc(spell)} Constitution'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Resolve later'));
      final concentration = find.byTooltip('Concentration: Levitate');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Resolve Levitate save'));
      await helpers.tap(tester, find.text('Save failed'));
      final move = find.widgetWithText(TextButton, 'Change altitude');
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(move).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await helpers.tap(tester, find.text('Save'));
      expect(session.turnMovement?.spentFeet ?? 0, 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(session.timeline.first.title, 'Levitate · Raised 20 ft.');
    },
  );

  for (final (form, jump, standing, running) in [
    ('Frog', 'Long Jump', 10, null),
    ('Giant Toad', 'High Jump', 10, null),
    ('Lion', 'Long Jump', 8, 25),
    ('Wolf', 'Long Jump', 7, null),
  ]) {
    testWidgets('$form uses its own leap and shared movement allowance', (
      tester,
    ) async {
      final c = tiger.druid(8).copyWith(abilityScores: {Ability.strength: 20});
      var session = beasts.formSession(c, form);
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      final save = find.widgetWithText(FilledButton, 'Save movement');
      Future<void> open(String kind) async {
        await helpers.tap(tester, find.text('Record movement'));
        await helpers.tap(
          tester,
          find.byType(DropdownButtonFormField<MovementMode>),
        );
        await helpers.tap(tester, find.text(kind).last);
      }

      if (running != null) {
        await open('Walking');
        await tester.enterText(find.byType(TextField), '10');
        await helpers.tap(tester, save);
      }
      await open(jump);
      expect(find.text('Maximum form jump: $standing ft.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '${standing + 1}');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      if (running != null) {
        await helpers.tap(
          tester,
          find.text('At least 10 ft. on foot immediately before jumping'),
        );
        expect(find.text('Maximum form jump: $running ft.'), findsOneWidget);
      }
      await tester.enterText(find.byType(TextField), '${running ?? standing}');
      await helpers.tap(tester, save);
      final reloaded = CharacterSession.fromJson(session.toJson());
      expect(
        reloaded.turnMovement!.spentFeet,
        running == null ? standing : 10 + running,
      );
      expect(reloaded.characterState.wildShapeForm, form);
      expect(reloaded.usedCombatActions, isEmpty);
    });
  }

  testWidgets('Feather Fall spends a Reaction and prevents damage on landing', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Feather Fall',
      id: 'test-feather-fall',
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
      level: 1,
      spells: [spell],
      initiallyPinnedActionKeys: {spell.actionKey},
      resources: fullCasterSlots(1),
    );
    var session = lucky.sessionFor(c, combat: true);
    final dice = RecordedDice([]);
    await lucky.show(tester, c, session, dice, (value) => session = value);
    Future<void> confirmCast() async {
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
    }

    await confirmCast();
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, isEmpty);
    expect(session.characterState.resourceValues[spellSlotId(1)], 2);
    await confirmCast();
    await helpers.tap(tester, find.text('Include yourself'));
    await helpers.tap(tester, find.text('Level 1 · 2 remaining'));
    expect(session.characterState.conditionTurns[featherFallCondition], 10);
    expect(session.usedCombatActions, {CombatActionCost.reaction});
    expect(session.characterState.concentrationSpellId, isNull);
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, c, saved, dice, (value) => session = value);
    await helpers.tap(tester, find.text('Record a fall'));
    await tester.enterText(find.byType(TextField), '60');
    await helpers.tap(tester, find.text('Save'));
    expect(dice.requestedSides, isEmpty);
    expect(session.characterState.currentHp, c.currentHp);
    expect(session.characterState.activeConditions, isNot(contains('Prone')));
    expect(
      session.characterState.hasTimedCondition(featherFallCondition),
      isFalse,
    );
    expect(session.timeline.first.detail, contains('Feather Fall prevented'));
    expect(session.characterState.resourceValues[spellSlotId(1)], 1);
    expect(session.usedCombatActions, {CombatActionCost.reaction});
  });

  for (final (combat, slowFall) in [
    (true, false),
    (true, true),
    (false, false),
    (false, true),
  ]) {
    testWidgets(
      'Record a fall handles damage and Prone · combat=$combat Slow Fall=$slowFall',
      (tester) async {
        final c = seedCharacters.first.copyWith(
          characterClass: slowFall ? 'Monk' : 'Fighter',
          level: 4,
          currentHp: 60,
          maxHp: 60,
        );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(
            c,
          ).copyWith(temporaryHp: 4),
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
        );
        final dice = RecordedDice(List.filled(slowFall ? 3 : 20, 1));
        await lucky.show(tester, c, session, dice, (value) => session = value);
        final fall = find.text('Record a fall');
        await helpers.tap(tester, fall);
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.requestedSides, isEmpty);
        await helpers.tap(tester, fall);
        await tester.enterText(find.byType(TextField), slowFall ? '30' : '210');
        await helpers.tap(tester, find.text('Save'));
        if (slowFall) {
          await helpers.tap(tester, find.byType(DropdownButtonFormField<int>));
          expect(find.textContaining('Deflect Attacks'), findsNothing);
          await helpers.tap(
            tester,
            find.text('Slow Fall · falling damage').last,
          );
          await helpers.tap(tester, find.text('Apply damage'));
        }
        expect(dice.requestedSides, List.filled(slowFall ? 3 : 20, 6));
        expect(session.characterState.currentHp, slowFall ? 60 : 44);
        expect(session.characterState.temporaryHp, slowFall ? 4 : 0);
        expect(
          session.characterState.activeConditions.contains('Prone'),
          !slowFall,
        );
        expect(session.usedCombatActions, {
          if (combat && slowFall) CombatActionCost.reaction,
        });
        expect(session.turnMovement?.spentFeet ?? 0, 0);
        expect(
          session.timeline.first.title,
          slowFall ? 'Fall · 30 ft.' : 'Fall · 210 ft.',
        );
      },
    );
  }

  for (final (combat, featherFall, incapacitated) in [
    (true, false, false),
    (false, true, false),
    (true, false, true),
  ]) {
    testWidgets(
      'Wild Shape landing handles the active actor Feather Fall=$featherFall KO=$incapacitated',
      (tester) async {
        final c = seedCharacters.first.copyWith(
          characterClass: 'Druid',
          level: 8,
          currentHp: incapacitated ? 1 : 30,
          maxHp: 30,
        );
        final conditions = {'Charmed', if (featherFall) featherFallCondition};
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            wildShapeForm: 'Giant Toad',
            wildShapeTurnsRemaining: 2400,
            temporaryHp: incapacitated ? 0 : 8,
            activeConditions: conditions,
            conditionTurns: {if (featherFall) featherFallCondition: 10},
          ),
          formConditions: FormConditionState(
            formName: 'Giant Toad',
            conditions: {'Poisoned'},
          ),
          formHitPoints: FormHitPoints(
            formName: 'Giant Toad',
            current: 20,
            maximum: 39,
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
        );
        final dice = RecordedDice([4, 5]);
        await lucky.show(tester, c, session, dice, (value) => session = value);
        await helpers.tap(tester, find.text('Record a fall'));
        await tester.enterText(find.byType(TextField), '20');
        await helpers.tap(tester, find.text('Save'));
        final saved = CharacterSession.fromJson(session.toJson());
        expect(
          saved.characterState.wildShapeForm,
          incapacitated ? null : 'Giant Toad',
        );
        expect(
          saved.characterState.currentHp,
          incapacitated ? 0 : (featherFall ? 30 : 29),
        );
        expect(saved.characterState.temporaryHp, featherFall ? 8 : 0);
        expect(saved.characterState.activeConditions, {
          'Charmed',
          if (incapacitated) 'Prone',
        });
        expect(
          saved.formConditions?.conditions,
          incapacitated ? null : {'Poisoned', if (!featherFall) 'Prone'},
        );
        expect(saved.formHitPoints?.current, incapacitated ? null : 20);
        expect(saved.usedCombatActions, isEmpty);
        expect(saved.turnMovement?.spentFeet ?? 0, 0);
        expect(dice.requestedSides, featherFall ? isEmpty : [6, 6]);
      },
    );
  }

  testWidgets(
    'jump limits use Strength and charge distance to the shared budget',
    (tester) async {
      final base = seedCharacters.first;
      final c = base.copyWith(
        abilityScores: {...base.abilityScores, Ability.strength: 15},
        walkingSpeedOverride: 30,
      );
      var session = lucky.sessionFor(c, combat: true);
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      Future<void> mode(String name) async {
        await helpers.tap(
          tester,
          find.widgetWithText(OutlinedButton, 'Record movement'),
        );
        await helpers.tap(
          tester,
          find.byType(DropdownButtonFormField<MovementMode>),
        );
        await helpers.tap(tester, find.text(name).last);
      }

      final save = find.widgetWithText(FilledButton, 'Save movement');
      await mode('High Jump');
      expect(find.text('Maximum standard jump: 2 ft.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '3');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await helpers.tap(tester, find.text('Cancel'));
      await mode('Walking');
      await tester.enterText(find.byType(TextField), '10');
      await helpers.tap(tester, save);
      await mode('Long Jump');
      expect(find.text('Maximum standard jump: 7 ft.'), findsOneWidget);
      await helpers.tap(
        tester,
        find.text('At least 10 ft. on foot immediately before jumping'),
      );
      expect(find.text('Maximum standard jump: 15 ft.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '15');
      await helpers.tap(tester, save);
      expect(session.turnMovement!.spentFeet, 25);
      expect(session.usedCombatActions, isEmpty);
      expect(session.timeline.first.title, 'Long Jump · 15 ft.');
    },
  );

  testWidgets(
    'standing in Wild Shape spends form movement and only clears form Prone',
    (tester) async {
      final c = tiger.druid(8);
      final initial = beasts.formSession(c, 'Giant Spider');
      var session = CharacterSession.fromJson({
        ...initial.toJson(),
        'turnMovement': const TurnMovement(spentFeet: 16).toJson(),
        'characterState': initial.characterState
            .copyWith(activeConditions: {'Prone'})
            .toJson(),
        'formConditions': FormConditionState(
          formName: 'Giant Spider',
          conditions: {'Prone', 'Poisoned'},
        ).toJson(),
      });
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      final stand = find.widgetWithText(
        OutlinedButton,
        'Stand Up · Spend 15 ft.',
      );
      expect(tester.widget<OutlinedButton>(stand).onPressed, isNull);
      await helpers.tap(tester, find.text('Edit movement spent'));
      await tester.enterText(find.byType(TextField), '10');
      await helpers.tap(tester, find.text('Save'));
      await helpers.tap(tester, stand);
      expect(session.turnMovement!.spentFeet, 25);
      expect(session.formConditions!.conditions, {'Poisoned'});
      expect(session.characterState.activeConditions, contains('Prone'));
      expect(session.usedCombatActions, isEmpty);
    },
  );

  testWidgets(
    'movement segments share terrain costs, block over-budget moves and save',
    (tester) async {
      final c = seedCharacters.first.copyWith(walkingSpeedOverride: 30);
      var session = lucky.sessionFor(c, combat: true);
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );

      final record = find.widgetWithText(OutlinedButton, 'Record movement');
      final save = find.widgetWithText(FilledButton, 'Save movement');
      await helpers.tap(tester, record);
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<MovementMode>),
      );
      await helpers.tap(tester, find.text('Climbing').last);
      await helpers.tap(tester, find.text('Difficult Terrain'));
      await tester.enterText(find.byType(TextField), '11');
      await tester.pumpAndSettle();
      expect(
        find.text('33 ft. exceeds the available movement.'),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '5');
      await tester.pumpAndSettle();
      expect(find.text('Spend 15 ft.'), findsOneWidget);
      await helpers.tap(tester, save);
      expect(session.turnMovement!.spentFeet, 15);
      expect(session.usedCombatActions, isEmpty);

      await helpers.tap(tester, record);
      await tester.enterText(find.byType(TextField), '6');
      await helpers.tap(tester, find.text('Difficult Terrain'));
      await helpers.tap(tester, save);
      expect(
        CharacterSession.fromJson(session.toJson()).turnMovement!.spentFeet,
        27,
      );
      await helpers.tap(tester, record);
      await tester.enterText(find.byType(TextField), '2');
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.turnMovement!.spentFeet, 27);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.turnMovement?.spentFeet ?? 0, 0);
    },
  );

  testWidgets(
    'prone movement crawls and Freedom of Movement waives terrain only',
    (tester) async {
      final c = seedCharacters.first.copyWith(walkingSpeedOverride: 30);
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          activeConditions: {'Prone', freedomOfMovementCondition},
          conditionTurns: {freedomOfMovementCondition: 25},
        ),
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      await helpers.tap(
        tester,
        find.widgetWithText(OutlinedButton, 'Record movement'),
      );
      final dialog = find.byType(RecordTurnMovementDialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Crawling')),
        findsOneWidget,
      );
      expect(
        find.textContaining('waives the Difficult Terrain cost'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '7');
      await helpers.tap(tester, find.text('Save movement'));
      expect(session.turnMovement!.spentFeet, 14);
      expect(session.characterState.activeConditions, contains('Prone'));
      await helpers.tap(tester, find.text('Stand Up · Spend 15 ft.'));
      expect(session.turnMovement!.spentFeet, 29);
      expect(session.characterState.activeConditions, {
        freedomOfMovementCondition,
      });
      expect(session.usedCombatActions, isEmpty);
    },
  );

  testWidgets('Tree Stride spends shared movement with a once-per-turn exit', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Tree Stride',
      id: 'tree-stride',
    ).withPrepared(true);
    final c = tiger
        .druid(9)
        .copyWith(
          spells: [spell],
          walkingSpeedOverride: 30,
          initiallyPinnedActionKeys: {spell.actionKey},
          resources: fullCasterSlots(9),
        );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
    expect(session.characterState.concentrationTurnsRemaining, 10);
    final enter = find.text('Tree Stride · Enter a tree');
    await helpers.tap(tester, enter);
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.turnMovement?.spentFeet ?? 0, 0);
    await helpers.tap(tester, enter);
    await helpers.tap(
      tester,
      find.text('Travel to the destination tree · Spend 10 ft.'),
    );
    expect(session.turnMovement!.spentFeet, 10);
    expect(session.turnMovement!.treeStrideUsed, isTrue);
    expect(session.usedCombatActions, {CombatActionCost.action});
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, c, saved, RecordedDice([]), (s) => session = s);
    expect(find.text('Tree Stride used this turn'), findsOneWidget);

    await helpers.tap(tester, find.text('Next Turn'));
    await helpers.tap(tester, find.text('Edit movement spent'));
    await tester.enterText(find.byType(TextField), '25');
    await helpers.tap(tester, find.text('Save'));
    await helpers.tap(tester, enter);
    expect(find.textContaining('Travel to the destination'), findsNothing);
    await helpers.tap(
      tester,
      find.text('Emerge by the entry tree · Spend 5 ft.'),
    );
    expect(session.turnMovement!.spentFeet, 30);
    expect(session.usedCombatActions, isEmpty);
    expect(session.characterState.concentrationTurnsRemaining, 9);
  });

  testWidgets(
    'Giant Spider uses its original Climb Speed and shared movement',
    (tester) async {
      final c = tiger.druid(8);
      var session = beasts.formSession(c, 'Giant Spider');
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (s) => session = s,
      );
      expect(
        find.text('Climbing remaining: 30 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Edit movement spent'));
      await tester.enterText(find.byType(TextField), '12');
      await helpers.tap(tester, find.text('Save'));
      expect(
        find.text('Climbing remaining: 18 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
      await dash(tester, 30);
      expect(
        find.text('Climbing remaining: 48 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
      final reloaded = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        c,
        reloaded,
        RecordedDice([]),
        (s) => session = s,
      );
      expect(
        find.text('Climbing remaining: 48 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Water Breathing ritual persists through a rest without a slot', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Water Breathing',
      id: 'water-breathing-ritual',
    ).withPrepared(true);
    final c = tiger
        .druid(5)
        .copyWith(spells: [spell], resources: fullCasterSlots(5));
    var session = lucky.sessionFor(c, combat: false);
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);
    await helpers.tap(tester, find.text('Spellbook'));
    await helpers.tap(tester, find.text(spell.name));
    await helpers.tap(tester, find.text('Cast as Ritual'));
    await helpers.tap(tester, find.text('Include yourself'));
    expect(session.characterState.resourceValues[spellSlotId(3)], 2);
    expect(
      session.characterState.conditionTurns[waterBreathingCondition],
      14400,
    );
    expect(session.characterState.concentrationSpellId, isNull);
    final saved = CharacterSession.fromJson(session.toJson());
    final rested = RestPlan.forCharacter(
      character: c,
      currentState: saved.characterState,
      type: RestType.shortRest,
    ).updatedState;
    expect(rested.conditionTurns[waterBreathingCondition], 13800);
  });

  testWidgets('Water Walk surface crossing consumes one Bonus Action', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Water Walk',
      id: 'water-walk',
    ).withPrepared(true);
    final c = tiger
        .druid(5)
        .copyWith(
          spells: [spell],
          resources: fullCasterSlots(5),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Include yourself'));
    await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
    expect(session.characterState.conditionTurns[waterWalkCondition], 600);
    expect(session.usedCombatActions, {CombatActionCost.action});
    final crossing = find.text('Water Walk · Cross surface');
    await helpers.tap(tester, crossing);
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, {CombatActionCost.action});
    await helpers.tap(tester, crossing);
    await helpers.tap(tester, find.text('Enter the liquid'));
    expect(session.usedCombatActions, {
      CombatActionCost.action,
      CombatActionCost.bonusAction,
    });
    expect(session.timeline.first.title, 'Water Walk · Enter the liquid');
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(of: crossing, matching: find.byType(OutlinedButton)),
          )
          .onPressed,
      isNull,
    );
    final rested = RestPlan.forCharacter(
      character: c,
      currentState: session.characterState,
      type: RestType.shortRest,
    ).updatedState;
    expect(rested.hasTimedCondition(waterWalkCondition), isFalse);
  });

  testWidgets('Spider Climb shares movement and ends with concentration', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Spider Climb',
      id: 'test-spider-climb',
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
      level: 3,
      walkingSpeedOverride: 30,
      spells: [spell],
      initiallyPinnedActionKeys: {spell.actionKey},
      resources: fullCasterSlots(3),
    );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);
    Future<void> openCast() async {
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
    }

    await openCast();
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.characterState.resourceValues[spellSlotId(2)], 2);
    expect(session.characterState.concentrationSpellId, isNull);

    await openCast();
    await helpers.tap(tester, find.text('Yourself'));
    await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
    expect(session.characterState.concentrationTurnsRemaining, 600);
    expect(
      find.text('Climbing remaining: 30 ft. (30 ft. Speed)'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Edit movement spent'));
    await tester.enterText(find.byType(TextField), '12');
    await helpers.tap(tester, find.text('Save'));

    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, c, saved, RecordedDice([]), (s) => session = s);
    expect(
      find.text('Climbing remaining: 18 ft. (30 ft. Speed)'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.byTooltip('Concentration: Spider Climb'));
    await helpers.tap(tester, find.text('End Concentration'));
    expect(find.textContaining('Climbing remaining:'), findsNothing);
    expect(session.turnMovement!.spentFeet, 12);
    expect(session.characterState.resourceValues[spellSlotId(2)], 1);
  });

  testWidgets(
    'Haste doubles Speed until concentration ends, then blocks movement',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Haste',
        id: 'test-haste',
      ).withPrepared(true);
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        walkingSpeedOverride: 30,
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
        resources: fullCasterSlots(5),
      );
      var session = lucky.sessionFor(c, combat: true);
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (s) => session = s,
      );
      Future<void> openCast() async {
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
      }

      await openCast();
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[spellSlotId(3)], 2);
      allowance(30);

      await openCast();
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.characterState.concentrationArmourBonusFor(c), 2);
      allowance(60);

      final saved = CharacterSession.fromJson(session.toJson());
      final dice = RecordedDice([3, 17]);
      await lucky.show(tester, c, saved, dice, (s) => session = s);
      allowance(60);
      await helpers.tap(tester, find.byTooltip('Dexterity saving throw'));
      expect(dice.requestedSides, [20, 20]);
      expect(
        session.timeline.first.title,
        'Dexterity Save: ${17 + c.savingThrowFor(Ability.dexterity).modifier}',
      );
      await helpers.tap(tester, find.byTooltip('Concentration: Haste'));
      await helpers.tap(tester, find.text('End Concentration'));
      expect(session.characterState.concentrationArmourBonusFor(c), 0);
      expect(session.characterState.canConcentrate, isFalse);
      expect(session.characterState.conditionTurns[hasteLethargyCondition], 2);
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      allowance(0);

      await helpers.tap(tester, find.text('Next Turn'));
      allowance(0);
      await helpers.tap(tester, find.text('Next Turn'));
      allowance(30);
      expect(session.characterState.canConcentrate, isTrue);
    },
  );

  testWidgets('Haste expiry at the turn boundary blocks the next turn only', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell('Haste', id: 'expiring-haste');
    final c = seedCharacters.first.copyWith(
      walkingSpeedOverride: 30,
      spells: [spell],
    );
    var session = CharacterSession(
      characterState: CharacterState.fromCharacter(c).copyWith(
        concentrationSpellId: spell.id,
        concentrationTarget: 'Self',
        concentrationTurnsRemaining: 1,
      ),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);
    allowance(60);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(session.characterState.concentrationSpellId, isNull);
    expect(session.characterState.conditionTurns[hasteLethargyCondition], 1);
    allowance(0);
    await helpers.tap(tester, find.text('Next Turn'));
    allowance(30);
    expect(session.characterState.canConcentrate, isTrue);
  });

  testWidgets('Haste grants one independent restricted action each turn', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell('Haste', id: 'action-haste');
    final c = seedCharacters.first.copyWith(
      walkingSpeedOverride: 30,
      spells: [spell],
    );
    final weapon = c.weapons.first;
    var session = CharacterSession(
      characterState: CharacterState.fromCharacter(c).copyWith(
        concentrationSpellId: spell.id,
        concentrationTarget: 'Self',
        concentrationTurnsRemaining: 10,
      ),
      inventory: const [
        InventoryItem(
          name: "Healer's Kit",
          quantity: 1,
          weightPerItem: 3,
          category: ItemCategory.tool,
        ),
      ],
      archivedInventory: [],
      isInCombat: true,
      usedCombatActions: const {CombatActionCost.action},
    );
    final dice = RecordedDice([12, 15]);
    await lucky.show(tester, c, session, dice, (s) => session = s);
    final hasteAction = find.widgetWithText(OutlinedButton, 'Use Haste action');
    Future<void> choose(String text) async {
      await helpers.tap(tester, hasteAction);
      await helpers.tap(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text(text),
        ),
      );
    }

    await choose('Cancel');
    expect(session.usedCombatActions, {CombatActionCost.action});

    await choose('Attack · ${weapon.name}');
    expect(dice.requestedSides, [20]);
    expect(session.attackActionAttacksRemaining, 0);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.hasteActionSpent, isTrue);

    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, c, saved, dice, (s) => session = s);
    expect(tester.widget<OutlinedButton>(hasteAction).onPressed, isNull);
    await helpers.tap(tester, find.text('Next Turn'));
    await choose('Dash');
    allowance(120);
    expect(session.usedCombatActions, isEmpty);
    expect(session.hasteActionSpent, isTrue);
    await dash(tester, 60);
    allowance(180);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.hasteActionSpent, isTrue);

    await helpers.tap(tester, find.text('Next Turn'));
    await choose('Hide');
    expect(dice.requestedSides, [20, 20]);
    expect(session.usedCombatActions, isEmpty);
    expect(session.hasteActionSpent, isTrue);
    expect(session.timeline.first.title, contains('Haste · Hide'));

    await helpers.tap(tester, find.text('Next Turn'));
    await choose('Utilize');
    await helpers.tap(tester, find.text("Healer's Kit").last);
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.characterState.healerKitUsesRemaining, 10);
    expect(session.usedCombatActions, isEmpty);
    expect(session.hasteActionSpent, isFalse);
    await choose('Utilize');
    await helpers.tap(tester, find.text("Healer's Kit").last);
    await helpers.tap(tester, find.text('Use kit · Haste action'));
    expect(session.characterState.healerKitUsesRemaining, 9);
    expect(session.usedCombatActions, isEmpty);
    expect(session.hasteActionSpent, isTrue);

    await helpers.tap(tester, find.text('Next Turn'));
    await choose('Disengage');
    expect(
      session.characterState.activeConditions,
      contains(disengagingCondition),
    );
    expect(session.usedCombatActions, isEmpty);
    expect(session.hasteActionSpent, isTrue);
  });

  testWidgets('Jump spends movement once per turn and expires', (tester) async {
    final spell = beta5ReferenceSpell(
      'Jump',
      id: 'test-jump',
    ).withPrepared(true);
    final c = tiger
        .druid(3)
        .copyWith(
          spells: [spell],
          initiallyPinnedActionKeys: {spell.actionKey},
          resources: fullCasterSlots(3),
        );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);

    await helpers.tap(tester, find.text('Jump').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Include yourself'));
    await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
    expect(session.characterState.conditionTurns[jumpSpellCondition], 10);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(session.characterState.resourceValues[spellSlotId(1)], 3);
    expect(session.characterState.concentrationSpellId, isNull);

    await helpers.tap(tester, find.text('Jump · Spend 10 ft.'));
    expect(session.turnMovement!.spentFeet, 10);
    expect(session.turnMovement!.spellJumpUsed, isTrue);
    expect(session.timeline.first.title, 'Jump · Up to 30 ft.');
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, c, saved, RecordedDice([]), (s) => session = s);
    final used = find.ancestor(
      of: find.text('Jump used this turn'),
      matching: find.byType(OutlinedButton),
    );
    expect(tester.widget<OutlinedButton>(used).onPressed, isNull);

    await helpers.tap(tester, find.text('Next Turn'));
    expect(session.turnMovement?.spellJumpUsed ?? false, isFalse);
    expect(session.characterState.conditionTurns[jumpSpellCondition], 9);
    await helpers.tap(tester, find.text('Edit movement spent'));
    await tester.enterText(find.byType(TextField), '10000');
    await helpers.tap(tester, find.text('Save'));
    final unavailable = find.ancestor(
      of: find.text('Jump · Spend 10 ft.'),
      matching: find.byType(OutlinedButton),
    );
    expect(tester.widget<OutlinedButton>(unavailable).onPressed, isNull);

    for (var i = 0; i < 9; i++) {
      await helpers.tap(tester, find.text('Next Turn'));
    }
    expect(
      session.characterState.hasTimedCondition(jumpSpellCondition),
      isFalse,
    );
    expect(find.text('Jump · Spend 10 ft.'), findsNothing);
  });

  test('Jump use survives corrections and Dash in the same turn', () {
    final blank = TurnMovement.fromJson({'dashes': 0});
    expect(blank.spellJumpUsed, isFalse);
    final used = blank.useSpellJump().withSpeed('owner', 36).addDash();
    expect(used.spentFeet, 10);
    expect(used.useSpellJump().spentFeet, 10);
    expect(used.withSpentFeet(15).spellJumpUsed, isTrue);
    expect(TurnMovement.fromJson(used.toJson()).spellJumpUsed, isTrue);
    expect(
      () => TurnMovement.fromJson({'dashes': 0, 'spellJumpUsed': 1}),
      throwsFormatException,
    );
  });

  testWidgets(
    'tracking Fly on yourself grants flight only during concentration',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Fly',
        id: 'test-fly',
      ).withPrepared(true);
      final c = seedCharacters.first.copyWith(
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
        resources: fullCasterSlots(5),
      );
      var session = lucky.sessionFor(c, combat: true);
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Fly').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(find.textContaining('Flying remaining:'), findsNothing);
      final concentration = find.byTooltip('Concentration: Fly');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Track Fly on yourself'));
      expect(
        find.text('Flying remaining: 60 ft. (60 ft. Speed)'),
        findsOneWidget,
      );

      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, c, saved, RecordedDice([]), (s) => session = s);
      expect(
        find.text('Flying remaining: 60 ft. (60 ft. Speed)'),
        findsOneWidget,
      );
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('End Concentration'));
      expect(find.textContaining('Flying remaining:'), findsNothing);
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
    },
  );

  testWidgets('walking and swimming share the turn movement expenditure', (
    tester,
  ) async {
    final c = tiger.druid(8);
    var session = beasts.formSession(c, 'Giant Octopus');
    await lucky.show(tester, c, session, RecordedDice([]), (s) => session = s);
    allowance(10);
    expect(
      find.text('Swimming remaining: 60 ft. (60 ft. Speed)'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Edit movement spent'));
    await tester.enterText(find.byType(TextField), '15');
    await helpers.tap(tester, find.text('Save'));
    expect(
      find.text('Swimming remaining: 45 ft. (60 ft. Speed)'),
      findsOneWidget,
    );
    expect(
      find.text('Spent 15 ft. · Walking remaining: 0 ft.'),
      findsOneWidget,
    );
    await dash(tester, 10);
    expect(
      find.text('Swimming remaining: 105 ft. (60 ft. Speed)'),
      findsOneWidget,
    );
    expect(
      find.text('Spent 15 ft. · Walking remaining: 5 ft.'),
      findsOneWidget,
    );
    final saved = CharacterSession.fromJson(session.toJson());
    expect(saved.turnMovement!.spentFeet, 15);
    await lucky.show(tester, c, saved, RecordedDice([]), (s) => session = s);
    expect(
      find.text('Swimming remaining: 105 ft. (60 ft. Speed)'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Next Turn'));
    expect(
      find.text('Swimming remaining: 60 ft. (60 ft. Speed)'),
      findsOneWidget,
    );
    expect(session.turnMovement?.spentFeet ?? 0, 0);
  });

  test('movement spent is validated independently of the Dash allowance', () {
    final movement = const TurnMovement().withSpentFeet(45).addDash();
    expect(movement.remainingFor(10), 0);
    expect(movement.remainingFor(60), 75);
    expect(movement.withSpeed('owner', 28).spentFeet, 45);
    for (final value in [-1, 1.5, null, TurnMovement.maximumSpentFeet + 1]) {
      expect(
        () => TurnMovement.fromJson({'dashes': 0, 'spentFeet': value}),
        throwsFormatException,
      );
    }
  });

  testWidgets(
    'Expeditious Retreat grants a Dash now and later with concentration',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Expeditious Retreat',
        id: 'expeditious-retreat',
      ).withPrepared(true);
      final c = tiger.druid().copyWith(
        characterClass: 'Wizard',
        subclasses: {},
        resources: fullCasterSlots(1),
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(c, combat: true);
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (s) => session = s,
      );
      final speed = c.baseWalkingSpeed;
      await dash(tester, speed);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 1 · 2 remaining'));
      final spellDash = find.widgetWithText(
        OutlinedButton,
        'Expeditious Retreat · Dash',
      );
      allowance(speed * 3);
      expect(session.turnMovement?.dashes, 2);
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(tester.widget<OutlinedButton>(spellDash).onPressed, isNull);

      await helpers.tap(tester, find.text('Next Turn'));
      allowance(speed);
      await helpers.tap(tester, spellDash);
      allowance(speed * 2);
      expect(session.turnMovement?.dashes, 1);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.resourceValues[spellSlotId(1)], 1);

      final paused = CharacterSession.fromJson(session.toJson());
      final ended = CharacterSession(
        characterState: paused.characterState.copyWith(
          clearConcentration: true,
        ),
        inventory: paused.inventory,
        archivedInventory: paused.archivedInventory,
        turnMovement: paused.turnMovement,
        isInCombat: true,
      );
      await lucky.show(tester, c, ended, RecordedDice([]), (s) => session = s);
      expect(spellDash, findsNothing);
      allowance(speed * 2);
    },
  );

  testWidgets(
    'ordinary Freedom of Movement enables its Swim Speed and escape',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Freedom of Movement',
        id: 'ordinary-freedom',
      ).withPrepared(true);
      final c = tiger.druid().copyWith(
        characterClass: 'Cleric',
        subclasses: {},
        level: 7,
        resources: fullCasterSlots(7),
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterSession.fromCharacter(
          c,
        ).characterState.copyWith(activeConditions: {'Grappled'}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(
        tester,
        c,
        session,
        RecordedDice([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Freedom of Movement').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      expect(
        session.characterState.conditionTurns[freedomOfMovementCondition],
        600,
      );
      await helpers.tap(tester, find.byTooltip('Escape nonmagical restraints'));
      await helpers.tap(tester, find.text('Escape Grappled'));
      expect(session.characterState.activeConditions, {
        freedomOfMovementCondition,
      });
      expect(
        find.text('Swim Speed: ${c.baseWalkingSpeed} ft.'),
        findsOneWidget,
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(4)], 0);
      final rested = RestPlan.forCharacter(
        character: c,
        currentState: session.characterState,
        type: RestType.shortRest,
      ).updatedState;
      expect(rested.hasTimedCondition(freedomOfMovementCondition), isFalse);
    },
  );

  testWidgets(
    'Longstrider applies one walking bonus only when the caster is included',
    (t) async {
      final spell = beta5ReferenceSpell(
        'Longstrider',
        id: 'longstrider',
      ).withPrepared(true);
      final c = tiger.druid().copyWith(
        walkingSpeedOverride: 35,
        resources: fullCasterSlots(3),
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(c, combat: true);
      await lucky.show(
        t,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      final slot = spellSlotId(1);
      final initialSlots = session.characterState.resourceValues[slot]!;
      final opening = find.text('Longstrider').first;
      Future<void> openCast() async {
        await helpers.tap(t, opening);
        await helpers.tap(t, find.text('Cast'));
      }

      allowance(35);
      await openCast();
      await helpers.tap(t, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(session.characterState.resourceValues[slot], initialSlots);

      await openCast();
      await helpers.tap(t, find.text('Other targets only'));
      await helpers.tap(t, find.text('Level 1 · $initialSlots remaining'));
      allowance(35);
      expect(session.characterState.conditionTurns, isEmpty);
      expect(session.characterState.resourceValues[slot], initialSlots - 1);

      for (final previousCasts in [1, 2]) {
        await helpers.tap(t, find.text('Next Turn'));
        await openCast();
        await helpers.tap(t, find.text('Include yourself'));
        await helpers.tap(
          t,
          find.text('Level 1 · ${initialSlots - previousCasts} remaining'),
        );
        allowance(45);
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(
          session.characterState.conditionTurns[longstriderCondition],
          600,
        );
        expect(session.characterState.concentrationSpellId, isNull);
      }
      final restored = CharacterSession.fromJson(session.toJson());
      expect(restored.characterState.conditionTurns[longstriderCondition], 600);
      final shortRest = RestPlan.forCharacter(
        character: c,
        currentState: restored.characterState,
        type: RestType.shortRest,
      ).updatedState;
      expect(shortRest.activeConditions, isNot(contains(longstriderCondition)));
      expect(shortRest.conditionTurns, isNot(contains(longstriderCondition)));
      final extendedRest = RestPlan.forCharacter(
        character: c,
        currentState: restored.characterState.copyWith(
          conditionTurns: {longstriderCondition: 1200},
        ),
        type: RestType.shortRest,
      ).updatedState;
      expect(extendedRest.conditionTurns[longstriderCondition], 600);
    },
  );

  testWidgets(
    'Speed-blocking conditions take priority over a saved movement correction',
    (t) async {
      final c = tiger.druid();
      final original = lucky.sessionFor(c, combat: true);
      final movement = const TurnMovement(
        dashes: 1,
        walkingSpeeds: {'owner': 45},
      );
      var session = CharacterSession(
        characterState: original.characterState.copyWith(
          activeConditions: {'Grappled'},
        ),
        inventory: original.inventory,
        archivedInventory: original.archivedInventory,
        isInCombat: true,
        turnMovement: movement,
      );
      await lucky.show(
        t,
        c,
        session,
        RecordedDice([]),
        (value) => session = value,
      );
      allowance(0);
      expect(find.text('Grappled sets Speed to 0.'), findsOneWidget);
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Dash +0 ft.'),
            )
            .onPressed,
        isNull,
      );
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Edit turn walking Speed'),
            )
            .onPressed,
        isNull,
      );
      expect(session.turnMovement?.toJson(), movement.toJson());
    },
  );
  testWidgets(
    'only tracked conditions on the current Beast halt its own movement',
    (t) async {
      final c = tiger.druid();
      final original = lucky.sessionFor(c, combat: true);
      final session = CharacterSession(
        characterState: original.characterState.copyWith(
          wildShapeForm: 'Tiger',
          activeConditions: {'Restrained'},
        ),
        inventory: original.inventory,
        archivedInventory: original.archivedInventory,
        isInCombat: true,
      );
      await lucky.show(t, c, session, RecordedDice([]), (_) {});
      allowance(40);
      await t.pumpWidget(const SizedBox.shrink());
      final stopped = CharacterSession(
        characterState: session.characterState,
        inventory: session.inventory,
        archivedInventory: session.archivedInventory,
        isInCombat: true,
        formConditions: FormConditionState(
          formName: 'Tiger',
          conditions: ['Grappled'],
        ),
      );
      await lucky.show(t, c, stopped, RecordedDice([]), (_) {});
      allowance(0);
      expect(find.text('Grappled sets Speed to 0.'), findsOneWidget);
    },
  );
  test(
    'both completed rest types end turn movement and defensive effects without dropping unrelated conditions',
    () {
      final c = tiger.druid();
      final before = CharacterState.fromCharacter(c).copyWith(
        activeConditions: {
          dashingCondition,
          dodgingCondition,
          disengagingCondition,
          'Poisoned',
        },
        conditionTurns: {
          dashingCondition: 1,
          dodgingCondition: 1,
          disengagingCondition: 1,
        },
      );
      for (final type in RestType.values) {
        final after = RestPlan.forCharacter(
          type: type,
          character: c,
          currentState: before,
        ).updatedState;
        expect(after.activeConditions, {'Poisoned'});
        for (final effect in [
          dashingCondition,
          dodgingCondition,
          disengagingCondition,
        ]) {
          expect(after.conditionTurns, isNot(contains(effect)));
        }
        expect(before.activeConditions.length, 4);
      }
    },
  );
  testWidgets(
    'origin walking reference uses 35 feet and an unchanged Save writes nothing',
    (t) async {
      final c = withOriginGrants(
        origins.baseline(origins.makeOrigin(species: 'goliath')),
      );
      var s = lucky.sessionFor(c, combat: true);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      allowance(35);
      final before = s.toJson();
      await edit(t, '35');
      await helpers.tap(t, find.text('Save for turn'));
      expect(s.toJson(), before);
      await dash(t, 35);
      allowance(70);
    },
  );

  testWidgets(
    'editing turn Speed preserves the exact pending Tiger critical and dice',
    (t) async {
      final c = tiger.druid();
      var s = companions.damaged();
      final dice = RecordedDice([20, 2, 3, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'tiger');
      await edit(t, '0');
      await helpers.tap(t, find.text('Save for turn'));
      await beasts.damage(t, 'tiger');
      expect(
        s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
        isTrue,
      );
      expect(dice.requestedSides, [20, 6, 6, 6, 6]);
      expect(s.turnMovement!.walkingSpeeds['form:Tiger'], 0);
    },
  );
  test(
    'turn movement strictly rejects malformed counts, actor identities and Speeds',
    () {
      for (final raw in [
        null,
        'bad',
        {},
        {'dashes': true},
        {'dashes': -1},
        {'dashes': 10001},
        {'dashes': 0, 'walkingSpeeds': null},
        {'dashes': 0, 'walkingSpeeds': []},
        for (final (actor, speed) in [
          ('other', 30),
          ('form:', 30),
          ('form: Tiger', 30),
          ('form:Tiger\n', 30),
          ('owner', -1),
          ('owner', 10001),
          ('owner', 1.5),
          ('owner', '30'),
        ])
          {
            'dashes': 0,
            'walkingSpeeds': {actor: speed},
          },
      ]) {
        expect(
          () => TurnMovement.fromJson(raw),
          throwsFormatException,
          reason: '$raw',
        );
      }
    },
  );

  test(
    'movement updates preserve actor isolation, zero and bounded immutable Dash counts',
    () {
      final source = {'owner': 0, 'form:Tiger': 45};
      final a = TurnMovement.fromJson({'dashes': 1, 'walkingSpeeds': source});
      source['owner'] = 99;
      expect(a.walkingSpeeds['owner'], 0);
      final b = a.withSpeed('owner', 35).addDash();
      expect(a.walkingSpeeds['owner'], 0);
      expect(b.walkingSpeeds, {'owner': 35, 'form:Tiger': 45});
      expect(b.dashes, 2);
      expect(b.withSpeed('form:Tiger', null).walkingSpeeds, {'owner': 35});
      expect(TurnMovement.fromJson(b.toJson()).toJson(), b.toJson());
      expect(
        const TurnMovement(dashes: TurnMovement.limit).addDash().dashes,
        TurnMovement.limit,
      );
      expect(() => a.walkingSpeeds['owner'] = 2, throwsUnsupportedError);
    },
  );

  test(
    'old sessions stay unchanged and out-of-combat saves omit turn movement',
    () {
      final c = tiger.druid();
      final old = lucky.sessionFor(c, combat: true).toJson();
      expect(old, isNot(contains('turnMovement')));
      expect(CharacterSession.fromJson(old).toJson(), old);
      expect(
        () => CharacterSession.fromJson({
          ...old,
          'turnMovement': {'dashes': -1},
        }),
        throwsFormatException,
      );
      final outside = CharacterSession.fromJson({
        ...old,
        'isInCombat': false,
        'turnMovement': {
          'dashes': 1,
          'walkingSpeeds': {'owner': 0},
        },
      });
      expect(outside.turnMovement, isNull);
      expect(outside.toJson(), isNot(contains('turnMovement')));
    },
  );

  testWidgets(
    'ordinary Dash matches original 30 to 60 and cannot spend the same Action twice',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      allowance(30);
      final before = s.toJson();
      await edit(t, '99');
      await helpers.tap(t, find.text('Cancel'));
      expect(s.toJson(), before);
      await dash(t, 30);
      allowance(60);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.turnMovement!.dashes, 1);
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Dash +30 ft.'),
            )
            .onPressed,
        isNull,
      );
      expect(dice.requestedSides, isEmpty);
      await helpers.tap(t, find.text('Next Turn'));
      allowance(30);
      expect(s.toJson(), isNot(contains('turnMovement')));
    },
  );

  testWidgets(
    'manual Speed validates, allows zero, reloads and resets only its override',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await edit(t, '-1');
      for (final bad in ['-1', '1.5', '10001', '']) {
        await t.enterText(speedField, bad);
        await helpers.tap(t, find.text('Save for turn'));
        expect(find.textContaining('Enter a whole number'), findsOneWidget);
        expect(s.usedCombatActions, isEmpty);
      }
      await t.enterText(speedField, '45');
      await helpers.tap(t, find.text('Save for turn'));
      expect(s.usedCombatActions, isEmpty);
      await dash(t, 45);
      allowance(90);
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      s = loaded.session;
      await lucky.show(t, loaded.character, s, dice, (v) => s = v);
      allowance(90);
      await edit(t, '0');
      await helpers.tap(t, find.text('Save for turn'));
      allowance(0);
      expect(s.turnMovement!.dashes, 1);
      expect(s.turnMovement!.walkingSpeeds['owner'], 0);
      await helpers.tap(t, find.text('Edit turn walking Speed'));
      await helpers.tap(t, find.text('Use reference Speed'));
      allowance(60);
      expect(s.turnMovement!.walkingSpeeds, isEmpty);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'form allowance uses form card Speed and never overwrites owner or companion statistics',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        companions.damaged().toJson()
          ..['turnMovement'] = {
            'dashes': 1,
            'walkingSpeeds': {'owner': 35},
          },
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      allowance(90);
      final before = s.toJson();
      await edit(t, '10');
      await helpers.tap(t, find.text('Save for turn'));
      allowance(20);
      expect(s.turnMovement!.walkingSpeeds, {'owner': 35, 'form:Tiger': 10});
      for (final key in [
        'characterState',
        'formHitPoints',
        'formConditions',
        'formProfile',
        'formCardStats',
        'srdFamiliars',
        'otherworldlySteeds',
        'usedCombatActions',
      ]) {
        expect(s.toJson()[key], before[key], reason: key);
      }
      final owner = s.characterState.copyWith(clearWildShape: true);
      s = CharacterSession.fromJson(
        s.toJson()..['characterState'] = owner.toJson(),
      );
      await lucky.show(t, c, s, dice, (v) => s = v);
      allowance(70);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Cunning Action Dash adds to ordinary Dash and portable reload retains both costs',
    (t) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Rogue',
        level: 2,
        features: [],
        resources: [],
      );
      var s = lucky.sessionFor(c, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await dash(t, 30);
      await helpers.tap(t, find.text('Cunning Action'));
      await helpers.tap(t, find.text('Dash'));
      allowance(90);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(t, c, s, dice, (v) => s = v);
      allowance(90);
      expect(s.turnMovement!.dashes, 2);
      expect(dice.requestedSides, isEmpty);
    },
  );

  for (final fleet in [false, true]) {
    testWidgets(
      'Monk Step of the Wind fleet=$fleet adds exactly one Dash and cancellation is free',
      (t) async {
        final c = seedCharacters.first.copyWith(
          characterClass: 'Monk',
          level: fleet ? 11 : 2,
          subclasses: fleet ? {'Monk': 'Warrior of the Open Hand'} : {},
          features: [],
          resources: BuiltInClass.monk.classResources(
            fleet ? 11 : 2,
            charismaModifier: 0,
          ),
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: fleet ? {CombatActionCost.bonusAction} : {},
        );
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await dash(t, 30);
        final button = find.text(
          fleet
              ? 'Fleet Step · Follow Bonus Action'
              : 'Monk’s Focus · Movement and defense',
        );
        await helpers.tap(t, button);
        await helpers.tap(t, find.text('Cancel'));
        expect(s.turnMovement!.dashes, 1);
        await helpers.tap(t, button);
        await helpers.tap(t, find.text('Step of the Wind · Dash (free)'));
        allowance(90);
        expect(s.turnMovement!.dashes, 2);
        expect(s.usedCombatActions, {
          CombatActionCost.action,
          CombatActionCost.bonusAction,
        });
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  testWidgets(
    'Adrenaline Rush adds a Dash while preserving its resource and temporary HP rules',
    (t) async {
      final c = withOriginGrants(
        origins
            .baseline(origins.makeOrigin(species: 'orc'))
            .copyWith(proficiencyBonus: 3),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          temporaryHp: 9,
          resourceValues: {'${originGrantPrefix}adrenaline': 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await dash(t, 30);
      await helpers.tap(t, find.byKey(const ValueKey('adrenaline-rush')));
      await helpers.tap(t, find.text('Use Adrenaline Rush'));
      allowance(90);
      expect(s.turnMovement!.dashes, 2);
      expect(s.characterState.temporaryHp, 9);
      expect(
        s.characterState.resourceValues['${originGrantPrefix}adrenaline'],
        1,
      );
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'an available Action Surge supports a second Dash without resetting the first',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        actionSurge: ActionSurgeState.available,
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await dash(t, 30);
      await dash(t, 30);
      allowance(90);
      expect(s.turnMovement!.dashes, 2);
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'legacy Dashing migrates once and unrelated actions never add a Dash',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {dashingCondition},
          conditionTurns: {dashingCondition: 1},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      allowance(60);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Disengage'));
      expect(s.turnMovement!.dashes, 1);
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(t, c, s, dice, (v) => s = v);
      allowance(60);
      await helpers.tap(t, find.text('Next Turn'));
      allowance(30);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'a Speed editor from the previous turn cannot overwrite the new turn; combat exit clears movement',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await edit(t, '99');
      final dynamic state = t.state(find.byType(CharacterOverview));
      state.advanceCombatTurn();
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Save for turn'));
      allowance(30);
      expect(s.toJson(), isNot(contains('turnMovement')));
      await dash(t, 30);
      state.endCombat();
      await t.pumpAndSettle();
      expect(s.isInCombat, isFalse);
      expect(s.toJson(), isNot(contains('turnMovement')));
    },
  );

  testWidgets(
    'walking allowance and editor fit narrow large text and retain zero on reload',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await edit(t, '0');
      await helpers.tap(t, find.text('Save for turn'));
      await dash(t, 0);
      allowance(0);
      expect(s.turnMovement!.dashes, 1);
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      allowance(0);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Vault detailed editing preserves per-actor Speeds and both Dash costs',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'movement-vault',
        name: 'Saved Movement',
      );
      final s = CharacterSession.fromJson(
        companions.damaged().toJson()
          ..['turnMovement'] = {
            'dashes': 2,
            'walkingSpeeds': {'owner': 35, 'form:Tiger': 0},
          },
      );
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: s});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Saved Movement'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Retained Movement',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.turnMovement!.toJson(), s.turnMovement!.toJson());
      expect(saved.usedCombatActions, s.usedCombatActions);
      expect(
        saved.srdFamiliars.single.toJson(),
        s.srdFamiliars.single.toJson(),
      );
      expect(saved.formCardStats!.toJson(), s.formCardStats!.toJson());
    },
  );

  testWidgets(
    'cancelled rest preserves movement and completed rest clears the turn override',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        lucky.sessionFor(c, combat: true).toJson()
          ..['characterState'] = CharacterState.fromCharacter(c)
              .copyWith(
                resourceValues: {wildShapeResourceId: 0},
                activeConditions: {dashingCondition},
                conditionTurns: {dashingCondition: 1},
              )
              .toJson()
          ..['turnMovement'] = {
            'dashes': 1,
            'walkingSpeeds': {'owner': 45},
          },
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final dynamic state = t.state(find.byType(CharacterOverview));
      final first = state.takeRest(RestType.shortRest);
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Cancel'));
      await first;
      allowance(90);
      final second = state.takeRest(RestType.shortRest);
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Take Short Rest'));
      await second;
      await t.pumpAndSettle();
      allowance(30);
      expect(s.toJson(), isNot(contains('turnMovement')));
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      allowance(30);
    },
  );
}
