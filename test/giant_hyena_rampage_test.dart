import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const key = 'beast-daily:Giant Hyena:rampage';
Finder get rampage =>
    find.widgetWithText(OutlinedButton, 'Rampage · Bonus Action');
Future<void> confirm(WidgetTester t) =>
    helpers.tap(t, find.text('Trigger confirmed · Make Rampage Bite'));
Future<void> hit(WidgetTester t) =>
    helpers.tap(t, find.text('Hit · Roll Rampage Damage'));

void main() {
  test(
    'Giant Hyena profile corroborates original selector and published Rampage',
    () {
      final originals =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      final f = wildShapeFormNamed('Giant Hyena')!;
      expect(
        originals.singleWhere((e) => e['Name'] == f.name)['Details'],
        contains('1 • AC 12 • Speed 50 ft'),
      );
      expect((f.strength, f.dexterity, f.constitution), (16, 14, 14));
      expect(f.skillModifiers, {'perception': 3});
      expect(f.dailyAbilityKeys, {key});
      expect(f.rechargeAbilities, isEmpty);
      expect(f.multiattack, isEmpty);
      expect(wildShapeFormAvailableAt(f, 7), isFalse);
      expect(wildShapeFormAvailableAt(f, 8), isTrue);
    },
  );

  testWidgets(
    'cancelling Rampage preserves pending critical, D20 mode, costs and daily use',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-hyena');
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await helpers.tap(t, rampage);
      expect(
        find.textContaining('already Bloodied before that damage'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedBeastDailyAbilities, isEmpty);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, [20]);
      await beasts.damage(t, 'giant-hyena');
      expect(s.timeline.first.title, 'Giant Hyena Bite Critical Damage: 13');
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
    },
  );

  for (final critical in [false, true]) {
    testWidgets(
      'Rampage critical=$critical makes one full Bite and consumes Bonus Action plus daily use only',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Giant Hyena');
        final before = s.characterState.toJson();
        final dice = RecordedDice(critical ? [20, 1, 2, 3, 4] : [10, 1, 2]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, rampage);
        await confirm(t);
        expect(
          find.textContaining(critical ? 'Attack total 25' : 'Attack total 15'),
          findsOneWidget,
        );
        await hit(t);
        expect(
          s.timeline.first.title,
          critical
              ? 'Giant Hyena Bite Critical Damage: 13'
              : 'Giant Hyena Bite Damage: 6',
        );
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        expect(s.usedBeastDailyAbilities, {key});
        expect(s.attackActionAttacksRemaining, 0);
        expect(s.beastMultiattackRemaining, isEmpty);
        expect(s.characterState.toJson(), before);
        expect(t.widget<OutlinedButton>(rampage).onPressed, isNull);
        expect(dice.requestedSides, critical ? [20, 6, 6, 6, 6] : [20, 6, 6]);
      },
    );
  }

  for (final naturalOne in [false, true]) {
    testWidgets(
      'Rampage miss naturalOne=$naturalOne still spends daily use and Bonus Action',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Giant Hyena');
        final dice = RecordedDice([naturalOne ? 1 : 10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, rampage);
        await confirm(t);
        if (!naturalOne) await helpers.tap(t, find.text('Miss'));
        expect(s.usedBeastDailyAbilities, {key});
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        expect(dice.requestedSides, [20]);
        expect(s.timeline.any((e) => e.title.contains('Damage:')), isFalse);
      },
    );
  }

  testWidgets(
    'a Rampage Bite preserves the original Bite critical for later damage',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([20, 10, 1, 2, 3, 4, 5, 6]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-hyena');
      await helpers.tap(t, rampage);
      await confirm(t);
      await hit(t);
      expect(s.timeline.first.title, 'Giant Hyena Bite Damage: 6');
      await beasts.damage(t, 'giant-hyena');
      expect(s.timeline.first.title, 'Giant Hyena Bite Critical Damage: 21');
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(dice.requestedSides, [20, 20, 6, 6, 6, 6, 6, 6]);
    },
  );

  testWidgets(
    'Rampage preserves a paid Extra Attack budget and an available Action Surge',
    (t) async {
      final c = tiger.druid(13).copyWith(additionalClassLevels: {'Fighter': 5});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Hyena').toJson()
          ..['usedCombatActions'] = ['action']
          ..['attackActionAttacksRemaining'] = 1
          ..['actionSurge'] = 'available',
      );
      final dice = RecordedDice([10, 10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, rampage);
      await confirm(t);
      await helpers.tap(t, find.text('Miss'));
      expect(s.attackActionAttacksRemaining, 1);
      expect(s.actionSurge, ActionSurgeState.available);
      await beasts.attack(t, 'giant-hyena');
      expect(s.attackActionAttacksRemaining, 0);
      expect(s.actionSurge, ActionSurgeState.available);
      expect(dice.requestedSides, [20, 20]);
    },
  );

  testWidgets(
    'a spent Bonus Action blocks Rampage without consuming its daily use',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Hyena').toJson()
          ..['usedCombatActions'] = ['bonusAction'],
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(t.widget<OutlinedButton>(rampage).onPressed, isNull);
      expect(s.usedBeastDailyAbilities, isEmpty);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'used Rampage survives portable reload and Next Turn without a recharge die',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Hyena').toJson()
          ..['usedBeastDailyAbilities'] = [key],
      );
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(doc.session.validUsedBeastDailyAbilitiesFor(c), {key});
      final dice = RecordedDice([]);
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.usedBeastDailyAbilities, {key});
      expect(t.widget<OutlinedButton>(rampage).onPressed, isNull);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Rampage can trigger Horde Breaker once without a second Bonus Action or daily use',
    (t) async {
      final c = tiger
          .druid(11)
          .copyWith(
            additionalClassLevels: {'Ranger': 3},
            subclasses: {'Ranger': 'Hunter'},
            hunterPrey: HunterPrey.hordeBreaker,
          );
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([1, 10, 1, 2]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, rampage);
      await confirm(t);
      await helpers.tap(
        t,
        find.text('Eligible target · Make Horde Breaker attack'),
      );
      await helpers.tap(t, find.text('Hit · Roll Horde Breaker Damage'));
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      expect(s.usedBeastDailyAbilities, {key});
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.timeline.first.title, 'Giant Hyena Bite Damage: 6');
      expect(dice.requestedSides, [20, 20, 6, 6]);
    },
  );

  testWidgets(
    'Rampage confirmation and result fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Hyena');
      await lucky.show(t, c, s, RecordedDice([1]), (v) => s = v);
      await helpers.tap(t, rampage);
      await confirm(t);
      expect(s.usedBeastDailyAbilities, {key});
      expect(t.takeException(), isNull);
    },
  );
}
