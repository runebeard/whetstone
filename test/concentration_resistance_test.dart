import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_superior_defense_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Produce Flame separates the Bonus Action cast from repeat attacks',
    (tester) async {
      final spell = originSpell(
        'quick',
        'Produce Flame',
        Ability.wisdom,
        id: 'flame-test',
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([15, 4, 5, 1]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.conditionTurns[produceFlameCondition], 100);
      expect(dice.index, 0);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final hurl = find.widgetWithText(OutlinedButton, 'Hurl flame');
      await helpers.tap(tester, hurl);
      await helpers.tap(tester, find.text('Roll spell attack'));
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      expect(session.timeline.first.title, 'Produce Flame Damage: 9');
      expect(session.timeline.first.detail, contains('Fire'));
      expect(tester.widget<OutlinedButton>(hurl).onPressed, isNull);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, hurl);
      await helpers.tap(tester, find.text('Roll spell attack'));
      expect(dice.index, 4);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.conditionTurns[produceFlameCondition], 99);
      final rest = RestPlan.forCharacter(
        character: character,
        currentState: session.characterState,
        type: RestType.shortRest,
      );
      expect(rest.updatedState.producedFlameSpellId, isNull);
    },
  );

  testWidgets(
    'Flame Blade keeps its upcast tier through release and re-evocation',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Flame Blade',
        id: 'flame-blade',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([15, 1, 2, 3, 4]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Confirm free hand'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.concentrationTurnsRemaining, 100);

      final concentration = find.byTooltip('Concentration: Flame Blade');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Let go of the blade'));
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.flameBladeReleased, isTrue);
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final evoke = find.widgetWithText(TextButton, 'Evoke the blade again');
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(evoke).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, evoke);
      await helpers.tap(tester, find.text('Confirm free hand'));
      expect(session.characterState.flameBladeReleased, isFalse);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Attack with Flame Blade'));
      await helpers.tap(tester, find.text('Roll spell attack'));
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      final modifier = character.abilityModifierFor(Ability.wisdom);
      expect(
        session.timeline.first.title,
        'Flame Blade Damage: ${10 + modifier}',
      );
      expect(session.timeline.first.detail, contains('Fire'));
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(dice.index, 5);
    },
  );

  testWidgets(
    'Ensnaring Strike charges the hit trigger once and tracks later vines',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Ensnaring Strike',
        id: 'vines-test',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Ranger',
        level: 5,
        spells: [spell],
        resources: spellSlotsForClass('Ranger', 5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([3, 5]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Ogre');
      await helpers.tap(tester, find.text('Confirm weapon hit'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(
        find.textContaining('Large or larger creatures have Advantage'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Resolve later'));
      final concentration = find.byTooltip('Concentration: Ensnaring Strike');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Resolve Ensnaring Strike save'));
      await helpers.tap(tester, find.text('Save failed'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.concentrationAffectedTargets, {'Ogre'});
      expect(saved.characterState.concentrationTurnsRemaining, 10);
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Roll start-of-turn vine damage'));
      await helpers.tap(tester, find.text('Roll Piercing damage'));
      expect(session.timeline.first.title, 'Ensnaring Strike Damage: 8');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Record escape attempt'));
      await helpers.tap(tester, find.text('Escaped'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.concentrationAffectedTargets, isEmpty);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(dice.index, 2);
    },
  );

  testWidgets(
    'Sleep records the second save and wakes only the affected target',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Sleep',
        id: 'sleep-test',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Bard',
        level: 1,
        spells: [spell],
        resources: fullCasterSlots(1),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 1 · 2 remaining'));
      expect(find.textContaining('immune to Exhaustion'), findsOneWidget);
      for (final target in ['Guard', 'Captain']) {
        await tester.enterText(find.byType(TextField), target);
        await helpers.tap(tester, find.text('Failed save'));
      }
      await helpers.tap(tester, find.text('Done'));
      final concentration = find.byTooltip('Concentration: Sleep');
      await helpers.tap(tester, concentration);
      expect(
        find.textContaining('Incapacitated: Guard, Captain'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Record end-of-turn save'));
      await helpers.tap(tester, find.text('Guard · Save failed'));
      expect(session.characterState.sleepingTargets, {'Guard'});

      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.sleepingTargets, {'Guard'});
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, concentration);
      expect(find.textContaining('Incapacitated: Captain'), findsOneWidget);
      expect(find.textContaining('Unconscious: Guard'), findsOneWidget);
      await helpers.tap(tester, find.text('Record end-of-turn save'));
      expect(find.text('Guard · Save failed'), findsNothing);
      await helpers.tap(tester, find.text('Captain · Save succeeded'));
      expect(session.characterState.concentrationAffectedTargets, {'Guard'});
      await helpers.tap(tester, concentration);
      expect(find.text('Record end-of-turn save'), findsNothing);
      await helpers.tap(tester, find.text('End effect on a target'));
      await helpers.tap(
        tester,
        find.text('Guard · Shaken awake with an action'),
      );
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.concentrationAffectedTargets, isEmpty);
      expect(session.characterState.sleepingTargets, isEmpty);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(1)], 1);
      expect(dice.index, 0);
    },
  );

  testWidgets('Hypnotic Pattern releases only the target damaged or shaken', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Hypnotic Pattern',
      id: 'pattern-test',
      castingAbility: Ability.charisma,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Bard',
      level: 5,
      spells: [spell],
      resources: fullCasterSlots(5),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
    for (final (index, name, result) in [
      (1, 'Guard', 'Failed save'),
      (2, 'Captain', 'Failed save'),
      (3, 'Scout', 'Successful save'),
    ]) {
      expect(find.text('Hypnotic Pattern · Target $index'), findsOneWidget);
      await tester.enterText(find.byType(TextField), name);
      await helpers.tap(tester, find.text(result));
    }
    await helpers.tap(tester, find.text('Done'));
    final saved = CharacterSession.fromJson(session.toJson());
    expect(saved.characterState.concentrationAffectedTargets, {
      'Guard',
      'Captain',
    });
    expect(saved.characterState.concentrationTurnsRemaining, 10);
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    Future<void> release(String choice) async {
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Hypnotic Pattern'),
      );
      await helpers.tap(tester, find.text('End effect on a target'));
      await helpers.tap(tester, find.text(choice));
    }

    await release('Cancel');
    expect(session.characterState.concentrationAffectedTargets, {
      'Guard',
      'Captain',
    });
    await release('Guard · Took damage');
    expect(session.characterState.concentrationAffectedTargets, {'Captain'});
    await release('Captain · Shaken awake with an action');
    expect(session.characterState.concentrationSpellId, isNull);
    expect(session.characterState.concentrationAffectedTargets, isEmpty);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(3)], 1);
    expect(dice.index, 0);
  });

  for (final (name, tier, level, slots) in [
    ('Hold Person', 3, 5, 2),
    ('Hold Monster', 6, 11, 1),
  ]) {
    testWidgets('$name tracks and releases each upcast target separately', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'hold-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: level,
        spells: [spell],
        resources: fullCasterSlots(level),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level $tier · $slots remaining'));
      for (final (index, target) in [(1, 'Guard'), (2, 'Captain')]) {
        expect(find.text('$name · Target $index of 2'), findsOneWidget);
        await tester.enterText(find.byType(TextField), target);
        await helpers.tap(tester, find.text('Failed save'));
      }
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(
        session.characterState.resourceValues[spellSlotId(tier)],
        slots - 1,
      );
      expect(session.characterState.concentrationTurnsRemaining, 10);
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.concentrationAffectedTargets, {
        'Guard',
        'Captain',
      });
      await lucky.show(tester, character, saved, dice, (s) => session = s);

      Future<void> repeat(String result) async {
        await helpers.tap(tester, find.byTooltip('Concentration: $name'));
        await helpers.tap(tester, find.text('Record end-of-turn save'));
        await helpers.tap(tester, find.text(result));
      }

      await repeat('Guard · Save failed');
      expect(session.characterState.concentrationAffectedTargets, {
        'Guard',
        'Captain',
      });
      await repeat('Guard · Save succeeded');
      expect(session.characterState.concentrationAffectedTargets, {'Captain'});
      expect(session.characterState.concentrationSpellId, spell.id);
      await repeat('Captain · Save succeeded');
      expect(session.characterState.concentrationAffectedTargets, isEmpty);
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 0);
    });
  }

  testWidgets(
    'Heat Metal preserves contact damage and charges one later Bonus Action',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Heat Metal',
        id: 'heat-metal',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([2, 3, 4, 5, 6, 7]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Iron sword');
      await helpers.tap(tester, find.text('Confirm metal object'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(
        find.textContaining(
          'DC ${character.spellSaveDc(spell)} Constitution save',
        ),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Roll contact damage'));
      expect(session.timeline.first.title, 'Heat Metal Damage: 9');
      expect(session.characterState.concentrationTarget, 'Iron sword');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.usedCombatActions, {CombatActionCost.action});

      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final concentration = find.byTooltip('Concentration: Heat Metal');
      final repeat = find.widgetWithText(TextButton, 'Heat the metal again');
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(repeat).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, repeat);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, repeat);
      await helpers.tap(tester, find.text('Roll contact damage'));
      expect(session.timeline.first.title, 'Heat Metal Damage: 18');
      expect(session.timeline.first.detail, contains('Iron sword'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(dice.index, 6);
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(repeat).onPressed, isNull);
    },
  );

  testWidgets(
    'Spiritual Weapon retains its upcast repeat attack after reload',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Spiritual Weapon',
        id: 'spiritual-weapon',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      final modifier = character.abilityModifierFor(Ability.wisdom);
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([20, 1, 2, 3, 4, 11]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      await helpers.tap(tester, find.text('Skip attack'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(dice.index, 0);
      final concentration = find.byTooltip('Concentration: Spiritual Weapon');
      final use = find.widgetWithText(TextButton, 'Use Spiritual Weapon');
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(use).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, use);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, use);
      await helpers.tap(tester, find.text('Roll spell attack'));
      expect(
        session.timeline.first.title,
        'Spiritual Weapon Damage: ${10 + modifier}',
      );
      expect(session.timeline.first.detail, contains('Force'));
      expect(dice.index, 5);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, use);
      await helpers.tap(tester, find.text('Roll spell attack'));
      await helpers.tap(tester, find.text('Miss'));
      expect(dice.index, 6);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );

  testWidgets(
    'Spiritual Weapon scroll retains its attack bonus without using slots',
    (tester) async {
      const scroll = 'Spell Scroll: Spiritual Weapon';
      final spell = beta5ReferenceSpell(
        'Spiritual Weapon',
        id: 'prepared-spiritual-weapon',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        archivedInventory: [],
        inventory: [
          const InventoryItem(
            name: scroll,
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
      );
      final dice = SequenceDiceRoller([10, 8]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spellbook'));
      await tester.ensureVisible(find.text(spell.name));
      await tester.longPress(find.text(spell.name));
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Cast from Scroll'));
      await helpers.tap(tester, find.text('Cast from Scroll'));
      await helpers.tap(tester, find.text('Skip attack'));
      expect(session.inventory.single.quantity, 0);
      expect(session.characterState.concentrationSpellId, spell.id);
      expect(session.characterState.concentrationFromScroll, isTrue);
      final saved = CharacterSession.fromJson({
        ...session.toJson(),
        'isInCombat': true,
      });
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final concentration = find.byTooltip('Concentration: Spiritual Weapon');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Use Spiritual Weapon'));
      await helpers.tap(tester, find.text('Roll spell attack'));
      expect(
        find.text('Spiritual Weapon · Attack ${10 + spell.scrollAttackBonus}'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      expect(dice.index, 2);
      expect(session.characterState.resourceValues[spellSlotId(2)], 3);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('End Concentration'));
      expect(session.characterState.concentrationFromScroll, isFalse);
    },
  );

  testWidgets('Banishment remembers failed upcast targets until one minute', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Banishment',
      id: 'banishment',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Cleric',
      level: 9,
      spells: [spell],
      resources: fullCasterSlots(9),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
    expect(find.text('Banishment · Target 1 of 2'), findsOneWidget);
    expect(
      find.textContaining('DC ${character.spellSaveDc(spell)} Charisma'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Fey scout');
    await helpers.tap(tester, find.text('Save failed'));
    expect(find.text('Banishment · Target 2 of 2'), findsOneWidget);
    await helpers.tap(tester, find.text('Save succeeded'));
    expect(session.characterState.concentrationTurnsRemaining, 10);
    expect(session.characterState.concentrationTarget, 'Fey scout');
    expect(session.characterState.resourceValues[spellSlotId(5)], 0);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.timeline.first.detail, contains('1 successful save'));

    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, find.byTooltip('Concentration: Banishment'));
    expect(find.textContaining('Target: Fey scout'), findsOneWidget);
    await helpers.tap(tester, find.text('Close'));
    for (var turn = 0; turn < 10; turn++) {
      await helpers.tap(tester, find.text('Next Turn'));
    }
    expect(session.characterState.concentrationSpellId, isNull);
    expect(
      session.timeline.any(
        (event) => event.title == 'Banishment · One minute reached',
      ),
      isTrue,
    );
    expect(dice.index, 0);
  });

  testWidgets(
    'Spirit Guardians persists the chosen damage type and casting tier',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Spirit Guardians',
        id: 'spirit-guardians',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 7,
        spells: [spell],
        resources: fullCasterSlots(7),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([3, 4, 6, 8]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(session.characterState.resourceValues[spellSlotId(4)], 1);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Necrotic'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(
        session.characterState.concentrationDamageType,
        IncomingDamageType.necrotic,
      );
      expect(session.timeline.first.detail, contains('Wisdom save DC'));
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final concentration = find.byTooltip('Concentration: Spirit Guardians');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Record Spirit Guardians save'));
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.timeline.first.title, 'Spirit Guardians Damage: 10');
      expect(session.timeline.first.detail, contains('Necrotic'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(4)], 0);
      expect(dice.index, 4);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('End Concentration'));
      expect(session.characterState.concentrationDamageType, isNull);
    },
  );

  testWidgets(
    'Flaming Sphere spends the Bonus Action for movement and retains upcast damage',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Flaming Sphere',
        id: 'flaming-sphere',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([4, 5, 6, 2, 3, 4]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 10);
      final concentration = find.byTooltip('Concentration: Flaming Sphere');
      final move = find.widgetWithText(TextButton, 'Move Flaming Sphere');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 0);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await helpers.tap(tester, find.text('Save'));
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.timeline.first.title, 'Flaming Sphere Damage: 7');
      expect(session.timeline.first.detail, contains('Fire'));
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });

      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(move).onPressed, isNull);
      await helpers.tap(tester, find.text('Record Flaming Sphere save'));
      await helpers.tap(tester, find.text('Save failed'));
      expect(session.timeline.first.title, 'Flaming Sphere Damage: 9');
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(dice.index, 6);
    },
  );

  testWidgets('Conjure Animals tracks pack damage and confirmed nearby saves', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Conjure Animals',
      id: 'conjured-pack',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 7,
      spells: [spell],
      resources: fullCasterSlots(7),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([4, 6, 8, 9, 2, 15]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
    expect(session.characterState.concentrationTurnsRemaining, 100);
    expect(session.timeline.first.detail, contains('Dexterity save DC'));
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);

    Future<void> recordPackSave(String outcome) async {
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Conjure Animals'),
      );
      await helpers.tap(tester, find.text('Record pack save'));
      await helpers.tap(tester, find.text(outcome));
    }

    await recordPackSave('Save succeeded');
    expect(dice.index, 0);
    expect(session.timeline.first.detail, contains('No damage'));
    await recordPackSave('Save failed');
    expect(session.timeline.first.title, 'Conjure Animals Damage: 27');
    expect(session.timeline.first.detail, contains('Slashing'));
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(4)], 0);

    final strength = find.byTooltip('Strength saving throw');
    await helpers.tap(tester, strength);
    await helpers.tap(tester, find.text('Cancel'));
    expect(dice.index, 4);
    await helpers.tap(tester, strength);
    await helpers.tap(tester, find.text('Within 5 ft.'));
    expect(dice.index, 6);
    expect(session.timeline.first.detail, contains('Within 5 ft. of the pack'));
  });

  for (final (name, slot, turns, note) in [
    ('Fog Cloud', 3, 600, '60-ft.-radius'),
    ('Darkness', 2, 100, '15-ft.-radius'),
    ('Silence', 2, 100, 'immune to Thunder damage'),
  ]) {
    testWidgets('$name keeps its duration and area guidance after reload', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'timed-area',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: name == 'Silence' ? 'Bard' : 'Sorcerer',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(
        tester,
        find.text('Level $slot · ${slot == 3 ? 2 : 3} remaining'),
      );
      expect(session.characterState.concentrationTurnsRemaining, turns);
      expect(session.characterState.concentrationSlotLevel, slot);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final concentration = find.byTooltip('Concentration: $name');
      await helpers.tap(tester, concentration);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining(note),
        ),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('End Concentration'));
      expect(concentration, findsNothing);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 0);
    });
  }

  for (final initialTarget in [false, true]) {
    testWidgets(
      'Wall of Fire saves only when it appears · target=$initialTarget',
      (tester) async {
        final spell = beta5ReferenceSpell(
          'Wall of Fire',
          id: 'wall-of-fire',
          castingAbility: Ability.wisdom,
        ).withPrepared(true);
        final character = seedCharacters.first.copyWith(
          characterClass: 'Druid',
          level: 9,
          spells: [spell],
          resources: fullCasterSlots(9),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        final dice = SequenceDiceRoller([
          if (initialTarget) ...List.filled(6, 2),
          ...List.filled(6, 3),
        ]);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
        await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
        await helpers.tap(
          tester,
          find.text(
            initialTarget ? 'Successful save' : 'No creature in the area',
          ),
        );
        expect(
          session.timeline.first.title,
          initialTarget ? 'Wall of Fire Damage: 6' : 'Wall of Fire cast',
        );
        expect(session.characterState.concentrationTurnsRemaining, 10);
        expect(session.characterState.concentrationSlotLevel, 5);
        expect(session.characterState.resourceValues[spellSlotId(5)], 0);
        final firstDice = initialTarget ? 6 : 0;
        expect(dice.index, firstDice);

        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, saved, dice, (s) => session = s);
        final concentration = find.byTooltip('Concentration: Wall of Fire');
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text('Roll Repeat Effect'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.index, firstDice);
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text('Roll Repeat Effect'));
        expect(find.text('Successful save'), findsNothing);
        await helpers.tap(tester, find.text('Roll wall damage'));
        expect(session.timeline.first.title, 'Wall of Fire Repeat Effect: 18');
        expect(session.timeline.first.detail, contains('fire damage'));
        expect(dice.index, firstDice + 6);
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(session.characterState.resourceValues[spellSlotId(5)], 0);
      },
    );
  }

  testWidgets(
    'Insect Plague records repeat Constitution damage from its slot',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Insect Plague',
        id: 'insect-plague',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 11,
        spells: [spell],
        resources: fullCasterSlots(11),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller(List.filled(5, 5));
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 6 · 1 remaining'));
      await helpers.tap(tester, find.text('No creature in the area'));
      expect(session.timeline.first.title, 'Insect Plague cast');
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(dice.index, 0);
      await helpers.tap(tester, find.byTooltip('Concentration: Insect Plague'));
      await helpers.tap(tester, find.text('Roll Repeat Effect'));
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('Constitution save'),
        ),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Successful save'));
      expect(session.timeline.first.title, 'Insect Plague Repeat Effect: 12');
      expect(session.timeline.first.detail, contains('piercing damage'));
      expect(dice.index, 5);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(6)], 0);
    },
  );

  testWidgets(
    'Cloudkill retains its upcast, moves each turn, and can disperse',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Cloudkill',
        id: 'cloudkill',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 11,
        spells: [spell],
        resources: fullCasterSlots(11),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller(List.filled(6, 5));
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 6 · 1 remaining'));
      await helpers.tap(tester, find.text('No creature in the area'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(dice.index, 0);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.timeline.first.title, 'Cloudkill moves 10 ft.');
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final concentration = find.byTooltip('Concentration: Cloudkill');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Roll Repeat Effect'));
      expect(
        find.textContaining(
          'DC ${character.spellSaveDc(spell)} Constitution save',
        ),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Successful save'));
      expect(session.timeline.first.title, 'Cloudkill Repeat Effect: 15');
      expect(session.timeline.first.detail, contains('poison damage'));
      expect(session.usedCombatActions, isEmpty);
      expect(session.characterState.resourceValues[spellSlotId(6)], 0);
      expect(dice.index, 6);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Dispersed by strong wind'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.timeline.first.title, 'Cloudkill dispersed');
    },
  );

  testWidgets('Gust of Wind holds its direction until the next turn', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Gust of Wind',
      id: 'gust-of-wind',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 3,
      spells: [spell],
      resources: fullCasterSlots(3),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('Strength saving throw'),
      ),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Failed save'));
    expect(session.timeline.first.detail, contains('15 ft.'));
    expect(session.characterState.concentrationTurnsRemaining, 10);
    expect(session.characterState.resourceValues[spellSlotId(2)], 1);
    final concentration = find.byTooltip('Concentration: Gust of Wind');
    final redirect = find.widgetWithText(TextButton, 'Redirect gust');
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, concentration);
    expect(tester.widget<TextButton>(redirect).onPressed, isNull);
    await helpers.tap(tester, find.text('Close'));
    await helpers.tap(tester, find.text('Next Turn'));
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, redirect);
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, isEmpty);

    await helpers.tap(tester, concentration);
    await helpers.tap(tester, redirect);
    await helpers.tap(tester, find.text('Spend Bonus Action'));
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(session.timeline.first.title, 'Gust of Wind redirected');
    await helpers.tap(tester, concentration);
    expect(tester.widget<TextButton>(redirect).onPressed, isNull);
    await helpers.tap(tester, find.text('Record Gust of Wind save'));
    await helpers.tap(tester, find.text('Successful save'));
    expect(session.timeline.first.detail, contains('Successful save'));
    expect(session.characterState.resourceValues[spellSlotId(2)], 1);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(dice.index, 0);
  });

  for (final supported in [false, true]) {
    testWidgets(
      'Web tracks support and eligible outcomes supported=$supported',
      (tester) async {
        final spell = beta5ReferenceSpell(
          'Web',
          id: 'web',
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
        final dice = SequenceDiceRoller([2, 4]);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        Future<void> startCast() async {
          await helpers.tap(tester, find.text(spell.name).first);
          await helpers.tap(tester, find.text('Cast'));
        }

        await startCast();
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.characterState.resourceValues[spellSlotId(2)], 2);
        expect(session.usedCombatActions, isEmpty);
        await startCast();
        await helpers.tap(
          tester,
          find.text(supported ? 'Supported webs' : 'Unsupported webs'),
        );
        await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
        expect(session.timeline.first.title, 'Web cast');
        expect(
          session.characterState.concentrationTurnsRemaining,
          supported ? 600 : 1,
        );
        expect(session.characterState.resourceValues[spellSlotId(2)], 1);

        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, saved, dice, (s) => session = s);
        final concentration = find.byTooltip('Concentration: Web');
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text('Record Web save'));
        await helpers.tap(tester, find.text('Failed save'));
        expect(session.timeline.first.detail, contains('Restrained'));
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text('Roll burning web damage'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.index, 0);
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text('Roll burning web damage'));
        await helpers.tap(tester, find.text('Roll 2d4 Fire'));
        expect(session.timeline.first.title, 'Burning webs Damage: 6');
        expect(session.characterState.resourceValues[spellSlotId(2)], 1);
        expect(session.usedCombatActions, {CombatActionCost.action});
        await helpers.tap(tester, find.text('Next Turn'));
        expect(
          session.characterState.concentrationTurnsRemaining,
          supported ? 599 : null,
        );
        expect(concentration, supported ? findsOneWidget : findsNothing);
      },
    );
  }

  testWidgets(
    'Stinking Cloud records the start-of-turn save during concentration',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Stinking Cloud',
        id: 'stinking-cloud',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.timeline.first.detail, contains('Constitution save DC'));
      expect(session.characterState.concentrationTurnsRemaining, 10);
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Stinking Cloud'),
      );
      await helpers.tap(tester, find.text('Record Stinking Cloud save'));
      expect(
        find.textContaining('started its turn inside the cloud'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Failed save'));
      expect(
        session.timeline.first.detail,
        contains('Poisoned until the end of this turn'),
      );
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 0);
    },
  );

  testWidgets('Sleet Storm records eligible saves after a reload', (
    tester,
  ) async {
    // This older prepared entry lacks a saved saving-throw ability.
    const spell = Spell(
      id: 'sleet-storm',
      name: 'Sleet Storm',
      level: 3,
      prepared: true,
      concentration: true,
      castingAbility: Ability.wisdom,
      castingTime: 'Action',
      summary: '',
    );
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 5,
      spells: [spell],
      resources: fullCasterSlots(5),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
    expect(session.timeline.first.title, 'Sleet Storm cast');
    expect(session.timeline.first.detail, contains('Dexterity save DC'));
    expect(session.characterState.concentrationTurnsRemaining, 10);
    expect(session.characterState.resourceValues[spellSlotId(3)], 1);

    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    final concentration = find.byTooltip('Concentration: Sleet Storm');
    final recordSave = find.text('Record Sleet Storm save');
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, recordSave);
    await helpers.tap(tester, find.text('Resolve at Table'));
    expect(session.timeline.first.title, 'Sleet Storm cast');
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, recordSave);
    await helpers.tap(tester, find.text('Failed save'));
    expect(session.timeline.first.title, 'Sleet Storm target save');
    expect(session.timeline.first.detail, contains('falls Prone'));
    expect(session.timeline.first.detail, contains('loses concentration'));
    expect(session.characterState.concentrationSpellId, spell.id);
    expect(session.characterState.resourceValues[spellSlotId(3)], 1);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(dice.index, 0);
  });

  testWidgets(
    'Sunbeam repeats a fixed 6d8 line with the existing concentration',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Sunbeam',
        id: 'test-sunbeam',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 13,
        spells: [spell],
        resources: fullCasterSlots(13),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller(List.filled(12, 2));
      await lucky.show(
        tester,
        character,
        session,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 7 · 1 remaining'));
      await helpers.tap(tester, find.text('Save failed'));
      expect(session.timeline.first.title, 'Sunbeam Damage: 12');
      expect(session.timeline.first.detail, contains('Blinded'));
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(dice.index, 6);

      await helpers.tap(tester, find.text('Next Turn'));
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.byTooltip('Concentration: Sunbeam'));
      await helpers.tap(tester, find.text('Create another line'));
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.timeline.first.title, 'Sunbeam Damage: 6');
      expect(session.timeline.first.detail, isNot(contains('Blinded')));
      expect(dice.index, 12);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(6)], 1);
      expect(session.characterState.resourceValues[spellSlotId(7)], 0);
      expect(session.characterState.concentrationTurnsRemaining, 9);
    },
  );

  for (final storm in [false, true]) {
    testWidgets(
      'Call Lightning keeps its upcast and storm damage after reload · storm=$storm',
      (tester) async {
        final spell = beta5ReferenceSpell(
          'Call Lightning',
          id: 'test-call-lightning',
          castingAbility: Ability.wisdom,
        ).withPrepared(true);
        final character = seedCharacters.first.copyWith(
          characterClass: 'Druid',
          level: 7,
          spells: [spell],
          resources: fullCasterSlots(7),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        final dicePerBolt = storm ? 5 : 4;
        final dice = SequenceDiceRoller(List.filled(dicePerBolt * 2, 2));
        await lucky.show(
          tester,
          character,
          session,
          dice,
          (value) => session = value,
        );
        Future<void> startCast() async {
          await helpers.tap(tester, find.text(spell.name).first);
          await helpers.tap(tester, find.text('Cast'));
        }

        await startCast();
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.usedCombatActions, isEmpty);
        expect(session.characterState.resourceValues[spellSlotId(4)], 1);
        await startCast();
        await helpers.tap(
          tester,
          find.text(storm ? 'Control existing storm' : 'Create a cloud'),
        );
        await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
        await helpers.tap(tester, find.text('Save failed'));
        expect(
          session.timeline.first.title,
          'Call Lightning Damage: ${dicePerBolt * 2}',
        );
        expect(session.characterState.concentrationTurnsRemaining, 100);
        expect(session.callLightningStorm, storm);

        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(
          tester,
          character,
          saved,
          dice,
          (value) => session = value,
        );
        final concentration = find.byTooltip('Concentration: Call Lightning');
        final repeat = find.widgetWithText(TextButton, 'Call another bolt');
        await helpers.tap(tester, concentration);
        expect(tester.widget<TextButton>(repeat).onPressed, isNull);
        await helpers.tap(tester, find.text('Close'));
        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, repeat);
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.index, dicePerBolt);
        expect(session.usedCombatActions, isEmpty);

        await helpers.tap(tester, concentration);
        await helpers.tap(tester, repeat);
        await helpers.tap(tester, find.text('Save succeeded'));
        expect(
          session.timeline.first.title,
          'Call Lightning Damage: $dicePerBolt',
        );
        expect(dice.index, dicePerBolt * 2);
        expect(session.characterState.resourceValues[spellSlotId(4)], 0);
        expect(session.characterState.concentrationTurnsRemaining, 99);
        expect(session.usedCombatActions, {CombatActionCost.action});
      },
    );
  }

  testWidgets(
    'Moonbeam keeps its upcast damage and spends a later Magic action to move',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Moonbeam',
        id: 'test-moonbeam',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([3, 4, 5, 2, 3, 7]);
      await lucky.show(
        tester,
        character,
        session,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.timeline.first.title, 'Moonbeam Damage: 6');
      expect(session.characterState.concentrationSlotLevel, 3);
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.concentrationStartedThisTurn, isTrue);
      expect(session.usedCombatActions, {CombatActionCost.action});

      final legacy = session.toJson()
        ..remove('concentrationStartedThisTurn')
        ..['moonbeamStartedThisTurn'] = true;
      final saved = CharacterSession.fromJson(legacy);
      await lucky.show(
        tester,
        character,
        saved,
        dice,
        (value) => session = value,
      );
      final concentration = find.byTooltip('Concentration: Moonbeam');
      final move = find.widgetWithText(TextButton, 'Move Moonbeam');
      await helpers.tap(tester, concentration);
      expect(tester.widget<TextButton>(move).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await tester.enterText(find.byType(TextField), '61');
      await helpers.tap(tester, find.text('Save'));
      expect(session.usedCombatActions, isEmpty);
      expect(dice.index, 3);

      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await helpers.tap(tester, find.text('Save'));
      await helpers.tap(tester, find.text('Save failed'));
      expect(session.timeline.first.title, 'Moonbeam Damage: 12');
      expect(session.timeline.first.detail, contains('shape-shifted'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(session.characterState.concentrationTurnsRemaining, 9);
      expect(dice.index, 6);
    },
  );

  testWidgets(
    'Spike Growth uses travel distance, survives reload, and spends only the cast',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Spike Growth',
        id: 'spikes',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 3,
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 4, 1, 2, 3, 4]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);

      final concentration = find.byTooltip('Concentration: Spike Growth');
      Future<void> openDamage() async {
        await helpers.tap(tester, concentration);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('Difficult Terrain'),
          ),
          findsOneWidget,
        );
        await helpers.tap(tester, find.text('Roll Spike Growth damage'));
      }

      await openDamage();
      await helpers.tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      await openDamage();
      await helpers.tap(tester, find.text('Save'));
      expect(session.timeline.first.title, 'Spike Growth Damage: 5');
      expect(dice.index, 2);

      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await openDamage();
      await tester.enterText(find.byType(TextField), '12');
      await helpers.tap(tester, find.text('Save'));
      expect(session.timeline.first.title, 'Spike Growth Damage: 10');
      expect(session.timeline.first.detail, contains('Piercing'));
      expect(dice.index, 6);
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('End Concentration'));
      expect(concentration, findsNothing);
    },
  );

  testWidgets('the creature ward gives Advantage on a confirmed repeat save', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Protection from Evil and Good',
      id: 'creature-ward',
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      spells: [spell],
      resources: fullCasterSlots(1),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    final fresh = lucky.sessionFor(character, combat: true);
    var session = CharacterSession(
      characterState: fresh.characterState.copyWith(
        activeConditions: {'Charmed'},
      ),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([9, 2, 18]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    expect(
      find.textContaining('Holy Water worth at least 25 GP'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Yourself'));
    await helpers.tap(tester, find.text('Level 1 · 2 remaining'));
    expect(session.characterState.activeConditions, {'Charmed'});
    expect(session.characterState.concentrationTurnsRemaining, 100);
    final wisdom = find.byTooltip('Wisdom saving throw');
    await helpers.tap(tester, wisdom);
    await helpers.tap(tester, find.text('Ordinary save source'));
    expect(dice.index, 1);
    await helpers.tap(tester, wisdom);
    await helpers.tap(tester, find.text('Save against an existing effect'));
    expect(dice.index, 3);
    expect(
      session.timeline.first.detail,
      contains('Protection from Evil and Good'),
    );
    expect(session.characterState.resourceValues[spellSlotId(1)], 1);
    final concentration = find.byTooltip('Concentration: ${spell.name}');
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('End Concentration'));
    expect(session.characterState.concentrationTarget, isNull);
  });

  for (final (name, level, reduced, unaffected) in [
    ('Protection from Energy', 3, 'Fire', 'Cold'),
    ('Stoneskin', 4, 'Slashing', 'Fire'),
  ]) {
    testWidgets('$name applies only the selected self resistance', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'resistance-spell',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        spells: [spell],
        resources: fullCasterSlots(8),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([20, 20]),
        (s) {
          session = s;
        },
      );
      Future<void> open() async {
        await helpers.tap(tester, find.text(name).first);
        await helpers.tap(tester, find.text('Cast'));
      }

      await open();
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(session.characterState.concentrationSpellId, isNull);
      await open();
      await helpers.tap(tester, find.text('Another creature'));
      if (spell.isProtectionFromEnergy) {
        await helpers.tap(tester, find.text('Fire'));
      }
      final slot = spellSlotId(level);
      final before = session.characterState.resourceValues[slot]!;
      await helpers.tap(tester, find.text('Level $level · $before remaining'));
      expect(
        session.characterState.concentrationResistancesFor(character),
        isEmpty,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(tester, find.text('Yourself'));
      if (spell.isProtectionFromEnergy) {
        await helpers.tap(tester, find.text('Fire'));
      }
      await helpers.tap(
        tester,
        find.text('Level $level · ${before - 1} remaining'),
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(session.characterState.resourceValues[slot], before - 2);

      final initialHp = session.characterState.currentHp;
      await hp.damage(tester, reduced, 9);
      await helpers.tap(tester, find.text('Roll Save'));
      await hp.damage(tester, unaffected, 5);
      await helpers.tap(tester, find.text('Roll Save'));
      expect(session.characterState.currentHp, initialHp - 9);

      final saved = CharacterSession.fromJson(session.toJson()).characterState;
      expect(
        saved.concentrationResistancesFor(character).map((t) => t.label),
        contains(reduced),
      );
      final rested = RestPlan.forCharacter(
        character: character,
        currentState: saved,
        type: RestType.shortRest,
      ).updatedState;
      expect(rested.concentrationResistancesFor(character), isEmpty);
    });
  }
}
