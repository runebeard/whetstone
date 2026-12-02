import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_card_stats.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'form_profile_test.dart' as descriptions;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'wild_shape_fresh_instance_test.dart' as fresh;

const stats = FormCardStats(
  formName: 'Tiger',
  armourClass: 14,
  walkingSpeed: 45,
);
CharacterSession tracked(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      descriptions.tracked(c, combat: combat).toJson()
        ..['formCardStats'] = stats.toJson(),
    );
Finder get edit => find.text('Edit form card AC and speed');
Finder get ac => find.byKey(const ValueKey('form-card-ac'));
Finder get speed => find.byKey(const ValueKey('form-card-speed'));
Finder get save => find.text('Save card values');
Future<void> change(WidgetTester t, String armour, String feet) async {
  await helpers.tap(t, edit);
  await t.enterText(ac, armour);
  await t.enterText(speed, feet);
  await helpers.tap(t, save);
}

void main() {
  test('manual card stats strictly parse integer AC and nonnegative speed', () {
    expect(FormCardStats.fromJson(stats.toJson()).sameValues(stats), isTrue);
    for (final key in ['armourClass', 'walkingSpeed']) {
      for (final value in [
        null,
        '12',
        12.0,
        true,
        -1,
        FormCardStats.limit + 1,
      ]) {
        expect(
          () => FormCardStats.fromJson({...stats.toJson(), key: value}),
          throwsFormatException,
        );
      }
    }
    expect(
      () => FormCardStats.fromJson({...stats.toJson(), 'armourClass': 0}),
      throwsFormatException,
    );
    expect(
      FormCardStats.fromJson({
        ...stats.toJson(),
        'walkingSpeed': 0,
      }).walkingSpeed,
      0,
    );
    expect(
      () => FormCardStats.fromJson({...stats.toJson(), 'formName': ' Tiger'}),
      throwsFormatException,
    );
  });

  for (final combat in [false, true]) {
    testWidgets(
      'manual AC and speed save without owner or reference changes combat=$combat',
      (t) async {
        final c = tiger.druid();
        var s = descriptions.tracked(c, combat: combat);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final owner = s.characterState.toJson();
        final budget = s.usedCombatActions.toSet();
        await change(t, '14', '45');
        expect(
          (s.formCardStats!.armourClass, s.formCardStats!.walkingSpeed),
          (14, 45),
        );
        expect(s.formCardStats!.hasAdditionalMovement, isTrue);
        expect(s.characterState.toJson(), owner);
        expect(s.usedCombatActions, budget);
        expect(s.formProfile!.displayName, 'Lantern');
        expect(s.formHitPoints!.current, 19);
        expect(s.formConditions!.conditions, {'Blinded'});
        expect(dice.requestedSides, isEmpty);
        expect(find.text('Stat-block HP 30 · AC 13'), findsOneWidget);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(
          find.text('Manual form card: AC 14 · Walking speed 45 ft.'),
          findsOneWidget,
        );
        if (combat) {
          expect(
            t
                .widget<CombatModeView>(find.byType(CombatModeView))
                .formArmourClass,
            13,
          );
        }
      },
    );
  }

  testWidgets(
    'legacy default save and canceled drafts leave no override or writes',
    (t) async {
      final c = tiger.druid();
      var s = descriptions.tracked(c);
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final baseline = writes;
      await helpers.tap(t, edit);
      await helpers.tap(t, save);
      expect(s.formCardStats, isNull);
      await helpers.tap(t, edit);
      await t.enterText(ac, '15');
      await helpers.tap(t, find.text('Cancel'));
      expect(s.formCardStats, isNull);
      expect(writes, baseline);
    },
  );

  testWidgets(
    'invalid numbers retain the draft and zero walking speed is allowed',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, edit);
      for (final value in ['', '0', '-1', '12.5', '1e2', '10001']) {
        await t.enterText(ac, value);
        await helpers.tap(t, save);
        expect(save, findsOneWidget);
        expect(s.formCardStats!.armourClass, 14);
      }
      await t.enterText(ac, '15');
      await t.enterText(speed, '0');
      await helpers.tap(t, save);
      expect(s.formCardStats!.walkingSpeed, 0);
      expect(s.characterState.wildShapeForm, 'Tiger');
    },
  );

  testWidgets('card stat edits retain a pending Beast critical', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await change(t, '15', '0');
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
      isTrue,
    );
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets('fresh paid same-form instance clears both card overrides', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await fresh.pick(t, 'Tiger');
    expect(s.formCardStats, isNull);
    expect(s.formProfile, isNull);
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
  });

  testWidgets('stale card stat editor cannot restore a reverted form', (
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
    await t.enterText(ac, '16');
    await helpers.tap(t, save);
    expect(s.formCardStats, isNull);
    expect(s.characterState.wildShapeForm, isNull);
  });

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets('$rest follows the manual card lifecycle', (t) async {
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
      await helpers.tap(t, find.text('Take $rest'));
      expect(s.formCardStats?.armourClass, rest == 'Long Rest' ? null : 14);
    });
  }

  testWidgets(
    'Vault editing preserves manual card stats and descriptive profile',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'card-stats-save',
        name: 'Card Stats Saved',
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
      await t.longPress(find.text('Card Stats Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Card Stats Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.formCardStats!.sameValues(stats), isTrue);
      expect(saved.formProfile!.displayName, 'Lantern');
      await helpers.tap(t, find.text('Card Stats Retained'));
      expect(
        find.text('Manual form card: AC 14 · Walking speed 45 ft.'),
        findsOneWidget,
      );
    },
  );

  test(
    'foreign, expired and class-gated card records do not migrate to another Beast',
    () {
      final c = tiger.druid();
      final s = tracked(c);
      final foreign = CharacterSession.fromJson(
        s.toJson()..['formCardStats'] = {...stats.toJson(), 'formName': 'Hawk'},
      );
      expect(foreign.validFormCardStatsFor(c), isNull);
      final expired = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = {
            ...s.characterState.toJson(),
            'wildShapeTurnsRemaining': 0,
          },
      );
      expect(expired.validFormCardStatsFor(c), isNull);
      expect(s.validFormCardStatsFor(tiger.druid(1)), isNull);
    },
  );

  for (final boundary in ['expiry', 'incapacitated']) {
    testWidgets('$boundary discards the manual card override', (t) async {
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
              s.characterState.copyWith(activeConditions: {'Incapacitated'}),
            );
        await t.pumpAndSettle();
      }
      expect(s.formCardStats, isNull);
      expect(edit, findsNothing);
    });
  }

  testWidgets(
    'turn and encounter end retain zero speed without writes on resave',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      await change(t, '14', '0');
      final baseline = writes;
      await helpers.tap(t, edit);
      await helpers.tap(t, save);
      expect(writes, baseline);
      await helpers.tap(t, find.text('Next Turn'));
      await helpers.tap(t, find.text('End Combat'));
      expect(s.formCardStats!.walkingSpeed, 0);
      expect(s.formCardStats!.armourClass, 14);
    },
  );

  testWidgets('manual card numeric controls fit narrow large-text phone', (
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
    await change(t, '15', '0');
    expect(s.formCardStats!.walkingSpeed, 0);
    expect(t.takeException(), isNull);
  });
}
