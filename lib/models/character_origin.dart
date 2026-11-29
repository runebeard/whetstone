import 'ability.dart';
import 'skill.dart';
import 'built_in_class.dart';
import '../content/origin_spell_metadata.dart';

class OriginBackground {
  final String name;
  final List<Ability> abilities;
  final List<String> skills;
  final String tool;
  final String feat;
  final String? magicClass;
  const OriginBackground(
    this.name,
    this.abilities,
    this.skills,
    this.tool,
    this.feat, [
    this.magicClass,
  ]);
}

const originBackgrounds = {
  'acolyte': OriginBackground(
    'Acolyte',
    [Ability.intelligence, Ability.wisdom, Ability.charisma],
    ['insight', 'religion'],
    'Calligrapher’s Supplies',
    'magicInitiate',
    'Cleric',
  ),
  'criminal': OriginBackground(
    'Criminal',
    [Ability.dexterity, Ability.constitution, Ability.intelligence],
    ['sleight_of_hand', 'stealth'],
    'Thieves’ Tools',
    'alert',
  ),
  'sage': OriginBackground(
    'Sage',
    [Ability.constitution, Ability.intelligence, Ability.wisdom],
    ['arcana', 'history'],
    'Calligrapher’s Supplies',
    'magicInitiate',
    'Wizard',
  ),
  'soldier': OriginBackground(
    'Soldier',
    [Ability.strength, Ability.dexterity, Ability.constitution],
    ['athletics', 'intimidation'],
    'Gaming Set',
    'savageAttacker',
  ),
};
const originSpecies = {
  'dragonborn': 'Dragonborn',
  'dwarf': 'Dwarf',
  'elf': 'Elf',
  'gnome': 'Gnome',
  'goliath': 'Goliath',
  'halfling': 'Halfling',
  'human': 'Human',
  'orc': 'Orc',
  'tiefling': 'Tiefling',
};
const originFeats = {
  'alert': 'Alert',
  'crafter': 'Crafter',
  'healer': 'Healer',
  'lucky': 'Lucky',
  'magicInitiate': 'Magic Initiate',
  'musician': 'Musician',
  'savageAttacker': 'Savage Attacker',
  'skilled': 'Skilled',
  'tavernBrawler': 'Tavern Brawler',
  'tough': 'Tough',
};
const originFeatGuidance = {
  'alert':
      'Proficiency Bonus is included in Initiative. You may swap Initiative with a willing ally after rolling; confirm eligibility at the table.',
  'crafter':
      'Gain three Artisan tool proficiencies. Apply the equipment discount and Fast Crafting rules at the table.',
  'healer':
      'Use Battle Medic with one Healer’s Kit charge and one target Hit Die, adding your Proficiency Bonus. Self healing and Hit Dice are tracked; another creature’s pools are resolved at the table. Battle Medic and tracked Life Domain spell healing reroll each 1 once. Kit charges persist through rests; other spell effects remain table-managed.',
  'lucky':
      'Luck Points equal Proficiency Bonus and recover on Long Rest. Use Lucky or the Luck Points pool to arm your next tracked D20 Test; a point is spent only when it adds Advantage or cancels Disadvantage, without stacking Advantage. Pending choices survive reloads and can be cancelled; resting cancels them. Confirm an incoming attack to spend a point for table-resolved Disadvantage without using a Reaction.',
  'magicInitiate':
      'Learn two cantrips and one level-1 spell from the selected list. Use the chosen casting ability; the level-1 spell has one free cast per Long Rest and can also use slots. Each level gained allows one spell replacement of the same level and class list in Advance Character; spent free casts are preserved.',
  'musician':
      'Gain three instrument proficiencies. Complete a Short or Long Rest to record an optional performance on a proficient instrument, including a borrowed one, for up to your Proficiency Bonus in named listening allies. Confirm the instrument was played as the rest ended and the allies heard it. The song does not inspire yourself; allied Inspiration pools, non-stacking and any transfer are resolved at the table.',
  'savageAttacker':
      'After confirming a weapon attack hit, choose Savage Attacker before rolling damage. Roll the weapon dice twice and choose one complete roll, once per turn. Critical dice are included; extra damage sources stay separate. Track another creature’s turn to refresh eligibility for a later Reaction hit.',
  'skilled':
      'Gain proficiency in three different skills or tools selected for this feat.',
  'tavernBrawler':
      'Basic Unarmed Strike damage uses a d4; an eligible larger Martial Arts die is preserved. Base unarmed damage dice showing 1 are rerolled once automatically. After an Attack-action hit, confirm actual damage and your own turn to track the optional once-per-turn 5-foot Push. Resolve target movement, additional damage dice and improvised-weapon proficiency at the table.',
  'tough':
      'Maximum HP includes two extra HP per character level. Later advancement adds the same bonus for each new level.',
};
const artisanTools = [
  'Alchemist’s Supplies',
  'Brewer’s Supplies',
  'Calligrapher’s Supplies',
  'Carpenter’s Tools',
  'Cartographer’s Tools',
  'Cobbler’s Tools',
  'Cook’s Utensils',
  'Glassblower’s Tools',
  'Jeweler’s Tools',
  'Leatherworker’s Tools',
  'Mason’s Tools',
  'Painter’s Supplies',
  'Potter’s Tools',
  'Smith’s Tools',
  'Tinker’s Tools',
  'Weaver’s Tools',
  'Woodcarver’s Tools',
];
const musicalInstruments = [
  'Bagpipes',
  'Drum',
  'Dulcimer',
  'Flute',
  'Horn',
  'Lute',
  'Lyre',
  'Pan Flute',
  'Shawm',
  'Viol',
];
const gamingSets = [
  'Dice Set',
  'Dragonchess Set',
  'Playing Card Set',
  'Three-Dragon Ante Set',
];
const standardOriginLanguages = [
  'Common Sign Language',
  'Draconic',
  'Dwarvish',
  'Elvish',
  'Giant',
  'Gnomish',
  'Goblin',
  'Halfling',
  'Orc',
];
const originToolChoices = [
  ...artisanTools,
  ...musicalInstruments,
  ...gamingSets,
  'Disguise Kit',
  'Forgery Kit',
  'Herbalism Kit',
  'Navigator’s Tools',
  'Poisoner’s Kit',
  'Thieves’ Tools',
];
const speciesLineages = {
  'dragonborn': [
    'Black',
    'Blue',
    'Brass',
    'Bronze',
    'Copper',
    'Gold',
    'Green',
    'Red',
    'Silver',
    'White',
  ],
  'elf': ['Drow', 'High Elf', 'Wood Elf'],
  'gnome': ['Forest Gnome', 'Rock Gnome'],
  'goliath': ['Cloud', 'Fire', 'Frost', 'Hill', 'Stone', 'Storm'],
  'tiefling': ['Abyssal', 'Chthonic', 'Infernal'],
};

class CharacterOrigin {
  final String speciesId;
  final String backgroundId;
  final Map<Ability, int> abilityBonuses;
  final Map<String, String> choices;
  final List<String> languages;
  final String equipmentClass;
  final String classEquipment;
  final String backgroundEquipment;
  final bool managedGrants;
  final bool recordedOnly;
  const CharacterOrigin({
    required this.speciesId,
    required this.backgroundId,
    required this.abilityBonuses,
    required this.choices,
    required this.languages,
    required this.equipmentClass,
    required this.classEquipment,
    required this.backgroundEquipment,
    this.managedGrants = true,
    this.recordedOnly = false,
  });

  String get speciesName => originSpecies[speciesId] ?? speciesId;
  OriginBackground? get background => originBackgrounds[backgroundId];
  String get backgroundName => background?.name ?? backgroundId;
  bool get needsBackgroundToolReplacement =>
      equipmentClass == 'Rogue' && background?.tool == 'Thieves’ Tools';
  String get backgroundToolName => needsBackgroundToolReplacement
      ? choices['backgroundToolReplacement'] ?? 'Thieves’ Tools'
      : background?.tool == 'Gaming Set'
      ? choices['backgroundTool'] ?? 'Gaming Set'
      : background?.tool ?? '';
  String get lineage => choices['lineage'] ?? '';
  String get highElfCantrip => choices['highElfCantrip'] ?? 'Prestidigitation';
  Map<String, String> get featSlots => {
    if (background != null) 'background': background!.feat,
    if (speciesId == 'human' && choices['humanFeat'] != null)
      'human': choices['humanFeat']!,
  };
  bool hasFeat(String id) => featSlots.values.contains(id);
  int get hpPerLevel =>
      (speciesId == 'dwarf' ? 1 : 0) + (hasFeat('tough') ? 2 : 0);
  int get speed =>
      speciesId == 'goliath' || speciesId == 'elf' && lineage == 'Wood Elf'
      ? 35
      : 30;
  String get size => {'gnome', 'halfling'}.contains(speciesId)
      ? 'Small'
      : {'human', 'tiefling'}.contains(speciesId)
      ? choices['size'] ?? 'Medium'
      : 'Medium';
  int get darkvision =>
      speciesId == 'dwarf' ||
          speciesId == 'orc' ||
          speciesId == 'elf' && lineage == 'Drow'
      ? 120
      : {'dragonborn', 'elf', 'gnome', 'tiefling'}.contains(speciesId)
      ? 60
      : 0;
  Set<String> get resistances => {
    if (speciesId == 'dwarf' || speciesId == 'tiefling' && lineage == 'Abyssal')
      'poison',
    if (speciesId == 'tiefling' && lineage == 'Chthonic') 'necrotic',
    if (speciesId == 'tiefling' && lineage == 'Infernal') 'fire',
    if (speciesId == 'dragonborn' && lineage.isNotEmpty)
      switch (lineage) {
        'Black' || 'Copper' => 'acid',
        'Blue' || 'Bronze' => 'lightning',
        'Green' => 'poison',
        'Silver' || 'White' => 'cold',
        _ => 'fire',
      },
  };
  String? magicClassFor(String slot) => slot == 'background'
      ? background?.magicClass
      : choices['$slot.magicClass'];
  Set<String> get skillIds => {
    ...?background?.skills,
    if ({'human', 'elf'}.contains(speciesId))
      if (choices['speciesSkill'] case final String id) id,
    for (final slot in featSlots.entries)
      if (slot.value == 'skilled')
        for (var n = 1; n <= 3; n++)
          if (choices['${slot.key}.training$n'] case final String id
              when id.startsWith('skill:'))
            id.substring(6),
  };
  Set<String> get toolProficiencies => {
    if (background != null) backgroundToolName,
    if (equipmentClass == 'Druid') 'Herbalism Kit',
    if (equipmentClass == 'Rogue') 'Thieves’ Tools',
    for (
      var n = 1;
      n <=
          (equipmentClass == 'Bard'
              ? 3
              : equipmentClass == 'Monk'
              ? 1
              : 0);
      n++
    )
      ?choices['classTool$n'],
    for (final slot in featSlots.entries)
      if (slot.value == 'skilled' ||
          slot.value == 'crafter' ||
          slot.value == 'musician')
        for (var n = 1; n <= 3; n++)
          if (choices['${slot.key}.training$n'] case final String id
              when !id.startsWith('skill:'))
            id.startsWith('tool:') ? id.substring(5) : id,
  };

  String? validate() {
    if (!const [
      'Barbarian',
      'Bard',
      'Cleric',
      'Druid',
      'Fighter',
      'Monk',
      'Paladin',
      'Ranger',
      'Rogue',
      'Sorcerer',
      'Warlock',
      'Wizard',
    ].contains(equipmentClass)) {
      return 'Choose a supported starting class.';
    }
    final bg = background;
    if (!originSpecies.containsKey(speciesId) || bg == null) {
      return 'Choose a species and background.';
    }
    final lineageOptions = speciesLineages[speciesId];
    if (lineageOptions != null && !lineageOptions.contains(lineage)) {
      return 'Choose a species lineage or ancestry.';
    }
    if (speciesId == 'elf' && lineage == 'High Elf') {
      final spell = originSpellMetadata[highElfCantrip];
      if (spell == null ||
          spell['level'] != 0 ||
          !(spell['classes'] as List).contains('Wizard')) {
        return 'Choose a Wizard cantrip for High Elf lineage.';
      }
    }
    if ({'human', 'tiefling'}.contains(speciesId) &&
        !['Small', 'Medium'].contains(choices['size'])) {
      return 'Choose your size.';
    }
    if (languages.length != 2 ||
        languages.toSet().length != 2 ||
        languages.any((l) => !standardOriginLanguages.contains(l))) {
      return 'Choose two different languages in addition to Common.';
    }
    final bonuses = abilityBonuses.values.where((v) => v > 0).toList()..sort();
    if (abilityBonuses.entries.any(
          (e) => !bg.abilities.contains(e.key) || e.value < 0 || e.value > 2,
        ) ||
        !(bonuses.length == 2 && bonuses[0] == 1 && bonuses[1] == 2 ||
            bonuses.length == 3 && bonuses.every((v) => v == 1))) {
      return 'Assign +2 and +1, or +1 to all three background abilities.';
    }
    if (speciesId == 'human' &&
        (!originFeats.containsKey(choices['humanFeat']) ||
            choices['humanFeat'] == bg.feat && bg.feat != 'magicInitiate')) {
      return 'Choose a different additional Human Origin feat.';
    }
    if (speciesId == 'human' || speciesId == 'elf') {
      final skill = choices['speciesSkill'];
      if (skill == null ||
          !standardSkills.any((s) => s.id == skill) ||
          bg.skills.contains(skill) ||
          speciesId == 'elf' &&
              !['insight', 'perception', 'survival'].contains(skill)) {
        return 'Choose an available species skill proficiency.';
      }
    }
    if ({'elf', 'gnome', 'tiefling'}.contains(speciesId) &&
        ![
          'intelligence',
          'wisdom',
          'charisma',
        ].contains(choices['speciesAbility'])) {
      return 'Choose a casting ability for species spells.';
    }
    if (bg.tool == 'Gaming Set' &&
        !gamingSets.contains(choices['backgroundTool'])) {
      return 'Choose a gaming set proficiency.';
    }
    if (needsBackgroundToolReplacement &&
        (![
          ...artisanTools,
          ...musicalInstruments,
          ...gamingSets,
          'Disguise Kit',
          'Forgery Kit',
          'Herbalism Kit',
          'Navigator’s Tools',
          'Poisoner’s Kit',
        ].contains(choices['backgroundToolReplacement']))) {
      return 'Choose a replacement background tool; Rogue already grants Thieves’ Tools.';
    }
    final classTools = [
      for (
        var n = 1;
        n <=
            (equipmentClass == 'Bard'
                ? 3
                : equipmentClass == 'Monk'
                ? 1
                : 0);
        n++
      )
        choices['classTool$n'],
    ];
    if (classTools.any(
          (v) =>
              v == null ||
              !(equipmentClass == 'Bard'
                      ? musicalInstruments
                      : [...artisanTools, ...musicalInstruments])
                  .contains(v),
        ) ||
        classTools.toSet().length != classTools.length) {
      return 'Choose different class tool or instrument proficiencies.';
    }
    final trained = <String>{
      ...bg.skills,
      if (choices['speciesSkill'] != null) choices['speciesSkill']!,
    };
    if (classTools.contains(backgroundToolName)) {
      return 'Class and background tool training overlap; choose another class tool.';
    }
    final tools = <String>{
      backgroundToolName,
      ...classTools.whereType<String>(),
      if (equipmentClass == 'Druid') 'Herbalism Kit',
      if (equipmentClass == 'Rogue') 'Thieves’ Tools',
    };
    for (final slot in featSlots.entries) {
      if (slot.value == 'magicInitiate') {
        final list = magicClassFor(slot.key);
        if (!['Cleric', 'Druid', 'Wizard'].contains(list)) {
          return 'Choose the Magic Initiate spell list.';
        }
        if (![
          'intelligence',
          'wisdom',
          'charisma',
        ].contains(choices['${slot.key}.ability'])) {
          return 'Choose the Magic Initiate casting ability.';
        }
        if (slot.key == 'human' &&
            bg.feat == 'magicInitiate' &&
            list == bg.magicClass) {
          return 'Repeated Magic Initiate must use a different spell list.';
        }
        final names = [
          for (var n = 1; n <= 3; n++) choices['${slot.key}.spell$n'],
        ];
        if (names.toSet().length != 3) {
          return 'Choose two different cantrips and a level-1 spell.';
        }
        for (var n = 0; n < 3; n++) {
          final spell = originSpellMetadata[names[n]];
          if (spell == null ||
              spell['level'] != (n == 2 ? 1 : 0) ||
              !(spell['classes'] as List).contains(list)) {
            return 'Choose eligible Magic Initiate spells from the selected class list.';
          }
        }
      }
      if (['skilled', 'crafter', 'musician'].contains(slot.value)) {
        for (var n = 1; n <= 3; n++) {
          final value = choices['${slot.key}.training$n'];
          if (value == null) {
            return 'Complete all three ${originFeats[slot.value]} proficiencies.';
          }
          if (slot.value == 'crafter' && !artisanTools.contains(value) ||
              slot.value == 'musician' && !musicalInstruments.contains(value)) {
            return 'Choose an eligible tool or instrument.';
          }
          if (value.startsWith('skill:')) {
            if (!standardSkills.any((s) => s.id == value.substring(6))) {
              return 'Choose an eligible skill.';
            }
            if (!trained.add(value.substring(6))) {
              return 'Choose different skill proficiencies; backgrounds and species already grant their listed skills.';
            }
          } else if (slot.value == 'skilled' &&
              (!value.startsWith('tool:') ||
                  !originToolChoices.contains(value.substring(5)))) {
            return 'Choose an eligible tool.';
          } else if (!tools.add(
            value.startsWith('tool:') ? value.substring(5) : value,
          )) {
            return 'Choose different tool proficiencies.';
          }
        }
      }
    }
    final startingClass = BuiltInClass.named(equipmentClass);
    if (!recordedOnly &&
        startingClass != null &&
        standardSkills
                .where(
                  (skill) =>
                      startingClass.allowsSkill(skill.id) &&
                      !skillIds.contains(skill.id),
                )
                .length <
            startingClass.skillCount) {
      return 'Leave at least ${startingClass.skillCount} ${startingClass.label} class skill choices available by adjusting origin skill choices.';
    }
    if (!recordedOnly &&
        (!['A', 'B', 'C'].contains(classEquipment) ||
            classEquipment == 'C' && equipmentClass != 'Fighter' ||
            !['A', 'B'].contains(backgroundEquipment))) {
      return 'Choose starting equipment or gold.';
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'speciesId': speciesId,
    'backgroundId': backgroundId,
    'abilityBonuses': abilityBonuses.map((k, v) => MapEntry(k.name, v)),
    'choices': choices,
    'languages': languages,
    'equipmentClass': equipmentClass,
    'classEquipment': classEquipment,
    'backgroundEquipment': backgroundEquipment,
    'managedGrants': managedGrants,
    'recordedOnly': recordedOnly,
  };
  factory CharacterOrigin.fromJson(
    Map<String, Object?> json,
  ) => CharacterOrigin(
    speciesId: json['speciesId'] as String,
    backgroundId: json['backgroundId'] as String,
    abilityBonuses: {
      for (final e in (json['abilityBonuses'] as Map<String, Object?>).entries)
        if (Ability.values.where((a) => a.name == e.key).firstOrNull
            case final Ability a)
          a: e.value as int,
    },
    choices: (json['choices'] as Map<String, Object?>).cast<String, String>(),
    languages: (json['languages'] as List).cast<String>(),
    equipmentClass: json['equipmentClass'] as String,
    classEquipment: json['classEquipment'] as String,
    backgroundEquipment: json['backgroundEquipment'] as String,
    managedGrants: json['managedGrants'] as bool? ?? true,
    recordedOnly: json['recordedOnly'] as bool? ?? false,
  );
}
