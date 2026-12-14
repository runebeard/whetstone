import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'quick_create_test.dart' as quick;

const four = ['Cat', 'Frog', 'Rat', 'Wolf'];
const eight = [...four, 'Riding Horse', 'Spider', 'Weasel', 'Octopus'];
Finder get search => find.byKey(const ValueKey('known-forms-search'));
Finder get save => find.byKey(const ValueKey('save-known-forms'));
Future<void> choose(WidgetTester t, String name) async {
  await t.enterText(search, name);
  await t.pumpAndSettle();
  await t.ensureVisible(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(ListView),
    ),
  );
  await t.pumpAndSettle();
  await t.scrollUntilVisible(
    find.byKey(ValueKey('known-form-$name')),
    140,
    scrollable: find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ),
  );
  expect(
    find.byKey(ValueKey('known-form-$name')),
    findsOneWidget,
    reason: 'Filtered known-form result: $name',
  );
  await helpers.tap(t, find.byKey(ValueKey('known-form-$name')));
}

Future<void> manage(WidgetTester t) async {
  await helpers.tap(t, find.byTooltip('Druid features'));
  await helpers.tap(t, find.text('Manage known forms'));
}

Future<void> show(
  WidgetTester t,
  Character c,
  CharacterSession s,
  void Function(Character) definition,
  void Function(CharacterSession) session, {
  RecordedDice? dice,
}) async {
  await t.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      home: CharacterOverview(
        character: c,
        initialSession: s,
        onCharacterChanged: definition,
        onSessionChanged: session,
        diceRoller: dice ?? RecordedDice([]),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Long Rest optionally replaces exactly one known Wild Shape form',
    (tester) async {
      var character = tiger.druid(2).copyWith(knownWildShapeForms: four);
      var session = CharacterSession.fromCharacter(character);
      await show(
        tester,
        character,
        session,
        (value) => character = value,
        (value) => session = value,
      );
      Future<void> openRest() async {
        await helpers.tap(tester, find.text('Long Rest'));
        await helpers.tap(tester, find.text('Replace a known Wild Shape form'));
      }

      await openRest();
      await helpers.tap(tester, find.text('Cancel'));
      expect(character.knownWildShapeForms, four);
      expect(save, findsNothing);
      await openRest();
      await helpers.tap(tester, find.text('Take Long Rest'));
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await choose(tester, 'Cat');
      await tester.enterText(search, 'Frog');
      await tester.pumpAndSettle();
      final frog = find.byKey(const ValueKey('known-form-Frog'));
      expect(tester.widget<CheckboxListTile>(frog).onChanged, isNull);
      await choose(tester, 'Spider');
      await helpers.tap(tester, save);

      expect(
        Character.fromJson(character.toJson()).knownWildShapeForms,
        unorderedEquals(['Frog', 'Rat', 'Spider', 'Wolf']),
      );
      expect(session.usedCombatActions, isEmpty);
    },
  );

  test(
    'new Quick Create Druids begin managed setup while other classes do not',
    () {
      final c = quick.build(BuiltInClass.druid);
      expect(c.knownWildShapeForms, isEmpty);
      expect(c.copyWith(level: 2).knownWildShapeForms, isEmpty);
      expect(quick.build(BuiltInClass.fighter).knownWildShapeForms, isNull);
    },
  );
  test(
    'known-form capacities and eligibility use Druid class level, normalize names and deduplicate',
    () {
      expect(
        [
          for (final level in [0, 1, 2, 3, 4, 7, 8, 20])
            wildShapeKnownFormLimit(level),
        ],
        [0, 0, 4, 4, 6, 6, 8, 8],
      );
      expect(
        eligibleKnownWildShapeForms([
          ' wolf ',
          'WOLF',
          'Hawk',
          'Giant Hyena',
          '',
          'Approved Beast',
        ], 2),
        ['Approved Beast', 'Wolf'],
      );
      expect(eligibleKnownWildShapeForms(['Hawk', 'Giant Hyena'], 8), [
        'Giant Hyena',
        'Hawk',
      ]);
      expect(eligibleKnownWildShapeForms(['Wolf'], 1), isEmpty);
    },
  );

  test(
    'legacy, empty managed and chosen lists remain distinct through definition and portable round trips',
    () {
      final c = tiger.druid();
      expect(Character.fromJson(c.toJson()).knownWildShapeForms, isNull);
      for (final list in [<String>[], four]) {
        final updated = c.copyWith(knownWildShapeForms: list);
        expect(updated.copyWith(name: 'Renamed').knownWildShapeForms, list);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(
            character: updated,
            session: beasts.formSession(updated, 'Wolf'),
          ).encode(),
        );
        expect(doc.character.knownWildShapeForms, list);
      }
    },
  );

  test(
    'invalid known-form payloads fail clearly rather than discarding choices',
    () {
      final c = tiger.druid();
      for (final invalid in [
        true,
        'Wolf',
        ['Wolf', 1],
        [''],
        ['a' * 61],
        ['Bad\nName'],
        List.filled(65, 'Wolf'),
      ]) {
        expect(
          () =>
              Character.fromJson(c.toJson()..['knownWildShapeForms'] = invalid),
          throwsFormatException,
        );
      }
    },
  );

  testWidgets(
    'initial selection requires exactly four and saving choices alone spends nothing',
    (t) async {
      var c = tiger.druid(2);
      var s = lucky.sessionFor(c, combat: true);
      final before = s.characterState.toJson();
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await manage(t);
      expect(find.text('Choose 4 more · 0/4'), findsOneWidget);
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      for (final name in four) {
        await choose(t, name);
      }
      expect(find.text('All 4 forms selected'), findsOneWidget);
      await t.enterText(search, 'Octopus');
      await t.pumpAndSettle();
      expect(
        t
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('known-form-Octopus')),
            )
            .onChanged,
        isNull,
      );
      await helpers.tap(t, save);
      expect(c.knownWildShapeForms, four);
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.toJson(), before);
    },
  );

  testWidgets(
    'Manage known forms inside the transformation picker saves choices then returns without activating',
    (t) async {
      var c = tiger.druid(2);
      var s = lucky.sessionFor(c, combat: true);
      final uses = s.characterState.resourceValues[wildShapeResourceId];
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await helpers.tap(t, find.text('Manage known forms'));
      for (final name in four) {
        await choose(t, name);
      }
      await helpers.tap(t, save);
      expect(find.text('Choose a Wild Shape form'), findsOneWidget);
      expect(c.knownWildShapeForms, four);
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.characterState.resourceValues[wildShapeResourceId], uses);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.text('Cancel'));
    },
  );

  testWidgets(
    'cancelling edited choices preserves a legacy character and all live costs',
    (t) async {
      var c = tiger.druid(2);
      var s = lucky.sessionFor(c, combat: true);
      final before = s.toJson();
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await manage(t);
      await choose(t, 'Wolf');
      await helpers.tap(t, find.text('Cancel'));
      expect(c.knownWildShapeForms, isNull);
      expect(s.toJson(), before);
    },
  );

  testWidgets(
    'eight-form replacement matches captured full-count/remove-one/add-Hawk flow without affecting active form',
    (t) async {
      var c = tiger.druid().copyWith(knownWildShapeForms: eight);
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Hyena').toJson()
          ..['usedCombatActions'] = ['bonusAction']
          ..['usedBeastDailyAbilities'] = ['beast-daily:Giant Hyena:rampage'],
      );
      final before = s.characterState.toJson();
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await manage(t);
      await t.enterText(search, 'Hawk');
      await t.pumpAndSettle();
      expect(
        t
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('known-form-Hawk')),
            )
            .onChanged,
        isNull,
      );
      await choose(t, 'Riding Horse');
      expect(find.text('Choose 1 more · 7/8'), findsOneWidget);
      await choose(t, 'Hawk');
      await helpers.tap(t, save);
      expect(c.knownWildShapeForms, contains('Hawk'));
      expect(c.knownWildShapeForms, isNot(contains('Riding Horse')));
      expect(c.knownWildShapeForms, hasLength(8));
      expect(s.characterState.toJson(), before);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.usedBeastDailyAbilities, {'beast-daily:Giant Hyena:rampage'});
    },
  );

  testWidgets(
    'managed chooser shows only learned forms and rejects typed-name bypass without costs',
    (t) async {
      var c = tiger.druid(2).copyWith(knownWildShapeForms: four);
      var s = lucky.sessionFor(c, combat: true);
      final uses = s.characterState.resourceValues[wildShapeResourceId];
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      expect(find.text('Wolf'), findsOneWidget);
      expect(find.text('Octopus'), findsNothing);
      await t.enterText(find.byType(TextField), 'Octopus');
      await helpers.tap(t, find.text('Use another known form'));
      expect(
        find.text('Choose one of your saved known forms.'),
        findsOneWidget,
      );
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.characterState.resourceValues[wildShapeResourceId], uses);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField), '  wOlF ');
      await helpers.tap(t, find.text('Use another known form'));
      expect(s.characterState.wildShapeForm, 'Wolf');
      expect(s.characterState.resourceValues[wildShapeResourceId], uses! - 1);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );

  testWidgets(
    'incomplete managed choices open setup and cancel without activation',
    (t) async {
      var c = tiger.druid(2).copyWith(knownWildShapeForms: []);
      var s = lucky.sessionFor(c, combat: true);
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      expect(find.text('Manage known Wild Shape forms'), findsOneWidget);
      await helpers.tap(t, find.text('Cancel'));
      expect(c.knownWildShapeForms, isEmpty);
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.wildShapeForm, isNull);
    },
  );

  testWidgets(
    'level-four expansion retains four choices, fills two new slots and reopens learned chooser without activation',
    (t) async {
      var c = tiger.druid(4).copyWith(knownWildShapeForms: four);
      var s = lucky.sessionFor(c, combat: true);
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      expect(find.text('Choose 2 more · 4/6'), findsOneWidget);
      await choose(t, 'Octopus');
      await choose(t, 'Weasel');
      await helpers.tap(t, save);
      expect(find.text('Choose a Wild Shape form'), findsOneWidget);
      expect(c.knownWildShapeForms, hasLength(6));
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.text('Cancel'));
    },
  );

  testWidgets(
    'multiclass total eight with Druid two still has four slots and excludes Fly and high-CR names',
    (t) async {
      var c = tiger
          .druid(8)
          .copyWith(
            additionalClassLevels: {'Fighter': 6},
            knownWildShapeForms: ['Hawk', 'Giant Hyena', ...four],
          );
      var s = lucky.sessionFor(c, combat: true);
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      expect(find.text('All 4 forms selected'), findsOneWidget);
      await t.enterText(search, 'Hawk');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('known-form-Hawk')), findsNothing);
      expect(find.textContaining('Add table-approved Beast:'), findsNothing);
      await helpers.tap(t, save);
      expect(c.knownWildShapeForms, four);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
    },
  );

  testWidgets(
    'table-approved Beast names can be learned and selected without granting invented statistics',
    (t) async {
      var c = tiger
          .druid(2)
          .copyWith(knownWildShapeForms: ['Cat', 'Frog', 'Rat']);
      var s = lucky.sessionFor(c, combat: true);
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await manage(t);
      await t.enterText(search, 'Table Beast');
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Add table-approved Beast: Table Beast'));
      await helpers.tap(t, save);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await helpers.tap(t, find.text('Table Beast'));
      expect(s.characterState.wildShapeForm, 'Table Beast');
      expect(wildShapeFormNamed('Table Beast'), isNull);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );

  testWidgets(
    'known-form management retains a pending Bite critical and D20 mode',
    (t) async {
      var c = tiger.druid().copyWith(knownWildShapeForms: eight);
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await show(t, c, s, (v) => c = v, (v) => s = v, dice: dice);
      await beasts.attack(t, 'giant-hyena');
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await manage(t);
      await helpers.tap(t, save);
      await beasts.damage(t, 'giant-hyena');
      expect(s.timeline.first.title, 'Giant Hyena Bite Critical Damage: 13');
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'Vault editing and reopening retain known forms and the spent active-form daily limit',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'known-forms-save',
        name: 'Forms Saved',
        knownWildShapeForms: eight,
      );
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await repo.saveSessions({
        c.id: CharacterSession.fromJson(
          beasts.formSession(c, 'Giant Hyena').toJson()
            ..['usedBeastDailyAbilities'] = ['beast-daily:Giant Hyena:rampage'],
        ),
      });
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Forms Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Forms Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      expect(
        (await defs.loadCatalog()).characters[c.id]!.knownWildShapeForms,
        eight,
      );
      expect((await repo.loadSessions())[c.id]!.usedBeastDailyAbilities, {
        'beast-daily:Giant Hyena:rampage',
      });
      await helpers.tap(t, find.text('Forms Retained'));
      await manage(t);
      expect(find.text('All 8 forms selected'), findsOneWidget);
      await helpers.tap(t, find.text('Cancel'));
    },
  );

  testWidgets(
    'known-form search, count and save fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      var c = tiger.druid(2);
      var s = lucky.sessionFor(c, combat: true);
      await show(t, c, s, (v) => c = v, (v) => s = v);
      await manage(t);
      for (final name in four) {
        await choose(t, name);
      }
      await helpers.tap(t, save);
      expect(c.knownWildShapeForms, four);
      expect(t.takeException(), isNull);
    },
  );
}
