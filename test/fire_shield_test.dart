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
    characterClass: 'Druid',
    level: 7,
    resources: fullCasterSlots(7),
  );

  test(
    'the selected shield grants one resistance and expires with its timer',
    () {
      final initial = CharacterState.fromCharacter(character);
      final warm = initial.withFireShield(warmFireShieldCondition);
      expect(warm.activeFireShield, warmFireShieldCondition);
      expect(
        warm.classResistancesFor(character),
        contains(IncomingDamageType.cold),
      );
      expect(warm.conditionTurns[warmFireShieldCondition], 100);
      final chill = warm.withFireShield(chillFireShieldCondition, turns: 1);
      expect(chill.activeConditions, isNot(contains(warmFireShieldCondition)));
      expect(
        chill.classResistancesFor(character),
        contains(IncomingDamageType.fire),
      );
      final saved = CharacterState.fromJson(chill.toJson());
      expect(saved.activeFireShield, chillFireShieldCondition);
      expect(saved.advanceConditionTurn().activeFireShield, isNull);
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: warm,
      ).updatedState;
      expect(rested.activeFireShield, isNull);
      expect(rested.conditionTurns, isNot(contains(warmFireShieldCondition)));
    },
  );

  testWidgets('Fire Shield retaliation uses two dice and spends no reaction', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Fire Shield',
      id: 'fire-shield',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final druid = character.copyWith(
      spells: [spell],
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(druid, combat: true);
    final dice = SequenceDiceRoller([4, 7, 1, 8]);
    await lucky.show(tester, druid, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text('Fire Shield').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, isEmpty);
    await helpers.tap(tester, find.text('Fire Shield').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(
      tester,
      find.text('Warm · Cold Resistance, Fire retaliation'),
    );
    await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
    expect(session.characterState.activeFireShield, warmFireShieldCondition);
    expect(session.characterState.resourceValues[spellSlotId(4)], 0);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.concentrationSpellId, isNull);
    final hp = session.characterState.currentHp;
    for (final total in [11, 9]) {
      await helpers.tap(tester, find.byTooltip(warmFireShieldCondition));
      await helpers.tap(tester, find.text('Confirm melee hit within 5 ft.'));
      expect(session.timeline.first.title, 'Fire Shield Damage: $total');
      expect(session.timeline.first.detail, contains('Fire'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.currentHp, hp);
    }
    expect(dice.index, 4);
    await helpers.tap(tester, find.byTooltip(warmFireShieldCondition));
    await helpers.tap(tester, find.text('Confirm the shield has ended'));
    expect(session.characterState.activeFireShield, isNull);
    expect(tester.takeException(), isNull);
  });
}
