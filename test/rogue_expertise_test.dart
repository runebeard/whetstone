import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/feature.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_two_test.dart' as two;
import 'quick_create_level_three_test.dart' as three;

Character rogue({int level = 1}) => seedCharacters.first.copyWith(
  characterClass: 'Rogue',
  level: level,
  features: [],
  subclasses: {},
  resources: const [
    CharacterResource(
      id: 'custom',
      name: 'Test pool',
      maximum: 2,
      initialValue: 2,
      rechargePeriod: RechargePeriod.longRest,
    ),
  ],
  skillProficiencies: {
    for (final id in [
      'arcana',
      'history',
      'investigation',
      'medicine',
      'nature',
      'religion',
    ])
      id: SkillProficiency.proficient,
    'stealth': SkillProficiency.expertise,
  },
);

class Harness {
  Character character;
  late CharacterSession session;
  int writes = 0;
  Harness(this.character) {
    final initial = CharacterSession.fromCharacter(character);
    session = CharacterSession(
      inventory: initial.inventory,
      archivedInventory: initial.archivedInventory,
      isInCombat: false,
      characterState: CharacterState.fromCharacter(character).copyWith(
        currentHp: 12,
        temporaryHp: 8,
        exhaustionLevel: 1,
        resourceValues: {'custom': 0},
      ),
    );
  }
  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          key: UniqueKey(),
          character: character,
          initialSession: session,
          onCharacterChanged: (v) {
            character = v;
            writes++;
          },
          onSessionChanged: (v) => session = v,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Profile'));
  }

  Future<void> open(WidgetTester tester, {String className = 'Rogue'}) async {
    await helpers.tap(
      tester,
      find.text('$className Expertise · Choose skills'),
    );
  }
}

Future<void> pair(WidgetTester tester, String first, String second) async {
  await helpers.tap(tester, find.widgetWithText(CheckboxListTile, first));
  await helpers.tap(tester, find.widgetWithText(CheckboxListTile, second));
  await helpers.tap(tester, find.text('Confirm two Expertise skills'));
}

void main() {
  for (final level in [1, 6]) {
    testWidgets(
      'Rogue $level grants separate pairs, cancels freely and survives portable reload',
      (tester) async {
        final h = Harness(rogue(level: level));
        await h.show(tester);
        final beforeCharacter = h.character.toJson();
        final beforeSession = h.session.toJson();
        final beforeWrites = h.writes;
        await h.open(tester);
        expect(find.widgetWithText(CheckboxListTile, 'Stealth'), findsNothing);
        expect(
          find.widgetWithText(CheckboxListTile, 'Acrobatics'),
          findsNothing,
        );
        await helpers.tap(
          tester,
          find.widgetWithText(CheckboxListTile, 'Arcana'),
        );
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(
                  FilledButton,
                  'Confirm two Expertise skills',
                ),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(
          tester,
          find.widgetWithText(CheckboxListTile, 'History'),
        );
        expect(
          tester
              .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'Investigation'),
              )
              .onChanged,
          isNull,
        );
        await helpers.tap(tester, find.text('Cancel'));
        expect(h.character.toJson(), beforeCharacter);
        expect(h.session.toJson(), beforeSession);
        expect(h.writes, beforeWrites);
        await h.open(tester);
        await pair(tester, 'Arcana', 'History');
        expect(
          h.character.skillProficiencies['arcana'],
          SkillProficiency.expertise,
        );
        expect(
          h.character.skillProficiencies['stealth'],
          SkillProficiency.expertise,
        );
        expect(
          h.character.modifierFor(
            standardSkills.singleWhere((s) => s.id == 'arcana'),
          ),
          h.character.abilityModifierFor(
                standardSkills.singleWhere((s) => s.id == 'arcana').ability,
              ) +
              h.character.proficiencyBonus * 2,
        );
        expect(
          h.character.features
              .where((f) => f.id == 'whetstone:class:rogue-expertise:1')
              .length,
          1,
        );
        final document = PortableCharacterDocument.decode(
          PortableCharacterDocument(
            character: h.character,
            session: h.session,
          ).encode(),
        );
        h.character = document.character;
        h.session = document.session;
        await h.show(tester);
        if (level == 6) {
          await h.open(tester);
          expect(find.widgetWithText(CheckboxListTile, 'Arcana'), findsNothing);
          expect(
            find.widgetWithText(CheckboxListTile, 'History'),
            findsNothing,
          );
          await pair(tester, 'Medicine', 'Nature');
          expect(
            h.character.features
                .where((f) => f.id == 'whetstone:class:rogue-expertise:6')
                .length,
            1,
          );
        }
        expect(find.text('Rogue Expertise · Choose skills'), findsNothing);
        expect(h.session.characterState.currentHp, 12);
        expect(h.session.characterState.temporaryHp, 8);
        expect(h.session.characterState.exhaustionLevel, 1);
        expect(h.session.characterState.resourceValues['custom'], 0);
        expect(h.session.usedCombatActions, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('one remaining proficient skill cannot spend a training grant', (
    tester,
  ) async {
    final h = Harness(
      rogue().copyWith(
        skillProficiencies: {
          'arcana': SkillProficiency.proficient,
          'history': SkillProficiency.expertise,
        },
      ),
    );
    await h.show(tester);
    final before = h.character.toJson();
    await h.open(tester);
    expect(
      find.text(
        'Two eligible proficient skills are required. Review your skill proficiencies first.',
      ),
      findsOneWidget,
    );
    await helpers.tap(tester, find.widgetWithText(CheckboxListTile, 'Arcana'));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm two Expertise skills'),
          )
          .onPressed,
      isNull,
    );
    await helpers.tap(tester, find.text('Cancel'));
    expect(h.character.toJson(), before);
    expect(tester.takeException(), isNull);
  });
  for (final rogueLevels in [1, 6]) {
    testWidgets(
      'multiclass Rogue $rogueLevels uses class level, not total level',
      (tester) async {
        final h = Harness(
          rogue(level: 20).copyWith(
            characterClass: 'Fighter',
            additionalClassLevels: {'Rogue': rogueLevels},
            features: const [
              Feature(
                id: 'whetstone:class:rogue-expertise:1',
                name: 'Prior Rogue Expertise',
                summary: 'Already applied.',
              ),
            ],
          ),
        );
        await h.show(tester);
        if (rogueLevels == 1) {
          expect(find.text('Rogue Expertise · Choose skills'), findsNothing);
        } else {
          await h.open(tester);
          expect(find.text('Rogue Expertise · Level 6'), findsOneWidget);
          await pair(tester, 'Arcana', 'History');
          expect(find.text('Rogue Expertise · Choose skills'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('a high-level non-Rogue has no Rogue Expertise choice', (
    tester,
  ) async {
    final h = Harness(rogue(level: 20).copyWith(characterClass: 'Fighter'));
    await h.show(tester);
    expect(find.text('Rogue Expertise · Choose skills'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Bard and Rogue milestones have independent grant identities', (
    tester,
  ) async {
    final h = Harness(
      rogue(
        level: 3,
      ).copyWith(characterClass: 'Bard', additionalClassLevels: {'Rogue': 1}),
    );
    await h.show(tester);
    await h.open(tester);
    await pair(tester, 'Arcana', 'History');
    expect(find.text('Rogue Expertise · Choose skills'), findsNothing);
    await h.open(tester, className: 'Bard');
    expect(find.widgetWithText(CheckboxListTile, 'Arcana'), findsNothing);
    await pair(tester, 'Investigation', 'Medicine');
    expect(h.character.features.map((f) => f.id).toSet(), {
      'whetstone:class:rogue-expertise:1',
      'whetstone:class:bard-expertise:2',
    });
    expect(tester.takeException(), isNull);
  });
  for (final level in [1, 3]) {
    testWidgets(
      'Quick-created Rogue $level can choose Expertise in origin-granted skills',
      (tester) async {
        final h = Harness(
          level == 1
              ? two.build(BuiltInClass.rogue, level: 1)
              : three.third(BuiltInClass.rogue),
        );
        await h.show(tester);
        final originSkills = h.character.origin!.skillIds;
        final chosen = standardSkills
            .where((s) => originSkills.contains(s.id))
            .take(2)
            .toList();
        expect(chosen.length, 2);
        await h.open(tester);
        await pair(tester, chosen[0].name, chosen[1].name);
        expect(
          h.character.skillProficiencies[chosen[0].id],
          SkillProficiency.expertise,
        );
        expect(h.character.origin, isNotNull);
        expect(
          h.character.subclasses,
          level == 3 ? {'Rogue': 'Thief'} : isEmpty,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Vault save, reload and detailed editing retain Rogue Expertise and live state',
    (tester) async {
      final h = Harness(rogue());
      final definitions = InMemoryCharacterDefinitionRepository();
      final sessions = InMemoryCharacterSessionRepository();
      await definitions.saveCatalog(
        CharacterDefinitionCatalog(characters: {h.character.id: h.character}),
      );
      await sessions.saveSessions({h.character.id: h.session});
      Widget app() => WhetstoneApp(
        key: UniqueKey(),
        repository: sessions,
        definitionRepository: definitions,
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text(h.character.name));
      await helpers.tap(tester, find.text('Profile'));
      await h.open(tester);
      await pair(tester, 'Arcana', 'History');
      await helpers.tap(tester, find.text('Thieves’ Cant · Choose language'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Sylvan'),
      );
      final saved =
          (await definitions.loadCatalog()).characters[h.character.id]!;
      expect(saved.skillProficiencies['arcana'], SkillProficiency.expertise);
      expect(
        saved.features
            .where((f) => f.id == 'whetstone:class:rogue-expertise:1')
            .length,
        1,
      );
      expect(saved.additionalLanguages, contains('Sylvan'));
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.longPress(find.text(h.character.name));
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(
          tester,
          find.byKey(ValueKey('creator-continue-$step')),
        );
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      final edited =
          (await definitions.loadCatalog()).characters[h.character.id]!;
      expect(edited.skillProficiencies, saved.skillProficiencies);
      expect(edited.additionalLanguages, saved.additionalLanguages);
      expect(
        edited.features.map((f) => f.id),
        contains('whetstone:class:rogue-expertise:1'),
      );
      final live = (await sessions.loadSessions())[h.character.id]!;
      expect(live.characterState.currentHp, 12);
      expect(live.characterState.temporaryHp, 8);
      expect(live.characterState.exhaustionLevel, 1);
      expect(live.characterState.resourceValues['custom'], 0);
      await helpers.tap(tester, find.text(h.character.name));
      await helpers.tap(tester, find.text('Profile'));
      expect(find.text('Rogue Expertise · Choose skills'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Rogue Expertise choice scrolls at narrow width and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = Harness(rogue());
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: CharacterOverview(
          character: h.character,
          initialSession: h.session,
          onCharacterChanged: (v) => h.character = v,
          onSessionChanged: (v) => h.session = v,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Profile'));
    await h.open(tester);
    await pair(tester, 'Arcana', 'History');
    expect(
      h.character.features.any(
        (f) => f.id == 'whetstone:class:rogue-expertise:1',
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}
