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
    'Guiding Bolt upcasts and grants the next named attack Advantage once',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Guiding Bolt',
        id: 'guiding-bolt',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 3,
        spells: [spell],
        weapons: const [
          Weapon(
            id: 'mace',
            name: 'Mace',
            attackModifier: 5,
            damage: '1d6',
            damageFormula: '1d6',
          ),
        ],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([13, 1, 2, 3, 4, 5, 4, 12, 11, 12]);
      await lucky.show(tester, character, session, dice, (s) => session = s);

      Future<void> cast(String target, String slot) async {
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
        await tester.enterText(find.byType(TextField), target);
        await helpers.tap(tester, find.text('Save target'));
        await helpers.tap(tester, find.text(slot));
      }

      await cast('Ogre', 'Level 2 · 2 remaining');
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      expect(session.timeline.first.title, 'Guiding Bolt Damage: 15');
      expect(session.guidingBoltTargets, {'Ogre': 2});
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('Guiding Bolt targets'));
      await helpers.tap(tester, find.text('Aim at Ogre'));
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.armedGuidingBoltTarget, 'Ogre');
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:mace')),
      );
      expect(session.timeline.first.title, 'Mace Attack: 17');
      expect(session.timeline.first.detail, contains('Guiding Bolt: Ogre'));
      expect(session.timeline.first.detail, contains('Advantage'));
      expect(session.guidingBoltTargets, isEmpty);
      expect(session.armedGuidingBoltTarget, isNull);

      await helpers.tap(tester, find.text('Next Turn'));
      await cast('Scout', 'Level 1 · 4 remaining');
      await helpers.tap(tester, find.text('Miss'));
      expect(session.guidingBoltTargets, isEmpty);
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
      expect(dice.index, 9);
    },
  );
}
