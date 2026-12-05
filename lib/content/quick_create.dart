import '../models/ability.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/feature.dart';
import '../models/skill.dart';
import '../models/spell_slots.dart';
import '../models/spell.dart';
import 'beta5_spell_reference.dart';
import 'class_spells.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';
import 'paladin_spells.dart';
import 'ranger_spells.dart';

/// Starting levels supported by this quick flow.
List<int> quickStartingLevels(BuiltInClass selected) => switch (selected) {
  BuiltInClass.bard || BuiltInClass.wizard => const [1, 2, 3, 4, 5],
  BuiltInClass.barbarian ||
  BuiltInClass.fighter ||
  BuiltInClass.monk ||
  BuiltInClass.paladin ||
  BuiltInClass.rogue ||
  BuiltInClass.cleric ||
  BuiltInClass.sorcerer => const [1, 2, 3, 4, 5, 6, 7, 8],
  BuiltInClass.druid ||
  BuiltInClass.ranger => List.generate(18, (index) => index + 1),
  _ => const [1],
};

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
          in (selected == BuiltInClass.druid && startingLevel >= 8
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
  BuiltInClass.bard => startingLevel >= 4 ? 3 : 2,
  BuiltInClass.warlock => 2,
  BuiltInClass.cleric =>
    (startingLevel >= 4 ? 4 : 3) +
        (divineOrder == DivineOrder.thaumaturge ? 1 : 0),
  BuiltInClass.druid =>
    (switch (startingLevel) {
          >= 10 => 4,
          >= 4 => 3,
          _ => 2,
        }) +
        (primalOrder == PrimalOrder.magician ? 1 : 0),
  BuiltInClass.sorcerer => startingLevel >= 4 ? 5 : 4,
  BuiltInClass.wizard => startingLevel >= 4 ? 4 : 3,
  _ => 0,
};
int quickSpellCount(BuiltInClass selected, {int startingLevel = 1}) =>
    switch (selected) {
      BuiltInClass.ranger => rangerPreparedSpellCount(startingLevel),
      BuiltInClass.druid => const [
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
      ][startingLevel.clamp(0, 18)],
      BuiltInClass.sorcerer when startingLevel < 4 => startingLevel * 2,
      BuiltInClass.bard ||
      BuiltInClass.cleric ||
      BuiltInClass.sorcerer => startingLevel + (startingLevel >= 5 ? 4 : 3),
      BuiltInClass.paladin => const [
        0,
        2,
        3,
        4,
        5,
        6,
        6,
        7,
        7,
      ][startingLevel.clamp(0, 8)],
      BuiltInClass.warlock => 2,
      BuiltInClass.wizard => 4 + 2 * startingLevel,
      _ => 0,
    };

int quickWizardPreparedSpellCount(int startingLevel) =>
    startingLevel >= 5 ? 9 : 3 + startingLevel;

int quickWizardSavantCount(BuiltInClass selected, int startingLevel) =>
    selected != BuiltInClass.wizard || startingLevel < 3
    ? 0
    : startingLevel >= 5
    ? 3
    : 2;

List<String> quickWizardSavantOptions(
  CharacterOrigin origin,
  int startingLevel, {
  int selectionIndex = 0,
}) =>
    quickSpellOptions(
          BuiltInClass.wizard,
          origin,
          1,
          startingLevel: selectionIndex < 2 ? 3 : startingLevel,
        )
        .where(
          (name) => beta5SpellReferenceData[name]?['school'] == 'Evocation',
        )
        .toList();

CharacterOrigin quickOrigin(
  BuiltInClass selected, {
  String species = 'dwarf',
  String? background,
}) {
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
          ? 'Sacred Flame'
          : 'Mage Hand',
      'background.spell3': definition.magicClass == 'Cleric'
          ? 'Bless'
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
  CharacterOrigin origin,
  int level, {
  int startingLevel = 1,
}) {
  final highestLevel = level == 1
      ? spellSlotsForClass(
              selected.label,
              startingLevel,
            ).map(spellSlotLevel).lastOrNull ??
            1
      : level;
  final originNames = originSpellGrants(
    Character(
      name: '',
      characterClass: selected.label,
      origin: origin,
      level: startingLevel,
      currentHp: 1,
      maxHp: 1,
      armourClass: 10,
      initiativeModifier: 0,
      status: 'Exploring',
    ),
  ).map((g) => Spell.normalizedName(g.$2)).toSet();
  final excluded = {
    ...originNames,
    if (selected == BuiltInClass.ranger) "hunter's mark",
    if (selected == BuiltInClass.paladin && startingLevel >= 2) 'divine smite',
    if (selected == BuiltInClass.paladin && startingLevel >= 5) 'find steed',
    if (selected == BuiltInClass.paladin)
      for (final entry in devotionSpellLevels.entries)
        if (entry.value <= startingLevel) Spell.normalizedName(entry.key),
    if (selected == BuiltInClass.cleric)
      for (final entry in Spell.lifeDomainGrants.entries)
        if (entry.value.$1 <= startingLevel) entry.key,
    if (selected == BuiltInClass.sorcerer)
      for (final entry in Spell.draconicGrants.entries)
        if (entry.value.$1 <= startingLevel) entry.key,
  };
  final catalog = {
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
            (e.value['classes'] as List).contains(selected.label) &&
            !excluded.contains(Spell.normalizedName(e.key)),
      )
      .map((e) => e.key)
      .toList()
    ..sort();
}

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
          'Fire Bolt',
          'Eldritch Blast',
          'Sacred Flame',
          'Starry Wisp',
          'Vicious Mockery',
          'Ray of Frost',
          'Guidance',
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
          'Command',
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
  return [
    ...preferred.where(options.contains),
    ...options.where(
      (n) =>
          !preferred.contains(n) &&
          (selected != BuiltInClass.wizard ||
              level != 1 ||
              originSpellMetadata[n]?['level'] == 1),
    ),
  ].take(count).toList();
}

Iterable<Feature> quickAbilityImprovements(
  BuiltInClass selected,
  int startingLevel,
  List<Ability> increases,
) sync* {
  final milestones = selected.abilityImprovementLevels.where(
    (level) => level <= startingLevel,
  );
  for (final (index, level) in milestones.indexed) {
    yield _quickAbilityImprovement(
      selected,
      level,
      increases.sublist(index * 2, index * 2 + 2),
    );
  }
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
  List<String> savantSpells = const [],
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
  final improvementCount = selected.abilityImprovementLevels
      .where((level) => level <= startingLevel)
      .length;
  if (abilityIncreases.length != 2 * improvementCount) {
    throw ArgumentError('Choose both ability increases for each improvement.');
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
  if (selected == BuiltInClass.wizard) {
    for (final resource in spellSlotsForClass(selected.label, startingLevel)) {
      final tier = spellSlotLevel(resource)!;
      if (tier < 2) continue;
      final maximum = 2 * (startingLevel - 2 * tier + 2);
      final count = spells
          .where((name) => (originSpellMetadata[name]!['level'] as int) >= tier)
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
              '${selected.label} spell · ${ability.label}. Resolve published targeting, components and effects at the table. ${name == 'Eldritch Blast' ? 'Each beam is a separate attack for 1d10 Force. At levels 5/11/17, resolve the additional beams at the table; this entry tracks one beam.' : ''}',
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
        ...quickAbilityImprovements(selected, startingLevel, abilityIncreases),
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
      ? withBuiltInSpellGrants(applyNewCharacterOrigin(character))
      : character;
}
