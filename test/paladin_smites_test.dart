import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Searing Smite upcasts ongoing damage and resumes a pending save',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Searing Smite',
        id: 'searing-smite',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Paladin',
        level: 5,
        spells: [spell],
        resources: spellSlotsForClass('Paladin', 5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 2, 3, 4, 5, 6, 1, 1]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Ogre');
      await helpers.tap(tester, find.text('Critical hit'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(session.timeline.first.title, 'Searing Smite Damage: 10');
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.searingSmites.single.turns, 10);
      final targets = find.text('Searing Smite targets');
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, targets);
      await helpers.tap(tester, find.text('Ogre · Start of turn'));
      expect(
        session.timeline.first.title,
        'Searing Smite · Ongoing Damage: 11',
      );
      await helpers.tap(tester, find.text('Resolve later'));
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.searingSmites.single.pendingSave, isTrue);
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, targets);
      await helpers.tap(tester, find.text('Resume Ogre save'));
      expect(dice.index, 6);
      await helpers.tap(tester, find.text('Save failed'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, targets);
      await helpers.tap(tester, find.text('Ogre · Start of turn'));
      expect(session.timeline.first.title, 'Searing Smite · Ongoing Damage: 2');
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.characterState.searingSmites, isEmpty);
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(session.usedCombatActions, isEmpty);
    },
  );

  testWidgets(
    'Shining Smite preserves the lit target and grants Advantage to its next declared attack',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Shining Smite',
        id: 'shining-smite',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Paladin',
        level: 9,
        spells: [spell],
        weapons: const [
          Weapon(
            id: 'sword',
            name: 'Longsword',
            attackModifier: 5,
            damage: '1d8',
            damageFormula: '1d8',
          ),
        ],
        resources: spellSlotsForClass('Paladin', 9),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 2, 3, 4, 5, 6, 4, 12]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Ogre');
      await helpers.tap(tester, find.text('Critical hit'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.timeline.first.title, 'Shining Smite Damage: 21');
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.concentrationTarget, 'Ogre');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      await helpers.tap(tester, find.byTooltip('Concentration: Shining Smite'));
      await helpers.tap(tester, find.text('Aim at lit target'));
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.armedShiningSmiteTarget, 'Ogre');
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:sword')),
      );
      expect(session.timeline.first.title, 'Longsword Attack: 17');
      expect(session.timeline.first.detail, contains('Shining Smite: Ogre'));
      expect(session.timeline.first.detail, contains('Advantage'));
      expect(session.armedShiningSmiteTarget, isNull);
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(dice.index, 8);
    },
  );
}
