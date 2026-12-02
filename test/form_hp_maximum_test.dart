import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_hit_points.dart';
import 'package:whetstone/models/form_condition_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'form_hit_points_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'wild_shape_fresh_instance_test.dart' as fresh;

CharacterSession tracked(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      hp.tracked(c, combat: combat).toJson()
        ..['formConditions'] = FormConditionState(
          formName: 'Tiger',
          conditions: ['Blinded'],
        ).toJson(),
    );
Finder get field => find.byKey(const ValueKey('form-hp-maximum'));
Finder get edit => find.text('Edit form HP maximum');
Finder get save => find.text('Save maximum');
Future<void> change(WidgetTester t, String value) async {
  await helpers.tap(t, edit);
  await t.enterText(field, value);
  await t.pump();
  await helpers.tap(t, save);
}

void main() {
  test('replays exact original Brown Bear maximum and damage observations', () {
    var hp = const FormHitPoints(
      formName: 'Brown Bear',
      maximum: 22,
      current: 22,
    );
    hp = hp.resize(23);
    expect((hp.current, hp.maximum), (23, 23));
    hp = hp.adjust(-2);
    expect((hp.current, hp.maximum), (21, 23));
    expect(identical(hp.resize(23), hp), isTrue);
    hp = hp.resize(24);
    expect((hp.current, hp.maximum), (22, 24));
    hp = hp.resize(1);
    expect((hp.current, hp.maximum), (0, 1));
    hp = hp.resize(22);
    expect((hp.current, hp.maximum), (21, 22));
    expect(hp.adjust(1).current, 22);
    for (final invalid in [0, -1, FormHitPoints.limit + 1]) {
      expect(() => hp.resize(invalid), throwsArgumentError);
    }
  });

  for (final combat in [false, true]) {
    testWidgets(
      'maximum editing at combat=$combat preserves recorded damage and independent state',
      (t) async {
        final c = tiger.druid();
        var s = tracked(c, combat: combat);
        if (combat) {
          s = CharacterSession.fromJson(
            s.toJson()
              ..['usedCombatActions'] = ['action', 'bonusAction', 'reaction'],
          );
        }
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final owner = s.characterState.toJson();
        final costs = s.usedCombatActions.toSet();
        await helpers.tap(t, edit);
        await t.enterText(field, '31');
        await t.pump();
        expect(find.text('Form HP 19/30 → 20/31'), findsOneWidget);
        await helpers.tap(t, save);
        expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (20, 31));
        expect(s.characterState.toJson(), owner);
        expect(s.formConditions!.conditions, {'Blinded'});
        expect(s.usedCombatActions, costs);
        expect(dice.requestedSides, isEmpty);
        expect(find.text('Stat-block HP 30 · AC 13'), findsOneWidget);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(find.text('Form HP 20/31'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'older untracked saves require their current HP before maximum editing',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Tiger');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(edit, findsNothing);
      expect(find.text('Track form HP'), findsOneWidget);
    },
  );

  testWidgets(
    'canceling or saving an unchanged maximum never heals or writes',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final before = s.toJson();
      writes = 0;
      await helpers.tap(t, edit);
      await t.enterText(field, '40');
      await helpers.tap(t, find.text('Cancel'));
      expect(s.toJson(), before);
      await helpers.tap(t, edit);
      await helpers.tap(t, save);
      expect(s.toJson(), before);
      expect(writes, 0);
    },
  );

  testWidgets(
    'invalid maximum is blocked and lowering past recorded damage keeps a zero-HP form active',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, edit);
      for (final bad in ['0', '-1', '1.5', '', 'abc', '1000001']) {
        await t.enterText(field, bad);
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
      await t.enterText(field, '1');
      await t.pump();
      expect(find.text('Form HP 19/30 → 0/1'), findsOneWidget);
      await helpers.tap(t, save);
      expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (0, 1));
      expect(s.characterState.wildShapeForm, 'Tiger');
      expect(
        (s.characterState.currentHp, s.characterState.temporaryHp),
        (12, 8),
      );
      await change(t, '30');
      expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (29, 30));
    },
  );

  testWidgets(
    'Vault editing retains a custom maximum, current HP and separate conditions',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'form-max-save',
        name: 'Form Max Saved',
      );
      final base = tracked(c);
      final state = CharacterSession.fromJson(
        base.toJson()
          ..['formHitPoints'] = base.formHitPoints!.resize(31).toJson(),
      );
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: state).encode(),
      );
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: doc.session});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Form Max Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Form Max Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(
        (saved.formHitPoints!.current, saved.formHitPoints!.maximum),
        (20, 31),
      );
      expect(saved.formConditions!.conditions, {'Blinded'});
      await helpers.tap(t, find.text('Form Max Retained'));
      expect(find.text('Form HP 20/31'), findsOneWidget);
    },
  );

  testWidgets('paid same-form replacement discards the old maximum override', (
    t,
  ) async {
    final c = tiger.druid();
    final base = tracked(c);
    var s = CharacterSession.fromJson(
      base.toJson()
        ..['formHitPoints'] = base.formHitPoints!.resize(50).toJson(),
    );
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await fresh.pick(t, 'Tiger');
    expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (30, 30));
    expect(s.formConditions!.conditions, isEmpty);
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
  });

  testWidgets('maximum editing leaves pending critical damage intact', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await change(t, '31');
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
      isTrue,
    );
    expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (20, 31));
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets('an obsolete maximum dialog cannot recreate an ended form', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
    await helpers.tap(t, edit);
    mode.onCharacterStateChanged(
      s.characterState.copyWith(clearWildShape: true),
    );
    await t.pumpAndSettle();
    await t.enterText(field, '31');
    await helpers.tap(t, save);
    expect(s.characterState.wildShapeForm, isNull);
    expect(s.formHitPoints, isNull);
  });

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets('$rest follows the form lifecycle for a custom maximum', (
      t,
    ) async {
      final c = tiger.druid();
      final base = tracked(c, combat: false);
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['formHitPoints'] = base.formHitPoints!.resize(31).toJson()
          ..['characterState'] = base.characterState
              .copyWith(
                resourceValues: {
                  ...base.characterState.resourceValues,
                  'whetstone:class:wild-shape': 0,
                },
              )
              .toJson(),
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text(rest));
      await helpers.tap(t, find.text('Take $rest'));
      if (rest == 'Long Rest') {
        expect(s.formHitPoints, isNull);
      } else {
        expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (20, 31));
      }
    });
  }

  testWidgets('maximum preview and saving fit narrow large-text phone', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await change(t, '31');
    expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (20, 31));
    expect(t.takeException(), isNull);
  });
}
