import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final cover in [true, false]) {
    testWidgets(
      'Thief Hide and Stealth Attack preserve invisibility only with qualifying cover=$cover',
      (tester) async {
        final base = seedCharacters.first;
        final character = base.copyWith(
          characterClass: 'Rogue',
          level: 9,
          subclasses: {'Rogue': 'Thief'},
          proficiencyBonus: 4,
          abilityScores: {...base.abilityScores, Ability.dexterity: 18},
          skillProficiencies: {'stealth': SkillProficiency.proficient},
          weapons: const [
            Weapon(
              id: 'hide-dagger',
              name: 'Dagger',
              attackModifier: 8,
              damage: '1d4 + 4',
              damageFormula: '1d4 + 4',
              damageType: 'Piercing',
            ),
          ],
        );
        var session = lucky.sessionFor(character, combat: true);
        final dice = SequenceDiceRoller([1, 12, 2, 2, 2, 2, 2]);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text('Cunning Action'));
        await helpers.tap(tester, find.text('Hide'));
        expect(session.characterState.hideStealthDc, 18);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('attack-attacks-weapon:hide-dagger')),
        );
        expect(session.characterState.hideStealthDc, isNull);
        expect(session.characterState.hiddenAttackDc, 18);
        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, saved, dice, (s) => session = s);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('damage-attacks-weapon:hide-dagger')),
        );
        await helpers.tap(
          tester,
          find.widgetWithText(CheckboxListTile, 'Stealth Attack'),
        );
        await helpers.tap(
          tester,
          find.text('Eligible hit · Roll Sneak Attack'),
        );
        expect(session.characterState.hideStealthDc, 18);
        expect(session.characterState.hideCoverPending, isTrue);
        expect(session.characterState.hiddenAttackDc, isNull);
        expect(dice.index, 7);
        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.combatRound, 1);
        expect(session.characterState.hideCoverPending, isTrue);
        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(
          tester,
          find.text(cover ? 'Qualifying cover' : 'No qualifying cover'),
        );
        expect(session.combatRound, 2);
        expect(session.characterState.hideCoverPending, isFalse);
        expect(session.characterState.hideStealthDc, cover ? 18 : null);
      },
    );
  }
}
