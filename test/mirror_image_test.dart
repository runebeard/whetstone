import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/hp_box.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Mirror Image rolls each duplicate only for a confirmed attack hit',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Mirror Image',
        id: 'mirror-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 3,
        currentHp: 20,
        maxHp: 20,
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 3, 2, 1, 2, 6, 6, 4]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(session.characterState.activeMirrorImageDuplicates, 3);
      expect(session.characterState.conditionTurns[mirrorImageCondition], 10);
      expect(session.characterState.concentrationSpellId, isNull);

      Future<void> hit(String response) async {
        await helpers.tap(tester, find.byType(HpBox).first);
        await tester.enterText(find.byType(TextField), '4');
        await helpers.tap(tester, find.text('🗡 Damage'));
        await helpers.tap(tester, find.text(response));
      }

      await hit('Cancel');
      expect(dice.index, 0);
      expect(session.characterState.currentHp, 20);
      await hit('Roll duplicate dice');
      expect(session.characterState.activeMirrorImageDuplicates, 2);
      expect(session.characterState.currentHp, 20);
      expect(dice.index, 3);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      expect(session.characterState.activeMirrorImageDuplicates, 2);
      final rest = RestPlan.forCharacter(
        character: character,
        currentState: session.characterState,
        type: RestType.shortRest,
      );
      expect(rest.updatedState.activeMirrorImageDuplicates, 0);
      await hit('Bypass Mirror Image');
      expect(session.characterState.currentHp, 16);
      expect(dice.index, 3);
      await hit('Roll duplicate dice');
      expect(session.characterState.currentHp, 12);
      expect(session.characterState.activeMirrorImageDuplicates, 2);
      await hit('Roll duplicate dice');
      expect(session.characterState.activeMirrorImageDuplicates, 1);
      await hit('Roll duplicate dice');
      expect(session.characterState.activeMirrorImageDuplicates, 0);
      expect(
        session.characterState.hasTimedCondition(mirrorImageCondition),
        isFalse,
      );
      expect(session.characterState.currentHp, 12);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(dice.index, 8);
    },
  );
}
