import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'support/sequence_dice_roller.dart';

class RecordedDice extends SequenceDiceRoller {
  RecordedDice(super.rolls);
  final requestedSides = <int>[];
  @override
  int rollDie(int sides) {
    requestedSides.add(sides);
    final result = super.rollDie(sides);
    expect(result, inInclusiveRange(1, sides));
    return result;
  }
}

void main() {
  test(
    'six forms corroborate original metadata and preserve published trait parameters',
    () {
      final originals =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, modifier, formula) in [
        ('Blood Hawk', 6, 14, 10, 4, '1d4 + 2'),
        ('Boar', 13, 11, 14, 3, '1d6 + 1'),
        ('Dire Wolf', 17, 15, 15, 5, '1d10 + 3'),
        ('Elk', 16, 10, 11, 5, '1d6 + 3'),
        ('Giant Goat', 17, 13, 12, 5, '1d6 + 3'),
        ('Giant Fire Beetle', 8, 10, 12, 1, '1d1'),
      ]) {
        final form = wildShapeFormNamed(name)!;
        expect(
          originals.singleWhere((entry) => entry['Name'] == name)['Details'],
          contains('AC ${form.armourClass}'),
        );
        expect(
          (form.strength, form.dexterity, form.constitution),
          (str, dex, con),
        );
        expect(form.combatAttack!.attackModifier, modifier);
        expect(form.combatAttack!.damageFormula, formula);
      }
      expect(
        wildShapeFormNamed('Blood Hawk')!.bloodiedTargetDamageFormula,
        '1d8 + 2',
      );
      expect(wildShapeFormNamed('Boar')!.chargeTargetSize, 'Medium');
      expect(wildShapeFormNamed('Giant Goat')!.chargeDamageFormula, '2d4');
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Dire Wolf')!, 7),
        isFalse,
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Giant Goat')!, 3),
        isFalse,
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Blood Hawk')!, 7),
        isFalse,
      );
      expect(
        suggestedWildShapeForms.map((f) => f.name).toSet(),
        hasLength(suggestedWildShapeForms.length),
      );
      final attacks = suggestedWildShapeForms
          .expand((f) => f.combatAttacks)
          .toList();
      expect(
        attacks.map((attack) => attack.id).toSet(),
        hasLength(attacks.length),
      );
    },
  );

  for (final hp in [9, 10, 11]) {
    testWidgets(
      'Boar Bloodied Fury uses retained HP at $hp/20 and ignores temporary HP',
      (t) async {
        final c = tiger.druid(2);
        var s = CharacterSession(
          characterState: beasts
              .formSession(c, 'Boar')
              .characterState
              .copyWith(currentHp: hp, temporaryHp: 100),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        final bloodied = hp <= 10;
        final dice = RecordedDice(bloodied ? [3, 17] : [3]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'boar');
        await helpers.tap(t, find.text('Skip Charge'));
        expect(dice.requestedSides, bloodied ? [20, 20] : [20]);
        expect(
          s.timeline.first.title,
          bloodied ? 'Boar Gore Attack: 20' : 'Boar Gore Attack: 6',
        );
        expect(s.timeline.first.detail!.contains('Bloodied Fury'), bloodied);
        expect(s.characterState.temporaryHp, 100);
      },
    );
  }

  testWidgets('Bloodied Fury cancels selected Disadvantage', (t) async {
    final c = tiger.druid(2);
    var s = CharacterSession(
      characterState: beasts
          .formSession(c, 'Boar')
          .characterState
          .copyWith(currentHp: 10),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = RecordedDice([8]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
    await helpers.tap(t, find.text('Disadvantage'));
    await beasts.attack(t, 'boar');
    await helpers.tap(t, find.text('Skip Charge'));
    expect(dice.requestedSides, [20]);
    expect(s.timeline.first.title, 'Boar Gore Attack: 11');
  });

  testWidgets('Bloodied Fury does not give saving throws Advantage', (t) async {
    final c = tiger.druid(2);
    var s = CharacterSession(
      characterState: beasts
          .formSession(c, 'Boar')
          .characterState
          .copyWith(currentHp: 10),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = RecordedDice([8]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await helpers.tap(t, find.byTooltip('Constitution saving throw'));
    expect(dice.requestedSides, [20]);
    expect(s.timeline.first.title, 'Constitution Save: 10');
    expect(s.timeline.first.detail, isNot(contains('Bloodied Fury')));
  });

  for (final (name, id, size, rolls, sides) in [
    ('Boar', 'boar', 'Medium', [10, 4], [20, 6]),
    ('Elk', 'elk', 'Large', [10, 4], [20, 6]),
    ('Giant Goat', 'giant-goat', 'Large', [10, 1, 3], [20, 4, 4]),
  ]) {
    testWidgets(
      '$name Charge confirms its own target limit and damage dice without extra costs',
      (t) async {
        final c = tiger.druid(4);
        var s = beasts.formSession(c, name);
        final resources = s.characterState.resourceValues;
        final dice = RecordedDice(rolls);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, id);
        expect(find.textContaining('a $size or smaller'), findsOneWidget);
        await helpers.tap(t, find.text('Qualifying hit · Roll Charge'));
        expect(dice.requestedSides, sides);
        expect(s.timeline.first.title, '$name Charge Damage: 4');
        expect(s.characterState.resourceValues, resources);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.characterState.activeConditions, isNot(contains('Prone')));
      },
    );
  }

  testWidgets('critical Boar Charge preserves the original Gore critical', (
    t,
  ) async {
    final c = tiger.druid(2);
    var s = beasts.formSession(c, 'Boar');
    final dice = RecordedDice([20, 2, 3, 1, 1]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'boar');
    await helpers.tap(t, find.text('Qualifying hit · Roll Charge'));
    expect(s.timeline.first.title, 'Boar Charge Damage: 5');
    await beasts.damage(t, 'boar');
    expect(s.timeline.first.title, 'Boar Gore Critical Damage: 3');
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets(
    'Blood Hawk target cancellation preserves its critical and Bloodied damage uses d8s',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Blood Hawk');
      final dice = RecordedDice([20, 7, 8]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'blood-hawk');
      await helpers.tap(t, find.text('No'));
      await beasts.damage(t, 'blood-hawk');
      await helpers.tap(t, find.text('Cancel damage'));
      expect(dice.requestedSides, [20]);
      await beasts.damage(t, 'blood-hawk');
      await helpers.tap(t, find.text('Target already Bloodied'));
      expect(dice.requestedSides, [20, 8, 8]);
      expect(s.timeline.first.title, 'Blood Hawk Beak Critical Damage: 17');
      expect(s.characterState.currentHp, 12);
    },
  );

  testWidgets(
    'Blood Hawk normal-target damage keeps d4 and adds no Action cost',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Blood Hawk');
      final dice = RecordedDice([3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.damage(t, 'blood-hawk');
      await helpers.tap(t, find.text('Target not Bloodied'));
      expect(dice.requestedSides, [4]);
      expect(s.timeline.first.title, 'Blood Hawk Beak Damage: 5');
      expect(s.usedCombatActions, isEmpty);
    },
  );

  testWidgets(
    'Dire Wolf uses Pack Tactics and records Large-target on-hit guidance',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Dire Wolf');
      final dice = RecordedDice([3, 17]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'dire-wolf');
      await helpers.tap(t, find.text('Yes'));
      expect(dice.requestedSides, [20, 20]);
      expect(
        s.timeline.any((e) => e.title == 'Dire Wolf Bite Attack: 22'),
        isTrue,
      );
      expect(s.timeline.first.title, 'Dire Wolf Bite effect');
      expect(s.timeline.first.detail, contains('Large or smaller'));
      expect(s.characterState.activeConditions, isNot(contains('Prone')));
    },
  );

  testWidgets(
    'Giant Fire Beetle resists Fire and its Bite stays fixed damage',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Giant Fire Beetle');
      final types = s.characterState.classResistancesFor(c);
      expect(
        s.characterState.damageAfterResistance(
          12,
          IncomingDamageType.fire,
          additionalResistances: types,
        ),
        6,
      );
      expect(
        s.characterState.damageAfterResistance(
          12,
          IncomingDamageType.cold,
          additionalResistances: types,
        ),
        12,
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.damage(t, 'giant-fire-beetle');
      expect(s.timeline.first.title, 'Giant Fire Beetle Bite Damage: 1');
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Blood Hawk target confirmation fits narrow screens and large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = tiger.druid();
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
            initialSession: beasts.formSession(c, 'Blood Hawk'),
            onCharacterChanged: (_) {},
            onSessionChanged: (_) {},
            diceRoller: dice,
          ),
        ),
      );
      await beasts.damage(t, 'blood-hawk');
      await helpers.tap(t, find.text('Cancel damage'));
      expect(dice.requestedSides, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
}
