import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/models/epic_boon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_level_three_test.dart' as levels;
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';

Character buildSuggestion(BuiltInClass selected, int level) {
  final p = quickSuggestions[selected]!;
  final o = p.originFor(selected);

  final book = quickDefaultSpells(
    selected,
    o,
    1,
    quickSpellCount(selected, startingLevel: level),
    startingLevel: level,
  );
  final cantrips = quickDefaultSpells(
    selected,
    o,
    0,
    quickCantripCount(selected, startingLevel: level),
    startingLevel: level,
  );
  return buildQuickCharacter(
    selected: selected,
    origin: o,
    scores: p.baseScores,
    skills: p.skills,
    cantrips: cantrips,
    discoveredSpells: p.suggestedDiscoveries(
      selected,
      level,
      o,
      cantrips,
      book,
    ),
    spells: book,
    name: 'Preview',
    id: 'sample',
    startingLevel: level,
    subclass: level >= 3 ? selected.basicRulesSubclass : null,
    abilityIncreases: p.suggestedIncreases(selected, level, o),
    savantSpells: p.suggestedSavantSpells(selected, level, o, book),
  );
}

void main() {
  for (final (selected, level) in [
    (BuiltInClass.barbarian, 6),
    (BuiltInClass.bard, 10),
    (BuiltInClass.cleric, 14),
    (BuiltInClass.druid, 8),
    (BuiltInClass.fighter, 20),
    (BuiltInClass.monk, 20),
    (BuiltInClass.paladin, 7),
    (BuiltInClass.ranger, 11),
    (BuiltInClass.rogue, 10),
    (BuiltInClass.sorcerer, 13),
    (BuiltInClass.warlock, 16),
    (BuiltInClass.wizard, 20),
  ]) {
    testWidgets(
      'Apply and save a suggested level $level ${selected.label} through the form',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(900, 1850);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        Character? saved;
        await routes.open(
          tester,
          const QuickCharacterCreator(),
          (hero) => saved = hero,
        );
        await tester.enterText(
          find.byKey(const ValueKey('quick-name')),
          'River',
        );
        if (selected != BuiltInClass.fighter) {
          await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
          await helpers.tap(tester, find.text(selected.label).last);
        }
        await levels.level(tester, level, selected: selected.name);
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-${selected.name}-suggestion')),
        );
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-review')),
        );
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-create')),
        );
        final expected = buildSuggestion(selected, level);
        expect(saved!.level, level);
        expect(saved!.name, 'River');
        expect(saved!.subclasses, expected.subclasses);
        expect(saved!.abilityScores, expected.abilityScores);
        expect(saved!.maxHp, expected.maxHp);
        expect(
          saved!.spells.map((s) => s.id),
          expected.spells.map((s) => s.id),
        );
        expect(saved!.epicBoon, isNull);
      },
    );
  }
  testWidgets('Level 19 can change, defer and commit a single Epic Boon', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(950, 1850);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    Character? saved;
    await routes.open(
      tester,
      const QuickCharacterCreator(),
      (hero) => saved = hero,
    );
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Cairn');
    await levels.level(tester, 19);
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-fighter-suggestion')),
    );
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    final boon = find.byKey(const ValueKey('quick-boon'));
    await quick.scrollTap(tester, boon);
    expect(find.text('Boon of Spell Recall'), findsNothing);
    await helpers.tap(tester, find.text('Boon of Combat Prowess'));
    await helpers.tap(tester, find.text('Strength · 20 → 21'));
    expect(find.text('Boon of Combat Prowess · Strength +1'), findsOneWidget);
    await helpers.tap(tester, find.text('Remove Epic Boon'));
    await helpers.tap(tester, boon);
    await helpers.tap(tester, find.text('Boon of Fate'));
    await helpers.tap(tester, find.text('Strength · 20 → 21'));
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
    expect(saved!.epicBoon, EpicBoon.fate);
    expect(saved!.scoreFor(Ability.strength), 21);
    expect(
      saved!.resources.where(
        (resource) => resource.id == boonOfFateResource.id,
      ),
      hasLength(1),
    );
  });

  for (final selected in BuiltInClass.values) {
    test(
      'Suggestions are legal at every supported starting level: ${selected.label}',
      () {
        for (final level in quickStartingLevels(selected)) {
          final hero = buildSuggestion(selected, level);
          expect(hero.level, level);
          expect(hero.currentHp, hero.maxHp);
          expect(
            hero.features
                .where((feat) => feat.name == 'Ability Score Improvement')
                .length,
            selected.abilityImprovementLevels.where((n) => n <= level).length,
          );
        }
      },
    );
  }
  testWidgets('Fighter can apply the full suggested Champion then save', (
    tester,
  ) async {
    Character? saved;
    await routes.open(
      tester,
      const QuickCharacterCreator(),
      (hero) => saved = hero,
    );
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Cairn');
    await levels.level(tester, 4);
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-fighter-suggestion')),
    );
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
    expect(saved!.name, 'Cairn');
    expect(saved!.subclasses, {'Fighter': 'Champion'});
    expect(saved!.scoreFor(Ability.strength), 19);
    expect(saved!.maxHp, 40);
  });

  // Original Android reviews, in order from first to fifth level.
  const observed = {
    BuiltInClass.barbarian: (
      species: 'Orc',
      background: 'Soldier',
      subclass: 'Path of the Berserker',
      scores: [17, 13, 15, 8, 12, 10],
      skills: ["Athletics", "Intimidation", "Perception", "Survival"],
      hp: [14, 23, 32, 41, 50],
      ac: [13, 13, 13, 13, 13],
    ),
    BuiltInClass.bard: (
      species: 'Halfling',
      background: 'Acolyte',
      subclass: 'College of Lore',
      scores: [8, 14, 13, 10, 13, 17],
      skills: [
        "Insight",
        "Perception",
        "Performance",
        "Persuasion",
        "Religion",
      ],
      hp: [9, 15, 21, 27, 33],
      ac: [13, 13, 13, 13, 13],
    ),
    BuiltInClass.cleric: (
      species: 'Dwarf',
      background: 'Acolyte',
      subclass: 'Life Domain',
      scores: [13, 12, 14, 8, 17, 11],
      skills: ["Insight", "Medicine", "Persuasion", "Religion"],
      hp: [11, 19, 27, 35, 43],
      ac: [16, 16, 16, 16, 16],
    ),
    BuiltInClass.druid: (
      species: 'Dwarf',
      background: 'Acolyte',
      subclass: 'Circle of the Land',
      scores: [8, 14, 13, 13, 17, 10],
      skills: ["Insight", "Nature", "Perception", "Religion"],
      hp: [10, 17, 24, 31, 38],
      ac: [15, 15, 15, 15, 15],
    ),
    BuiltInClass.fighter: (
      species: 'Dwarf',
      background: 'Soldier',
      subclass: 'Champion',
      scores: [17, 13, 15, 8, 12, 10],
      skills: ["Athletics", "Insight", "Intimidation", "Perception"],
      hp: [13, 22, 31, 40, 49],
      ac: [16, 16, 16, 16, 16],
    ),
    BuiltInClass.monk: (
      species: 'Halfling',
      background: 'Criminal',
      subclass: 'Warrior of the Open Hand',
      scores: [12, 17, 14, 8, 14, 10],
      skills: ["Acrobatics", "Athletics", "Sleight of Hand", "Stealth"],
      hp: [10, 17, 24, 31, 38],
      ac: [15, 15, 15, 16, 16],
    ),
    BuiltInClass.paladin: (
      species: 'Dwarf',
      background: 'Soldier',
      subclass: 'Oath of Devotion',
      scores: [17, 10, 14, 8, 12, 14],
      skills: ["Athletics", "Insight", "Intimidation", "Persuasion"],
      hp: [13, 22, 31, 40, 49],
      ac: [18, 18, 18, 18, 18],
    ),
    BuiltInClass.ranger: (
      species: 'Orc',
      background: 'Criminal',
      subclass: 'Hunter',
      scores: [12, 17, 14, 10, 14, 8],
      skills: [
        "Nature",
        "Perception",
        "Sleight of Hand",
        "Stealth",
        "Survival",
      ],
      hp: [12, 20, 28, 36, 44],
      ac: [15, 15, 15, 16, 16],
    ),
    BuiltInClass.rogue: (
      species: 'Halfling',
      background: 'Criminal',
      subclass: 'Thief',
      scores: [8, 17, 15, 12, 13, 10],
      skills: [
        "Acrobatics",
        "Deception",
        "Investigation",
        "Perception",
        "Sleight of Hand",
        "Stealth",
      ],
      hp: [10, 17, 24, 31, 38],
      ac: [14, 14, 14, 15, 15],
    ),
    BuiltInClass.sorcerer: (
      species: 'Halfling',
      background: 'Acolyte',
      subclass: 'Draconic Sorcery',
      scores: [8, 14, 13, 10, 13, 17],
      skills: ["Arcana", "Insight", "Persuasion", "Religion"],
      hp: [7, 12, 17, 22, 27],
      ac: [12, 12, 15, 16, 16],
    ),
    BuiltInClass.warlock: (
      species: 'Orc',
      background: 'Acolyte',
      subclass: 'Fiend Patron',
      scores: [8, 14, 13, 10, 13, 17],
      skills: ["Arcana", "Deception", "Insight", "Religion"],
      hp: [9, 15, 21, 27, 33],
      ac: [13, 13, 13, 13, 13],
    ),
    BuiltInClass.wizard: (
      species: 'Halfling',
      background: 'Sage',
      subclass: 'Evoker',
      scores: [8, 14, 14, 17, 12, 10],
      skills: ["Arcana", "History", "Insight", "Investigation"],
      hp: [8, 14, 20, 26, 32],
      ac: [12, 12, 12, 12, 12],
    ),
  };
  for (final selected in BuiltInClass.values) {
    for (var level = 1; level <= 5; level++) {
      test('Original review: ${selected.label} level $level', () {
        final hero = buildSuggestion(selected, level);
        final expected = observed[selected]!;
        final p = quickSuggestions[selected]!;
        final o = hero.origin!;
        expect(Ability.values.map(hero.scoreFor), [
          for (final a in Ability.values)
            expected.scores[a.index] + (level >= 4 && a == p.primary ? 2 : 0),
        ]);
        // The original preview omitted Draconic Resilience from level three.
        final resilience = selected == BuiltInClass.sorcerer && level >= 3
            ? level
            : 0;
        expect(hero.maxHp, expected.hp[level - 1] + resilience);
        expect(hero.armourClass, expected.ac[level - 1]);
        expect(o.speciesName, expected.species);
        expect(o.backgroundName, expected.background);
        expect(
          hero.subclasses[selected.label],
          level >= 3 ? expected.subclass : null,
        );
        expect(hero.proficiencyBonus, level < 5 ? 2 : 3);
        expect(
          hero.skillProficiencies.keys,
          unorderedEquals(
            standardSkills
                .where((skill) => expected.skills.contains(skill.name))
                .map((skill) => skill.id),
          ),
        );
      });
    }
  }
}
