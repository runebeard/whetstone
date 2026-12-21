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
    'Forcecage preserves the prison choice and resolves escape attempts',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Forcecage',
        id: 'forcecage',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 13,
        spells: [spell],
        resources: fullCasterSlots(13),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Hall');
      await helpers.tap(tester, find.text('Solid box'));
      await helpers.tap(tester, find.text('Level 7 · 1 remaining'));
      final state = CharacterSession.fromJson(session.toJson()).characterState;
      final cage = state.activeForcecages.single;
      expect(cage, contains('Solid box · Hall · DC'));
      expect(state.conditionTurns[cage], 600);
      expect(state.concentrationSpellId, isNull);
      expect(state.resourceValues[spellSlotId(7)], 0);
      await helpers.tap(tester, find.byTooltip('Area wards'));
      await helpers.tap(tester, find.text('Resolve escape · $cage'));
      await helpers.tap(tester, find.text('Save failed'));
      expect(session.timeline.first.detail, contains('Escape magic wasted'));
      await helpers.tap(tester, find.byTooltip('Area wards'));
      await helpers.tap(tester, find.text('Resolve escape · $cage'));
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(
        session.timeline.first.detail,
        contains('Resolve the magical exit'),
      );
      expect(session.characterState.activeForcecages, contains(cage));
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: state,
      ).updatedState;
      expect(rested.activeForcecages, isEmpty);
    },
  );
}
