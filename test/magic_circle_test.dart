import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'An upcast reversed Magic Circle persists with selected creature types',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Magic Circle',
        id: 'circle',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 9,
        spells: [spell],
        resources: fullCasterSlots(9),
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
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Crypt');
      await helpers.tap(tester, find.widgetWithText(CheckboxListTile, 'Fiend'));
      await helpers.tap(
        tester,
        find.widgetWithText(CheckboxListTile, 'Undead'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SwitchListTile, 'Reversed circle'),
      );
      await helpers.tap(tester, find.text('Confirm ward'));
      await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
      final state = CharacterSession.fromJson(session.toJson()).characterState;
      final circle = state.activeMagicCircles.single;
      expect(circle, contains('Crypt · Reversed · Fiend, Undead'));
      expect(state.conditionTurns[circle], 1800);
      expect(state.concentrationSpellId, isNull);
      expect(state.resourceValues[spellSlotId(5)], 0);
      final short = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: state,
      ).updatedState;
      expect(short.conditionTurns[circle], 1200);
      final long = RestPlan.forCharacter(
        type: RestType.longRest,
        character: character,
        currentState: short,
      ).updatedState;
      expect(long.activeMagicCircles, isEmpty);
    },
  );
}
