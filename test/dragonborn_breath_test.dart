import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/origin_combat_traits.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

const breathId = '${originGrantPrefix}breath';
Character dragon({int level = 1, String lineage = 'Blue'}) => withOriginGrants(
  origins
      .baseline(
        origins.makeOrigin(
          species: 'dragonborn',
          choices: {'lineage': lineage},
        ),
      )
      .copyWith(
        level: level,
        proficiencyBonus: 3,
        abilityScores: {
          for (final a in Ability.values)
            a: a == Ability.constitution ? 14 : 10,
        },
      ),
);

void main() {
  testWidgets('Breath Weapon extends Rage only for a confirmed enemy save', (
    tester,
  ) async {
    final c = dragon(level: 5).copyWith(characterClass: 'Barbarian');
    const enemy = 'An enemy must save against this breath';
    for (final (checked, cancelled) in [
      (false, false),
      (true, true),
      (true, false),
    ]) {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {ragingCondition},
          conditionTurns: {ragingCondition: 1},
          rageTurnsElapsed: 3,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3, 4]);
      await lucky.show(tester, c, session, dice, (value) => session = value);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('dragonborn-breath')),
      );
      if (checked) await helpers.tap(tester, find.text(enemy));
      await helpers.tap(
        tester,
        find.text(cancelled ? 'Cancel' : 'Use 15-foot Cone'),
      );
      final restored = CharacterSession.fromJson(session.toJson());
      expect(
        restored.characterState.conditionTurns[ragingCondition],
        checked && !cancelled ? 2 : 1,
      );
      expect(restored.characterState.rageTurnsElapsed, 3);
      expect(restored.usedCombatActions, {
        if (!cancelled) CombatActionCost.action,
      });
      expect(
        restored.characterState.resourceValues[breathId],
        cancelled ? 3 : 2,
      );
      expect(dice.index, cancelled ? 0 : 2);
    }
  });

  test('breath scaling and ancestry types match all boundaries', () {
    for (final (level, count) in [
      (1, 1),
      (4, 1),
      (5, 2),
      (10, 2),
      (11, 3),
      (16, 3),
      (17, 4),
      (20, 4),
    ]) {
      expect(dragonbornBreathDice(level), count);
    }
    expect(dragonbornAncestryDamage.length, 10);
    for (final ancestry in dragonbornAncestryDamage.entries) {
      expect(
        dragon(lineage: ancestry.key).origin!.resistances.single,
        ancestry.value,
      );
    }
  });
  for (final level in [1, 5, 11, 17]) {
    testWidgets(
      'level $level breath spends one attack and rolls area damage once',
      (tester) async {
        final c = dragon(level: level);
        var s = lucky.sessionFor(c, combat: true);
        final count = dragonbornBreathDice(level);
        final dice = SequenceDiceRoller(List.filled(count, 3));
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('dragonborn-breath')),
        );
        expect(find.textContaining('DC 13 Dexterity save'), findsOneWidget);
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.index, 0);
        expect(s.usedCombatActions, isEmpty);
        expect(s.characterState.resourceValues[breathId], 3);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('dragonborn-breath')),
        );
        await helpers.tap(tester, find.text('Use 15-foot Cone'));
        expect(dice.index, count);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.attackActionAttacksRemaining, c.attacksPerAction - 1);
        expect(s.characterState.resourceValues[breathId], 2);
        final event = s.timeline.singleWhere(
          (e) => e.title == 'Breath Weapon · 15-foot Cone',
        );
        expect(
          event.detail,
          contains(
            '= ${count * 3} lightning damage on failure, ${count * 3 ~/ 2} on success',
          ),
        );
        expect(s.savageAttackerUsedThisTurn, isFalse);
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(tester, c, s, dice, (value) => s = value);
        expect(s.characterState.resourceValues[breathId], 2);
        expect(s.attackActionAttacksRemaining, c.attacksPerAction - 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Extra Attack shares its budget with breath and Action Surge starts a fresh budget',
    (tester) async {
      final c = dragon(level: 5);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        attackActionAttacksRemaining: 1,
      );
      final dice = SequenceDiceRoller([2, 3, 4, 5]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('resource-$breathId-3')),
      );
      await helpers.tap(tester, find.text('Use 30-foot Line'));
      expect(s.attackActionAttacksRemaining, 0);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('dragonborn-breath')),
      );
      expect(find.text('Use 15-foot Cone'), findsNothing);
      expect(dice.index, 2);
      s = CharacterSession(
        characterState: s.characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        actionSurge: ActionSurgeState.available,
      );
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('dragonborn-breath')),
      );
      await helpers.tap(tester, find.text('Use 15-foot Cone'));
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.attackActionAttacksRemaining, 1);
      expect(s.characterState.resourceValues[breathId], 1);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 4);
    },
  );
  for (final blocked in ['Stunned', 'no uses', 'invalid ancestry']) {
    testWidgets('breath blocks $blocked without dice or costs', (tester) async {
      final c = dragon(
        lineage: blocked == 'invalid ancestry' ? 'Unknown' : 'Red',
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {if (blocked == 'Stunned') 'Stunned'},
          resourceValues: {breathId: blocked == 'no uses' ? 0 : 3},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('dragonborn-breath')),
      );
      expect(find.text('Use 15-foot Cone'), findsNothing);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.index, 0);
    });
  }
  testWidgets(
    'out-of-combat breath spends a use without leaving combat state and only Long Rest refills it',
    (tester) async {
      final c = dragon();
      var s = lucky.sessionFor(c);
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([7]),
        (value) => s = value,
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('dragonborn-breath')),
      );
      await helpers.tap(tester, find.text('Use 30-foot Line'));
      expect(s.usedCombatActions, isEmpty);
      expect(s.attackActionAttacksRemaining, 0);
      expect(s.characterState.resourceValues[breathId], 2);
      await helpers.tap(tester, find.text('Short Rest'));
      await helpers.tap(tester, find.text('Close'));
      expect(s.characterState.resourceValues[breathId], 2);
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      expect(s.characterState.resourceValues[breathId], 3);
    },
  );
}
