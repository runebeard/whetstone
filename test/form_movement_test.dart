import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_card_stats.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'form_card_stats_test.dart' as cards;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'additional_beast_forms_test.dart' as beasts;
import 'wild_shape_fresh_instance_test.dart' as fresh;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get fly => find.byKey(const ValueKey('form-card-flying-speed'));
Finder get swim => find.byKey(const ValueKey('form-card-swimming-speed'));
Future<void> editMovement(
  WidgetTester t,
  String flying,
  String swimming,
) async {
  await helpers.tap(t, cards.edit);
  await t.ensureVisible(fly);
  await t.enterText(fly, flying);
  await t.ensureVisible(swim);
  await t.enterText(swim, swimming);
  await helpers.tap(t, cards.save);
}

CharacterSession tracked(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      cards.tracked(c, combat: combat).toJson()
        ..['formCardStats'] = {
          ...cards.stats.toJson(),
          'flyingSpeed': 10,
          'swimmingSpeed': 15,
        },
    );

void main() {
  test(
    'movement metadata distinguishes legacy omission, cleared and zero values',
    () {
      final legacy = FormCardStats.fromJson(cards.stats.toJson());
      expect(legacy.hasAdditionalMovement, isFalse);
      expect(legacy.toJson().containsKey('flyingSpeed'), isFalse);
      for (final speed in [null, 0, 10, FormCardStats.limit]) {
        final record = FormCardStats.fromJson({
          ...cards.stats.toJson(),
          'flyingSpeed': speed,
          'swimmingSpeed': speed,
        });
        expect(record.hasAdditionalMovement, isTrue);
        expect(record.toJson()['flyingSpeed'], speed);
        expect(
          record.sameValues(FormCardStats.fromJson(record.toJson())),
          isTrue,
        );
      }
      for (final key in ['flyingSpeed', 'swimmingSpeed']) {
        for (final bad in ['10', 10.0, -1, FormCardStats.limit + 1, true]) {
          expect(
            () => FormCardStats.fromJson({
              ...cards.stats.toJson(),
              'flyingSpeed': 10,
              'swimmingSpeed': 15,
              key: bad,
            }),
            throwsFormatException,
          );
        }
      }
      expect(
        () => FormCardStats.fromJson({
          ...cards.stats.toJson(),
          'flyingSpeed': null,
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'all Beast references seed real flight and swim without inventing climb controls',
    () {
      for (final form in suggestedWildShapeForms) {
        final value = FormCardStats.fromReference(form);
        expect(value.formName, form.name);
        expect(value.walkingSpeed, greaterThanOrEqualTo(0));
        expect(
          value.flyingSpeed != null,
          form.speed.contains('fly '),
          reason: form.name,
        );
        expect(
          value.swimmingSpeed != null,
          form.speed.contains('swim '),
          reason: form.name,
        );
      }
      final toad = FormCardStats.fromReference(
        wildShapeFormNamed('Giant Toad')!,
      );
      expect((toad.flyingSpeed, toad.swimmingSpeed), (null, 30));
      final hawk = FormCardStats.fromReference(wildShapeFormNamed('Hawk')!);
      expect(hawk.flyingSpeed, 60);
    },
  );

  testWidgets(
    'legacy AC override inherits swim in its draft without writes on save or cancel',
    (t) async {
      final c = tiger.druid();
      final base = beasts.formSession(c, 'Giant Toad');
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['formCardStats'] = const FormCardStats(
            formName: 'Giant Toad',
            armourClass: 12,
            walkingSpeed: 0,
          ).toJson(),
      );
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final baseline = writes;
      await helpers.tap(t, cards.edit);
      expect(t.widget<TextFormField>(swim).controller!.text, '30');
      expect(t.widget<TextFormField>(fly).controller!.text, '');
      await helpers.tap(t, cards.save);
      expect(writes, baseline);
      expect(s.formCardStats!.hasAdditionalMovement, isFalse);
      await helpers.tap(t, cards.edit);
      await t.enterText(fly, '10');
      await helpers.tap(t, find.text('Cancel'));
      expect(writes, baseline);
    },
  );

  for (final combat in [false, true]) {
    testWidgets(
      'fly/swim values save and portable-reload with independent state combat=$combat',
      (t) async {
        final c = tiger.druid();
        var s = cards.tracked(c, combat: combat);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final owner = s.characterState.toJson();
        final budget = s.usedCombatActions.toSet();
        await editMovement(t, '10', '15');
        expect(
          (s.formCardStats!.flyingSpeed, s.formCardStats!.swimmingSpeed),
          (10, 15),
        );
        expect(s.formCardStats!.armourClass, 14);
        expect(s.formCardStats!.walkingSpeed, 45);
        expect(s.characterState.toJson(), owner);
        expect(s.usedCombatActions, budget);
        expect(s.formProfile!.displayName, 'Lantern');
        expect(s.formHitPoints!.current, 19);
        expect(s.formConditions!.conditions, {'Blinded'});
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(
          find.text('Manual movement: Flying 10 ft. · Swimming 15 ft.'),
          findsOneWidget,
        );
        expect(find.text('Speed 40 ft.'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'optional fields reject invalid values but retain explicit zero and blank clearing',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, cards.edit);
      for (final bad in ['-1', '3.5', '1e2', '10001']) {
        await t.enterText(fly, bad);
        await helpers.tap(t, cards.save);
        expect(cards.save, findsOneWidget);
        expect(s.formCardStats!.flyingSpeed, 10);
      }
      await t.enterText(fly, '0');
      await t.enterText(swim, '');
      await helpers.tap(t, cards.save);
      expect(
        (s.formCardStats!.flyingSpeed, s.formCardStats!.swimmingSpeed),
        (0, null),
      );
      expect(s.characterState.wildShapeForm, 'Tiger');
      await editMovement(t, '', '0');
      expect(
        (s.formCardStats!.flyingSpeed, s.formCardStats!.swimmingSpeed),
        (null, 0),
      );
    },
  );

  testWidgets('manual flight cannot unlock an ineligible flying form', (
    t,
  ) async {
    final c = tiger.druid(7);
    var s = beasts.formSession(c, 'Cat');
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await editMovement(t, '60', '');
    expect(
      wildShapeFormAvailableAt(
        wildShapeFormNamed('Hawk')!,
        c.levelInClass('Druid'),
      ),
      isFalse,
    );
    expect(s.characterState.wildShapeForm, 'Cat');
    expect(
      t.widget<CombatModeView>(find.byType(CombatModeView)).formArmourClass,
      wildShapeFormNamed('Cat')!.armourClass,
    );
    await helpers.tap(t, find.text('Wild Shape'));
    await t.enterText(find.byType(TextField), 'Hawk');
    await t.pumpAndSettle();
    expect(find.widgetWithText(SimpleDialogOption, 'Hawk'), findsNothing);
  });

  testWidgets('movement edits leave pending Tiger critical intact', (t) async {
    final c = tiger.druid();
    var s = cards.tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await editMovement(t, '10', '15');
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
      isTrue,
    );
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets('paid same-form replacement clears manual movement', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await fresh.pick(t, 'Tiger');
    expect(s.formCardStats, isNull);
    expect(s.formHitPoints!.current, 30);
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
  });

  testWidgets('stale movement draft cannot restore an ended form', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
    await helpers.tap(t, cards.edit);
    mode.onCharacterStateChanged(
      s.characterState.copyWith(clearWildShape: true),
    );
    await t.pumpAndSettle();
    await t.enterText(fly, '60');
    await helpers.tap(t, cards.save);
    expect(s.formCardStats, isNull);
    expect(s.characterState.wildShapeForm, isNull);
  });

  testWidgets('older Hawk inherits actual flight until explicitly cleared', (
    t,
  ) async {
    final c = tiger.druid();
    final base = beasts.formSession(c, 'Hawk');
    var s = CharacterSession.fromJson(
      base.toJson()
        ..['formCardStats'] = const FormCardStats(
          formName: 'Hawk',
          armourClass: 12,
          walkingSpeed: 0,
        ).toJson(),
    );
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, cards.edit);
    expect(t.widget<TextFormField>(fly).controller!.text, '60');
    await t.enterText(fly, '');
    await helpers.tap(t, cards.save);
    expect(s.formCardStats!.hasAdditionalMovement, isTrue);
    expect(s.formCardStats!.flyingSpeed, isNull);
    expect(s.formCardStats!.walkingSpeed, 0);
    final doc = PortableCharacterDocument.decode(
      PortableCharacterDocument(character: c, session: s).encode(),
    );
    await lucky.show(t, c, doc.session, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, cards.edit);
    expect(t.widget<TextFormField>(fly).controller!.text, '');
    expect(s.characterState.wildShapeForm, 'Hawk');
  });

  testWidgets(
    'Vault edits retain optional movement and existing descriptions together',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'movement-save',
        name: 'Movement Saved',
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
      await t.longPress(find.text('Movement Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Movement Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(
        (saved.formCardStats!.flyingSpeed, saved.formCardStats!.swimmingSpeed),
        (10, 15),
      );
      expect(saved.formProfile!.displayName, 'Lantern');
      await helpers.tap(t, find.text('Movement Retained'));
      expect(
        find.text('Manual movement: Flying 10 ft. · Swimming 15 ft.'),
        findsOneWidget,
      );
    },
  );

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets('$rest retains or ends optional movement with the form', (
      t,
    ) async {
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
      expect(s.formCardStats?.flyingSpeed, rest == 'Long Rest' ? null : 10);
      expect(s.formCardStats?.swimmingSpeed, rest == 'Long Rest' ? null : 15);
    });
  }

  testWidgets('four movement controls fit a narrow large-text phone', (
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
    await editMovement(t, '0', '15');
    expect(
      (s.formCardStats!.flyingSpeed, s.formCardStats!.swimmingSpeed),
      (0, 15),
    );
    expect(t.takeException(), isNull);
  });
}
