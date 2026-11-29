import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

const blade = Weapon(
  id: 'blade',
  name: 'Practice Blade',
  attackModifier: 4,
  damage: '1d6 + 2',
  damageFormula: '1d6 + 2',
  damageType: 'slashing',
  category: WeaponCategory.simpleMelee,
);
Character fighter({Weapon weapon = blade}) => origins
    .baseline(origins.makeOrigin())
    .copyWith(weapons: [weapon], initiallyPinnedActionKeys: {weapon.actionKey});
CharacterSession sessionFor(Character c) => CharacterSession(
  characterState: CharacterState.fromCharacter(c),
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
);
Finder get damage => find.byKey(const ValueKey('damage-attacks-weapon:blade'));
Future<void> show(
  WidgetTester tester,
  Character c,
  CharacterSession s,
  SequenceDiceRoller dice,
  void Function(CharacterSession) changed,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: CharacterOverview(
        key: UniqueKey(),
        character: c,
        initialSession: s,
        onCharacterChanged: (_) {},
        onSessionChanged: changed,
        diceRoller: dice,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final usePush in [false, true]) {
    testWidgets(
      'Tavern Brawler Push skip/use=$usePush preserves attack accounting and survives reload',
      (tester) async {
        final c = origins
            .baseline(
              origins.makeOrigin(
                species: 'human',
                choices: {
                  'size': 'Medium',
                  'speciesSkill': 'perception',
                  'humanFeat': 'tavernBrawler',
                },
              ),
            )
            .copyWith(level: 5);
        var s = sessionFor(c);
        final dice = SequenceDiceRoller([10, 3, 10, 4, 10, 2]);
        await show(tester, c, s, dice, (v) => s = v);
        Future<void> hit() async {
          await helpers.tap(
            tester,
            find.widgetWithText(OutlinedButton, 'Unarmed Strike'),
          );
          await helpers.tap(tester, find.text('Damage').last);
          await helpers.tap(tester, find.text('Hit · Apply unarmed damage'));
        }

        await hit();
        expect(find.text('Tavern Brawler · Push'), findsOneWidget);
        await helpers.tap(
          tester,
          find.text(usePush ? 'Own-turn hit · Push 5 feet' : 'Skip Push'),
        );
        expect(s.tavernBrawlerPushUsedThisTurn, usePush);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.attackActionAttacksRemaining, 1);
        if (usePush) {
          expect(s.timeline.first.title, 'Tavern Brawler · Push 5 feet');
        }
        s = CharacterSession.fromJson(s.toJson());
        await show(tester, c, s, dice, (v) => s = v);
        await hit();
        if (usePush) {
          expect(find.text('Tavern Brawler · Push'), findsNothing);
        } else {
          await helpers.tap(tester, find.text('Own-turn hit · Push 5 feet'));
        }
        expect(s.tavernBrawlerPushUsedThisTurn, isTrue);
        expect(s.attackActionAttacksRemaining, 0);
        await helpers.tap(tester, find.text('Next Turn'));
        expect(s.tavernBrawlerPushUsedThisTurn, isFalse);
        await hit();
        expect(find.text('Tavern Brawler · Push'), findsOneWidget);
        await helpers.tap(tester, find.text('Skip Push'));
        expect(dice.index, 6);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Tavern Brawler bonus Martial Arts strike cannot trigger Push', (
    tester,
  ) async {
    final c = origins.baseline(
      origins.makeOrigin(
        species: 'human',
        characterClass: 'Monk',
        choices: {
          'size': 'Medium',
          'speciesSkill': 'perception',
          'humanFeat': 'tavernBrawler',
          'classTool1': 'Flute',
        },
      ),
    );
    var s = sessionFor(c);
    final dice = SequenceDiceRoller([10, 4]);
    await show(tester, c, s, dice, (v) => s = v);
    await helpers.tap(tester, find.text('Martial Arts · Bonus Unarmed Strike'));
    await helpers.tap(tester, find.text('Eligible · Use Martial Arts'));
    await helpers.tap(tester, find.text('Damage').last);
    await helpers.tap(tester, find.text('Hit · Apply unarmed damage'));
    expect(find.text('Tavern Brawler · Push'), findsNothing);
    expect(s.tavernBrawlerPushUsedThisTurn, isFalse);
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'ranged weapon is eligible and a character without the feat rolls normally',
    (tester) async {
      const bow = Weapon(
        id: 'blade',
        name: 'Practice Bow',
        attackModifier: 4,
        damage: '1d6 + 2',
        damageFormula: '1d6 + 2',
        damageType: 'piercing',
        category: WeaponCategory.simpleRanged,
      );
      final c = fighter(weapon: bow);
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([2, 5, 4]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, damage);
      await helpers.tap(
        tester,
        find.text('Hit confirmed · Use Savage Attacker'),
      );
      await helpers.tap(tester, find.text('Use second roll'));
      expect(s.timeline.first.title, 'Practice Bow Damage: 7');
      final plain = c.copyWith(clearOrigin: true);
      s = sessionFor(plain);
      await show(tester, plain, s, dice, (v) => s = v);
      await helpers.tap(tester, damage);
      expect(find.text('Savage Attacker'), findsNothing);
      expect(dice.index, 3);
      expect(s.timeline.first.title, 'Practice Bow Damage: 6');
      expect(tester.takeException(), isNull);
    },
  );
  for (final second in [false, true]) {
    testWidgets(
      'Savage Attacker chooses complete roll second=$second and preserves actions',
      (tester) async {
        final c = fighter();
        var s = sessionFor(c);
        final dice = SequenceDiceRoller([6, 1, 3]);
        await show(tester, c, s, dice, (v) => s = v);
        await helpers.tap(tester, damage);
        expect(dice.index, 0);
        await helpers.tap(
          tester,
          find.text('Hit confirmed · Use Savage Attacker'),
        );
        expect(s.savageAttackerUsedThisTurn, isTrue);
        expect(dice.index, 2);
        await helpers.tap(
          tester,
          find.text(second ? 'Use second roll' : 'Keep first roll'),
        );
        expect(
          s.timeline.first.title,
          'Practice Blade Damage: ${second ? 3 : 8}',
        );
        expect(s.timeline.first.detail, contains('first [6], second [1]'));
        expect(s.usedCombatActions, isEmpty);
        await helpers.tap(tester, damage);
        expect(find.text('Savage Attacker'), findsNothing);
        expect(s.timeline.first.title, 'Practice Blade Damage: 5');
        expect(dice.index, 3);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'cancel and normal damage preserve use; closing choice keeps first',
    (tester) async {
      final c = fighter();
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([2, 3, 5]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, damage);
      await helpers.tap(tester, find.text('Cancel damage'));
      expect(s.savageAttackerUsedThisTurn, isFalse);
      expect(dice.index, 0);
      await helpers.tap(tester, damage);
      await helpers.tap(tester, find.text('Normal damage'));
      expect(dice.index, 1);
      expect(s.savageAttackerUsedThisTurn, isFalse);
      await helpers.tap(tester, damage);
      await helpers.tap(
        tester,
        find.text('Hit confirmed · Use Savage Attacker'),
      );
      Navigator.of(tester.element(find.byType(AlertDialog))).pop();
      await tester.pumpAndSettle();
      expect(s.savageAttackerUsedThisTurn, isTrue);
      expect(s.timeline.first.title, 'Practice Blade Damage: 5');
      expect(dice.index, 3);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'critical cancellation preserves double dice and modifier is added once',
    (tester) async {
      final c = fighter();
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([20, 1, 5, 3, 4]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:blade')),
      );
      await helpers.tap(tester, damage);
      await helpers.tap(tester, find.text('Cancel damage'));
      expect(dice.index, 1);
      expect(s.savageAttackerUsedThisTurn, isFalse);
      await helpers.tap(tester, damage);
      await helpers.tap(
        tester,
        find.text('Hit confirmed · Use Savage Attacker'),
      );
      await helpers.tap(tester, find.text('Use second roll'));
      expect(s.timeline.first.title, 'Practice Blade Critical Damage: 9');
      expect(s.timeline.first.detail, contains('first [1, 5], second [3, 4]'));
      expect(dice.index, 5);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'spent use survives reload and refreshes on a confirmed different turn',
    (tester) async {
      final c = fighter();
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([2, 4, 3, 5, 6]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, damage);
      await helpers.tap(
        tester,
        find.text('Hit confirmed · Use Savage Attacker'),
      );
      await helpers.tap(tester, find.text('Use second roll'));
      s = CharacterSession.fromJson(s.toJson());
      expect(s.savageAttackerUsedThisTurn, isTrue);
      await show(tester, Character.fromJson(c.toJson()), s, dice, (v) => s = v);
      await helpers.tap(tester, damage);
      expect(dice.index, 3);
      expect(find.text('Savage Attacker'), findsNothing);
      await helpers.tap(tester, find.text('Track another creature’s turn'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.savageAttackerUsedThisTurn, isTrue);
      await helpers.tap(tester, find.text('Track another creature’s turn'));
      await helpers.tap(tester, find.text('Different turn confirmed'));
      expect(s.savageAttackerUsedThisTurn, isFalse);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(tester, damage);
      await helpers.tap(
        tester,
        find.text('Hit confirmed · Use Savage Attacker'),
      );
      await helpers.tap(tester, find.text('Keep first roll'));
      expect(s.savageAttackerUsedThisTurn, isTrue);
      expect(dice.index, 5);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(s.savageAttackerUsedThisTurn, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'ranged and versatile weapon expressions support Savage Attacker',
    (tester) async {
      const spear = Weapon(
        id: 'blade',
        name: 'Practice Spear',
        attackModifier: 4,
        damage: '1d6 + 2',
        damageFormula: '1d6 + 2',
        versatileDamageFormula: '1d8 + 2',
        damageType: 'piercing',
      );
      final c = fighter(weapon: spear);
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([7, 8]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, damage);
      await helpers.tap(tester, find.text('Two-handed · 1d8 + 2'));
      await helpers.tap(
        tester,
        find.text('Hit confirmed · Use Savage Attacker'),
      );
      await helpers.tap(tester, find.text('Use second roll'));
      expect(s.timeline.first.title, 'Practice Spear Damage: 10');
      expect(dice.index, 2);
      expect(tester.takeException(), isNull);
    },
  );
  test('session flags are backward compatible and omitted outside combat', () {
    final c = fighter();
    final json = sessionFor(c).toJson();
    expect(CharacterSession.fromJson(json).savageAttackerUsedThisTurn, isFalse);
    final s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [],
      archivedInventory: [],
      savageAttackerUsedThisTurn: true,
    );
    expect(s.toJson().containsKey('savageAttackerUsedThisTurn'), isFalse);
  });
}
