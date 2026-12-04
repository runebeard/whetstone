import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'character_origins_test.dart' as origins;
import 'companion_hp_maximum_test.dart' as companions;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

void speed(int value) =>
    expect(find.text('Walking Speed: $value ft.'), findsOneWidget);
void allowance(int value) => expect(
  find.text('Walking allowance this turn: $value ft.'),
  findsOneWidget,
);

void main() {
  testWidgets(
    'an exhausted zero-Speed form never produces negative Speed or allowance',
    (t) async {
      final c = tiger.druid();
      final base = companions.damaged();
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(exhaustionLevel: 1)
              .toJson()
          ..['formCardStats'] = {
            ...base.formCardStats!.toJson(),
            'walkingSpeed': 0,
          },
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(0);
      allowance(0);
      await helpers.tap(t, find.text('Dash +0 ft.'));
      allowance(0);
      expect(s.turnMovement!.dashes, 1);
      expect(s.formCardStats!.walkingSpeed, 0);
    },
  );
  for (final combat in [false, true]) {
    for (final (level, expected) in [(1, 25), (2, 20), (5, 5), (6, 0)]) {
      testWidgets(
        'owner Exhaustion $level shows Speed $expected combat=$combat without changing stored stats',
        (t) async {
          final c = tiger.druid();
          final base = lucky.sessionFor(c, combat: combat);
          var s = CharacterSession.fromJson(
            base.toJson()
              ..['characterState'] = base.characterState
                  .copyWith(exhaustionLevel: level)
                  .toJson(),
          );
          final before = s.toJson();
          final dice = RecordedDice([]);
          await lucky.show(t, c, s, dice, (v) => s = v);
          speed(expected);
          expect(s.characterState.toJson(), before['characterState']);
          if (combat) {
            allowance(expected);
            if (level < 6) {
              await helpers.tap(t, find.text('Dash +$expected ft.'));
              allowance(expected * 2);
              expect(s.usedCombatActions, {CombatActionCost.action});
            } else {
              expect(
                t
                    .widget<OutlinedButton>(
                      find.widgetWithText(OutlinedButton, 'Dash +0 ft.'),
                    )
                    .onPressed,
                isNull,
              );
            }
          } else {
            expect(
              find.byKey(const ValueKey('turn-movement-card')),
              findsNothing,
            );
          }
          expect(s.characterState.currentHp, base.characterState.currentHp);
          expect(s.characterState.temporaryHp, base.characterState.temporaryHp);
          expect(
            s.characterState.resourceValues,
            base.characterState.resourceValues,
          );
          expect(s.characterState.exhaustionLevel, level);
          expect(s.inventory, base.inventory);
          expect(dice.requestedSides, isEmpty);
        },
      );
    }
  }

  for (final (level, expected) in [(1, 30), (6, 0)]) {
    testWidgets(
      '35-foot origin at Exhaustion $level shows $expected without changing its base',
      (t) async {
        final c = withOriginGrants(
          origins.baseline(origins.makeOrigin(species: 'goliath')),
        );
        final base = lucky.sessionFor(c);
        var s = CharacterSession.fromJson(
          base.toJson()
            ..['characterState'] = base.characterState
                .copyWith(exhaustionLevel: level)
                .toJson(),
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        speed(expected);
        expect(c.origin!.speed, 35);
        expect(s.characterState.exhaustionLevel, level);
      },
    );
  }

  testWidgets(
    'known Beast uses its own recorded base Speed then Exhaustion, retaining independent records',
    (t) async {
      final c = tiger.druid();
      final base = companions.damaged();
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(exhaustionLevel: 2)
              .toJson(),
      );
      final before = s.toJson();
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      speed(35);
      allowance(35);
      expect(s.characterState.toJson(), before['characterState']);
      await helpers.tap(t, find.text('Dash +35 ft.'));
      allowance(70);
      for (final key in [
        'formHitPoints',
        'formConditions',
        'formProfile',
        'formCardStats',
        'srdFamiliars',
        'otherworldlySteeds',
      ]) {
        expect(s.toJson()[key], before[key], reason: key);
      }
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'confirmed current Speed is not penalized twice and Next Turn returns to the adjusted reference',
    (t) async {
      final c = tiger.druid();
      final base = lucky.sessionFor(c, combat: true);
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(exhaustionLevel: 1)
              .toJson()
          ..['turnMovement'] = {
            'dashes': 1,
            'walkingSpeeds': {'owner': 45},
          },
      );
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      final dice = RecordedDice([]);
      s = loaded.session;
      await lucky.show(t, loaded.character, s, dice, (v) => s = v);
      speed(45);
      allowance(90);
      await helpers.tap(t, find.text('Next Turn'));
      speed(25);
      allowance(25);
      expect(s.characterState.exhaustionLevel, 1);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'changed Exhaustion invalidates an already open turn-Speed editor',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Edit turn walking Speed'));
      await t.enterText(find.byKey(const ValueKey('turn-walking-speed')), '99');
      final dynamic state = t.state(find.byType(CharacterOverview));
      state.updateCharacterState(s.characterState.copyWith(exhaustionLevel: 1));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Save for turn'));
      speed(25);
      allowance(25);
      expect(s.turnMovement?.isEmpty ?? true, isTrue);
      expect(s.characterState.exhaustionLevel, 1);
    },
  );

  testWidgets(
    'adjusted Speed and zero correction remain usable on a narrow large-text screen',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      final base = lucky.sessionFor(c, combat: true);
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(exhaustionLevel: 1)
              .toJson(),
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(25);
      await helpers.tap(t, find.text('Edit turn walking Speed'));
      expect(
        t
            .widget<TextFormField>(
              find.byKey(const ValueKey('turn-walking-speed')),
            )
            .controller!
            .text,
        '25',
      );
      await t.enterText(find.byKey(const ValueKey('turn-walking-speed')), '0');
      await helpers.tap(t, find.text('Save for turn'));
      speed(0);
      allowance(0);
      expect(t.takeException(), isNull);
    },
  );
}
