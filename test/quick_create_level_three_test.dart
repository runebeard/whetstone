import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/app_settings_repository.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_two_test.dart' as two;

Character third(
  BuiltInClass c, {
  CharacterOrigin? origin,
  bool finalize = true,
  String? subclass,
  int level = 3,
}) {
  final o = origin ?? quickOrigin(c);
  return buildQuickCharacter(
    selected: c,
    origin: o,
    startingLevel: level,
    subclass: subclass ?? c.basicRulesSubclass,
    scores: quickScores(c),
    skills: quickClassSkills(c, o),
    cantrips: quickDefaultSpells(c, o, 0, quickCantripCount(c)),
    spells: quickDefaultSpells(
      c,
      o,
      1,
      quickSpellCount(c, startingLevel: level),
    ),
    name: 'Third level',
    id: 'quick-three',
    finalize: finalize,
  );
}

Future<void> top(WidgetTester tester) async {
  tester
      .state<ScrollableState>(
        find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      )
      .position
      .jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> level(
  WidgetTester tester,
  int value, {
  String selected = 'fighter',
}) async {
  await top(tester);
  await quick.scrollTap(tester, find.byKey(ValueKey('quick-level-$selected')));
  await helpers.tap(tester, find.text('Level $value').last);
}

Future<void> chooseSubclass(WidgetTester tester, BuiltInClass selected) async {
  await top(tester);
  await quick.scrollTap(
    tester,
    find.byKey(ValueKey('quick-subclass-${selected.name}')),
  );
  await helpers.tap(tester, find.text(selected.basicRulesSubclass).last);
}

void main() {
  for (final c in two.classes) {
    test(
      '${c.label} third-level origin and subclass progression survives export',
      () {
        for (final species in originSpecies.keys) {
          for (final background in originBackgrounds.keys) {
            final o = quickOrigin(c, species: species, background: background);
            final character = third(c, origin: o);
            expect(character.level, 3);
            expect(character.subclasses, {c.label: c.basicRulesSubclass});
            expect(
              character.maxHp,
              two.build(c, origin: o).maxHp +
                  c.hitDie ~/ 2 +
                  1 +
                  character.abilityModifierFor(Ability.constitution) +
                  o.hpPerLevel,
            );
            expect(character.currentHp, character.maxHp);
            expect(character.proficiencyBonus, 2);
            for (final pool in c.classResources(
              3,
              charismaModifier: 0,
              subclass: c.basicRulesSubclass,
            )) {
              expect(
                character.resources.singleWhere((r) => r.id == pool.id).maximum,
                pool.maximum,
              );
            }
            final restored = PortableCharacterDocument.decode(
              PortableCharacterDocument(
                character: character,
                session: CharacterSession.fromCharacter(character),
              ).encode(),
            );
            expect(restored.character.toJson(), character.toJson());
          }
        }
      },
    );
    testWidgets(
      '${c.label} third-level detailed draft retains subclass and HP',
      (tester) async {
        Character? saved;
        final expected = third(c);
        await two.open(
          tester,
          CharacterEditor(initialDraft: third(c, finalize: false)),
          (v) => saved = v,
        );
        for (var step = 0; step < 8; step++) {
          await helpers.tap(
            tester,
            find.byKey(ValueKey('creator-continue-$step')),
          );
        }
        await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
        expect(saved!.level, 3);
        expect(saved!.subclasses, expected.subclasses);
        expect(saved!.maxHp, expected.maxHp);
        expect(saved!.abilityScores, expected.abilityScores);
        expect(saved!.toJson()['resources'], expected.toJson()['resources']);
        expect(
          saved!.toJson()['initialInventory'],
          expected.toJson()['initialInventory'],
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  test(
    'third-level subclasses are class-gated and unavailable below level three',
    () {
      for (final c in BuiltInClass.values) {
        if (!quickStartingLevels(c).contains(3)) {
          expect(() => third(c), throwsArgumentError);
        } else {
          expect(
            () => third(c, subclass: 'Wrong subclass'),
            throwsArgumentError,
          );
          for (final level in [1, 2]) {
            expect(() => third(c, level: level), throwsArgumentError);
          }
          final o = quickOrigin(c);
          expect(
            () => buildQuickCharacter(
              selected: c,
              origin: o,
              startingLevel: 3,
              scores: quickScores(c),
              skills: quickClassSkills(c, o),
              cantrips: [],
              spells: [],
              name: 'Missing subclass',
              id: 'missing',
            ),
            throwsArgumentError,
          );
        }
      }
      expect(third(BuiltInClass.fighter).weaponCriticalThreshold, 19);
      expect(two.build(BuiltInClass.fighter).weaponCriticalThreshold, 20);
      expect(
        third(
          BuiltInClass.barbarian,
        ).resources.singleWhere((r) => r.id == rageResourceId).maximum,
        3,
      );
    },
  );
  testWidgets(
    'review requires an explicit subclass and records it on creation',
    (tester) async {
      Character? saved;
      await two.open(tester, const QuickCharacterCreator(), (v) => saved = v);
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Third level',
      );
      await level(tester, 3);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Quick Create · Review'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await chooseSubclass(tester, BuiltInClass.fighter);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Third level · Level 3 Fighter'), findsOneWidget);
      expect(find.text('Subclass: Champion'), findsOneWidget);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      expect(
        saved!.toJson(),
        third(BuiltInClass.fighter).copyWith(id: saved!.id).toJson(),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('changing martial class cannot retain the previous subclass', (
    tester,
  ) async {
    await two.open(tester, const QuickCharacterCreator(), (_) {});
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Monk');
    await level(tester, 3);
    await chooseSubclass(tester, BuiltInClass.fighter);
    await top(tester);
    await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
    await helpers.tap(tester, find.text('Monk').last);
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    expect(find.text('Quick Create · Review'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await chooseSubclass(tester, BuiltInClass.monk);
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    expect(find.text('Subclass: Warrior of the Open Hand'), findsOneWidget);
    expect(find.text('Subclass: Champion'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'lowering starting level removes the subclass and requires a fresh choice on return',
    (tester) async {
      await two.open(tester, const QuickCharacterCreator(), (_) {});
      await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Lower');
      await level(tester, 3);
      await chooseSubclass(tester, BuiltInClass.fighter);
      await level(tester, 2);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Lower · Level 2 Fighter'), findsOneWidget);
      expect(find.text('Subclass: Champion'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await level(tester, 3);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Quick Create · Review'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'third-level Champion persists through the real vault save and reload',
    (tester) async {
      final definitions = InMemoryCharacterDefinitionRepository();
      final sessions = InMemoryCharacterSessionRepository();
      final settings = InMemoryAppSettingsRepository();
      Widget app() => WhetstoneApp(
        key: UniqueKey(),
        repository: sessions,
        definitionRepository: definitions,
        settingsRepository: settings,
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('first-launch-quick-create')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Vault Champion',
      );
      await level(tester, 3);
      await chooseSubclass(tester, BuiltInClass.fighter);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      final saved = (await definitions.loadCatalog()).characters.values.single;
      expect(saved.level, 3);
      expect(saved.subclasses, {'Fighter': 'Champion'});
      expect(saved.maxHp, third(BuiltInClass.fighter).maxHp);
      expect((await sessions.loadSessions())[saved.id]!.inventory, isNotEmpty);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Vault Champion'), findsOneWidget);
      expect(
        (await definitions.loadCatalog()).characters.values.single.toJson(),
        saved.toJson(),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'long subclass label and third-level review fit a narrow large-text phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: const QuickCharacterCreator(),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Phone monk',
      );
      await top(tester);
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Monk').last);
      await level(tester, 3, selected: 'monk');
      await chooseSubclass(tester, BuiltInClass.monk);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Phone monk · Level 3 Monk'), findsOneWidget);
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Quick Create · Review'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
