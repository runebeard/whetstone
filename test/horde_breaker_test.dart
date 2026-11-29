import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_prey_test.dart' as prey;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

const blade = Weapon(
  id: 'horde-blade',
  name: 'Horde blade',
  attackModifier: 5,
  damage: '1d6 + 3',
  damageFormula: '1d6+3',
  damageType: 'slashing',
);
Character hunter({Weapon weapon = blade, int level = 3}) => prey
    .hunter(prey: HunterPrey.hordeBreaker)
    .copyWith(
      level: level,
      weapons: [weapon],
      abilityScores: {
        for (final a in Ability.values) a: a == Ability.dexterity ? 16 : 10,
      },
    );
Future<void> attack(WidgetTester tester, {Weapon weapon = blade}) => helpers
    .tap(tester, find.byKey(ValueKey('attack-attacks-${weapon.actionKey}')));
Future<void> confirm(WidgetTester tester) => helpers.tap(
  tester,
  find.text('Eligible target · Make Horde Breaker attack'),
);
Future<void> hit(WidgetTester tester) =>
    helpers.tap(tester, find.text('Hit · Roll Horde Breaker Damage'));

void main() {
  testWidgets(
    'a confirmed different creature turn preserves Horde Breaker own-turn use',
    (tester) async {
      final c = hunter();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        colossusSlayerUsedThisTurn: true,
        hordeBreakerUsedThisTurn: true,
        usedCombatActions: {CombatActionCost.action},
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hunter-another-turn')),
      );
      await helpers.tap(tester, find.text('Different turn confirmed'));
      expect(s.colossusSlayerUsedThisTurn, isFalse);
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );
  testWidgets(
    'cancelling Horde Breaker preserves its use and rolls only the original attack',
    (tester) async {
      final c = hunter();
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([10]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await attack(tester);
      await helpers.tap(tester, find.text('Skip'));
      expect(dice.index, 1);
      expect(s.hordeBreakerUsedThisTurn, isFalse);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.attackActionAttacksRemaining, 0);
    },
  );
  for (final critical in [false, true]) {
    testWidgets(
      'Horde Breaker critical=$critical retains the full damage modifier without another Action',
      (tester) async {
        final c = hunter();
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller(
          critical ? [10, 20, 2, 3] : [10, 12, 2],
        );
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await attack(tester);
        await confirm(tester);
        await hit(tester);
        expect(s.hordeBreakerUsedThisTurn, isTrue);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.attackActionAttacksRemaining, 0);
        expect(
          s.timeline.first.title,
          critical ? 'Horde blade Critical Damage: 8' : 'Horde blade Damage: 5',
        );
        expect(dice.index, critical ? 4 : 3);
        await helpers.tap(tester, find.text('Next Turn'));
        expect(s.hordeBreakerUsedThisTurn, isFalse);
      },
    );
  }
  testWidgets('a missed original attack still permits Horde Breaker', (
    tester,
  ) async {
    final c = hunter();
    var s = lucky.sessionFor(c, combat: true);
    final dice = SequenceDiceRoller([1, 12, 2]);
    await lucky.show(tester, c, s, dice, (v) => s = v);
    await attack(tester);
    await confirm(tester);
    await hit(tester);
    expect(s.hordeBreakerUsedThisTurn, isTrue);
    expect(dice.index, 3);
  });
  testWidgets(
    'missed and natural-one extra attacks spend the use without damage dice',
    (tester) async {
      final c = hunter();
      for (final roll in [1, 10]) {
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller([10, roll]);
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await attack(tester);
        await confirm(tester);
        if (roll != 1) await helpers.tap(tester, find.text('Miss'));
        expect(s.hordeBreakerUsedThisTurn, isTrue);
        expect(dice.index, 2);
        expect(s.usedCombatActions, {CombatActionCost.action});
      }
    },
  );
  testWidgets(
    'ranged Horde Breaker consumes another arrow and cannot start with no ammunition left',
    (tester) async {
      const bow = Weapon(
        id: 'bow',
        name: 'Horde bow',
        attackModifier: 5,
        damage: '1d6+3',
        damageFormula: '1d6+3',
        damageType: 'piercing',
        ammunitionName: 'Arrows',
      );
      final c = hunter(weapon: bow);
      for (final arrows in [1, 2]) {
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [
            InventoryItem(
              name: 'Arrows',
              quantity: arrows,
              weightPerItem: 0.05,
              category: ItemCategory.equipment,
            ),
          ],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller(arrows == 1 ? [10] : [10, 1]);
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await attack(tester, weapon: bow);
        if (arrows == 2) await confirm(tester);
        expect(s.hordeBreakerUsedThisTurn, arrows == 2);
        expect(
          s.inventory
              .where((i) => i.name == 'Arrows')
              .fold<int>(0, (n, i) => n + i.quantity),
          0,
        );
        expect(dice.index, arrows);
      }
    },
  );
  testWidgets(
    'reload prevents a second Horde Breaker while keeping remaining Extra Attack attacks',
    (tester) async {
      final c = hunter(level: 5);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([10, 1, 12]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await attack(tester);
      await confirm(tester);
      expect(s.attackActionAttacksRemaining, 1);
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await attack(tester);
      expect(
        find.text('Eligible target · Make Horde Breaker attack'),
        findsNothing,
      );
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      expect(s.attackActionAttacksRemaining, 0);
      expect(dice.index, 3);
    },
  );
  testWidgets(
    'Colossus Slayer and an ineligible subclass do not offer Horde Breaker',
    (tester) async {
      for (final c in [
        prey.hunter().copyWith(weapons: [blade]),
        hunter().copyWith(subclasses: {'Ranger': 'Other'}),
      ]) {
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller([10]);
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await attack(tester);
        expect(
          find.text('Eligible target · Make Horde Breaker attack'),
          findsNothing,
        );
        expect(s.hordeBreakerUsedThisTurn, isFalse);
        expect(dice.index, 1);
      }
    },
  );
  testWidgets(
    'the extra attack preserves the original attack critical status for later damage',
    (tester) async {
      final c = hunter();
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([20, 10, 2, 3, 4]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await attack(tester);
      await confirm(tester);
      await hit(tester);
      expect(s.timeline.first.title, 'Horde blade Damage: 5');
      await helpers.tap(
        tester,
        find.byKey(ValueKey('damage-attacks-${blade.actionKey}')),
      );
      expect(s.timeline.first.title, 'Horde blade Critical Damage: 10');
      expect(dice.index, 5);
    },
  );
  testWidgets(
    'Horde Breaker target and hit confirmations fit a phone with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = hunter();
      var s = lucky.sessionFor(c, combat: true);
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([10, 10, 2]),
        (v) => s = v,
      );
      await attack(tester);
      await confirm(tester);
      await hit(tester);
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
