import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_hit_points.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/srd_familiars_section.dart';
import 'package:whetstone/widgets/otherworldly_steeds_section.dart';
import 'otherworldly_steeds_test.dart' as steeds;
import 'srd_familiars_test.dart' as familiars;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'additional_beast_forms_test.dart' as beasts;
import 'trait_beast_forms_test.dart' show RecordedDice;

FormHitPoints hp(CharacterSession s, String kind) => kind == 'familiar'
    ? s.srdFamiliars.single.hitPoints
    : s.otherworldlySteeds.single.hitPoints;
String id(String kind) => kind == 'familiar' ? 'bat-one' : 'steed-one';
Finder edit(String kind) => find.byKey(ValueKey('$kind-maximum-${id(kind)}'));
Finder field(String kind) => find.byKey(ValueKey('$kind-hp-maximum'));
Future<void> expand(WidgetTester t, String kind) => kind == 'familiar'
    ? familiars.expand(t, id(kind))
    : steeds.expand(t, id(kind));
CharacterSession damaged({bool combat = true}) {
  final base = steeds.tracked(tiger.druid(), combat: combat);
  return CharacterSession.fromJson(
    base.toJson()
      ..['srdFamiliars'] = [
        base.srdFamiliars.single
            .withHp(base.srdFamiliars.single.hitPoints.adjust(-1))
            .withConditions({'Charmed'})
            .toJson(),
      ]
      ..['otherworldlySteeds'] = [
        base.otherworldlySteeds.single
            .withHp(base.otherworldlySteeds.single.hitPoints.adjust(-4))
            .withConditions({'Blinded'})
            .toJson(),
      ],
  );
}

void main() {
  for (final kind in ['familiar', 'steed']) {
    for (final combat in [false, true]) {
      testWidgets(
        '$kind maximum preserves missing HP and all independent state combat=$combat',
        (t) async {
          final c = tiger.druid();
          var s = damaged(combat: combat);
          final dice = RecordedDice([]);
          await lucky.show(t, c, s, dice, (v) => s = v);
          final before = s.toJson();
          final costs = s.usedCombatActions.toSet();
          final old = hp(s, kind);
          final missing = old.maximum - old.current;
          await expand(t, kind);
          await helpers.tap(t, edit(kind));
          await t.enterText(field(kind), '31');
          await t.pump();
          expect(
            find.text(
              '${kind == 'familiar' ? 'Familiar' : 'Steed'} HP ${old.current}/${old.maximum} → ${31 - missing}/31',
            ),
            findsOneWidget,
          );
          await helpers.tap(t, find.text('Save maximum'));
          expect(
            (hp(s, kind).current, hp(s, kind).maximum),
            (31 - missing, 31),
          );
          expect(s.characterState.toJson(), before['characterState']);
          expect(s.formHitPoints!.toJson(), before['formHitPoints']);
          expect(s.formConditions!.toJson(), before['formConditions']);
          expect(s.formProfile!.toJson(), before['formProfile']);
          expect(s.formCardStats!.toJson(), before['formCardStats']);
          if (kind == 'familiar') {
            expect(
              s.otherworldlySteeds.single.toJson(),
              (before['otherworldlySteeds'] as List).single,
            );
            expect(s.srdFamiliars.single.conditions, {'Charmed'});
            expect(s.srdFamiliars.single.reference.hitPoints, 1);
          } else {
            expect(
              s.srdFamiliars.single.toJson(),
              (before['srdFamiliars'] as List).single,
            );
            expect(s.otherworldlySteeds.single.conditions, {'Blinded'});
            expect(s.otherworldlySteeds.single.referenceHitPoints, 25);
            expect(s.otherworldlySteeds.single.slotLevel, 2);
          }
          expect(dice.requestedSides, isEmpty);
          expect(s.usedCombatActions, costs);
          final saved = PortableCharacterDocument.decode(
            PortableCharacterDocument(character: c, session: s).encode(),
          );
          await lucky.show(t, c, saved.session, dice, (v) => s = v);
          expect(
            (hp(s, kind).current, hp(s, kind).maximum),
            (31 - missing, 31),
          );
        },
      );
    }

    testWidgets(
      '$kind cancel and unchanged save leave state and writes untouched',
      (t) async {
        final c = tiger.druid();
        var s = damaged();
        var writes = 0;
        await lucky.show(t, c, s, RecordedDice([]), (v) {
          s = v;
          writes++;
        });
        final before = s.toJson();
        final count = writes;
        await expand(t, kind);
        await helpers.tap(t, edit(kind));
        await t.enterText(field(kind), '99');
        await t.pump();
        await helpers.tap(t, find.text('Cancel'));
        await helpers.tap(t, edit(kind));
        await helpers.tap(t, find.text('Save maximum'));
        expect(s.toJson(), before);
        expect(writes, count);
      },
    );

    testWidgets('$kind rejects invalid maximum and accepts the save limit', (
      t,
    ) async {
      final c = tiger.druid();
      var s = damaged();
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await expand(t, kind);
      await helpers.tap(t, edit(kind));
      for (final value in ['', '0', '-1', '1.5', 'no', '1000001']) {
        await t.enterText(field(kind), value);
        await t.pump();
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Save maximum'),
              )
              .onPressed,
          isNull,
        );
      }
      await t.enterText(field(kind), '1000000');
      await t.pump();
      await helpers.tap(t, find.text('Save maximum'));
      expect(hp(s, kind).maximum, FormHitPoints.limit);
    });

    testWidgets(
      '$kind zero clamp retains card and future resize preserves missing HP',
      (t) async {
        final c = tiger.druid();
        var s = damaged();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await expand(t, kind);
        await helpers.tap(t, edit(kind));
        // Bat already has one missing HP; increase then shrink to exercise both paths.
        await t.enterText(field(kind), '32');
        await t.pump();
        await helpers.tap(t, find.text('Save maximum'));
        await helpers.tap(t, edit(kind));
        await t.enterText(field(kind), '1');
        await t.pump();
        await helpers.tap(t, find.text('Save maximum'));
        expect(hp(s, kind).current, 0);
        await helpers.tap(t, edit(kind));
        await t.enterText(field(kind), '10');
        await t.pump();
        await helpers.tap(t, find.text('Save maximum'));
        expect((hp(s, kind).current, hp(s, kind).maximum), (9, 10));
      },
    );

    testWidgets(
      '$kind stale maximum cannot overwrite newer HP or resurrect removed card',
      (t) async {
        final c = tiger.druid();
        var s = damaged();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await expand(t, kind);
        await helpers.tap(t, edit(kind));
        await t.enterText(field(kind), '40');
        await t.pump();
        if (kind == 'familiar') {
          final section = t.widget<SrdFamiliarsSection>(
            find.byType(SrdFamiliarsSection),
          );
          section.onAdjustHp(s.srdFamiliars.single, 1);
        } else {
          final section = t.widget<OtherworldlySteedsSection>(
            find.byType(OtherworldlySteedsSection),
          );
          section.onAdjustHp(s.otherworldlySteeds.single, 1);
        }
        final updated = hp(s, kind).toJson();
        await helpers.tap(t, find.text('Save maximum'));
        expect(hp(s, kind).toJson(), updated);
        await helpers.tap(t, edit(kind));
        await t.enterText(field(kind), '50');
        await t.pump();
        if (kind == 'familiar') {
          t
              .widget<SrdFamiliarsSection>(find.byType(SrdFamiliarsSection))
              .onRemove(s.srdFamiliars.single);
        } else {
          t
              .widget<OtherworldlySteedsSection>(
                find.byType(OtherworldlySteedsSection),
              )
              .onRemove(s.otherworldlySteeds.single);
        }
        await t.pumpAndSettle();
        await helpers.tap(t, find.text('Remove'));
        await helpers.tap(t, find.text('Save maximum'));
        expect(
          kind == 'familiar' ? s.srdFamiliars : s.otherworldlySteeds,
          isEmpty,
        );
      },
    );

    testWidgets('$kind maximum preserves a pending Beast critical', (t) async {
      final c = tiger.druid();
      var s = damaged();
      final dice = RecordedDice([20, 2, 3, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'tiger');
      await expand(t, kind);
      await helpers.tap(t, edit(kind));
      await t.enterText(field(kind), '30');
      await t.pump();
      await helpers.tap(t, find.text('Save maximum'));
      await beasts.damage(t, 'tiger');
      expect(
        s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
        isTrue,
      );
      expect(dice.requestedSides, [20, 6, 6, 6, 6]);
    });

    testWidgets('$kind maximum fits narrow large text', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = damaged();
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await expand(t, kind);
      await helpers.tap(t, edit(kind));
      await t.enterText(field(kind), '32');
      await t.pump();
      await helpers.tap(t, find.text('Save maximum'));
      expect(hp(s, kind).maximum, 32);
      expect(t.takeException(), isNull);
    });
  }
}
