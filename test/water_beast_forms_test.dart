import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  test(
    'five forms match original selector metadata and SRD physical statistics',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, bonus, formula, level) in [
        ('Crocodile', 15, 10, 13, 4, '1d8 + 2', 4),
        ('Giant Crab', 13, 13, 11, 3, '1d6 + 1', 2),
        ('Reef Shark', 14, 15, 13, 4, '2d4 + 2', 4),
        ('Piranha', 2, 16, 9, 5, '1d1', 2),
        ('Panther', 14, 16, 10, 5, '1d6 + 3', 2),
      ]) {
        final f = wildShapeFormNamed(name)!;
        expect(
          entries.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC ${f.armourClass}'),
        );
        expect((f.strength, f.dexterity, f.constitution), (str, dex, con));
        expect(f.combatAttack!.attackModifier, bonus);
        expect(f.combatAttack!.damageFormula, formula);
        expect(wildShapeFormAvailableAt(f, level - 1), isFalse);
        expect(wildShapeFormAvailableAt(f, level), isTrue);
      }
      expect(wildShapeFormNamed('Piranha')!.woundedTargetAdvantage, isTrue);
      expect(wildShapeFormNamed('Piranha')!.packTactics, isFalse);
      expect(wildShapeFormNamed('Reef Shark')!.packTactics, isTrue);
      expect(wildShapeFormNamed('Panther')!.nimbleEscape, isTrue);
      expect(wildShapeFormNamed('Piranha')!.trait, contains('only underwater'));
    },
  );

  for (final (wounded, mode, rolls, total) in [
    (true, 'Normal', [3, 17], 22),
    (false, 'Normal', [10], 15),
    (true, 'Disadvantage', [10], 15),
    (true, 'Advantage', [3, 17], 22),
  ]) {
    testWidgets(
      'Piranha wounded=$wounded with $mode confirms target before costs and combines modes once',
      (t) async {
        final c = tiger.druid(2);
        var s = beasts.formSession(c, 'Piranha');
        final dice = RecordedDice(rolls);
        await lucky.show(t, c, s, dice, (v) => s = v);
        if (mode != 'Normal') {
          await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
          await helpers.tap(t, find.text(mode));
        }
        await beasts.attack(t, 'piranha');
        expect(find.text('Wounded target'), findsOneWidget);
        expect(find.textContaining('missing at least 1 HP'), findsOneWidget);
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
        expect(dice.index, 0);
        expect(s.usedCombatActions, isEmpty);
        await beasts.attack(t, 'piranha');
        await helpers.tap(t, find.text(wounded ? 'Yes' : 'No'));
        expect(s.timeline.first.title, 'Piranha Bite Attack: $total');
        expect(dice.requestedSides, List.filled(rolls.length, 20));
        expect(s.usedCombatActions, {CombatActionCost.action});
        await beasts.damage(t, 'piranha');
        expect(s.timeline.first.title, 'Piranha Bite Damage: 1');
        expect(dice.index, rolls.length);
      },
    );
  }

  testWidgets(
    'readied Piranha confirmation cancellation preserves Reaction and fixed critical damage',
    (t) async {
      final c = tiger.druid(2);
      var s = CharacterSession(
        characterState: beasts.formSession(c, 'Piranha').characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        readiedAction: 'Bite when approached',
        readiedEffect: 'weapon:wild-shape-piranha',
      );
      final dice = RecordedDice([3, 20]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.readiedAction, isNotNull);
      expect(dice.index, 0);
      await helpers.tap(t, find.text('Trigger'));
      await helpers.tap(t, find.text('Yes'));
      expect(find.text('Wounded target'), findsNothing);
      expect(s.timeline.first.title, 'Piranha Bite Attack: 25');
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.readiedAction, isNull);
      await beasts.damage(t, 'piranha');
      expect(s.timeline.first.title, 'Piranha Bite Damage: 1');
      expect(dice.requestedSides, [20, 20]);
    },
  );

  testWidgets(
    'readied Reef Shark retains Pack Tactics and its four critical damage dice',
    (t) async {
      final c = tiger.druid(4);
      var s = CharacterSession(
        characterState: beasts.formSession(c, 'Reef Shark').characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        readiedAction: 'Bite when approached',
        readiedEffect: 'weapon:wild-shape-reef-shark',
      );
      final dice = RecordedDice([3, 20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(find.text('Pack Tactics'), findsOneWidget);
      await helpers.tap(t, find.text('Yes'));
      await beasts.damage(t, 'reef-shark');
      expect(s.timeline.first.title, 'Reef Shark Bite Critical Damage: 12');
      expect(dice.requestedSides, [20, 20, 4, 4, 4, 4]);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
    },
  );

  testWidgets(
    'Crocodile uses Constitution save bonus and conditional target grapple without player conditions',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Crocodile');
      final dice = RecordedDice([8, 20, 1, 2]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Constitution saving throw'));
      expect(s.timeline.first.title, 'Constitution Save: 11');
      await beasts.attack(t, 'crocodile');
      expect(s.timeline.first.detail, contains('Grappled (escape DC 12)'));
      expect(s.timeline.first.detail, contains('Restrained while Grappled'));
      expect(s.characterState.activeConditions, isNot(contains('Grappled')));
      expect(s.characterState.activeConditions, isNot(contains('Restrained')));
      await beasts.damage(t, 'crocodile');
      expect(s.timeline.first.title, 'Crocodile Bite Critical Damage: 5');
      expect(dice.requestedSides, [20, 20, 8, 8]);
    },
  );

  testWidgets(
    'Giant Crab Claw records target DC and two-claw guidance without granting two attacks',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Giant Crab');
      final dice = RecordedDice([10, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-crab');
      expect(s.timeline.first.detail, contains('Grappled (escape DC 11)'));
      expect(s.timeline.first.detail, contains('one of two claws'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.attackActionAttacksRemaining, 0);
      await beasts.damage(t, 'giant-crab');
      expect(s.timeline.first.title, 'Giant Crab Claw Damage: 4');
      expect(s.characterState.activeConditions, isNot(contains('Grappled')));
      expect(dice.requestedSides, [20, 6]);
    },
  );

  testWidgets(
    'Panther Nimble Escape Hide uses its Stealth floor and one Bonus Action',
    (t) async {
      final c = tiger.druid(2).copyWith(skillProficiencies: {});
      var s = beasts.formSession(c, 'Panther');
      final dice = RecordedDice([8]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final uses = s.characterState.resourceValues;
      await helpers.tap(
        t,
        find.widgetWithText(OutlinedButton, 'Nimble Escape'),
      );
      expect(find.text('Dash'), findsNothing);
      await helpers.tap(t, find.text('Hide'));
      expect(s.timeline.first.title, 'Nimble Escape · Hide · Stealth: 15');
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.characterState.resourceValues, uses);
      expect(dice.requestedSides, [20]);
    },
  );

  testWidgets('wounded-target confirmation fits a phone with large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final c = tiger.druid(2);
    final dice = RecordedDice([]);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.6)),
          child: child!,
        ),
        home: CharacterOverview(
          character: c,
          initialSession: beasts.formSession(c, 'Piranha'),
          onCharacterChanged: (_) {},
          onSessionChanged: (_) {},
          diceRoller: dice,
        ),
      ),
    );
    await beasts.attack(t, 'piranha');
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(dice.requestedSides, isEmpty);
    expect(t.takeException(), isNull);
  });
}
