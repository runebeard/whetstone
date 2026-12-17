import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('Counterspell spends the Reaction after a confirmed trigger', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Counterspell',
      id: 'counterspell',
      castingAbility: Ability.intelligence,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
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
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, isEmpty);
    expect(session.characterState.resourceValues[spellSlotId(3)], 2);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Confirm casting'));
    await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
    expect(
      find.textContaining(
        'DC ${character.spellSaveDc(spell)} Constitution saving throw.',
      ),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Failed save'));
    expect(session.timeline.first.detail, contains('keeps its spell slot'));
    expect(session.usedCombatActions, {CombatActionCost.reaction});
    expect(session.characterState.resourceValues[spellSlotId(3)], 1);
    expect(dice.index, 0);
  });

  testWidgets(
    'Dispel Magic uses the paid tier and checks higher spell levels',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Dispel Magic',
        id: 'dispel-magic',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final original = seedCharacters.first;
      final character = original.copyWith(
        characterClass: 'Wizard',
        level: 9,
        abilityScores: {...original.abilityScores, Ability.intelligence: 16},
        spells: [spell],
        resources: fullCasterSlots(9),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([14, 2]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      final field = find.byType(TextField);
      final confirm = find.widgetWithText(FilledButton, 'Confirm spell levels');
      await tester.enterText(field, '3, 11');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(field, '2, 5, 7, 8');
      await tester.pumpAndSettle();
      await helpers.tap(tester, confirm);
      await helpers.tap(tester, find.text('Level 5 · 1 remaining'));

      expect(
        session.timeline.where(
          (event) => event.detail?.contains('ends automatically') ?? false,
        ),
        hasLength(2),
      );
      expect(
        session.timeline.any(
          (event) => event.detail?.contains('DC 17 · Spell ends') ?? false,
        ),
        isTrue,
      );
      expect(
        session.timeline.first.detail,
        contains('DC 18 · Spell continues'),
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(3)], 3);
      expect(session.characterState.resourceValues[spellSlotId(5)], 0);
      expect(dice.index, 2);
    },
  );

  testWidgets(
    'Faerie Fire outlines failed saves and grants Advantage after confirming sight',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Faerie Fire',
        id: 'faerie-fire',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 3,
        spells: [spell],
        weapons: const [
          Weapon(
            id: 'club',
            name: 'Club',
            attackModifier: 5,
            damage: '1d4',
            damageFormula: '1d4',
          ),
        ],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([3, 4, 12]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      await tester.enterText(find.byType(TextField), 'Scout');
      await helpers.tap(tester, find.text('Successful save'));
      await tester.enterText(find.byType(TextField), 'Ogre');
      await helpers.tap(tester, find.text('Failed save'));
      await helpers.tap(tester, find.text('Done'));
      expect(session.characterState.concentrationAffectedTargets, {'Ogre'});
      final attack = find.byKey(const ValueKey('attack-attacks-weapon:club'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, attack);
      expect(dice.index, 1);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('Concentration: Faerie Fire'));
      await helpers.tap(tester, find.text('Aim at outlined target'));
      expect(find.text('I can see Scout'), findsNothing);
      await helpers.tap(tester, find.text('I can see Ogre'));
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.armedLitTarget, 'Ogre');
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, attack);
      expect(session.timeline.first.title, 'Club Attack: 17');
      expect(session.timeline.first.detail, contains('Faerie Fire: Ogre'));
      expect(session.timeline.first.detail, contains('Advantage'));
      expect(session.armedLitTarget, isNull);
      expect(session.characterState.concentrationAffectedTargets, {'Ogre'});
      expect(dice.index, 3);
    },
  );

  for (final (name, save, effect) in [
    ('Entangle', Ability.strength, 'Restrained'),
    ('Faerie Fire', Ability.dexterity, 'Invisible'),
  ]) {
    testWidgets('$name prompts for the correct target save', (tester) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'area-control',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      expect(spell.savingThrowAbility, save);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 3,
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text(name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      final dc = character.spellSaveDc(spell);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('DC $dc ${save.label} saving throw.'),
        ),
        findsOneWidget,
      );
      if (spell.isEntangle) {
        await tester.enterText(find.byType(TextField), 'Ogre');
      }
      await helpers.tap(tester, find.text('Failed save'));
      await helpers.tap(tester, find.text('Done'));
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.activeConditions, isEmpty);
      expect(session.timeline.first.detail, contains('Failed save · DC $dc'));
      expect(session.timeline.first.detail, contains(effect));
      if (spell.isEntangle) {
        final saved = CharacterSession.fromJson(session.toJson());
        expect(saved.characterState.concentrationAffectedTargets, {'Ogre'});
        await lucky.show(
          tester,
          character,
          saved,
          SequenceDiceRoller([]),
          (s) => session = s,
        );
        await helpers.tap(tester, find.byTooltip('Concentration: Entangle'));
        await helpers.tap(tester, find.text('Record Athletics escape check'));
        expect(
          find.textContaining('DC $dc Strength (Athletics) check'),
          findsOneWidget,
        );
        await helpers.tap(tester, find.text('Ogre · Check succeeded'));
        expect(session.characterState.concentrationAffectedTargets, isEmpty);
        expect(session.characterState.concentrationTurnsRemaining, 10);
        expect(session.timeline.first.detail, contains('The plants remain.'));
      }
    });
  }
}
