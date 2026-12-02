import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_hit_points.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'wild_shape_fresh_instance_test.dart' as fresh;

CharacterSession tracked(
  Character c, {
  String form = 'Tiger',
  int current = 19,
  int maximum = 30,
  bool combat = true,
}) => CharacterSession.fromJson(
  beasts.formSession(c, form).toJson()
    ..['isInCombat'] = combat
    ..['formHitPoints'] = FormHitPoints(
      formName: form,
      maximum: maximum,
      current: current,
    ).toJson(),
);

Finder get lose => find.byTooltip('Lose 1 form HP');
Finder get restore => find.byTooltip('Restore 1 form HP');

void main() {
  testWidgets(
    'turn and encounter boundaries preserve manually damaged form HP',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c, current: 4);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.formHitPoints!.current, 4);
      await helpers.tap(t, find.text('End Combat'));
      expect(s.isInCombat, isFalse);
      expect(s.formHitPoints!.current, 4);
      expect(find.text('Form HP 4/30'), findsOneWidget);
    },
  );

  testWidgets(
    'manual form HP does not refill a daily ability or refund spent budgets',
    (t) async {
      final c = tiger.druid();
      const key = 'beast-daily:Giant Hyena:rampage';
      var s = CharacterSession.fromJson(
        tracked(c, form: 'Giant Hyena', maximum: 45).toJson()
          ..['usedCombatActions'] = ['action', 'bonusAction', 'reaction']
          ..['usedBeastDailyAbilities'] = [key],
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final owner = s.characterState.toJson();
      await helpers.tap(t, lose);
      await helpers.tap(t, restore);
      expect(s.usedBeastDailyAbilities, {key});
      expect(s.usedCombatActions, CombatActionCost.values.toSet());
      expect(s.characterState.toJson(), owner);
      expect(dice.requestedSides, isEmpty);
    },
  );

  test('form HP clamps independently and survives strict round trips', () {
    const hp = FormHitPoints(formName: 'Tiger', maximum: 30, current: 19);
    expect(hp.adjust(-50).current, 0);
    expect(hp.adjust(50).current, 30);
    expect(FormHitPoints.fromJson(hp.toJson()).toJson(), hp.toJson());
    for (final invalid in [
      true,
      [],
      {},
      {...hp.toJson(), 'formName': ''},
      {...hp.toJson(), 'maximum': 0},
      {...hp.toJson(), 'maximum': 1000001},
      {...hp.toJson(), 'current': -1},
      {...hp.toJson(), 'current': 31},
      {...hp.toJson(), 'current': 1.5},
      {...hp.toJson(), 'maximum': '30'},
    ]) {
      expect(() => FormHitPoints.fromJson(invalid), throwsFormatException);
    }
  });

  for (final (name, file) in [
    ('Hawk', 'original-druid8-hawk.character.json'),
    ('Tiger', 'original-quick-druid8-tiger.character.json'),
  ]) {
    test('$name original export retains a separate form at zero HP', () {
      final original = jsonDecode(
        File('recovery/beta5-reference/$file').readAsStringSync(),
      );
      final creature =
          (original['session']['controlledCreatures'] as List).single;
      expect(creature['dismissAtZeroHp'], isFalse);
      final c = tiger.druid();
      final s = tracked(
        c,
        form: name,
        maximum: creature['maximumHp'] as int,
        current: 0,
      );
      expect(s.validFormHitPointsFor(c)!.current, 0);
      expect(s.characterState.wildShapeForm, name);
      expect(s.characterState.currentHp, 12);
    });
  }

  test(
    'foreign, expired, class-gated and incapacitated form HP is rejected rather than reassigned',
    () {
      final c = tiger.druid();
      final base = tracked(c);
      for (final raw in [
        base.toJson()
          ..['formHitPoints'] = const FormHitPoints(
            formName: 'Wolf',
            maximum: 11,
            current: 4,
          ).toJson(),
        base.toJson()
          ..['characterState'] = (base.characterState.toJson()
            ..['wildShapeTurnsRemaining'] = 0),
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(activeConditions: {'Incapacitated'})
              .toJson(),
      ]) {
        expect(CharacterSession.fromJson(raw).validFormHitPointsFor(c), isNull);
      }
      expect(
        tracked(
          c,
          form: 'Hawk',
          maximum: 7,
          current: 4,
        ).validFormHitPointsFor(tiger.druid(7)),
        isNull,
      );
      expect(
        base.validFormHitPointsFor(c.copyWith(characterClass: 'Fighter')),
        isNull,
      );
    },
  );

  for (final combat in [false, true]) {
    testWidgets(
      'form HP steps at combat=$combat preserve character HP, resources, costs and reload',
      (t) async {
        final c = tiger.druid();
        var s = tracked(c, combat: combat, current: 1);
        if (combat) {
          s = CharacterSession.fromJson(
            s.toJson()..['usedCombatActions'] = ['action', 'reaction'],
          );
        }
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final before = s.characterState.toJson();
        final costs = s.usedCombatActions.toSet();
        await helpers.tap(t, lose);
        expect(s.formHitPoints!.current, 0);
        expect(s.characterState.wildShapeForm, 'Tiger');
        expect(
          t
              .widget<IconButton>(
                find.ancestor(of: lose, matching: find.byType(IconButton)),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(t, restore);
        expect(s.formHitPoints!.current, 1);
        expect(s.characterState.toJson(), before);
        expect(s.usedCombatActions, costs);
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, doc.character, doc.session, dice, (v) => s = v);
        expect(find.text('Form HP 1/30'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'full form HP disables restoration while ordinary character damage does not damage its card',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c, current: 30);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(
        t
            .widget<IconButton>(
              find.ancestor(of: restore, matching: find.byType(IconButton)),
            )
            .onPressed,
        isNull,
      );
      final view = t.widget<CombatModeView>(find.byType(CombatModeView));
      view.onCharacterStateChanged(s.characterState.takeDamage(10));
      await t.pumpAndSettle();
      expect(
        (s.characterState.currentHp, s.characterState.temporaryHp),
        (10, 0),
      );
      expect(s.formHitPoints!.current, 30);
    },
  );

  testWidgets(
    'legacy tracking cancels freely and validates an explicit current HP before saving',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Tiger');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final before = s.toJson();
      await helpers.tap(t, find.text('Track form HP'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.toJson(), before);
      await helpers.tap(t, find.text('Track form HP'));
      for (final invalid in ['31', '-1', 'abc', '1.5', '']) {
        await t.enterText(
          find.byKey(const ValueKey('form-hp-current')),
          invalid,
        );
        await t.pump();
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Track HP'),
              )
              .onPressed,
          isNull,
        );
      }
      await t.enterText(find.byKey(const ValueKey('form-hp-current')), '7');
      await helpers.tap(t, find.text('Track HP'));
      expect((s.formHitPoints!.current, s.formHitPoints!.maximum), (7, 30));
      expect(s.characterState.toJson(), before['characterState']);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.requestedSides, isEmpty);
    },
  );

  for (final previous in [false, true]) {
    testWidgets(
      'paid Tiger transformation from existing=$previous initializes a fresh full HP card',
      (t) async {
        final c = tiger.druid();
        var s = previous
            ? tracked(c, current: 4)
            : lucky.sessionFor(c, combat: true);
        final uses = s.characterState.resourceValues[wildShapeResourceId]!;
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await fresh.pick(t, 'Tiger');
        expect(
          (
            s.formHitPoints!.formName,
            s.formHitPoints!.current,
            s.formHitPoints!.maximum,
          ),
          ('Tiger', 30, 30),
        );
        expect(s.characterState.resourceValues[wildShapeResourceId], uses - 1);
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      },
    );
  }

  testWidgets('cancelling a replacement preserves the old damaged form HP', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c, current: 4);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final before = s.toJson();
    await helpers.tap(t, find.text('Wild Shape'));
    await helpers.tap(t, find.text('Cancel'));
    expect(s.toJson(), before);
  });

  for (final boundary in ['revert', 'incapacitated', 'expiry']) {
    testWidgets(
      '$boundary clears form HP instead of leaking to the next instance',
      (t) async {
        final c = tiger.druid();
        var s = tracked(c, current: 4);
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
        expect(s.formHitPoints, isNull);
        expect(lose, findsNothing);
      },
    );
  }

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets(
      '$rest follows the form lifecycle without silently healing its card',
      (t) async {
        final c = tiger.druid();
        final base = tracked(c, combat: false, current: 4);
        var s = CharacterSession.fromJson(
          base.toJson()
            ..['characterState'] = base.characterState
                .copyWith(
                  resourceValues: {
                    ...base.characterState.resourceValues,
                    wildShapeResourceId: 0,
                  },
                )
                .toJson(),
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Cancel'));
        expect(s.formHitPoints!.current, 4);
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Take $rest'));
        if (rest == 'Long Rest') {
          expect(s.formHitPoints, isNull);
          expect(s.characterState.wildShapeForm, isNull);
        } else {
          expect(s.formHitPoints!.current, 4);
        }
      },
    );
  }

  testWidgets('form HP changes preserve a pending Tiger critical damage roll', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await helpers.tap(t, lose);
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any(
        (event) => event.title == 'Tiger Rend Critical Damage: 17',
      ),
      isTrue,
    );
    expect(s.formHitPoints!.current, 18);
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets('Vault editing retains damaged form HP and reopens its card', (
    t,
  ) async {
    final c = tiger.druid().copyWith(id: 'form-hp-save', name: 'Form HP Saved');
    final repo = InMemoryCharacterSessionRepository();
    final defs = InMemoryCharacterDefinitionRepository();
    await repo.saveSessions({c.id: tracked(c, current: 4)});
    await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
    await t.pumpWidget(
      WhetstoneApp(
        repository: repo,
        definitionRepository: defs,
        diceRoller: RecordedDice([]),
      ),
    );
    await t.pumpAndSettle();
    await t.longPress(find.text('Form HP Saved'));
    await t.pumpAndSettle();
    await helpers.tap(t, find.text('Edit Character'));
    for (var step = 0; step < 8; step++) {
      await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
    }
    await t.enterText(
      find.byKey(const ValueKey('character-name')),
      'Form HP Retained',
    );
    await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
    expect((await repo.loadSessions())[c.id]!.formHitPoints!.current, 4);
    await helpers.tap(t, find.text('Form HP Retained'));
    expect(find.text('Form HP 4/30'), findsOneWidget);
    await helpers.tap(t, restore);
    expect((await repo.loadSessions())[c.id]!.formHitPoints!.current, 5);
  });

  testWidgets('form HP controls and legacy setup fit narrow large-text phone', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = beasts.formSession(c, 'Tiger');
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, find.text('Track form HP'));
    await t.enterText(find.byKey(const ValueKey('form-hp-current')), '0');
    await helpers.tap(t, find.text('Track HP'));
    await helpers.tap(t, restore);
    expect(s.formHitPoints!.current, 1);
    expect(t.takeException(), isNull);
  });
}
