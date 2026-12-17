import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Vampiric Touch heals from damage dealt and repeats at the saved slot tier',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Vampiric Touch',
        id: 'vampiric-touch',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 7,
        spells: [spell],
        resources: fullCasterSlots(7),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final damaged = session.toJson();
      damaged['characterState'] = session.characterState
          .copyWith(currentHp: 5)
          .toJson();
      session = CharacterSession.fromJson(damaged);
      final dice = SequenceDiceRoller([
        13,
        1,
        2,
        3,
        4,
        20,
        1,
        2,
        3,
        4,
        5,
        6,
        1,
        2,
      ]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      await helpers.tap(tester, find.text('Roll spell attack'));
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      expect(session.timeline.first.title, 'Vampiric Touch Damage: 10');
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.concentrationTurnsRemaining, 10);
      await tester.enterText(find.byType(TextField), '6');
      await helpers.tap(tester, find.text('Save'));
      expect(session.characterState.currentHp, 8);
      expect(session.characterState.resourceValues[spellSlotId(4)], 0);

      await helpers.tap(tester, find.text('Next Turn'));
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Vampiric Touch'),
      );
      await helpers.tap(tester, find.text('Attack with Vampiric Touch'));
      await helpers.tap(tester, find.text('Roll spell attack'));
      expect(session.timeline.first.title, 'Vampiric Touch Damage: 24');
      expect(session.usedCombatActions, {CombatActionCost.action});
      await tester.enterText(find.byType(TextField), '0');
      await helpers.tap(tester, find.text('Save'));
      expect(session.characterState.currentHp, 8);
      expect(session.characterState.resourceValues[spellSlotId(4)], 0);
      expect(dice.index, 14);
    },
  );
}
