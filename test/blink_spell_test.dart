import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Blink',
    id: 'blink',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 5,
    spells: [spell],
    resources: fullCasterSlots(5),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  test(
    'Blink saves its resolved end-of-turn roll and expires at rest or with time',
    () {
      final shifted = CharacterState.fromCharacter(
        character,
      ).withBlink(turns: 2).recordBlinkRoll(6);
      final saved = CharacterState.fromJson(shifted.toJson());
      expect(saved.blinkEthereal, isTrue);
      expect(saved.blinkRolled, isTrue);
      expect(saved.recordBlinkRoll(1), same(saved));
      final next = saved.advanceConditionTurn();
      expect(next.blinkEthereal, isFalse);
      expect(next.blinkRolled, isFalse);
      expect(next.blinkActive, isTrue);
      expect(next.advanceConditionTurn().blinkActive, isFalse);
      final rest = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: saved,
      );
      expect(rest.updatedState.blinkActive, isFalse);
      expect(rest.updatedState.blinkEthereal, isFalse);
    },
  );

  testWidgets('Blink rolls once at end of turn and returns at the next turn', (
    tester,
  ) async {
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([5, 2]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text('Blink').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('On another plane'));
    await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
    expect(session.characterState.blinkActive, isTrue);
    expect(session.characterState.concentrationSpellId, isNull);
    expect(session.usedCombatActions, {CombatActionCost.action});
    await helpers.tap(tester, find.byTooltip('Blink · 10 turns'));
    await helpers.tap(tester, find.text('Roll end-of-turn Blink'));
    expect(session.characterState.blinkEthereal, isTrue);
    expect(dice.index, 1);
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, find.byTooltip('Blink · Ethereal Plane'));
    expect(find.text('Roll end-of-turn Blink'), findsNothing);
    await helpers.tap(tester, find.text('Close'));
    await helpers.tap(tester, find.text('Next Turn'));
    expect(session.characterState.blinkEthereal, isFalse);
    expect(session.characterState.conditionTurns[blinkCondition], 9);
    expect(dice.index, 1);
    expect(session.timeline.any((e) => e.title == 'Blink · Return'), isTrue);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(session.characterState.conditionTurns[blinkCondition], 8);
    expect(dice.index, 2);
    expect(session.usedCombatActions, isEmpty);
    await helpers.tap(tester, find.byTooltip('Blink · 8 turns'));
    await helpers.tap(tester, find.text('Confirm spell has ended'));
    expect(session.characterState.blinkActive, isFalse);
    expect(session.characterState.resourceValues[spellSlotId(3)], 1);
  });
}
