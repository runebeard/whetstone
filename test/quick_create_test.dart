import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/app_settings_repository.dart';
import 'draconic_spell_grants_test.dart' as helpers;

Character build(
  BuiltInClass selected, {
  CharacterOrigin? origin,
  bool finalize = true,
}) {
  final o = origin ?? quickOrigin(selected);
  return buildQuickCharacter(
    selected: selected,
    origin: o,
    scores: quickScores(selected),
    skills: quickClassSkills(selected, o),
    cantrips: quickDefaultSpells(selected, o, 0, quickCantripCount(selected)),
    spells: quickDefaultSpells(selected, o, 1, quickSpellCount(selected)),
    name: 'Test hero',
    id: 'quick-test',
    finalize: finalize,
  );
}

Future<void> scrollTap(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await helpers.tap(tester, finder);
}

void main() {
  test(
    'starter attack and saving-throw cantrips have safe damage metadata',
    () {
      final blast = build(
        BuiltInClass.warlock,
      ).spells.singleWhere((s) => s.name == 'Eldritch Blast');
      expect(blast.damageFormula, '1d10');
      expect(blast.damageType, 'Force');
      expect(blast.deriveAttackModifier, isTrue);
      expect(blast.scaleCantripDamage, isFalse);
      expect(
        build(BuiltInClass.warlock).initiallyPinnedActionKeys,
        contains(blast.actionKey),
      );
      final mockery = build(
        BuiltInClass.bard,
      ).spells.singleWhere((s) => s.name == 'Vicious Mockery');
      expect(mockery.damageFormula, '1d6');
      expect(mockery.savingThrowAbility, Ability.wisdom);
      expect(mockery.damageType, 'Psychic');
      expect(mockery.scaleCantripDamage, isTrue);
    },
  );
  test('Quick Create respects gold-only gear and optional order cantrips', () {
    final normal = quickOrigin(BuiltInClass.fighter);
    final gold = CharacterOrigin.fromJson({
      ...normal.toJson(),
      'classEquipment': 'C',
      'backgroundEquipment': 'B',
    });
    final c = build(BuiltInClass.fighter, origin: gold);
    expect(c.initialInventory.single.name, 'Gold Pieces');
    expect(c.initialInventory.single.quantity, 205);
    expect(c.weapons, isEmpty);
    for (final selected in [BuiltInClass.cleric, BuiltInClass.druid]) {
      final o = quickOrigin(selected);
      final count = quickCantripCount(
        selected,
        divineOrder: DivineOrder.thaumaturge,
        primalOrder: PrimalOrder.magician,
      );
      final c = buildQuickCharacter(
        selected: selected,
        origin: o,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, o),
        cantrips: quickDefaultSpells(selected, o, 0, count),
        spells: quickDefaultSpells(selected, o, 1, 4),
        name: 'Order',
        id: 'order',
        divineOrder: DivineOrder.thaumaturge,
        primalOrder: PrimalOrder.magician,
      );
      expect(
        c.spells
            .where((s) => s.id.startsWith('whetstone:quick:') && s.level == 0)
            .length,
        count,
      );
    }
  });
  testWidgets('Quick Create remains usable at phone width with larger text', (
    tester,
  ) async {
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
      'Small screen',
    );
    await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
    await helpers.tap(tester, find.text('Wizard').last);
    await scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    expect(find.text('Quick Create · Review'), findsOneWidget);
    await scrollTap(tester, find.byKey(const ValueKey('quick-customize')));
    expect(find.byType(CharacterEditor), findsOneWidget);
  });
  testWidgets(
    'Quick Create choices survive validation, vault edit and export',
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
      await scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.byType(QuickCharacterCreator), findsOneWidget);
      expect((await definitions.loadCatalog()).characters, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('quick-name')),
        -350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Nora');
      await scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      final saved = (await definitions.loadCatalog()).characters.values.single;
      expect(saved.name, 'Nora');
      final startingInventory =
          (await sessions.loadSessions())[saved.id]!.inventory;
      expect(startingInventory, isNotEmpty);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Nora'), findsOneWidget);
      expect(find.byTooltip('Quick Create'), findsOneWidget);
      await tester.longPress(find.text('Nora'));
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(
          tester,
          find.byKey(ValueKey('creator-continue-$step')),
        );
      }
      await tester.enterText(
        find.byKey(const ValueKey('character-name')),
        'Nora Vale',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      final updated = (await definitions.loadCatalog()).characters[saved.id]!;
      final updatedSession = (await sessions.loadSessions())[saved.id]!;
      final imported = PortableCharacterDocument.decode(
        PortableCharacterDocument(
          character: updated,
          session: updatedSession,
        ).encode(),
      );
      expect(imported.character.name, 'Nora Vale');
      expect(imported.character.origin!.toJson(), saved.origin!.toJson());
      expect(imported.character.abilityScores, saved.abilityScores);
      expect(imported.character.skillProficiencies, saved.skillProficiencies);
      expect(
        imported.session.inventory.map((item) => item.toJson()),
        startingInventory.map((item) => item.toJson()),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('switching a Lore Bard draft to manual clears its class grants', (
    tester,
  ) async {
    const selected = BuiltInClass.bard;
    const level = 6;
    final origin = quickOrigin(selected);
    final raw = buildQuickCharacter(
      selected: selected,
      origin: origin,
      scores: quickScores(selected),
      skills: quickClassSkills(selected, origin, startingLevel: level),
      cantrips: quickDefaultSpells(selected, origin, 0, 3),
      spells: quickDefaultSpells(
        selected,
        origin,
        1,
        quickSpellCount(selected, startingLevel: level),
        startingLevel: level,
      ),
      discoveredSpells: ['Fire Bolt', 'Counterspell'],
      subclass: selected.basicRulesSubclass,
      startingLevel: level,
      abilityIncreases: [Ability.charisma, Ability.charisma],
      name: 'Manual hero',
      id: 'manual-from-bard',
      finalize: false,
    );
    Character? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await Navigator.push<Character>(
                context,
                MaterialPageRoute(
                  builder: (_) => CharacterEditor(
                    initialDraft: raw,
                    draftAbilityIncreases: const [
                      Ability.charisma,
                      Ability.charisma,
                    ],
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await helpers.tap(tester, find.text('Open'));
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('built-in-class-picker')),
    );
    await tester.scrollUntilVisible(
      find.text('Manual'),
      -150,
      scrollable: find.byType(Scrollable).last,
    );
    await helpers.tap(tester, find.text('Manual').last);
    await helpers.tap(tester, find.byKey(const ValueKey('creator-continue-0')));
    expect(tester.widget<Stepper>(find.byType(Stepper)).currentStep, 0);
    await tester.enterText(
      find.byKey(const ValueKey('character-class')),
      'Warden',
    );
    for (var step = 0; step < 8; step++) {
      await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$step')));
    }
    await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
    expect(result!.characterClass, 'Warden');
    expect(result!.level, 1);
    expect(result!.spells, isEmpty);
    expect(result!.origin, isNull);
    expect(result!.resources, isEmpty);
    expect(result!.subclasses, isEmpty);
  });
  testWidgets(
    'Wizard review can hand off and return without saving a partial character',
    (tester) async {
      Character? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result = await Navigator.push<Character>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const QuickCharacterCreator(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Iris');
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Wizard').last);
      await scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await scrollTap(tester, find.byKey(const ValueKey('quick-customize')));
      expect(find.byType(CharacterEditor), findsOneWidget);
      await helpers.tap(tester, find.byTooltip('Back'));
      expect(find.text('Quick Create · Review'), findsOneWidget);
      expect(result, isNull);
      await scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      expect(result!.characterClass, 'Wizard');
      expect(
        result!.spells
            .where((s) => s.id.startsWith('whetstone:quick:') && s.level == 1)
            .length,
        6,
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final selected in [
    BuiltInClass.bard,
    BuiltInClass.cleric,
    BuiltInClass.druid,
    BuiltInClass.sorcerer,
  ]) {
    testWidgets(
      '${selected.label} draft handoff preserves spell ownership and derives starting pools from final scores',
      (tester) async {
        final raw = build(selected, finalize: false);
        Character? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async =>
                      result = await Navigator.push<Character>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CharacterEditor(initialDraft: raw),
                        ),
                      ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await helpers.tap(tester, find.text('Open'));
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('creator-continue-0')),
        );
        if (selected == BuiltInClass.bard) {
          expect(
            find.byKey(const ValueKey('creator-continue-1')),
            findsOneWidget,
          );
          tester
              .state<ScrollableState>(
                find
                    .byWidgetPredicate(
                      (w) =>
                          w is Scrollable &&
                          w.axisDirection == AxisDirection.down,
                    )
                    .first,
              )
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await scrollTap(
            tester,
            find.byKey(const ValueKey('ability-charisma')),
          );
          await tester.enterText(
            find.byKey(const ValueKey('ability-charisma')),
            '10',
          );
        }
        for (var step = 1; step < 8; step++) {
          await helpers.tap(
            tester,
            find.byKey(ValueKey('creator-continue-$step')),
          );
        }
        await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
        expect(result, isNotNull);
        expect(result!.clericCantripIds, raw.clericCantripIds);
        expect(result!.druidCantripIds, raw.druidCantripIds);
        expect(result!.sorcererSpellIds, raw.sorcererSpellIds);
        expect(
          result!.initiallyPinnedActionKeys,
          raw.initiallyPinnedActionKeys,
        );
        if (selected == BuiltInClass.bard) {
          expect(
            result!.resources
                .singleWhere((r) => r.id == bardicInspirationResourceId)
                .maximum,
            1,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final selected in BuiltInClass.values) {
    test(
      '${selected.label} Quick Create supports every species/background and portable reload',
      () {
        for (final species in originSpecies.keys) {
          for (final background in originBackgrounds.keys) {
            final o = quickOrigin(
              selected,
              species: species,
              background: background,
            );
            expect(
              o.validate(),
              isNull,
              reason: '${selected.label} $species $background',
            );
            final c = build(selected, origin: o);
            expect(c.level, 1);
            expect(
              c.maxHp,
              selected.hitDie +
                  c.abilityModifierFor(Ability.constitution) +
                  o.hpPerLevel,
            );
            expect(c.currentHp, c.maxHp);
            expect(c.savingThrowProficiencies, selected.saves);
            expect(
              c.skillProficiencies.length,
              selected.skillCount + o.skillIds.length,
            );
            expect(
              c.abilityScores.values.every((v) => v >= 1 && v <= 20),
              isTrue,
            );
            final ordinary = c.spells
                .where((s) => s.id.startsWith('whetstone:quick:'))
                .toList();
            expect(
              ordinary.where((s) => s.level == 0).length,
              quickCantripCount(selected),
            );
            expect(
              ordinary.where((s) => s.level == 1).length,
              quickSpellCount(selected),
            );
            expect(ordinary.map((s) => s.name).toSet().length, ordinary.length);
            expect(
              c.resources.map((r) => r.id).toSet().length,
              c.resources.length,
            );
            final reopened = PortableCharacterDocument.decode(
              PortableCharacterDocument(
                character: c,
                session: CharacterSession.fromCharacter(c),
              ).encode(),
            );
            expect(reopened.character.toJson(), c.toJson());
          }
        }
      },
    );
  }
  test(
    'Wizard starts with six book spells, four prepared and distinct origin spells',
    () {
      final c = build(BuiltInClass.wizard);
      final spells = c.spells
          .where((s) => s.level == 1 && s.id.startsWith('whetstone:quick:'))
          .toList();
      expect(spells.length, 6);
      expect(spells.where((s) => s.prepared).length, 4);
      final originNames = c.spells
          .where((s) => s.isOriginGrant)
          .map((s) => s.name)
          .toSet();
      expect(spells.any((s) => originNames.contains(s.name)), isFalse);
    },
  );
  test(
    'raw customization draft does not contain applied origin scores or equipment',
    () {
      final raw = build(BuiltInClass.fighter, finalize: false);
      final finished = build(BuiltInClass.fighter);
      expect(raw.abilityScores, quickScores(BuiltInClass.fighter));
      expect(raw.initialInventory, isEmpty);
      expect(raw.weapons, isEmpty);
      expect(finished.initialInventory, isNotEmpty);
      expect(finished.maxHp, raw.maxHp + 1);
    },
  );
  test(
    'invalid class skill and duplicate spells are rejected before character creation',
    () {
      final selected = BuiltInClass.wizard;
      final o = quickOrigin(selected);
      Character attempt({List<String>? skills, List<String>? spells}) =>
          buildQuickCharacter(
            selected: selected,
            origin: o,
            scores: quickScores(selected),
            skills: skills ?? quickClassSkills(selected, o),
            cantrips: quickDefaultSpells(selected, o, 0, 3),
            spells: spells ?? quickDefaultSpells(selected, o, 1, 6),
            name: 'Test',
            id: 'test',
          );
      expect(
        () => attempt(skills: ['athletics', 'athletics']),
        throwsArgumentError,
      );
      expect(
        () => attempt(spells: List.filled(6, 'Magic Missile')),
        throwsArgumentError,
      );
    },
  );
  testWidgets(
    'Quick Create reviews and creates a complete starter without the detailed wizard',
    (tester) async {
      Character? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result = await Navigator.push<Character>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const QuickCharacterCreator(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Rowan');
      await scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Quick Create · Review'), findsOneWidget);
      expect(result, isNull);
      await scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      expect(result!.name, 'Rowan');
      expect(result!.origin!.speciesId, 'dwarf');
      expect(result!.initialInventory, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'detailed customization of a Quick draft applies origin bonuses exactly once',
    (tester) async {
      final raw = build(BuiltInClass.fighter, finalize: false);
      final expected = build(BuiltInClass.fighter);
      Character? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result = await Navigator.push<Character>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CharacterEditor(initialDraft: raw),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(
          tester,
          find.byKey(ValueKey('creator-continue-$step')),
        );
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      expect(result, isNotNull);
      expect(result!.abilityScores, expected.abilityScores);
      expect(result!.maxHp, expected.maxHp);
      expect(
        result!.initialInventory.map((i) => i.toJson()).toList(),
        expected.initialInventory.map((i) => i.toJson()).toList(),
      );
      expect(result!.skillProficiencies, expected.skillProficiencies);
      expect(tester.takeException(), isNull);
    },
  );
}
