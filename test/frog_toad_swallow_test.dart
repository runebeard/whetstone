import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get swallow => find.widgetWithText(OutlinedButton, 'Swallow · Action');
Finder get acid =>
    find.widgetWithText(OutlinedButton, 'Roll Swallow Acid · End of turn');
Future<void> confirmSwallow(WidgetTester t) =>
    helpers.tap(t, find.text('Eligible grappled target · Swallow'));
Future<void> confirmAcid(WidgetTester t) =>
    helpers.tap(t, find.text('Ending turn confirmed · Roll Acid'));

void main() {
  test(
    'all 63 captured original form names now have blocks; Frog and Toad retain distinct source limits',
    () {
      final originals =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      expect(originals, hasLength(63));
      for (final entry in originals) {
        expect(
          wildShapeFormNamed(entry['Name'] as String),
          isNotNull,
          reason: entry['Name'] as String,
        );
      }
      for (final name in ['Giant Frog', 'Giant Toad']) {
        final f = wildShapeFormNamed(name)!;
        expect(
          originals.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC 11 • Speed 30 ft • Swim 30 ft'),
        );
        expect(f.swallow!.rules, contains('cannot use Bite'));
        expect(f.swallow!.rules, contains('Total Cover'));
      }
      final frog = wildShapeFormNamed('Giant Frog')!;
      final toad = wildShapeFormNamed('Giant Toad')!;
      expect((frog.strength, frog.dexterity, frog.constitution), (12, 13, 11));
      expect((toad.strength, toad.dexterity, toad.constitution), (15, 13, 13));
      expect(frog.skillModifiers, {'perception': 2, 'stealth': 4});
      expect(frog.swallow!.targetSize, 'Small');
      expect(toad.swallow!.targetSize, 'Medium');
      expect(frog.swallow!.acidTiming, contains('next turn'));
      expect(toad.swallow!.acidTiming, contains('each of your turns'));
      expect(wildShapeFormAvailableAt(frog, 2), isTrue);
      expect(wildShapeFormAvailableAt(toad, 7), isFalse);
      expect(wildShapeFormAvailableAt(toad, 8), isTrue);
    },
  );

  for (final form in ['Giant Frog', 'Giant Toad']) {
    final id = form == 'Giant Frog' ? 'giant-frog' : 'giant-toad';
    testWidgets(
      '$form Swallow cancels freely then spends one standalone Action with no dice or player conditions',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, form);
        final before = s.characterState.toJson();
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, swallow);
        expect(find.textContaining('already grappling'), findsOneWidget);
        expect(
          find.textContaining('No Acid damage occurs immediately'),
          findsOneWidget,
        );
        await helpers.tap(t, find.text('Cancel'));
        expect(s.usedCombatActions, isEmpty);
        await helpers.tap(t, swallow);
        await confirmSwallow(t);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.timeline.first.title, '$form Swallow');
        expect(s.characterState.toJson(), before);
        expect(s.attackActionAttacksRemaining, 0);
        expect(dice.requestedSides, isEmpty);
        expect(t.widget<OutlinedButton>(swallow).onPressed, isNull);
        expect(
          t.widget<OutlinedButton>(acid).onPressed,
          form == 'Giant Frog' ? isNull : isNotNull,
        );
      },
    );

    testWidgets(
      '$form Acid is target-confirmed passive damage with no action costs or weapon modifiers',
      (t) async {
        final c = tiger.druid();
        var s = CharacterSession.fromJson(
          beasts.formSession(c, form).toJson()
            ..['usedCombatActions'] = ['action', 'bonusAction', 'reaction'],
        );
        final before = s.characterState.toJson();
        final dice = RecordedDice(form == 'Giant Frog' ? [2, 3] : [2, 3, 4]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, acid);
        expect(
          find.textContaining(
            form == 'Giant Frog'
                ? 'end of your next turn'
                : 'end of each of your turns',
          ),
          findsOneWidget,
        );
        await helpers.tap(t, find.text('Cancel'));
        expect(dice.requestedSides, isEmpty);
        await helpers.tap(t, acid);
        await confirmAcid(t);
        expect(
          s.timeline.first.title,
          '$form Swallow Acid Damage: ${form == 'Giant Frog' ? 5 : 9}',
        );
        expect(
          s.timeline.first.detail,
          contains(
            form == 'Giant Frog'
                ? 'disgorge it'
                : 'does not automatically disgorge',
          ),
        );
        expect(s.usedCombatActions, CombatActionCost.values.toSet());
        expect(s.characterState.toJson(), before);
        expect(s.usedBeastDailyAbilities, isEmpty);
        expect(dice.requestedSides, form == 'Giant Frog' ? [4, 4] : [6, 6, 6]);
      },
    );

    testWidgets(
      '$form Swallow uses Action Surge without consuming remaining Extra Attack; paid cost survives reload',
      (t) async {
        final c = tiger
            .druid(13)
            .copyWith(additionalClassLevels: {'Fighter': 5});
        var s = CharacterSession.fromJson(
          beasts.formSession(c, form).toJson()
            ..['usedCombatActions'] = ['action']
            ..['attackActionAttacksRemaining'] = 1
            ..['actionSurge'] = 'available',
        );
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, swallow);
        await confirmSwallow(t);
        expect(s.actionSurge, ActionSurgeState.spent);
        expect(s.attackActionAttacksRemaining, 1);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(t.widget<OutlinedButton>(swallow).onPressed, isNull);
        expect(s.actionSurge, ActionSurgeState.spent);
        expect(s.attackActionAttacksRemaining, 1);
      },
    );

    for (final critical in [false, true]) {
      testWidgets(
        '$form Bite critical=$critical preserves the correct damage components and grapple DC',
        (t) async {
          final c = tiger.druid();
          var s = beasts.formSession(c, form);
          final dice = RecordedDice(
            form == 'Giant Frog'
                ? (critical ? [20, 1, 2] : [10, 1])
                : (critical ? [20, 1, 2, 1, 2, 3, 4] : [10, 1, 2, 3]),
          );
          await lucky.show(t, c, s, dice, (v) => s = v);
          await beasts.attack(t, id);
          expect(
            s.timeline.first.detail,
            contains(form == 'Giant Frog' ? 'DC 11' : 'DC 12'),
          );
          await beasts.damage(t, id);
          final total = form == 'Giant Frog'
              ? (critical ? 5 : 3)
              : (critical ? 15 : 8);
          expect(
            s.timeline.first.title,
            '$form Bite ${critical ? 'Critical Damage' : 'Damage'}: $total',
          );
          if (form == 'Giant Toad') {
            expect(s.timeline.first.detail, contains('poison'));
          }
          expect(s.characterState.activeConditions, isEmpty);
          expect(
            dice.requestedSides,
            form == 'Giant Frog'
                ? (critical ? [20, 6, 6] : [20, 6])
                : (critical ? [20, 6, 6, 4, 4, 4, 4] : [20, 6, 4, 4]),
          );
        },
      );
    }

    testWidgets(
      '$form Acid preserves a pending Bite critical and queued D20 mode',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, form);
        final dice = RecordedDice(
          form == 'Giant Frog'
              ? [20, 2, 3, 1, 2]
              : [20, 2, 3, 4, 1, 2, 1, 2, 3, 4],
        );
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, id);
        await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
        await helpers.tap(t, find.text('Advantage'));
        await helpers.tap(t, acid);
        await confirmAcid(t);
        await beasts.damage(t, id);
        expect(
          s.timeline.first.title,
          '$form Bite Critical Damage: ${form == 'Giant Frog' ? 5 : 15}',
        );
        expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
        expect(s.usedCombatActions, {CombatActionCost.action});
      },
    );
  }

  testWidgets(
    'Swallow guidance and Acid controls fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Frog');
      await lucky.show(t, c, s, RecordedDice([2, 3]), (v) => s = v);
      await helpers.tap(t, swallow);
      await confirmSwallow(t);
      await helpers.tap(t, find.text('Next Turn'));
      await helpers.tap(t, acid);
      await confirmAcid(t);
      await helpers.tap(t, find.text('Resolve outcome later'));
      expect(s.timeline.first.title, 'Giant Frog Swallow Acid Damage: 5');
      expect(t.takeException(), isNull);
    },
  );
}
