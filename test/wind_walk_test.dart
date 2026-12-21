import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Wind Walk',
    id: 'wind',
    castingAbility: Ability.wisdom,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Druid',
    level: 11,
    walkingSpeedOverride: 30,
    spells: [spell],
    resources: fullCasterSlots(11),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  test('Wind Walk survives reload, transforms, and expires safely', () {
    var state = CharacterState.fromCharacter(character).startWindWalk(4800);
    expect(state.windWalkCloud, isTrue);
    expect(state.damageAfterResistance(9, IncomingDamageType.slashing), 4);
    expect(state.conditionProtectionsFor(character)['Prone'], 'Wind Walk');
    state = state.beginWindWalkShift();
    expect(state.activeConditions, contains('Stunned'));
    for (var turn = 0; turn < 10; turn++) {
      state = state.advanceConditionTurn();
    }
    expect(state.windWalkActive, isTrue);
    expect(state.windWalkCloud, isFalse);
    expect(state.activeConditions, isNot(contains('Stunned')));
    final rested = RestPlan.forCharacter(
      type: RestType.shortRest,
      character: character,
      currentState: state.beginWindWalkShift(),
    ).updatedState;
    expect(rested.windWalkCloud, isTrue);
    expect(rested.activeConditions, isNot(contains('Stunned')));
    final expired = CharacterState.fromCharacter(
      character,
    ).startWindWalk(1).advanceConditionTurn();
    expect(expired.windWalkActive, isFalse);
    expect(
      CharacterState.fromJson(expired.toJson()).windWalkDescentPending,
      isTrue,
    );
  });

  testWidgets('Wind Walk casts, flies, and spends a Magic action to revert', (
    tester,
  ) async {
    var session = lucky.sessionFor(character, combat: true);
    await lucky.show(
      tester,
      character,
      session,
      SequenceDiceRoller([]),
      (s) => session = s,
    );
    await helpers.tap(tester, find.text('Wind Walk').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Enter cloud form'));
    await helpers.tap(tester, find.text('Level 6 · 1 remaining'));
    expect(session.characterState.windWalkCloud, isTrue);
    expect(session.characterState.concentrationSpellId, isNull);
    expect(session.characterState.resourceValues[spellSlotId(6)], 0);
    expect(
      find.text('Flying remaining: 300 ft. (300 ft. Speed)'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Next Turn'));
    await helpers.tap(tester, find.byTooltip('Wind Walk'));
    await helpers.tap(tester, find.text('Begin returning to normal'));
    expect(session.characterState.activeConditions, contains('Stunned'));
    await helpers.tap(tester, find.byTooltip('Wind Walk'));
    await helpers.tap(tester, find.text('Advance minutes'));
    await helpers.tap(tester, find.text('Save'));
    expect(session.characterState.windWalkCloud, isFalse);
    expect(session.characterState.windWalkActive, isTrue);
    expect(session.characterState.activeConditions, isNot(contains('Stunned')));
  });
}
