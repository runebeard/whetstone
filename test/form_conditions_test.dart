import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_condition_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/widgets/conditions_dialog.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'form_hit_points_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'wild_shape_fresh_instance_test.dart' as fresh;

CharacterSession tracked(
  Character c, {
  String form = 'Tiger',
  bool combat = true,
  Set<String> conditions = const {'Blinded'},
}) => CharacterSession.fromJson(
  hp
      .tracked(
        c,
        form: form,
        current: 4,
        maximum: wildShapeFormNamed(form)!.reference!.hitPoints,
        combat: combat,
      )
      .toJson()
    ..['formConditions'] = FormConditionState(
      formName: form,
      conditions: conditions,
    ).toJson(),
);

Future<void> open(WidgetTester t) =>
    helpers.tap(t, find.text('Form conditions'));
Future<void> choose(WidgetTester t, String condition) =>
    helpers.tap(t, find.widgetWithText(CheckboxListTile, condition));

void main() {
  test('form conditions are immutable, sorted and strictly parsed', () {
    final state = FormConditionState(
      formName: 'Tiger',
      conditions: ['Prone', 'Blinded', 'Prone'],
    );
    expect(state.toJson()['conditions'], ['Blinded', 'Prone']);
    expect(() => state.conditions.add('Poisoned'), throwsUnsupportedError);
    expect(FormConditionState.fromJson(state.toJson()).conditions, {
      'Blinded',
      'Prone',
    });
    for (final invalid in [
      false,
      [],
      {},
      {...state.toJson(), 'formName': ''},
      {...state.toJson(), 'conditions': true},
      {
        ...state.toJson(),
        'conditions': [1],
      },
      {
        ...state.toJson(),
        'conditions': [''],
      },
      {
        ...state.toJson(),
        'conditions': [' Blinded'],
      },
      {
        ...state.toJson(),
        'conditions': ['bad\nlabel'],
      },
      {...state.toJson(), 'conditions': List.filled(65, 'Blinded')},
    ]) {
      expect(() => FormConditionState.fromJson(invalid), throwsFormatException);
    }
  });

  test(
    'foreign, expired, incapacitated and class-gated records are not applied to a new form',
    () {
      final c = tiger.druid();
      final base = tracked(c);
      for (final raw in [
        base.toJson()
          ..['formConditions'] = FormConditionState(
            formName: 'Wolf',
            conditions: ['Prone'],
          ).toJson(),
        base.toJson()
          ..['characterState'] = (base.characterState.toJson()
            ..['wildShapeTurnsRemaining'] = 0),
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(activeConditions: {'Incapacitated'})
              .toJson(),
      ]) {
        expect(
          CharacterSession.fromJson(raw).validFormConditionsFor(c),
          isNull,
        );
      }
      expect(
        tracked(c, form: 'Hawk').validFormConditionsFor(tiger.druid(7)),
        isNull,
      );
      expect(
        base.validFormConditionsFor(c.copyWith(characterClass: 'Fighter')),
        isNull,
      );
    },
  );

  for (final combat in [false, true]) {
    test(
      'portable form conditions survive in combat=$combat independently of owner conditions',
      () {
        final c = tiger.druid();
        final s = tracked(c, combat: combat);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        expect(doc.session.formConditions!.conditions, {'Blinded'});
        expect(doc.session.formHitPoints!.current, 4);
        expect(doc.session.characterState.activeConditions, isEmpty);
      },
    );

    testWidgets(
      'live form toggles in combat=$combat save through dismissal without touching the owner',
      (t) async {
        final c = tiger.druid();
        var s = tracked(c, combat: combat, conditions: {});
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final owner = s.characterState.toJson();
        final costs = s.usedCombatActions.toSet();
        await open(t);
        expect(find.text('Tiger form conditions'), findsOneWidget);
        await choose(t, 'Blinded');
        expect(s.formConditions!.conditions, {'Blinded'});
        await choose(t, 'Incapacitated');
        expect(s.formConditions!.conditions, {'Blinded', 'Incapacitated'});
        await t.tapAt(const Offset(10, 200));
        await t.pumpAndSettle();
        expect(
          find.text('Form conditions: Blinded, Incapacitated'),
          findsOneWidget,
        );
        expect(s.characterState.toJson(), owner);
        expect(s.characterState.wildShapeForm, 'Tiger');
        expect(s.formHitPoints!.current, 4);
        expect(s.usedCombatActions, costs);
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(
          find.text('Form conditions: Blinded, Incapacitated'),
          findsOneWidget,
        );
        await open(t);
        await choose(t, 'Blinded');
        await choose(t, 'Incapacitated');
        await helpers.tap(t, find.text('Close'));
        expect(s.formConditions!.conditions, isEmpty);
        expect(s.characterState.toJson(), owner);
      },
    );
  }

  testWidgets(
    'opening and closing older untracked conditions makes no write or assumption',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Tiger');
      final dice = RecordedDice([]);
      var writes = 0;
      await lucky.show(t, c, s, dice, (v) {
        s = v;
        writes++;
      });
      final before = s.toJson();
      writes = 0;
      expect(find.text('Form conditions: None recorded'), findsOneWidget);
      await open(t);
      await helpers.tap(t, find.text('Close'));
      expect(s.toJson(), before);
      expect(writes, 0);
      expect(s.formConditions, isNull);
    },
  );

  testWidgets(
    'a paid same-form transformation clears the old conditions with its old HP instance',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await fresh.pick(t, 'Tiger');
      expect(s.formConditions!.formName, 'Tiger');
      expect(s.formConditions!.conditions, isEmpty);
      expect(s.formHitPoints!.current, 30);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );

  testWidgets(
    'replacement cancellation retains damaged form HP and conditions',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final before = s.toJson();
      await helpers.tap(t, find.text('Wild Shape'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.toJson(), before);
    },
  );

  testWidgets(
    'manual form conditions preserve a pending critical instead of modifying the owner attack mode',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c, conditions: {});
      final dice = RecordedDice([20, 2, 3, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'tiger');
      await open(t);
      await choose(t, 'Blinded');
      await helpers.tap(t, find.text('Close'));
      await beasts.damage(t, 'tiger');
      expect(
        s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
        isTrue,
      );
      expect(s.formConditions!.conditions, {'Blinded'});
      expect(s.characterState.activeConditions, isEmpty);
      expect(dice.requestedSides, [20, 6, 6, 6, 6]);
    },
  );

  for (final boundary in ['revert', 'incapacitated', 'expiry']) {
    testWidgets('$boundary discards conditions with the actual form instance', (
      t,
    ) async {
      final c = tiger.druid();
      var s = tracked(c);
      if (boundary == 'expiry') {
        s = CharacterSession.fromJson(
          s.toJson()
            ..['characterState'] = (s.characterState.toJson()
              ..['wildShapeTurnsRemaining'] = 1),
        );
      }
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      if (boundary == 'expiry') {
        await helpers.tap(t, find.text('Next Turn'));
      } else {
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .onCharacterStateChanged(
              boundary == 'revert'
                  ? s.characterState.copyWith(clearWildShape: true)
                  : s.characterState.copyWith(
                      activeConditions: {'Incapacitated'},
                    ),
            );
        await t.pumpAndSettle();
      }
      expect(s.formConditions, isNull);
      expect(find.text('Form conditions'), findsNothing);
    });
  }

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets(
      '$rest follows form lifecycle without curing its manual conditions silently',
      (t) async {
        final c = tiger.druid();
        final base = tracked(c, combat: false);
        var s = CharacterSession.fromJson(
          base.toJson()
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
        await helpers.tap(t, find.text('Cancel'));
        expect(s.formConditions!.conditions, {'Blinded'});
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Take $rest'));
        if (rest == 'Long Rest') {
          expect(s.formConditions, isNull);
        } else {
          expect(s.formConditions!.conditions, {'Blinded'});
        }
      },
    );
  }

  testWidgets(
    'turn and combat-end transitions preserve separate form conditions',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Next Turn'));
      await helpers.tap(t, find.text('End Combat'));
      expect(s.formConditions!.conditions, {'Blinded'});
      expect(s.formHitPoints!.current, 4);
      expect(s.characterState.activeConditions, isEmpty);
    },
  );

  testWidgets(
    'Vault editing keeps the form conditions and independent HP together',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'form-conditions-save',
        name: 'Form Conditions Saved',
      );
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: tracked(c)});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Form Conditions Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Form Conditions Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.formConditions!.conditions, {'Blinded'});
      expect(saved.formHitPoints!.current, 4);
      await helpers.tap(t, find.text('Form Conditions Retained'));
      expect(find.text('Form conditions: Blinded'), findsOneWidget);
    },
  );

  testWidgets('unknown or class-gated forms get no invented condition card', (
    t,
  ) async {
    for (final name in ['Table Beast', 'Hawk']) {
      final c = tiger.druid(7);
      var s = beasts.formSession(c, name);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(find.text('Form conditions'), findsNothing);
    }
  });

  testWidgets(
    'stale open dialog cannot edit a reverted form or actor conditions',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
      await open(t);
      mode.onCharacterStateChanged(
        s.characterState.copyWith(clearWildShape: true),
      );
      await t.pumpAndSettle();
      await choose(t, 'Charmed');
      await helpers.tap(t, find.text('Close'));
      expect(s.formConditions, isNull);
      expect(s.characterState.activeConditions, isEmpty);
    },
  );

  testWidgets('condition list and live changes fit narrow large-text phone', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = tracked(c, conditions: {});
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await open(t);
    await t.scrollUntilVisible(
      find.widgetWithText(CheckboxListTile, 'Blinded'),
      120,
      scrollable: find.descendant(
        of: find.byType(ConditionsDialog),
        matching: find.byType(Scrollable),
      ),
    );
    await choose(t, 'Blinded');
    await helpers.tap(t, find.text('Close'));
    expect(s.formConditions!.conditions, {'Blinded'});
    expect(t.takeException(), isNull);
  });
}
