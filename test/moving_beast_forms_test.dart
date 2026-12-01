import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  test(
    'Goat and Giant Seahorse preserve original selector metadata and SRD actions',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      final goat = wildShapeFormNamed('Goat')!;
      final horse = wildShapeFormNamed('Giant Seahorse')!;
      for (final form in [goat, horse]) {
        expect(
          entries.singleWhere((e) => e['Name'] == form.name)['Details'],
          contains('AC ${form.armourClass}'),
        );
        expect(form.chargeDamageFormula, isNull);
        expect(form.onHitEffect, isNull);
      }
      expect((goat.strength, goat.dexterity, goat.constitution), (11, 10, 11));
      expect(goat.saveModifiers[Ability.strength], 2);
      expect(goat.fixedDamage, 1);
      expect(goat.movingHitDamageFormula, '1d4');
      expect(goat.combatAttack!.attackModifier, 2);
      expect(wildShapeFormAvailableAt(goat, 2), isTrue);
      expect(
        (horse.strength, horse.dexterity, horse.constitution),
        (15, 12, 11),
      );
      expect(horse.combatAttack!.attackModifier, 4);
      expect(horse.combatAttack!.damageFormula, '2d6 + 2');
      expect(horse.movingHitDamageFormula, '2d8 + 2');
      expect(horse.bubbleDash, BeastBubbleDash.bonusHalfSpeed);
      expect(horse.trait, contains('only underwater'));
      expect(wildShapeFormAvailableAt(horse, 3), isFalse);
      expect(wildShapeFormAvailableAt(horse, 4), isTrue);
    },
  );

  for (final moving in [false, true]) {
    testWidgets(
      'Goat moving=$moving confirms replacement damage and preserves critical on cancellation',
      (t) async {
        final c = tiger.druid(2);
        var s = beasts.formSession(c, 'Goat');
        final dice = RecordedDice(moving ? [20, 2, 3] : [20]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'goat');
        await beasts.damage(t, 'goat');
        await helpers.tap(t, find.text('Cancel damage'));
        expect(dice.requestedSides, [20]);
        expect(s.timeline.first.title, 'Goat Ram Attack: 22');
        await beasts.damage(t, 'goat');
        await helpers.tap(
          t,
          find.text(moving ? 'Moving hit confirmed' : 'Normal Ram'),
        );
        expect(
          s.timeline.first.title,
          moving ? 'Goat Ram Critical Damage: 5' : 'Goat Ram Damage: 1',
        );
        expect(dice.requestedSides, moving ? [20, 4, 4] : [20]);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.characterState.activeConditions, isNot(contains('Prone')));
      },
    );
  }

  for (final moving in [false, true]) {
    testWidgets(
      'Giant Seahorse moving=$moving replaces both Ram dice without adding base damage',
      (t) async {
        final c = tiger.druid(4);
        var s = beasts.formSession(c, 'Giant Seahorse');
        final dice = RecordedDice([3, 4]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.damage(t, 'giant-seahorse');
        await helpers.tap(
          t,
          find.text(moving ? 'Moving hit confirmed' : 'Normal Ram'),
        );
        expect(s.timeline.first.title, 'Giant Seahorse Ram Damage: 9');
        expect(dice.requestedSides, moving ? [8, 8] : [6, 6]);
        expect(s.usedCombatActions, isEmpty);
      },
    );
  }

  testWidgets(
    'moving Seahorse critical doubles dice only and adds Strength Rage once',
    (t) async {
      final c = tiger
          .druid(6)
          .copyWith(additionalClassLevels: {'Barbarian': 2});
      var s = beasts.formSession(c, 'Giant Seahorse');
      s = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = s.characterState
              .copyWith(
                activeConditions: {ragingCondition},
                conditionTurns: {ragingCondition: 2},
              )
              .toJson(),
      );
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-seahorse');
      await beasts.damage(t, 'giant-seahorse');
      await helpers.tap(t, find.text('Cancel damage'));
      expect(dice.requestedSides, [20]);
      await beasts.damage(t, 'giant-seahorse');
      await helpers.tap(t, find.text('Moving hit confirmed'));
      expect(s.timeline.first.title, 'Giant Seahorse Ram Critical Damage: 14');
      expect(dice.requestedSides, [20, 8, 8, 8, 8]);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'Goat replacement damage gains Rage once instead of retaining its fixed base',
    (t) async {
      final c = tiger
          .druid(4)
          .copyWith(additionalClassLevels: {'Barbarian': 2});
      var s = beasts.formSession(c, 'Goat');
      s = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = s.characterState
              .copyWith(
                activeConditions: {ragingCondition},
                conditionTurns: {ragingCondition: 2},
              )
              .toJson(),
      );
      final dice = RecordedDice([3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.damage(t, 'goat');
      await helpers.tap(t, find.text('Moving hit confirmed'));
      expect(s.timeline.first.title, 'Goat Ram Damage: 5');
      expect(dice.requestedSides, [4]);
    },
  );

  testWidgets(
    'Bubble Dash cancellation and saved Bonus Action costs never grant ordinary Dash',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Giant Seahorse');
      final resources = s.characterState.resourceValues;
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.widgetWithText(OutlinedButton, 'Bubble Dash'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.widgetWithText(OutlinedButton, 'Bubble Dash'));
      await helpers.tap(t, find.text('Underwater · Use Bubble Dash'));
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.characterState.resourceValues, resources);
      expect(s.characterState.currentHp, 12);
      expect(s.characterState.temporaryHp, 8);
      expect(
        s.characterState.activeConditions,
        isNot(contains(dashingCondition)),
      );
      expect(
        s.characterState.activeConditions,
        isNot(contains(disengagingCondition)),
      );
      expect(s.timeline.first.title, 'Bubble Dash');
      expect(s.timeline.first.detail, contains('during this movement only'));
      await lucky.show(
        t,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (v) => s = v,
      );
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Bubble Dash'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(t, find.text('Next Turn'));
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Bubble Dash'),
            )
            .onPressed,
        isNotNull,
      );
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Bubble Dash is absent after reverting or loading a form below its class gate',
    (t) async {
      for (final level in [3, 4]) {
        final c = tiger.druid(level);
        var s = beasts.formSession(c, 'Giant Seahorse');
        if (level == 4) {
          s = CharacterSession.fromJson(
            s.toJson()
              ..['characterState'] = s.characterState
                  .copyWith(clearWildShape: true)
                  .toJson(),
          );
        }
        await lucky.show(t, c, s, RecordedDice([]), (_) {});
        expect(
          find.widgetWithText(OutlinedButton, 'Bubble Dash'),
          findsNothing,
        );
      }
    },
  );

  testWidgets('Seahorse movement confirmations fit a phone with large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final c = tiger.druid(4);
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
          initialSession: beasts.formSession(c, 'Giant Seahorse'),
          onCharacterChanged: (_) {},
          onSessionChanged: (_) {},
          diceRoller: dice,
        ),
      ),
    );
    await beasts.damage(t, 'giant-seahorse');
    await helpers.tap(t, find.text('Cancel damage'));
    await helpers.tap(t, find.widgetWithText(OutlinedButton, 'Bubble Dash'));
    await helpers.tap(t, find.text('Cancel'));
    expect(dice.requestedSides, isEmpty);
    expect(t.takeException(), isNull);
  });
}
