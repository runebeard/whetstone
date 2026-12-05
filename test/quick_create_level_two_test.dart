import 'dart:math';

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
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;

const classes = [
  BuiltInClass.barbarian,
  BuiltInClass.fighter,
  BuiltInClass.monk,
  BuiltInClass.rogue,
];

Character build(
  BuiltInClass selected, {
  CharacterOrigin? origin,
  int level = 2,
  bool finalize = true,
  int? constitution,
}) {
  final o = origin ?? quickOrigin(selected);
  return buildQuickCharacter(
    selected: selected,
    startingLevel: level,
    origin: o,
    scores: {...quickScores(selected), Ability.constitution: ?constitution},
    skills: quickClassSkills(selected, o),
    cantrips: quickDefaultSpells(selected, o, 0, quickCantripCount(selected)),
    spells: quickDefaultSpells(
      selected,
      o,
      1,
      quickSpellCount(selected, startingLevel: level),
    ),
    name: 'Second level',
    id: 'quick-two',
    finalize: finalize,
  );
}

Future<void> open(
  WidgetTester tester,
  Widget screen,
  void Function(Character?) saved,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => saved(
              await Navigator.push<Character>(
                context,
                MaterialPageRoute(builder: (_) => screen),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await helpers.tap(tester, find.text('Open'));
}

void main() {
  for (final selected in classes) {
    test(
      '${selected.label} level two origins, HP, resources and export round trip',
      () {
        for (final species in originSpecies.keys) {
          for (final background in originBackgrounds.keys) {
            final o = quickOrigin(
              selected,
              species: species,
              background: background,
            );
            final c = build(selected, origin: o);
            final con = c.abilityModifierFor(Ability.constitution);
            expect(c.level, 2);
            expect(
              c.maxHp,
              max(1, selected.hitDie + con) +
                  max(1, selected.hitDie ~/ 2 + 1 + con) +
                  2 * o.hpPerLevel,
            );
            expect(c.currentHp, c.maxHp);
            expect(c.proficiencyBonus, 2);
            expect(
              c.resources.map((r) => r.id).toSet().length,
              c.resources.length,
            );
            for (final r in selected.classResources(2, charismaModifier: 0)) {
              expect(
                c.resources.singleWhere((v) => v.id == r.id).maximum,
                r.maximum,
              );
            }
            final restored = PortableCharacterDocument.decode(
              PortableCharacterDocument(
                character: c,
                session: CharacterSession.fromCharacter(c),
              ).encode(),
            );
            expect(restored.character.toJson(), c.toJson());
            expect(
              restored.session.toJson(),
              CharacterSession.fromCharacter(c).toJson(),
            );
          }
        }
      },
    );
    testWidgets(
      '${selected.label} detailed handoff retains level, HP and new resources',
      (tester) async {
        Character? saved;
        final expected = build(selected);
        await open(
          tester,
          CharacterEditor(initialDraft: build(selected, finalize: false)),
          (v) => saved = v,
        );
        for (var step = 0; step < 8; step++) {
          await helpers.tap(
            tester,
            find.byKey(ValueKey('creator-continue-$step')),
          );
        }
        expect(find.text('Level 2 ${selected.label}'), findsOneWidget);
        await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
        expect(saved!.level, 2);
        expect(saved!.maxHp, expected.maxHp);
        expect(saved!.abilityScores, expected.abilityScores);
        expect(saved!.toJson()['resources'], expected.toJson()['resources']);
        expect(
          saved!.initialInventory.map((i) => i.toJson()).toList(),
          expected.initialInventory.map((i) => i.toJson()).toList(),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  test(
    'unsupported levels and caster levels are rejected without fallback',
    () {
      for (final c in BuiltInClass.values) {
        for (final level in [-1, 0, 19, 20, 21]) {
          expect(() => build(c, level: level), throwsArgumentError);
        }
        if (!quickStartingLevels(c).contains(2)) {
          expect(() => build(c), throwsArgumentError);
        }
        expect(
          build(
            c,
            level: 1,
          ).copyWith(id: 'quick-test', name: 'Test hero').toJson(),
          quick.build(c).toJson(),
        );
      }
    },
  );
  test('minimum HP gains use final CON before origin adjustment', () {
    for (final selected in classes) {
      for (final background in originBackgrounds.keys) {
        final o = quickOrigin(
          selected,
          species: 'dwarf',
          background: background,
        );
        for (final baseCon in [1, 2, 3, 8, 15, 18]) {
          if (baseCon + (o.abilityBonuses[Ability.constitution] ?? 0) > 20) {
            continue;
          }
          final c = build(selected, origin: o, constitution: baseCon);
          final con = c.abilityModifierFor(Ability.constitution);
          expect(
            c.maxHp,
            max(1, selected.hitDie + con) +
                max(1, selected.hitDie ~/ 2 + 1 + con) +
                2 * o.hpPerLevel,
          );
        }
      }
    }
  });
  testWidgets('level picker creates a second-level Fighter from review', (
    tester,
  ) async {
    Character? saved;
    await open(tester, const QuickCharacterCreator(), (v) => saved = v);
    await tester.enterText(
      find.byKey(const ValueKey('quick-name')),
      'Second level',
    );
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('quick-level-fighter')),
    );
    await helpers.tap(tester, find.text('Level 2').last);
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    expect(find.text('Second level · Level 2 Fighter'), findsOneWidget);
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
    expect(
      saved!.toJson(),
      build(BuiltInClass.fighter).copyWith(id: saved!.id).toJson(),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'detailed level two draft recomputes both HP gains after CON editing',
    (tester) async {
      Character? saved;
      await open(
        tester,
        CharacterEditor(
          initialDraft: build(BuiltInClass.monk, finalize: false),
        ),
        (v) => saved = v,
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('creator-continue-0')),
      );
      tester
          .state<ScrollableState>(
            find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .first,
          )
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('ability-constitution')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('ability-constitution')),
        '1',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      for (var step = 1; step < 8; step++) {
        await helpers.tap(
          tester,
          find.byKey(ValueKey('creator-continue-$step')),
        );
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      expect(saved!.level, 2);
      expect(saved!.maxHp, build(BuiltInClass.monk, constitution: 1).maxHp);
      expect(
        saved!.abilityScores,
        build(BuiltInClass.monk, constitution: 1).abilityScores,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'changing to a class without the selected level resets the review',
    (tester) async {
      await open(tester, const QuickCharacterCreator(), (_) {});
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Caster',
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('quick-level-fighter')),
      );
      await helpers.tap(tester, find.text('Level 2').last);
      await tester.drag(find.byType(ListView).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Warlock').last);
      expect(find.text('Quick Create · Level 1'), findsOneWidget);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('quick-level-warlock')),
      );
      expect(find.text('Level 2'), findsNothing);
      await helpers.tap(tester, find.text('Level 1').last);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Caster · Level 1 Warlock'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'level two review remains usable on a narrow phone with large text and cancels freely',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Character? saved;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => saved = await Navigator.push<Character>(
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
      await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Phone');
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-level-fighter')),
      );
      await helpers.tap(tester, find.text('Level 2').last);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Phone · Level 2 Fighter'), findsOneWidget);
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Quick Create · Review'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Quick Create · Level 2'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(saved, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
