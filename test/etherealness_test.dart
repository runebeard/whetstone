import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/turn_movement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Etherealness',
    id: 'ether',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 15,
    maxHp: 30,
    currentHp: 20,
    walkingSpeedOverride: 30,
    spells: [spell],
    resources: fullCasterSlots(15),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  test(
    'Etherealness expiry preserves a pending return through reload and rest',
    () {
      final state = CharacterState.fromCharacter(character).copyWith(
        activeConditions: {etherealnessCondition},
        conditionTurns: {etherealnessCondition: 1},
      );
      final ended = state.advanceConditionTurn();
      expect(ended.hasTimedCondition(etherealnessCondition), isFalse);
      expect(
        CharacterState.fromJson(ended.toJson()).etherealReturnPending,
        isTrue,
      );
      final rest = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: state,
      ).updatedState;
      expect(rest.etherealReturnPending, isTrue);
      expect(
        rest.copyWith(etherealReturnPending: false).etherealReturnPending,
        isFalse,
      );
    },
  );

  testWidgets(
    'Ethereal vertical movement costs double and occupied return applies Force damage',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Etherealness').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Enter Border Ethereal'));
      await helpers.tap(tester, find.text('Level 7 · 1 remaining'));
      expect(
        session.characterState.conditionTurns[etherealnessCondition],
        4800,
      );
      expect(session.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.text('Record movement'));
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<MovementMode>),
      );
      await helpers.tap(tester, find.text('Ethereal vertical').last);
      await tester.enterText(find.byType(TextField), '10');
      await helpers.tap(tester, find.text('Save movement'));
      expect(session.turnMovement!.spentFeet, 20);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.byTooltip('Etherealness'));
      await helpers.tap(tester, find.text('Return to original plane'));
      await helpers.tap(tester, find.text('Close'));
      expect(session.characterState.etherealReturnPending, isTrue);
      await helpers.tap(
        tester,
        find.byTooltip('Etherealness · Confirm return'),
      );
      await helpers.tap(tester, find.text('Occupied space'));
      await tester.enterText(find.byType(TextField).last, '3');
      await helpers.tap(tester, find.text('Save'));
      expect(session.characterState.currentHp, 14);
      expect(session.characterState.etherealReturnPending, isFalse);
      expect(session.characterState.resourceValues[spellSlotId(7)], 0);
    },
  );
}
