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
  final character = seedCharacters.first.copyWith(
    characterClass: 'Cleric',
    level: 5,
    maxHp: 30,
    currentHp: 12,
    resources: fullCasterSlots(5),
  );
  final initial = CharacterState.fromCharacter(
    character,
  ).copyWith(temporaryHp: 4);

  test('overlapping Aid castings apply only the strongest unexpired bonus', () {
    final first = initial.applyAid(5, 4800);
    expect(first.maxHp, 35);
    expect(first.currentHp, 17);
    final stronger = first.applyAid(10, 2).applyAid(10, 1);
    expect(stronger.maxHp, 40);
    expect(stronger.currentHp, 22);
    expect(stronger.baseMaxHp, 30);
    expect(stronger.temporaryHp, 4);
    final saved = CharacterState.fromJson(stronger.toJson());
    expect(saved.aidTurns, {5: 4800, 10: 2});
    final weaker = saved.advanceConditionTurn().advanceConditionTurn();
    expect(weaker.aidTurns, {5: 4798});
    expect(weaker.currentHp, 17);
    expect(weaker.maxHp, 35);
    final ended = weaker.endAid(5);
    expect(ended.aidTurns, isEmpty);
    expect(ended.currentHp, 12);
    expect(ended.maxHp, 30);
    expect(ended.temporaryHp, 4);
  });

  test('rests advance Aid duration and expiration restores base maximum', () {
    final buffed = initial.applyAid(10, 1000);
    final short = RestPlan.forCharacter(
      type: RestType.shortRest,
      character: character,
      currentState: buffed,
    ).updatedState;
    expect(short.aidTurns, {10: 400});
    expect(short.maxHp, 40);
    final long = RestPlan.forCharacter(
      type: RestType.longRest,
      character: character,
      currentState: short,
    ).updatedState;
    expect(long.aidTurns, isEmpty);
    expect(long.maxHp, 30);
    expect(long.currentHp, 30);
    expect(
      initial
          .applyAid(10, 1)
          .copyWith(currentHp: 3)
          .advanceConditionTurn()
          .currentHp,
      0,
    );
    expect(CharacterState.fromJson(initial.toJson()).aidTurns, isEmpty);
  });

  testWidgets('upcast Aid spends one slot, tracks HP and permits ending it', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Aid',
      id: 'aid',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final cleric = character.copyWith(
      spells: [spell],
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = CharacterSession(
      characterState: initial,
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    await lucky.show(
      tester,
      cleric,
      session,
      SequenceDiceRoller([]),
      (s) => session = s,
    );
    await helpers.tap(tester, find.text('Aid').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Yourself'));
    await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
    expect(session.characterState.aidTurns, {10: 4800});
    expect(session.characterState.maxHp, 40);
    expect(session.characterState.currentHp, 22);
    expect(session.characterState.temporaryHp, 4);
    expect(session.usedCombatActions, {CombatActionCost.action});
    final saved = CharacterSession.fromJson(session.toJson());
    expect(saved.characterState.aidTurns, {10: 4800});
    await helpers.tap(tester, find.byTooltip('Aid · +10 HP'));
    await helpers.tap(tester, find.text('End +10 HP · 4800 turns remaining'));
    expect(session.characterState.aidTurns, isEmpty);
    expect(session.characterState.maxHp, 30);
    expect(session.characterState.currentHp, 12);
    expect(tester.takeException(), isNull);
  });
}
