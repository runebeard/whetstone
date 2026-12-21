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
    'Greater Invisibility keeps self condition through attacks and later casts',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Greater Invisibility',
        id: 'greater',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final light = beta5ReferenceSpell(
        'Light',
        id: 'light',
        castingAbility: Ability.intelligence,
      );
      const blade = Weapon(
        id: 'blade',
        name: 'Dagger',
        attackModifier: 4,
        damage: '1d4 + 1',
        damageFormula: '1d4 + 1',
        damageType: 'Piercing',
        usesStrength: true,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 7,
        spells: [spell, light],
        weapons: [blade],
        resources: fullCasterSlots(7),
        initiallyPinnedActionKeys: {
          spell.actionKey,
          light.actionKey,
          blade.actionKey,
        },
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([4, 18, 10, 3]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      expect(session.characterState.hasSelfInvisibilityFor(character), isTrue);
      expect(session.characterState.concentrationTurnsRemaining, 10);
      await helpers.tap(tester, find.text('⚡ Init'));
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('initiative-die-result')))
            .data,
        '18',
      );
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:blade')),
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('damage-attacks-weapon:blade')),
      );
      expect(session.characterState.hasSelfInvisibilityFor(character), isTrue);
      expect(dice.index, 4);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Light').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).first, 'Staff');
      await helpers.tap(tester, find.text('Confirm source'));
      expect(session.characterState.hasSelfInvisibilityFor(character), isTrue);
      expect(session.characterState.concentrationTurnsRemaining, 8);
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Greater Invisibility'),
      );
      await helpers.tap(tester, find.text('End Concentration'));
      expect(session.characterState.hasSelfInvisibilityFor(character), isFalse);
    },
  );
}
