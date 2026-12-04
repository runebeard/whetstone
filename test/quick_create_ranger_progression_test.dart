import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/content/ranger_training.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_two_test.dart' as two;
import 'quick_create_level_three_test.dart' as three;

Character ranger(int level, {CharacterOrigin? origin, bool finalize = true}) =>
    level == 2
    ? two.build(BuiltInClass.ranger, origin: origin, finalize: finalize)
    : three.third(BuiltInClass.ranger, origin: origin, finalize: finalize);

Future<void> selectRanger(WidgetTester tester) async {
  await three.top(tester);
  await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
  await helpers.tap(tester, find.text('Ranger').last);
}

void main() {
  for (final level in [2, 3]) {
    test(
      'Ranger $level origins, spells, slots and training are consistent and portable',
      () {
        for (final species in originSpecies.keys) {
          for (final background in originBackgrounds.keys) {
            final o = quickOrigin(
              BuiltInClass.ranger,
              species: species,
              background: background,
            );
            final c = ranger(level, origin: o);
            expect(c.level, level);
            expect(
              c.maxHp,
              10 +
                  (level - 1) * 6 +
                  level *
                      (c.abilityModifierFor(Ability.constitution) +
                          o.hpPerLevel),
            );
            expect(c.subclasses, level == 3 ? {'Ranger': 'Hunter'} : isEmpty);
            final prepared = c.spells
                .where((s) => s.id.startsWith('whetstone:quick:ranger:'))
                .toList();
            expect(prepared.length, level + 1);
            expect(prepared.every((s) => s.prepared && s.level == 1), isTrue);
            expect(prepared.any((s) => s.name == 'Hunter’s Mark'), isFalse);
            expect(c.spells.where((s) => s.name == 'Hunter’s Mark').length, 1);
            expect(
              c.resources
                  .singleWhere((r) => r.id == favoredEnemyResourceId)
                  .maximum,
              2,
            );
            expect(
              c.resources.singleWhere((r) => spellSlotLevel(r) == 1).maximum,
              level == 2 ? 2 : 3,
            );
            final skill = standardSkills.firstWhere(
              (s) => c.proficiencyFor(s) == SkillProficiency.proficient,
            );
            final languages = rangerLanguageOptions
                .where((l) => !c.knownLanguages.contains(l))
                .take(2)
                .toSet();
            final trained = applyRangerTraining(c, 2, {skill.id}, languages);
            expect(trained.proficiencyFor(skill), SkillProficiency.expertise);
            expect(trained.maxHp, c.maxHp);
            expect(trained.origin, c.origin);
            expect(trained.toJson()['resources'], c.toJson()['resources']);
            final restored = PortableCharacterDocument.decode(
              PortableCharacterDocument(
                character: trained,
                session: CharacterSession.fromCharacter(trained),
              ).encode(),
            );
            expect(restored.character.toJson(), trained.toJson());
          }
        }
      },
    );
    testWidgets(
      'Ranger $level detailed handoff retains prepared spells, slots, HP and subclass',
      (tester) async {
        Character? saved;
        final expected = ranger(level);
        await two.open(
          tester,
          CharacterEditor(initialDraft: ranger(level, finalize: false)),
          (v) => saved = v,
        );
        for (var step = 0; step < 8; step++) {
          await helpers.tap(
            tester,
            find.byKey(ValueKey('creator-continue-$step')),
          );
        }
        await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
        expect(saved!.level, level);
        expect(saved!.subclasses, expected.subclasses);
        expect(saved!.maxHp, expected.maxHp);
        expect(saved!.toJson()['spells'], expected.toJson()['spells']);
        expect(saved!.toJson()['resources'], expected.toJson()['resources']);
        expect(saved!.abilityScores, expected.abilityScores);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'Quick Ranger $level exposes existing training and Fighting Style controls',
      (tester) async {
        var c = ranger(level);
        var session = CharacterSession.fromCharacter(c);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: c,
              initialSession: session,
              onCharacterChanged: (v) => c = v,
              onSessionChanged: (v) => session = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        expect(find.text('Ranger · Choose training'), findsOneWidget);
        expect(find.text('Archery · Choose Fighting Style'), findsOneWidget);
        expect(find.text('Druidic Warrior · Choose cantrips'), findsOneWidget);
        expect(
          find.text('Hunter’s Prey · Choose option'),
          level == 3 ? findsOneWidget : findsNothing,
        );
        await helpers.tap(tester, find.text('Ranger · Choose training'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(
          c.features.any((f) => f.id == '${rangerTrainingPrefix}2'),
          isFalse,
        );
        expect(session.usedCombatActions, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Ranger level changes resize spell choices without dropping retained selections',
    (tester) async {
      Character? saved;
      await two.open(tester, const QuickCharacterCreator(), (v) => saved = v);
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Second level',
      );
      await selectRanger(tester);
      await three.level(tester, 2, selected: 'ranger');
      final origin = quickOrigin(BuiltInClass.ranger);
      final initial = quickDefaultSpells(BuiltInClass.ranger, origin, 1, 3);
      final custom = quickSpellOptions(
        BuiltInClass.ranger,
        origin,
        1,
      ).firstWhere((name) => !initial.contains(name));
      final spellField = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            ((w.key! as ValueKey<String>).value).startsWith('quick-spell-0-'),
      );
      await quick.scrollTap(tester, spellField);
      await helpers.tap(tester, find.text(custom).last);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Second level · Level 2 Ranger'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await three.level(tester, 3, selected: 'ranger');
      await three.chooseSubclass(tester, BuiltInClass.ranger);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Subclass: Hunter'), findsOneWidget);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      final expected = ranger(3).copyWith(name: 'Second level', id: saved!.id);
      expect(saved!.level, expected.level);
      expect(saved!.subclasses, expected.subclasses);
      expect(saved!.maxHp, expected.maxHp);
      expect(saved!.toJson()['resources'], expected.toJson()['resources']);
      expect(
        saved!.spells
            .where((s) => s.id.startsWith('whetstone:quick:ranger:'))
            .map((s) => s.name)
            .toList(),
        [custom, ...initial.skip(1), initial.first],
      );
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Ranger preparation rejects missing, duplicate and managed-only selections',
    () {
      final o = quickOrigin(BuiltInClass.ranger);
      Character attempt(List<String> spells) => buildQuickCharacter(
        selected: BuiltInClass.ranger,
        startingLevel: 2,
        origin: o,
        scores: quickScores(BuiltInClass.ranger),
        skills: quickClassSkills(BuiltInClass.ranger, o),
        cantrips: [],
        spells: spells,
        name: 'Invalid',
        id: 'invalid',
      );
      expect(() => attempt(['Cure Wounds', 'Goodberry']), throwsArgumentError);
      expect(
        () => attempt(['Cure Wounds', 'Cure Wounds', 'Goodberry']),
        throwsArgumentError,
      );
      expect(
        () => attempt(['Cure Wounds', 'Goodberry', 'Hunter’s Mark']),
        throwsArgumentError,
      );
    },
  );
  testWidgets(
    'third-level Ranger spell review fits a narrow large-text phone',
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
        'Phone ranger',
      );
      await selectRanger(tester);
      await three.level(tester, 3, selected: 'ranger');
      await three.chooseSubclass(tester, BuiltInClass.ranger);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.text('Phone ranger · Level 3 Ranger'), findsOneWidget);
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      expect(find.byType(CharacterEditor), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
