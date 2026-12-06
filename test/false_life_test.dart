import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'False Life uses the selected slot and retains higher temporary HP',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'False Life',
        id: 'false-life',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        resources: fullCasterSlots(3),
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      final dice = SequenceDiceRoller([2, 3, 1, 4]);
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(tester, character, session, dice, (value) {
        session = value;
      });
      Future<void> chooseSlot() async {
        await helpers.tap(tester, find.text('False Life').first);
        await helpers.tap(tester, find.text('Cast'));
      }

      await chooseSlot();
      await helpers.tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      expect(session.usedCombatActions, isEmpty);

      final originalHp = session.characterState.currentHp;
      await chooseSlot();
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(dice.index, 2);
      expect(session.characterState.temporaryHp, 14);
      expect(session.characterState.currentHp, originalHp);
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(session.characterState.resourceValues[spellSlotId(1)], 4);
      expect(session.usedCombatActions, {CombatActionCost.action});

      await helpers.tap(tester, find.text('Next Turn'));
      await chooseSlot();
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      expect(dice.index, 4);
      expect(session.characterState.temporaryHp, 14);
      expect(session.characterState.currentHp, originalHp);
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
    },
  );
}
