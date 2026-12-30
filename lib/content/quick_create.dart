import '../models/ability.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/feature.dart';
import '../models/skill.dart';
import '../models/spell_slots.dart';
import '../models/spell.dart';
import 'bard_spells.dart';
import 'beta5_spell_reference.dart';
import 'class_spells.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';
import 'paladin_spells.dart';
import 'ranger_spells.dart';
import 'starting_capstones.dart';

/// Starting levels supported by this quick flow.
List<int> quickStartingLevels(BuiltInClass _) =>
    List.generate(20, (index) => index + 1);

/// HP before applying the origin. Calculate minimum gains with final CON so
/// applying the origin's per-level CON adjustment cannot count it twice.
int quickBaseHitPoints(
  BuiltInClass selected,
  int level,
  Map<Ability, int> scores,
  CharacterOrigin? origin,
) {
  final baseCon = ((scores[Ability.constitution]! - 10) / 2).floor();
  final con =
      ((scores[Ability.constitution]! +
                  (origin?.abilityBonuses[Ability.constitution] ?? 0) -
                  10) /
              2)
          .floor();
  final first = (selected.hitDie + con).clamp(1, 999);
  final gain = (selected.hitDie ~/ 2 + 1 + con).clamp(1, 999);
  return first + (level - 1) * gain - level * (con - baseCon);
}

const quickAbilityPriorities = {
  BuiltInClass.barbarian:
      'strength constitution dexterity wisdom charisma intelligence',
  BuiltInClass.bard:
      'charisma dexterity constitution wisdom intelligence strength',
  BuiltInClass.cleric:
      'wisdom constitution strength charisma intelligence dexterity',
  BuiltInClass.druid:
      'wisdom constitution dexterity intelligence charisma strength',
  BuiltInClass.fighter:
      'strength constitution dexterity wisdom charisma intelligence',
  BuiltInClass.monk:
      'dexterity wisdom constitution strength intelligence charisma',
  BuiltInClass.paladin:
      'strength charisma constitution dexterity wisdom intelligence',
  BuiltInClass.ranger:
      'dexterity wisdom constitution strength intelligence charisma',
  BuiltInClass.rogue:
      'dexterity constitution charisma intelligence wisdom strength',
  BuiltInClass.sorcerer:
      'charisma constitution dexterity wisdom intelligence strength',
  BuiltInClass.warlock:
      'charisma constitution dexterity wisdom intelligence strength',
  BuiltInClass.wizard:
      'intelligence constitution dexterity wisdom charisma strength',
};

List<Ability> quickPriority(BuiltInClass selected) =>
    quickAbilityPriorities[selected]!
        .split(' ')
        .map(Ability.values.byName)
        .toList();
Map<Ability, int> quickScores(BuiltInClass selected, {int startingLevel = 1}) =>
    {
      for (final (index, ability)
          in (selected == BuiltInClass.warlock && startingLevel == 2
                  ? const [
                      Ability.charisma,
                      Ability.dexterity,
                      Ability.constitution,
                      Ability.wisdom,
                      Ability.intelligence,
                      Ability.strength,
                    ]
                  : selected == BuiltInClass.druid && startingLevel >= 8
                  ? const [
                      Ability.wisdom,
                      Ability.dexterity,
                      Ability.constitution,
                      Ability.intelligence,
                      Ability.charisma,
                      Ability.strength,
                    ]
                  : quickPriority(selected))
              .indexed)
        ability: const [15, 14, 13, 12, 10, 8][index],
    };
Ability quickCastingAbility(BuiltInClass selected) => switch (selected) {
  BuiltInClass.cleric ||
  BuiltInClass.druid ||
  BuiltInClass.ranger => Ability.wisdom,
  BuiltInClass.wizard => Ability.intelligence,
  _ => Ability.charisma,
};
int quickCantripCount(
  BuiltInClass selected, {
  int startingLevel = 1,
  DivineOrder? divineOrder,
  PrimalOrder? primalOrder,
}) => switch (selected) {
  BuiltInClass.bard => switch (startingLevel) {
    >= 10 => 4,
    >= 4 => 3,
    _ => 2,
  },
  BuiltInClass.warlock => switch (startingLevel) {
    >= 10 => 4,
    >= 4 => 3,
    _ => 2,
  },
  BuiltInClass.cleric =>
    (switch (startingLevel) {
          >= 10 => 5,
          >= 4 => 4,
          _ => 3,
        }) +
        (divineOrder == DivineOrder.thaumaturge ? 1 : 0),
  BuiltInClass.druid =>
    (switch (startingLevel) {
          >= 10 => 4,
          >= 4 => 3,
          _ => 2,
        }) +
        (primalOrder == PrimalOrder.magician ? 1 : 0),
  BuiltInClass.sorcerer => switch (startingLevel) {
    >= 10 => 6,
    >= 4 => 5,
    _ => 4,
  },
  BuiltInClass.wizard => switch (startingLevel) {
    >= 10 => 5,
    >= 4 => 4,
    _ => 3,
  },
  _ => 0,
};
int quickSpellCount(BuiltInClass selected, {int startingLevel = 1}) =>
    switch (selected) {
      BuiltInClass.ranger => rangerPreparedSpellCount(startingLevel),
      BuiltInClass.sorcerer when startingLevel < 4 => startingLevel * 2,
      BuiltInClass.druid ||
      BuiltInClass.bard ||
      BuiltInClass.cleric ||
      BuiltInClass.sorcerer => const [
        0,
        4,
        5,
        6,
        7,
        9,
        10,
        11,
        12,
        14,
        15,
        16,
        16,
        17,
        17,
        18,
        18,
        19,
        20,
        21,
        22,
      ][startingLevel.clamp(0, 20)],
      BuiltInClass.paladin => paladinPreparedSpellCount(startingLevel),
      BuiltInClass.warlock => const [
        0,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        10,
        11,
        11,
        12,
        12,
        13,
        13,
        14,
        14,
        15,
        15,
      ][startingLevel.clamp(0, 20)],
      BuiltInClass.wizard => 4 + 2 * startingLevel,
      _ => 0,
    };

const fullPreparationClasses = [BuiltInClass.druid, BuiltInClass.cleric];

String preparedCatalogSpellPrefix(BuiltInClass type) =>
    'whetstone:quick:${type.name}:spell:';

int preparedCatalogSpellLevel(String name) =>
    (originSpellMetadata[name] ?? beta5SpellReferenceData[name])!['level']
        as int;

List<String> preparedCatalogOptions(
  BuiltInClass type,
  Character character, {
  bool cantrips = false,
}) {
  final level = character.levelInClass(type.label);
  if (level < 1) return [];
  return quickSpellOptions(
    type,
    character.origin,
    cantrips ? 0 : 1,
    startingLevel: level,
    includeLifeDomainSpells: character.subclasses['Cleric'] != 'Life Domain',
    includeFullCatalog: true,
  );
}

Spell preparedCatalogSpell(BuiltInClass type, String name) {
  final ability = quickCastingAbility(type);
  final id =
      '${preparedCatalogSpellPrefix(type)}${Spell.normalizedName(name).replaceAll(' ', '-')}';
  final spell = originSpellMetadata.containsKey(name)
      ? originSpell(
          type.name,
          name,
          ability,
          id: id,
          summary: '${type.label} spell · ${ability.label}.',
        )
      : beta5ReferenceSpell(name, id: id, castingAbility: ability);
  return spell.withPrepared(spell.level > 0);
}

int quickWizardPreparedSpellCount(int startingLevel) => const [
  0,
  4,
  5,
  6,
  7,
  9,
  10,
  11,
  12,
  14,
  15,
  16,
  16,
  17,
  18,
  19,
  21,
  22,
  23,
  24,
  25,
][startingLevel.clamp(0, 20)];

int quickWizardSavantCount(BuiltInClass selected, int startingLevel) =>
    selected != BuiltInClass.wizard || startingLevel < 3
    ? 0
    : ((startingLevel + 1) ~/ 2).clamp(2, 9);

List<String> quickWizardSavantOptions(
  CharacterOrigin? origin,
  int startingLevel, {
  int selectionIndex = 0,
}) =>
    quickSpellOptions(
          BuiltInClass.wizard,
          origin,
          1,
          startingLevel: (selectionIndex < 2 ? 3 : 1 + 2 * selectionIndex)
              .clamp(1, startingLevel.clamp(1, 20)),
        )
        .where(
          (name) => beta5SpellReferenceData[name]?['school'] == 'Evocation',
        )
        .toList();

int _quickWizardSpellLevel(String name) =>
    (originSpellMetadata[name] ?? beta5SpellReferenceData[name])!['level']
        as int;

int _wizardBookTierMaximum(int startingLevel, int tier) =>
    2 * (startingLevel - 2 * tier + 2);

int quickBardMagicalSecretLimit(int startingLevel) {
  if (startingLevel < 10) return 0;
  return quickSpellCount(BuiltInClass.bard, startingLevel: startingLevel) -
      quickSpellCount(BuiltInClass.bard, startingLevel: 9) +
      startingLevel -
      9;
}

/// Suggested builds from the original Quick Create review. Scores are the
/// standard array before origin bonuses and ability improvements.
class QuickSuggestion {
  final String species;
  final String background;
  final List<int> scores;
  final List<String> skills;
  const QuickSuggestion(
    this.species,
    this.background,
    this.scores,
    this.skills,
  );

  Character build({
    required BuiltInClass selected,
    required int level,
    required String name,
    required String id,
    bool finalize = true,
  }) {
    final o = originFor(selected);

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
      scores: baseScores,
      skills: skills,
      cantrips: cantrips,
      discoveredSpells: suggestedDiscoveries(
        selected,
        level,
        o,
        cantrips,
        book,
      ),
      spells: book,
      name: name,
      id: id,
      finalize: finalize,
      startingLevel: level,
      subclass: level >= 3 ? selected.basicRulesSubclass : null,
      abilityIncreases: suggestedIncreases(selected, level, o),
      savantSpells: suggestedSavantSpells(selected, level, o, book),
    );
  }

  Ability get primary => Ability.values[scores.indexOf(15)];
  Map<Ability, int> get baseScores => Map.fromIterables(Ability.values, scores);

  /// Beta 5 spends improvements in descending standard-array order. The
  /// level-19 score is separate and only applies after a boon is chosen.
  List<Ability> suggestedIncreases(
    BuiltInClass selected,
    int level,
    CharacterOrigin origin,
  ) {
    final count =
        selected.abilityImprovementLevels.where((at) => at <= level).length * 2;
    final priority = [...Ability.values]
      ..sort((a, b) => scores[b.index].compareTo(scores[a.index]));
    return [
      for (final stat in priority)
        ...List.filled(
          20 - scores[stat.index] - (origin.abilityBonuses[stat] ?? 0),
          stat,
        ),
    ].take(count).toList();
  }

  List<String> suggestedDiscoveries(
    BuiltInClass selected,
    int level,
    CharacterOrigin origin,
    List<String> cantrips,
    List<String> book,
  ) {
    if (selected != BuiltInClass.bard || level < 6) return const [];
    return quickDiscoveryOptions(origin, level, [
      ...cantrips,
      ...book,
    ]).take(loreBardDiscoveryCount).toList();
  }

  List<String> suggestedSavantSpells(
    BuiltInClass selected,
    int level,
    CharacterOrigin origin,
    List<String> book,
  ) {
    final choices = <String>[];
    for (var i = 0; i < quickWizardSavantCount(selected, level); i++) {
      final available = quickWizardSavantOptions(
        origin,
        level,
        selectionIndex: i,
      ).where((name) => !book.contains(name) && !choices.contains(name));
      if (available.isEmpty) break;
      choices.add(available.first);
    }
    return choices;
  }

  CharacterOrigin originFor(BuiltInClass selected) => quickOrigin(
    selected,
    species: species,
    background: background,
    warlockPreset: selected == BuiltInClass.warlock,
  );
}

const quickSuggestions = {
  BuiltInClass.barbarian: QuickSuggestion(
    'orc',
    'soldier',
    [15, 13, 14, 8, 12, 10],
    ['perception', 'survival'],
  ),
  BuiltInClass.bard: QuickSuggestion(
    'halfling',
    'acolyte',
    [8, 14, 13, 10, 12, 15],
    ['perception', 'performance', 'persuasion'],
  ),
  BuiltInClass.cleric: QuickSuggestion(
    'dwarf',
    'acolyte',
    [13, 12, 14, 8, 15, 10],
    ['medicine', 'persuasion'],
  ),
  BuiltInClass.druid: QuickSuggestion(
    'dwarf',
    'acolyte',
    [8, 14, 13, 12, 15, 10],
    ['nature', 'perception'],
  ),
  BuiltInClass.fighter: QuickSuggestion(
    'dwarf',
    'soldier',
    [15, 13, 14, 8, 12, 10],
    ['insight', 'perception'],
  ),
  BuiltInClass.monk: QuickSuggestion(
    'halfling',
    'criminal',
    [12, 15, 13, 8, 14, 10],
    ['acrobatics', 'athletics'],
  ),
  BuiltInClass.paladin: QuickSuggestion(
    'dwarf',
    'soldier',
    [15, 10, 13, 8, 12, 14],
    ['insight', 'persuasion'],
  ),
  BuiltInClass.ranger: QuickSuggestion(
    'orc',
    'criminal',
    [12, 15, 13, 10, 14, 8],
    ['nature', 'perception', 'survival'],
  ),
  BuiltInClass.rogue: QuickSuggestion(
    'halfling',
    'criminal',
    [8, 15, 14, 12, 13, 10],
    ['acrobatics', 'deception', 'investigation', 'perception'],
  ),
  BuiltInClass.sorcerer: QuickSuggestion(
    'halfling',
    'acolyte',
    [8, 14, 13, 10, 12, 15],
    ['arcana', 'persuasion'],
  ),
  BuiltInClass.warlock: QuickSuggestion(
    'orc',
    'acolyte',
    [8, 14, 13, 10, 12, 15],
    ['arcana', 'deception'],
  ),
  BuiltInClass.wizard: QuickSuggestion(
    'halfling',
    'sage',
    [8, 14, 13, 15, 12, 10],
    ['insight', 'investigation'],
  ),
};

CharacterOrigin quickOrigin(
  BuiltInClass selected, {
  bool warlockPreset = false,
  String species = 'dwarf',
  String? background,
}) {
  if (warlockPreset &&
      (selected != BuiltInClass.warlock ||
          species != 'orc' ||
          (background != null && background != 'acolyte'))) {
    throw ArgumentError('The Warlock suggestion requires an Orc Acolyte.');
  }
  final bg =
      background ??
      switch (selected) {
        BuiltInClass.wizard || BuiltInClass.sorcerer => 'sage',
        BuiltInClass.bard ||
        BuiltInClass.cleric ||
        BuiltInClass.druid ||
        BuiltInClass.warlock => 'acolyte',
        BuiltInClass.rogue || BuiltInClass.ranger => 'criminal',
        _ => 'soldier',
      };
  final definition = originBackgrounds[bg];
  if (definition == null || !originSpecies.containsKey(species)) {
    throw ArgumentError('Choose a supported origin.');
  }
  final priority = quickPriority(selected);
  final bonusOrder = priority.where(definition.abilities.contains).toList();
  final casting = priority.firstWhere(
    (a) => [Ability.intelligence, Ability.wisdom, Ability.charisma].contains(a),
  );
  final choices = <String, String>{
    if (speciesLineages[species]?.first case final String lineage)
      'lineage': lineage,
    if (['human', 'tiefling'].contains(species)) 'size': 'Medium',
    if (['elf', 'human'].contains(species)) 'speciesSkill': 'perception',
    if (['elf', 'gnome', 'tiefling'].contains(species))
      'speciesAbility': casting.name,
    if (species == 'human') 'humanFeat': 'tough',
    if (definition.tool == 'Gaming Set') 'backgroundTool': 'Dice Set',
    if (selected == BuiltInClass.rogue && bg == 'criminal')
      'backgroundToolReplacement': 'Navigator’s Tools',
    if (selected == BuiltInClass.bard) ...{
      'classTool1': 'Flute',
      'classTool2': 'Drum',
      'classTool3': 'Lute',
    },
    if (selected == BuiltInClass.monk) 'classTool1': 'Flute',
    if (definition.feat == 'magicInitiate') ...{
      'background.ability': casting.name,
      'background.spell1': definition.magicClass == 'Cleric'
          ? 'Guidance'
          : 'Fire Bolt',
      'background.spell2': definition.magicClass == 'Cleric'
          ? (warlockPreset ? 'Light' : 'Sacred Flame')
          : 'Mage Hand',
      'background.spell3': definition.magicClass == 'Cleric'
          ? (warlockPreset ? 'Cure Wounds' : 'Bless')
          : 'Shield',
    },
  };
  return CharacterOrigin(
    speciesId: species,
    backgroundId: bg,
    abilityBonuses: {bonusOrder[0]: 2, bonusOrder[1]: 1},
    choices: choices,
    languages: const ['Elvish', 'Dwarvish'],
    equipmentClass: selected.label,
    classEquipment: 'A',
    backgroundEquipment: 'A',
  );
}

List<String> quickClassSkills(
  BuiltInClass selected,
  CharacterOrigin origin, {
  int startingLevel = 1,
}) {
  final skills = {
    if (selected == BuiltInClass.warlock && startingLevel == 2) ...[
      'arcana',
      'deception',
    ],
    if (selected == BuiltInClass.ranger && startingLevel >= 5) ...[
      'perception',
      'survival',
      'nature',
    ],
    if (selected == BuiltInClass.druid && startingLevel >= 8) ...[
      'nature',
      'perception',
    ],
    for (final skill in standardSkills) skill.id,
  };
  return skills
      .where((id) => selected.allowsSkill(id) && !origin.skillIds.contains(id))
      .take(selected.skillCount)
      .toList();
}

List<String> quickSpellOptions(
  BuiltInClass selected,
  CharacterOrigin? origin,
  int level, {
  int startingLevel = 1,
  bool includeLifeDomainSpells = false,
  bool includeFullCatalog = false,
}) {
  final highestLevel = level == 1
      ? spellSlotsForClass(
              selected.label,
              startingLevel,
            ).map(spellSlotLevel).lastOrNull ??
            1
      : level;
  final excluded = {
    if (origin != null)
      ..._quickOriginSpellNames(
        selected,
        origin,
        startingLevel,
      ).map(Spell.normalizedName),
    if (selected == BuiltInClass.ranger) "hunter's mark",
    if (selected == BuiltInClass.paladin)
      ...paladinGrantedSpellNames(
        startingLevel,
        devotion: true,
      ).map(Spell.normalizedName),
    if (selected == BuiltInClass.cleric && !includeLifeDomainSpells)
      for (final entry in Spell.lifeDomainGrants.entries)
        if (entry.value.$1 <= startingLevel) entry.key,
    if (selected == BuiltInClass.sorcerer)
      for (final entry in Spell.draconicGrants.entries)
        if (entry.value.$1 <= startingLevel) entry.key,
    if (selected == BuiltInClass.warlock) ...[
      for (final entry in Spell.fiendGrantLevels.entries)
        if (entry.value <= startingLevel) Spell.normalizedName(entry.key),
      if (startingLevel >= 9) 'contact other plane',
    ],
    if (selected == BuiltInClass.bard && startingLevel >= 20) ...[
      'power word heal',
      'power word kill',
    ],
  };
  final catalog = {
    if (includeFullCatalog ||
        (selected == BuiltInClass.bard && startingLevel >= 10 && level == 1))
      ...beta5SpellReferenceData,
    if (highestLevel >= 4)
      for (final entry in beta5SpellReferenceData.entries)
        if ((entry.value['level'] as int) >= 4) entry.key: entry.value,
    ...originSpellMetadata,
  };
  return catalog.entries
      .where(
        (e) =>
            (e.value['level'] as int) >= level &&
            (e.value['level'] as int) <= highestLevel &&
            ((e.value['classes'] as List).contains(selected.label) ||
                (selected == BuiltInClass.bard &&
                    level == 1 &&
                    startingLevel >= 10 &&
                    isBardMagicalSecretSource(e.value['classes'] as List))) &&
            !excluded.contains(Spell.normalizedName(e.key)),
      )
      .map((e) => e.key)
      .toList()
    ..sort();
}

Iterable<String> _quickOriginSpellNames(
  BuiltInClass selected,
  CharacterOrigin origin,
  int level,
) => originSpellGrants(
  Character(
    name: '',
    characterClass: selected.label,
    origin: origin,
    level: level,
    currentHp: 1,
    maxHp: 1,
    armourClass: 10,
    initiativeModifier: 0,
    status: 'Exploring',
  ),
).map((grant) => grant.$2);

List<String> quickDiscoveryOptions(
  CharacterOrigin origin,
  int level,
  Iterable<String> chosenSpells,
) => magicalDiscoveryOptions(level, [
  ..._quickOriginSpellNames(BuiltInClass.bard, origin, level),
  ...chosenSpells,
]);

List<String> quickDefaultSpells(
  BuiltInClass selected,
  CharacterOrigin origin,
  int level,
  int count, {
  int startingLevel = 1,
}) {
  final options = quickSpellOptions(
    selected,
    origin,
    level,
    startingLevel: startingLevel,
  );
  final preferred = level == 0
      ? [
          if (selected == BuiltInClass.warlock && startingLevel == 2)
            'Mage Hand',
          'Fire Bolt',
          'Eldritch Blast',
          'Sacred Flame',
          'Starry Wisp',
          'Vicious Mockery',
          'Ray of Frost',
          'Guidance',
          if (selected != BuiltInClass.warlock || startingLevel != 2)
            'Mage Hand',
          'Prestidigitation',
          'Minor Illusion',
          'Thorn Whip',
        ]
      : selected == BuiltInClass.paladin
      ? [
          'Heroism',
          'Searing Smite',
          'Cure Wounds',
          'Bless',
          if (startingLevel >= 5) ...['Lesser Restoration', 'Magic Weapon'],
          if (startingLevel >= 9) 'Aura of Vitality',
          if (startingLevel >= 13) 'Aura of Purity',
          if (startingLevel >= 17) 'Dispel Evil and Good',
          'Command',
        ]
      : selected == BuiltInClass.warlock && startingLevel >= 2
      ? [
          if (startingLevel == 2) ...['Bane', 'Hellish Rebuke'],
          'Hex',
          'Charm Person',
          'Armor of Agathys',
          if (startingLevel >= 3) ...['Misty Step', 'Darkness'],
          if (startingLevel >= 5) ...['Counterspell', 'Hunger of Hadar'],
          if (startingLevel >= 7) 'Dimension Door',
          if (startingLevel >= 9) 'Hold Monster',
        ]
      : selected == BuiltInClass.cleric && startingLevel >= 9
      ? [
          'Healing Word',
          'Guiding Bolt',
          'Spiritual Weapon',
          'Spirit Guardians',
          'Freedom of Movement',
          'Dispel Evil and Good',
          if (startingLevel >= 11) 'Heal',
          if (startingLevel >= 13) 'Divine Word',
          if (startingLevel >= 15) 'Antimagic Field',
          if (startingLevel >= 17) 'Mass Heal',
        ]
      : selected == BuiltInClass.sorcerer && startingLevel >= 9
      ? [
          'Shield',
          'Misty Step',
          'Fireball',
          'Dimension Door',
          'Telekinesis',
          if (startingLevel >= 11) 'Chain Lightning',
          if (startingLevel >= 13) 'Prismatic Spray',
          if (startingLevel >= 15) 'Sunburst',
          if (startingLevel >= 17) 'Wish',
        ]
      : selected == BuiltInClass.bard && startingLevel >= 9
      ? [
          'Healing Word',
          'Dissonant Whispers',
          'Invisibility',
          'Hypnotic Pattern',
          'Dimension Door',
          'Greater Restoration',
          if (startingLevel >= 11) 'Mass Suggestion',
          if (startingLevel >= 13) 'Teleport',
          if (startingLevel >= 15) 'Mind Blank',
          if (startingLevel >= 17) 'Foresight',
        ]
      : selected == BuiltInClass.ranger && startingLevel >= 5
      ? [
          'Cure Wounds',
          'Goodberry',
          'Longstrider',
          'Lesser Restoration',
          'Pass without Trace',
          'Spike Growth',
          if (startingLevel >= 9) ...['Plant Growth', 'Dispel Magic'],
          if (startingLevel >= 13) 'Freedom of Movement',
          if (startingLevel >= 17) 'Greater Restoration',
        ]
      : selected == BuiltInClass.druid && startingLevel >= 3
      ? [
          'Cure Wounds',
          'Healing Word',
          'Entangle',
          'Thunderwave',
          'Moonbeam',
          'Spike Growth',
          if (startingLevel >= 5) ...[
            'Call Lightning',
            'Plant Growth',
            'Dispel Magic',
          ],
          if (startingLevel >= 7) ...['Blight', 'Charm Monster', 'Confusion'],
          if (startingLevel >= 9) ...[
            'Greater Restoration',
            'Mass Cure Wounds',
          ],
          if (startingLevel >= 11) 'Heal',
          if (startingLevel >= 13) 'Regenerate',
          if (startingLevel >= 15) 'Animal Shapes',
          if (startingLevel >= 17) 'Foresight',
        ]
      : selected == BuiltInClass.wizard && startingLevel >= 3
      ? [
          'Mage Armor',
          'Magic Missile',
          'Detect Magic',
          'Misty Step',
          'Scorching Ray',
          'Sleep',
          if (startingLevel >= 5) ...['Fireball', 'Counterspell'],
          if (startingLevel >= 7) 'Dimension Door',
          if (startingLevel >= 9) 'Wall of Force',
          if (startingLevel >= 11) 'Disintegrate',
          if (startingLevel >= 13) 'Teleport',
          if (startingLevel >= 15) 'Maze',
          if (startingLevel >= 17) 'Foresight',
        ]
      : [
          'Cure Wounds',
          'Healing Word',
          'Mage Armor',
          'Magic Missile',
          'Detect Magic',
          'Feather Fall',
          'Sleep',
          'Thunderwave',
          'Bless',
          'Shield of Faith',
          'Guiding Bolt',
          'Heroism',
          'Searing Smite',
          'Ensnaring Strike',
          'Hex',
          'Charm Person',
          'Burning Hands',
        ];
  final candidates = [
    ...preferred.where(options.contains),
    ...options.where((name) => !preferred.contains(name)),
  ];
  if (selected == BuiltInClass.bard && level == 1 && startingLevel >= 10) {
    return candidates.where(isBardSpell).take(count).toList();
  }
  if (selected != BuiltInClass.wizard || level != 1) {
    return candidates.take(count).toList();
  }
  final book = <String>[];
  for (final name in candidates) {
    if (book.length == count) break;
    final tier = _quickWizardSpellLevel(name);
    if (Iterable<int>.generate(tier - 1, (index) => index + 2).any(
      (minimum) =>
          book
              .where((spell) => _quickWizardSpellLevel(spell) >= minimum)
              .length >=
          _wizardBookTierMaximum(startingLevel, minimum),
    )) {
      continue;
    }
    book.add(name);
  }
  return book;
}

Iterable<Feature> quickAbilityImprovements(
  BuiltInClass selected,
  int startingLevel,
  List<Ability> increases, {
  int? grapplerLevel,
}) sync* {
  final milestones = selected.abilityImprovementLevels.where(
    (level) => level <= startingLevel,
  );
  var cursor = 0;
  for (final level in milestones) {
    if (level == grapplerLevel) {
      yield Character.grapplerFeature(increases[cursor++]);
    } else {
      yield _quickAbilityImprovement(
        selected,
        level,
        increases.sublist(cursor, cursor + 2),
      );
      cursor += 2;
    }
  }
}

String? quickGrapplerError(
  Map<Ability, int> base,
  CharacterOrigin origin,
  List<Ability> increases,
  int index,
) {
  const options = [Ability.strength, Ability.dexterity];
  if (!options.contains(increases[index])) {
    return 'Choose Strength or Dexterity for Grappler.';
  }
  for (final ability in options) {
    final earlier = increases.take(index).where((a) => a == ability).length;
    if ((base[ability] ?? 0) +
            (origin.abilityBonuses[ability] ?? 0) +
            earlier >=
        13) {
      return null;
    }
  }
  return 'Grappler requires Strength or Dexterity 13 before taking the feat.';
}

Feature _quickAbilityImprovement(
  BuiltInClass selected,
  int level,
  List<Ability> increases,
) => Feature(
  id: 'whetstone:quick:${selected.name}:ability-improvement:$level',
  name: 'Ability Score Improvement',
  summary:
      '${selected.label} level $level · ${[for (final a in increases.toSet()) '${a.label} +${increases.where((other) => other == a).length}'].join(', ')}',
);

Character buildQuickCharacter({
  required BuiltInClass selected,
  required CharacterOrigin origin,
  required Map<Ability, int> scores,
  required List<String> skills,
  required List<String> cantrips,
  required List<String> spells,
  required String name,
  required String id,
  int startingLevel = 1,
  String? subclass,
  List<Ability> abilityIncreases = const [],
  int? grapplerLevel,
  List<String> savantSpells = const [],
  List<String> discoveredSpells = const [],
  DivineOrder divineOrder = DivineOrder.protector,
  PrimalOrder primalOrder = PrimalOrder.warden,
  bool finalize = true,
}) {
  if (!quickStartingLevels(selected).contains(startingLevel)) {
    throw ArgumentError('Choose a supported starting level for this class.');
  }
  if (startingLevel >= 3
      ? subclass != selected.basicRulesSubclass
      : subclass != null) {
    throw ArgumentError('Choose an eligible subclass for the starting level.');
  }
  final error = origin.validate();
  if (error != null) throw ArgumentError(error);
  if (origin.equipmentClass != selected.label ||
      origin.recordedOnly ||
      !origin.managedGrants) {
    throw ArgumentError(
      'Quick Create requires a new managed origin for the selected class.',
    );
  }
  final milestones = selected.abilityImprovementLevels
      .where((level) => level <= startingLevel)
      .toList();
  if (abilityIncreases.length !=
      2 * milestones.length - (grapplerLevel == null ? 0 : 1)) {
    throw ArgumentError('Choose the increases for each improvement or feat.');
  }
  if (grapplerLevel != null) {
    if (grapplerLevel < 4 || !milestones.contains(grapplerLevel)) {
      throw ArgumentError('Choose an earned improvement for Grappler.');
    }
    final issue = quickGrapplerError(
      scores,
      origin,
      abilityIncreases,
      2 * milestones.indexOf(grapplerLevel),
    );
    if (issue != null) throw ArgumentError(issue);
  }
  final improved = {
    for (final e in scores.entries)
      e.key: e.value + abilityIncreases.where((a) => a == e.key).length,
  };
  if (name.trim().isEmpty ||
      scores.length != 6 ||
      Ability.values.any(
        (a) =>
            !scores.containsKey(a) ||
            scores[a]! < 1 ||
            improved[a]! + (origin.abilityBonuses[a] ?? 0) > 20,
      )) {
    throw ArgumentError('Enter a name and valid ability scores.');
  }
  if (skills.length != selected.skillCount ||
      skills.toSet().length != skills.length ||
      skills.any(
        (s) =>
            !selected.allowsSkill(s) ||
            origin.skillIds.contains(s) ||
            !standardSkills.any((skill) => skill.id == s),
      )) {
    throw ArgumentError('Choose distinct eligible class skills.');
  }
  if (cantrips.length !=
          quickCantripCount(
            selected,
            startingLevel: startingLevel,
            divineOrder: divineOrder,
            primalOrder: primalOrder,
          ) ||
      spells.length !=
          quickSpellCount(selected, startingLevel: startingLevel)) {
    throw ArgumentError('Choose the required class spells.');
  }
  for (final (level, names) in [(0, cantrips), (1, spells)]) {
    final options = quickSpellOptions(
      selected,
      origin,
      level,
      startingLevel: startingLevel,
    );
    if (names.toSet().length != names.length ||
        names.any((n) => !options.contains(n))) {
      throw ArgumentError(
        'Choose different eligible spells without repeating origin spells.',
      );
    }
  }
  final savantCount = quickWizardSavantCount(selected, startingLevel);
  if (savantSpells.length != savantCount ||
      savantSpells.toSet().length != savantSpells.length ||
      (savantCount > 0 &&
          savantSpells.indexed.any(
            (choice) =>
                spells.contains(choice.$2) ||
                !quickWizardSavantOptions(
                  origin,
                  startingLevel,
                  selectionIndex: choice.$1,
                ).contains(choice.$2),
          ))) {
    throw ArgumentError(
      'Choose $savantCount new Evocation spells for Evocation Savant.',
    );
  }
  if (selected == BuiltInClass.bard && startingLevel >= 6) {
    final options = quickDiscoveryOptions(origin, startingLevel, [
      ...cantrips,
      ...spells,
    ]);
    if (discoveredSpells.length != loreBardDiscoveryCount ||
        discoveredSpells.toSet().length != discoveredSpells.length ||
        !discoveredSpells.every(options.contains)) {
      throw ArgumentError(
        'Choose two distinct eligible spells for Magical Discoveries.',
      );
    }
    final maximumSecrets = quickBardMagicalSecretLimit(startingLevel);
    final secrets = spells.where((name) => !isBardSpell(name)).length;
    if (secrets > maximumSecrets) {
      throw ArgumentError(
        'Choose up to $maximumSecrets spells from outside the Bard spell list.',
      );
    }
  } else if (discoveredSpells.isNotEmpty) {
    throw ArgumentError('Magical Discoveries requires Lore Bard level 6.');
  }
  if (selected == BuiltInClass.wizard) {
    for (final resource in spellSlotsForClass(selected.label, startingLevel)) {
      final tier = spellSlotLevel(resource)!;
      if (tier < 2) continue;
      final maximum = _wizardBookTierMaximum(startingLevel, tier);
      final count = spells
          .where((name) => _quickWizardSpellLevel(name) >= tier)
          .length;
      if (count > maximum) {
        throw ArgumentError(
          'Choose up to $maximum ordinary spellbook spells of level $tier or higher.',
        );
      }
    }
  }
  final ability = quickCastingAbility(selected);
  final chosen = [...cantrips, ...spells, ...savantSpells];
  String spellId(String name) =>
      'whetstone:quick:${selected.name}:spell:${name.toLowerCase().replaceAll(' ', '-')}';
  Spell chosenSpell(String name) => originSpellMetadata.containsKey(name)
      ? originSpell(
          'quick',
          name,
          ability,
          id: spellId(name),
          summary:
              '${selected.label} spell · ${ability.label}. Resolve published targeting, components and effects at the table. ${name == 'Eldritch Blast' ? 'Make a separate attack for each beam. Each hit deals 1d10 Force.' : ''}',
        )
      : beta5ReferenceSpell(name, id: spellId(name), castingAbility: ability);
  final draconicHpBonus =
      selected == BuiltInClass.sorcerer && startingLevel >= 3
      ? startingLevel
      : null;
  final hp =
      quickBaseHitPoints(selected, startingLevel, improved, origin) +
      (draconicHpBonus ?? 0);
  final character = Character(
    id: id,
    name: name.trim(),
    characterClass: selected.label,
    knownWildShapeForms: selected == BuiltInClass.druid ? const [] : null,
    level: startingLevel,
    subclasses: {selected.label: ?subclass},
    draconicHpBonus: draconicHpBonus,
    origin: origin,
    abilityScores: improved,
    features: [
      if (finalize && abilityIncreases.isNotEmpty)
        ...quickAbilityImprovements(
          selected,
          startingLevel,
          abilityIncreases,
          grapplerLevel: grapplerLevel,
        ),
    ],
    maxHp: hp,
    currentHp: hp,
    armourClass: 10,
    initiativeModifier: ((improved[Ability.dexterity]! - 10) / 2).floor(),
    status: 'Exploring',
    proficiencyBonus: 2 + (startingLevel - 1) ~/ 4,
    savingThrowProficiencies: selected.saves,
    skillProficiencies: {
      for (final skill in skills) skill: SkillProficiency.proficient,
    },
    initiallyPinnedActionKeys: {
      for (final n in cantrips) 'spell:${spellId(n)}',
    },
    divineOrder: selected == BuiltInClass.cleric ? divineOrder : null,
    primalOrder: selected == BuiltInClass.druid ? primalOrder : null,
    spells: [
      for (final (index, n) in chosen.indexed)
        chosenSpell(n).withPrepared(
          selected != BuiltInClass.wizard ||
              index <
                  cantrips.length +
                      quickWizardPreparedSpellCount(startingLevel),
        ),
      ...discoveredSpells.map(magicalDiscoverySpell),
    ],
    clericCantripIds: selected == BuiltInClass.cleric
        ? cantrips.map(spellId).toSet()
        : {},
    druidCantripIds: selected == BuiltInClass.druid
        ? cantrips.map(spellId).toSet()
        : {},
    sorcererSpellIds: selected == BuiltInClass.sorcerer
        ? chosen.map(spellId).toSet()
        : {},
    resources: [
      ...spellSlotsForClass(selected.label, startingLevel),
      ...selected.classResources(
        startingLevel,
        subclass: subclass,
        charismaModifier:
            ((improved[Ability.charisma]! +
                        (origin.abilityBonuses[Ability.charisma] ?? 0) -
                        10) /
                    2)
                .floor(),
        wisdomModifier:
            ((improved[Ability.wisdom]! +
                        (origin.abilityBonuses[Ability.wisdom] ?? 0) -
                        10) /
                    2)
                .floor(),
      ),
    ],
  );
  return finalize
      ? withBuiltInSpellGrants(
          applyStartingCapstone(applyNewCharacterOrigin(character)),
        )
      : character;
}
