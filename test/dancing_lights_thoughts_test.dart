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
    'Dancing Lights moves with a Bonus Action and tracks lost lights',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Dancing Lights',
        id: 'lights',
        castingAbility: Ability.intelligence,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Dancing Lights').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('2 torch-size lights'));
      expect(session.characterState.concentrationTarget, 'Lights · 2');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      final concentration = find.byTooltip('Concentration: Dancing Lights');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Move lights · Bonus Action'));
      await helpers.tap(tester, find.text('Confirm Bonus Action'));
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, concentration);
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Move lights · Bonus Action'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Confirm light out of range'));
      await helpers.tap(tester, find.text('Confirm vanished'));
      expect(session.characterState.concentrationTarget, 'Lights · 1');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Confirm light out of range'));
      await helpers.tap(tester, find.text('Confirm vanished'));
      expect(session.characterState.concentrationSpellId, isNull);
    },
  );

  testWidgets(
    'Detect Thoughts reads, probes on a later turn and permits a target escape check',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Detect Thoughts',
        id: 'thoughts',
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
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Detect Thoughts').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(
        tester,
        find.text('Read a creature’s surface thoughts'),
      );
      await tester.enterText(find.byType(TextField).first, 'Guard');
      await helpers.tap(tester, find.text('Save target'));
      await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
      expect(session.characterState.concentrationTarget, 'Read · Guard');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      final concentration = find.byTooltip('Concentration: Detect Thoughts');
      await helpers.tap(tester, concentration);
      final probe = find.widgetWithText(
        TextButton,
        'Probe deeper · Magic action',
      );
      expect(tester.widget<TextButton>(probe).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, probe);
      await helpers.tap(tester, find.text('Failed'));
      expect(session.characterState.concentrationTarget, 'Probed · Guard');
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Resolve target Arcana check'));
      await helpers.tap(tester, find.text('Succeeded'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
    },
  );
}
