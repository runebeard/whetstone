import '../content/warlock_invocations.dart';
import 'ability.dart';
import 'character_biography.dart';
import 'built_in_class.dart';
import 'character_origin.dart';
import 'check_roll.dart';
import 'character_action.dart';
import 'character_resource.dart';
import 'epic_boon.dart';
import 'feature.dart';
import 'inventory_item.dart';
import 'journal_entry.dart';
import 'metamagic.dart';
import 'skill.dart';
import 'spell.dart';
import 'weapon.dart';

enum HunterPrey {
  colossusSlayer('Colossus Slayer'),
  hordeBreaker('Horde Breaker');

  const HunterPrey(this.label);
  final String label;
}

enum HunterDefense {
  escapeTheHorde('Escape the Horde'),
  multiattackDefense('Multiattack Defense');

  const HunterDefense(this.label);
  final String label;
}

enum DivineOrder {
  protector(
    'Protector',
    'Martial weapon proficiency and Heavy armor training. Confirm equipment proficiency at the table.',
  ),
  thaumaturge(
    'Thaumaturge',
    'Learn one extra Cleric cantrip in the Spellbook. Intelligence (Arcana and Religion) checks gain your Wisdom modifier, minimum +1.',
  );

  const DivineOrder(this.label, this.guidance);
  final String label;
  final String guidance;
}

enum PrimalOrder {
  magician('Magician'),
  warden('Warden');

  const PrimalOrder(this.label);
  final String label;
}

enum BlessedStrikes {
  divineStrike(
    'Divine Strike',
    'After a weapon attack hits on your turn, roll extra Radiant or Necrotic damage once this turn.',
  ),
  potentSpellcasting(
    'Potent Spellcasting',
    'Add Wisdom to marked Cleric cantrip damage. At Cleric level 14, a qualifying cast can grant temporary HP after it damages a creature.',
  );

  const BlessedStrikes(this.label, this.guidance);
  final String label;
  final String guidance;
}

enum ElementalFury {
  potentSpellcasting('Potent Spellcasting'),
  primalStrike('Primal Strike');

  const ElementalFury(this.label);
  final String label;
}

enum DraconicAffinity {
  acid('Acid'),
  cold('Cold'),
  fire('Fire'),
  lightning('Lightning'),
  poison('Poison');

  const DraconicAffinity(this.label);
  final String label;
}

/// Preference for future class gains. The stored maximum remains authoritative.
enum HitPointMethod { average, manual }

class Character {
  final String id;
  final String name;
  final String characterClass;
  final CharacterOrigin? origin;
  final Map<String, int> additionalClassLevels;
  final Map<String, String> subclasses;
  final PrimalOrder? primalOrder;
  final DivineOrder? divineOrder;
  final ElementalFury? elementalFury;
  final BlessedStrikes? blessedStrikes;
  final Set<String> clericCantripIds;
  final Set<String> druidCantripIds;
  final Set<String> sorcererSpellIds;
  // Explicit spellbook ownership for imported or hand-entered spells.
  final Set<String> wizardBookIds;
  final Set<String> wizardMasteredSpellIds;
  final Set<String> wizardSignatureSpellIds;
  final int? warlockInvocationThroughLevel;
  final EpicBoon? epicBoon;
  // Only explicitly deferred milestones are recoverable in older saves.
  final Set<String> pendingImprovements;
  // Persist spent milestones if the character's class split is later corrected.
  final Set<String> claimedImprovements;
  final Ability? epicBoonAbility;
  final Set<Metamagic> metamagicOptions;
  final int? draconicHpBonus;
  final DraconicAffinity? elementalAffinity;
  // A live effect supplied by the session; never serialized in the definition.
  final bool innateSorceryActive;
  final Map<String, int> skillModifierMinimums;
  final Map<Ability, int> saveModifierMinimums;
  // Derived live bonuses are not part of the saved character definition.
  final int savingThrowBonus;
  final int dexteritySavingThrowBonus;
  final int magicItemSavingThrowBonus;
  final int magicItemSpellAttackBonus;
  final int magicItemSpellSaveDcBonus;
  final int magicItemAbilityCheckBonus;
  final int magicItemSleightOfHandBonus;
  final bool magicItemFreeAction;
  final bool magicItemWebImmunity;
  final Set<String> magicItemResistances;
  final bool magicItemPoisonImmunity;
  final bool magicItemColdReduction;
  final bool magicItemDoubleHitDiceHealing;
  // Keep recovered class rules intact until their format can be decoded.
  final Object? savedClassRules;
  final int level;
  final int currentHp;
  final int maxHp;
  final HitPointMethod hitPointMethod;
  final int armourClass;
  final int initiativeModifier;
  final int? walkingSpeedOverride;
  final bool tracksHitDice;
  final CharacterBiography biography;
  int get baseWalkingSpeed => walkingSpeedOverride ?? origin?.speed ?? 30;
  final String status;
  final Map<Ability, int> abilityScores;
  final int proficiencyBonus;
  final List<Skill> skills;
  final Map<String, SkillProficiency> skillProficiencies;
  final Set<String> additionalLanguages;
  final HunterPrey? hunterPrey;
  final HunterDefense? hunterDefense;
  final bool rangerArchery;
  // Older saves only recorded the Ranger grant.
  final String? archeryClass;
  final String? twoWeaponFightingClass;
  final String? defenseStyleClass;
  final String? greatWeaponStyleClass;
  String? get archerySource => rangerArchery ? 'Ranger' : archeryClass;

  bool get hasFightingStyleFeature =>
      levelInClass('Fighter') >= 1 ||
      levelInClass('Paladin') >= 2 ||
      levelInClass('Ranger') >= 2;

  static String styleFeatSource(String style) => 'Feat · $style';

  bool hasStyleGrant(String? source) => switch (source) {
    final String label when label.startsWith('Feat · ') =>
      hasFightingStyleFeature &&
          features.any((feature) => feature.id == advancementFeatId(label)),
    'Fighter' => levelInClass('Fighter') >= 1,
    'Champion' => championLevel >= 10,
    'Ranger' => levelInClass('Ranger') >= 2 && druidicWarriorCantrips.isEmpty,
    'Paladin' => levelInClass('Paladin') >= 2 && blessedWarriorCantrips.isEmpty,
    _ => false,
  };

  List<String> get unspentStyleGrants {
    final used = {
      archerySource,
      twoWeaponFightingClass,
      defenseStyleClass,
      greatWeaponStyleClass,
    };
    // Grant the normal Fighter choice first so later level edits suppress
    // only the additional Champion style.
    return [
      if (hasStyleGrant('Fighter') && !used.contains('Fighter'))
        'Fighter'
      else if (hasStyleGrant('Champion') && !used.contains('Champion'))
        'Champion',
      for (final grant in ['Ranger', 'Paladin'])
        if (hasStyleGrant(grant) && !used.contains(grant)) grant,
    ];
  }

  bool get hasRangerArchery => archerySource == 'Ranger' && hasArchery;
  bool get hasArchery => hasStyleGrant(archerySource);
  List<String> get archeryOptions =>
      archerySource == null ? unspentStyleGrants : [];
  bool get hasTwoWeaponFighting =>
      hasStyleGrant(twoWeaponFightingClass) &&
      twoWeaponFightingClass != archerySource;
  List<String> get twoWeaponFightingOptions =>
      twoWeaponFightingClass == null ? unspentStyleGrants : [];
  bool get hasDefenseStyle =>
      hasStyleGrant(defenseStyleClass) &&
      defenseStyleClass != archerySource &&
      defenseStyleClass != twoWeaponFightingClass;
  bool get hasGreatWeaponStyle =>
      hasStyleGrant(greatWeaponStyleClass) &&
      greatWeaponStyleClass != archerySource &&
      greatWeaponStyleClass != twoWeaponFightingClass &&
      greatWeaponStyleClass != defenseStyleClass;

  int defenseBonusFor(Iterable<InventoryItem> equipment) =>
      hasDefenseStyle &&
          equipment.any(
            (item) =>
                item.equipped &&
                !item.isDepleted &&
                (item.armourDetails != null
                    ? !item.armourDetails!.isShield
                    : item.armourReferenceName != null &&
                          item.armourReferenceName != 'shield'),
          )
      ? 1
      : 0;
  // This existing saved confirmation also applies to Fast Movement.
  final bool rovingWithoutHeavyArmour;
  final bool heavyArmourConfirmed;
  final bool monkUnarmoredConfirmed;
  bool get hasFastHands => subclassLevel(BuiltInClass.rogue) >= 3;
  int get attunementCapacity => hasUseMagicDevice ? 4 : 3;

  bool get hasUseMagicDevice => subclassLevel(BuiltInClass.rogue) >= 13;
  bool get hasReliableTalent => levelInClass('Rogue') >= 7;
  bool get hasSlipperyMind => levelInClass('Rogue') >= 15;
  bool get hasElusive => levelInClass('Rogue') >= 18;

  bool get hasSupremeSneak =>
      levelInClass('Rogue') >= 9 && subclasses['Rogue'] == 'Thief';

  bool get hasThiefReflexes =>
      levelInClass('Rogue') >= 17 && subclasses['Rogue'] == 'Thief';

  bool get hasSecondStoryWork =>
      levelInClass('Rogue') >= 3 && subclasses['Rogue'] == 'Thief';

  bool get hasRoving => levelInClass('Ranger') >= 6;
  int get rovingSpeedBonus =>
      hasRoving && rovingWithoutHeavyArmour && !heavyArmourConfirmed ? 10 : 0;
  bool get hasFastMovement => levelInClass('Barbarian') >= 5;
  int get fastMovementSpeedBonus =>
      hasFastMovement && rovingWithoutHeavyArmour && !heavyArmourConfirmed
      ? 10
      : 0;
  String get movementArmourFeature => switch ((hasRoving, hasFastMovement)) {
    (true, true) => 'Roving and Fast Movement',
    (true, false) => 'Roving',
    _ => 'Fast Movement',
  };
  final Set<String> druidicWarriorCantrips;
  final Set<String> blessedWarriorCantrips;
  final int? blessedWarriorThroughLevel;
  // Null preserves older recovery saves with table-managed known forms.
  final List<String>? knownWildShapeForms;
  bool get hasDefensiveTactics =>
      hasHunterSubclass && levelInClass('Ranger') >= 7;
  bool get hasHunterSubclass =>
      levelInClass('Ranger') >= 3 && subclasses['Ranger'] == 'Hunter';
  Set<String> get knownLanguages => {
    'Common',
    if (levelInClass('Druid') > 0) 'Druidic',
    if (levelInClass('Rogue') > 0) 'Thieves’ Cant',
    ...?origin?.languages,
    ...additionalLanguages,
  };
  final List<Weapon> weapons;
  final List<Spell> spells;
  final Set<String> initiallyPinnedActionKeys;
  final Set<Ability> savingThrowProficiencies;
  final List<CharacterResource> resources;
  final List<InventoryItem> initialInventory;
  final List<Feature> features;
  final List<JournalEntry> journalEntries;

  Character({
    this.id = 'test-character',
    required this.name,
    required this.characterClass,
    this.origin,
    this.additionalClassLevels = const {},
    this.subclasses = const {},
    this.primalOrder,
    this.divineOrder,
    this.elementalFury,
    this.blessedStrikes,
    this.clericCantripIds = const {},
    this.druidCantripIds = const {},
    this.sorcererSpellIds = const {},
    this.wizardBookIds = const {},
    this.wizardMasteredSpellIds = const {},
    this.wizardSignatureSpellIds = const {},
    this.warlockInvocationThroughLevel,
    this.epicBoon,
    this.pendingImprovements = const {},
    this.claimedImprovements = const {},
    this.epicBoonAbility,
    this.metamagicOptions = const {},
    this.draconicHpBonus,
    this.elementalAffinity,
    this.innateSorceryActive = false,
    this.skillModifierMinimums = const {},
    this.saveModifierMinimums = const {},
    this.savingThrowBonus = 0,
    this.dexteritySavingThrowBonus = 0,
    this.magicItemSavingThrowBonus = 0,
    this.magicItemSpellAttackBonus = 0,
    this.magicItemSpellSaveDcBonus = 0,
    this.magicItemAbilityCheckBonus = 0,
    this.magicItemSleightOfHandBonus = 0,
    this.magicItemFreeAction = false,
    this.magicItemWebImmunity = false,
    this.magicItemResistances = const {},
    this.magicItemPoisonImmunity = false,
    this.magicItemColdReduction = false,
    this.magicItemDoubleHitDiceHealing = false,
    this.savedClassRules,
    required this.level,
    required this.currentHp,
    required this.maxHp,
    this.hitPointMethod = HitPointMethod.average,
    required this.armourClass,
    required this.initiativeModifier,
    this.walkingSpeedOverride,
    this.tracksHitDice = true,
    this.biography = const CharacterBiography(),
    required this.status,
    this.abilityScores = const {},
    this.proficiencyBonus = 2,
    this.skills = standardSkills,
    this.skillProficiencies = const {},
    this.additionalLanguages = const {},
    this.hunterPrey,
    this.hunterDefense,
    this.rangerArchery = false,
    this.archeryClass,
    this.defenseStyleClass,
    this.greatWeaponStyleClass,
    this.twoWeaponFightingClass,
    this.rovingWithoutHeavyArmour = false,
    this.heavyArmourConfirmed = false,
    this.monkUnarmoredConfirmed = false,
    this.druidicWarriorCantrips = const {},
    this.blessedWarriorCantrips = const {},
    this.blessedWarriorThroughLevel,
    this.knownWildShapeForms,
    this.weapons = const [],
    this.spells = const [],
    this.initiallyPinnedActionKeys = const {},
    this.savingThrowProficiencies = const {},
    this.resources = const [],
    this.initialInventory = const [],
    this.features = const [],
    this.journalEntries = const [],
  });

  Character copyWith({
    String? id,
    String? name,
    String? characterClass,
    CharacterOrigin? origin,
    bool clearOrigin = false,
    Map<String, int>? additionalClassLevels,
    Map<String, String>? subclasses,
    PrimalOrder? primalOrder,
    bool clearPrimalOrder = false,
    DivineOrder? divineOrder,
    bool clearDivineOrder = false,
    ElementalFury? elementalFury,
    bool clearElementalFury = false,
    BlessedStrikes? blessedStrikes,
    bool clearBlessedStrikes = false,
    Set<String>? clericCantripIds,
    Set<String>? druidCantripIds,
    Set<String>? sorcererSpellIds,
    Set<String>? wizardBookIds,
    Set<String>? wizardMasteredSpellIds,
    Set<String>? wizardSignatureSpellIds,
    int? warlockInvocationThroughLevel,
    EpicBoon? epicBoon,
    Set<String>? pendingImprovements,
    Set<String>? claimedImprovements,
    Ability? epicBoonAbility,
    Set<Metamagic>? metamagicOptions,
    int? draconicHpBonus,
    DraconicAffinity? elementalAffinity,
    bool? innateSorceryActive,
    Map<String, int>? skillModifierMinimums,
    Map<Ability, int>? saveModifierMinimums,
    int? savingThrowBonus,
    int? dexteritySavingThrowBonus,
    int? magicItemSavingThrowBonus,
    int? magicItemSpellAttackBonus,
    int? magicItemSpellSaveDcBonus,
    int? magicItemAbilityCheckBonus,
    int? magicItemSleightOfHandBonus,
    bool? magicItemFreeAction,
    bool? magicItemWebImmunity,
    Set<String>? magicItemResistances,
    bool? magicItemPoisonImmunity,
    bool? magicItemColdReduction,
    bool? magicItemDoubleHitDiceHealing,
    int? level,
    int? currentHp,
    int? maxHp,
    HitPointMethod? hitPointMethod,
    int? armourClass,
    int? initiativeModifier,
    int? walkingSpeedOverride,
    bool? tracksHitDice,
    bool clearWalkingSpeedOverride = false,
    CharacterBiography? biography,
    String? status,
    Map<Ability, int>? abilityScores,
    int? proficiencyBonus,
    Map<String, SkillProficiency>? skillProficiencies,
    Set<String>? additionalLanguages,
    bool clearHunterPrey = false,
    bool clearHunterDefense = false,
    HunterPrey? hunterPrey,
    HunterDefense? hunterDefense,
    bool? rangerArchery,
    String? archeryClass,
    String? defenseStyleClass,
    String? greatWeaponStyleClass,
    String? twoWeaponFightingClass,
    bool? rovingWithoutHeavyArmour,
    bool? heavyArmourConfirmed,
    bool? monkUnarmoredConfirmed,
    Set<String>? druidicWarriorCantrips,
    Set<String>? blessedWarriorCantrips,
    int? blessedWarriorThroughLevel,
    List<String>? knownWildShapeForms,
    Set<Ability>? savingThrowProficiencies,
    Set<String>? initiallyPinnedActionKeys,
    List<InventoryItem>? initialInventory,
    List<Weapon>? weapons,
    List<Spell>? spells,
    List<CharacterResource>? resources,
    List<Feature>? features,
    List<JournalEntry>? journalEntries,
  }) {
    return Character(
      id: id ?? this.id,
      name: name ?? this.name,
      characterClass: characterClass ?? this.characterClass,
      origin: clearOrigin ? null : origin ?? this.origin,
      additionalClassLevels:
          additionalClassLevels ?? this.additionalClassLevels,
      subclasses: subclasses ?? this.subclasses,
      primalOrder: clearPrimalOrder ? null : primalOrder ?? this.primalOrder,
      divineOrder: clearDivineOrder ? null : divineOrder ?? this.divineOrder,
      elementalFury: clearElementalFury
          ? null
          : elementalFury ?? this.elementalFury,
      blessedStrikes: clearBlessedStrikes
          ? null
          : blessedStrikes ?? this.blessedStrikes,
      clericCantripIds: clericCantripIds ?? this.clericCantripIds,
      druidCantripIds: druidCantripIds ?? this.druidCantripIds,
      sorcererSpellIds: sorcererSpellIds ?? this.sorcererSpellIds,
      wizardBookIds: wizardBookIds ?? this.wizardBookIds,
      wizardMasteredSpellIds:
          wizardMasteredSpellIds ?? this.wizardMasteredSpellIds,
      wizardSignatureSpellIds:
          wizardSignatureSpellIds ?? this.wizardSignatureSpellIds,
      warlockInvocationThroughLevel:
          warlockInvocationThroughLevel ?? this.warlockInvocationThroughLevel,
      epicBoon: epicBoon ?? this.epicBoon,
      pendingImprovements: pendingImprovements ?? this.pendingImprovements,
      claimedImprovements: claimedImprovements ?? this.claimedImprovements,
      epicBoonAbility: epicBoonAbility ?? this.epicBoonAbility,
      metamagicOptions: metamagicOptions ?? this.metamagicOptions,
      draconicHpBonus: draconicHpBonus ?? this.draconicHpBonus,
      elementalAffinity: elementalAffinity ?? this.elementalAffinity,
      innateSorceryActive: innateSorceryActive ?? this.innateSorceryActive,
      skillModifierMinimums:
          skillModifierMinimums ?? this.skillModifierMinimums,
      saveModifierMinimums: saveModifierMinimums ?? this.saveModifierMinimums,
      savingThrowBonus: savingThrowBonus ?? this.savingThrowBonus,
      dexteritySavingThrowBonus:
          dexteritySavingThrowBonus ?? this.dexteritySavingThrowBonus,
      magicItemSavingThrowBonus:
          magicItemSavingThrowBonus ?? this.magicItemSavingThrowBonus,
      magicItemSpellAttackBonus:
          magicItemSpellAttackBonus ?? this.magicItemSpellAttackBonus,
      magicItemSpellSaveDcBonus:
          magicItemSpellSaveDcBonus ?? this.magicItemSpellSaveDcBonus,
      magicItemAbilityCheckBonus:
          magicItemAbilityCheckBonus ?? this.magicItemAbilityCheckBonus,
      magicItemSleightOfHandBonus:
          magicItemSleightOfHandBonus ?? this.magicItemSleightOfHandBonus,
      magicItemFreeAction: magicItemFreeAction ?? this.magicItemFreeAction,
      magicItemWebImmunity: magicItemWebImmunity ?? this.magicItemWebImmunity,
      magicItemResistances: magicItemResistances ?? this.magicItemResistances,
      magicItemPoisonImmunity:
          magicItemPoisonImmunity ?? this.magicItemPoisonImmunity,
      magicItemColdReduction:
          magicItemColdReduction ?? this.magicItemColdReduction,
      magicItemDoubleHitDiceHealing:
          magicItemDoubleHitDiceHealing ?? this.magicItemDoubleHitDiceHealing,
      savedClassRules: savedClassRules,
      level: level ?? this.level,
      currentHp: currentHp ?? this.currentHp,
      maxHp: maxHp ?? this.maxHp,
      hitPointMethod: hitPointMethod ?? this.hitPointMethod,
      armourClass: armourClass ?? this.armourClass,
      initiativeModifier: initiativeModifier ?? this.initiativeModifier,
      walkingSpeedOverride: clearWalkingSpeedOverride
          ? null
          : walkingSpeedOverride ?? this.walkingSpeedOverride,
      tracksHitDice: tracksHitDice ?? this.tracksHitDice,
      biography: biography ?? this.biography,
      status: status ?? this.status,
      abilityScores: abilityScores ?? this.abilityScores,
      proficiencyBonus: proficiencyBonus ?? this.proficiencyBonus,
      skills: skills,
      skillProficiencies: skillProficiencies ?? this.skillProficiencies,
      additionalLanguages: additionalLanguages ?? this.additionalLanguages,
      hunterPrey: clearHunterPrey ? null : hunterPrey ?? this.hunterPrey,
      hunterDefense: clearHunterDefense
          ? null
          : hunterDefense ?? this.hunterDefense,
      rangerArchery: rangerArchery ?? this.rangerArchery,
      archeryClass: archeryClass ?? this.archeryClass,
      defenseStyleClass: defenseStyleClass ?? this.defenseStyleClass,
      greatWeaponStyleClass:
          greatWeaponStyleClass ?? this.greatWeaponStyleClass,
      twoWeaponFightingClass:
          twoWeaponFightingClass ?? this.twoWeaponFightingClass,
      rovingWithoutHeavyArmour:
          rovingWithoutHeavyArmour ?? this.rovingWithoutHeavyArmour,
      heavyArmourConfirmed: heavyArmourConfirmed ?? this.heavyArmourConfirmed,
      monkUnarmoredConfirmed:
          monkUnarmoredConfirmed ?? this.monkUnarmoredConfirmed,
      druidicWarriorCantrips:
          druidicWarriorCantrips ?? this.druidicWarriorCantrips,
      blessedWarriorCantrips:
          blessedWarriorCantrips ?? this.blessedWarriorCantrips,
      blessedWarriorThroughLevel:
          blessedWarriorThroughLevel ?? this.blessedWarriorThroughLevel,
      knownWildShapeForms: knownWildShapeForms ?? this.knownWildShapeForms,
      weapons: weapons ?? this.weapons,
      spells: spells ?? this.spells,
      initiallyPinnedActionKeys:
          initiallyPinnedActionKeys ?? this.initiallyPinnedActionKeys,
      savingThrowProficiencies:
          savingThrowProficiencies ?? this.savingThrowProficiencies,
      resources: resources ?? this.resources,
      initialInventory: initialInventory ?? this.initialInventory,
      features: features ?? this.features,
      journalEntries: journalEntries ?? this.journalEntries,
    );
  }

  Map<String, Object> toJson() {
    return {
      'id': id,
      'name': name,
      'characterClass': characterClass,
      'hunterPrey': ?hunterPrey?.name,
      'hunterDefense': ?hunterDefense?.name,
      if (rangerArchery) 'rangerArchery': true,
      if (!rangerArchery) 'archeryClass': ?archeryClass,
      'defenseStyleClass': ?defenseStyleClass,
      'greatWeaponStyleClass': ?greatWeaponStyleClass,
      'twoWeaponFightingClass': ?twoWeaponFightingClass,
      if (rovingWithoutHeavyArmour) 'rovingWithoutHeavyArmour': true,
      if (heavyArmourConfirmed) 'heavyArmourConfirmed': true,
      if (monkUnarmoredConfirmed) 'monkUnarmoredConfirmed': true,
      if (druidicWarriorCantrips.isNotEmpty)
        'druidicWarriorCantrips': druidicWarriorCantrips.toList(),
      if (blessedWarriorCantrips.isNotEmpty)
        'blessedWarriorCantrips': blessedWarriorCantrips.toList()..sort(),
      'blessedWarriorThroughLevel': ?blessedWarriorThroughLevel,
      if (knownWildShapeForms != null)
        'knownWildShapeForms': [...knownWildShapeForms!],
      if (additionalLanguages.isNotEmpty)
        'additionalLanguages': additionalLanguages.toList(),
      'origin': ?origin?.toJson(),
      if (additionalClassLevels.isNotEmpty)
        'additionalClassLevels': additionalClassLevels,
      if (subclasses.isNotEmpty) 'subclasses': subclasses,
      'primalOrder': ?primalOrder?.name,
      'divineOrder': ?divineOrder?.name,
      'elementalFury': ?elementalFury?.name,
      'blessedStrikes': ?blessedStrikes?.name,
      if (clericCantripIds.isNotEmpty)
        'clericCantripIds': clericCantripIds.toList(),
      if (druidCantripIds.isNotEmpty)
        'druidCantripIds': druidCantripIds.toList(),
      if (sorcererSpellIds.isNotEmpty)
        'sorcererSpellIds': sorcererSpellIds.toList(),
      if (wizardBookIds.isNotEmpty) 'wizardBookIds': wizardBookIds.toList(),
      if (wizardMasteredSpellIds.isNotEmpty)
        'wizardMasteredSpellIds': wizardMasteredSpellIds.toList(),
      if (wizardSignatureSpellIds.isNotEmpty)
        'wizardSignatureSpellIds': wizardSignatureSpellIds.toList(),
      'warlockInvocationThroughLevel': ?warlockInvocationThroughLevel,
      'epicBoon': ?epicBoon?.name,
      if (claimedImprovements.isNotEmpty)
        'claimedImprovements': (claimedImprovements.toList()..sort()),
      if (pendingImprovements.isNotEmpty)
        'pendingImprovements': pendingImprovements.toList(),
      'epicBoonAbility': ?epicBoonAbility?.name,
      if (metamagicOptions.isNotEmpty)
        'metamagicOptions': metamagicOptions
            .map((option) => option.name)
            .toList(),
      'draconicHpBonus': ?draconicHpBonus,
      'elementalAffinity': ?elementalAffinity?.name,
      'savedClassRules': ?savedClassRules,
      'level': level,
      'currentHp': currentHp,
      'maxHp': maxHp,
      if (hitPointMethod != HitPointMethod.average)
        'hitPointMethod': hitPointMethod.name,
      'armourClass': armourClass,
      'initiativeModifier': initiativeModifier,
      'walkingSpeedOverride': ?walkingSpeedOverride,
      if (!tracksHitDice) 'tracksHitDice': false,
      if (biography.values.isNotEmpty) 'biography': biography.toJson(),
      'status': status,
      'abilityScores': abilityScores.map(
        (ability, score) => MapEntry(ability.name, score),
      ),
      'proficiencyBonus': proficiencyBonus,
      'skillProficiencies': skillProficiencies.map(
        (skill, proficiency) => MapEntry(skill, proficiency.name),
      ),
      'weapons': weapons
          .map(
            (weapon) => {
              'id': weapon.id,
              'name': weapon.name,
              'attackModifier': weapon.attackModifier,
              'damage': weapon.damage,
              'damageFormula': weapon.damageFormula,
              'versatileDamageFormula': ?weapon.versatileDamageFormula,
              if (weapon.usesStrength) 'usesStrength': true,
              'ammunitionName': ?weapon.ammunitionName,
              'category': ?weapon.category?.name,
              'mastery': ?weapon.mastery?.name,
              if (weapon.properties.isNotEmpty) 'properties': weapon.properties,
              'normalRange': ?weapon.normalRange,
              'longRange': ?weapon.longRange,
              'damageType': weapon.damageType,
              'range': weapon.range,
            },
          )
          .toList(),
      'spells': spells
          .map(
            (spell) => {
              'id': spell.id,
              'name': spell.name,
              'level': spell.level,
              'prepared': spell.prepared,
              if (spell.concentration) 'concentration': true,
              if (spell.repeatableEffect) 'repeatableEffect': true,
              if (spell.rollEffectOnCast) 'rollEffectOnCast': true,
              if (spell.ritual) 'ritual': true,
              'castingAbility': ?spell.castingAbility?.name,
              if (spell.deriveAttackModifier) 'deriveAttackModifier': true,
              'savingThrowAbility': ?spell.savingThrowAbility?.name,
              if (spell.halfDamageOnSave) 'halfDamageOnSave': true,
              if (spell.scaleCantripDamage) 'scaleCantripDamage': true,
              if (spell.additionalDicePerSlotLevel > 0)
                'additionalDicePerSlotLevel': spell.additionalDicePerSlotLevel,
              if (spell.addCastingModifierToDamage)
                'addCastingModifierToDamage': true,
              'castingTime': ?spell.castingTime,
              'range': ?spell.range,
              'duration': ?spell.duration,
              'components': ?spell.components,
              'summary': spell.summary,
              'rollModifier': spell.rollModifier,
              'damageFormula': spell.damageFormula,
              'damageType': spell.damageType,
            },
          )
          .toList(),
      'initiallyPinnedActionKeys': initiallyPinnedActionKeys.toList()..sort(),
      'savingThrowProficiencies':
          savingThrowProficiencies.map((ability) => ability.name).toList()
            ..sort(),
      'resources': resources
          .map(
            (resource) => {
              'id': resource.id,
              'name': resource.name,
              'maximum': resource.maximum,
              'initialValue': resource.initialValue,
              'rechargePeriod': resource.rechargePeriod.name,
            },
          )
          .toList(),
      'initialInventory': initialInventory
          .map((item) => item.toJson())
          .toList(),
      'features': features
          .map(
            (feature) => {
              'id': feature.id,
              'name': feature.name,
              'summary': feature.summary,
              'rollModifier': feature.rollModifier,
            },
          )
          .toList(),
      'journalEntries': journalEntries.map((entry) => entry.toJson()).toList(),
    };
  }

  factory Character.fromJson(Map<String, Object?> json) {
    if (json.containsKey('classLevels')) {
      throw const FormatException(
        'This Beta 5 character needs conversion before import. Its class, resource and live-state formats are not yet supported by the recovery build. Keep the original export; it has not been changed.',
      );
    }
    final abilityScoresJson = json['abilityScores'] as Map<String, Object?>;
    final skillsJson = json['skillProficiencies'] as Map<String, Object?>;
    final rawForms = json['knownWildShapeForms'];
    if (rawForms != null &&
        (rawForms is! List ||
            rawForms.length > 64 ||
            rawForms.any(
              (name) =>
                  name is! String ||
                  name.trim().isEmpty ||
                  name.length > 60 ||
                  RegExp(r'[\x00-\x1f\x7f]').hasMatch(name),
            ))) {
      throw const FormatException(
        'Known Wild Shape forms must be a list of up to 64 nonempty Beast names, each at most 60 characters.',
      );
    }
    return Character(
      id: json['id'] as String,
      name: json['name'] as String,
      rangerArchery: json['rangerArchery'] as bool? ?? false,
      archeryClass: json['archeryClass'] as String?,
      defenseStyleClass: json['defenseStyleClass'] as String?,
      greatWeaponStyleClass: json['greatWeaponStyleClass'] as String?,
      twoWeaponFightingClass: json['twoWeaponFightingClass'] as String?,
      rovingWithoutHeavyArmour:
          json['rovingWithoutHeavyArmour'] as bool? ?? false,
      heavyArmourConfirmed: json['heavyArmourConfirmed'] == true,
      monkUnarmoredConfirmed: json['monkUnarmoredConfirmed'] as bool? ?? false,
      druidicWarriorCantrips:
          ((json['druidicWarriorCantrips'] as List?) ?? const [])
              .cast<String>()
              .toSet(),
      knownWildShapeForms: rawForms == null
          ? null
          : List<String>.from(rawForms as List),
      blessedWarriorCantrips:
          (json['blessedWarriorCantrips'] as List<Object?>? ?? const [])
              .cast<String>()
              .toSet(),
      blessedWarriorThroughLevel: json['blessedWarriorThroughLevel'] as int?,
      hunterPrey: HunterPrey.values
          .where((v) => v.name == json['hunterPrey'])
          .firstOrNull,
      hunterDefense: HunterDefense.values
          .where((v) => v.name == json['hunterDefense'])
          .firstOrNull,
      additionalLanguages: ((json['additionalLanguages'] as List?) ?? const [])
          .cast<String>()
          .toSet(),
      characterClass: json['characterClass'] as String,
      origin: json['origin'] is Map<String, Object?>
          ? CharacterOrigin.fromJson(json['origin'] as Map<String, Object?>)
          : null,
      elementalFury: ElementalFury.values
          .where((choice) => choice.name == json['elementalFury'])
          .firstOrNull,
      blessedStrikes: BlessedStrikes.values
          .where((choice) => choice.name == json['blessedStrikes'])
          .firstOrNull,
      clericCantripIds: (json['clericCantripIds'] as List<Object?>? ?? const [])
          .cast<String>()
          .toSet(),
      druidCantripIds: (json['druidCantripIds'] as List<Object?>? ?? const [])
          .cast<String>()
          .toSet(),
      wizardBookIds: (json['wizardBookIds'] is List
          ? (json['wizardBookIds'] as List).whereType<String>().toSet()
          : const <String>{}),
      wizardMasteredSpellIds:
          (json['wizardMasteredSpellIds'] as List<Object?>? ?? const [])
              .whereType<String>()
              .toSet(),
      epicBoon: EpicBoon.values
          .where((boon) => boon.name == json['epicBoon'])
          .firstOrNull,
      warlockInvocationThroughLevel:
          json['warlockInvocationThroughLevel'] as int?,
      claimedImprovements: (json['claimedImprovements'] is List
          ? (json['claimedImprovements'] as List).whereType<String>().toSet()
          : const <String>{}),
      pendingImprovements: (json['pendingImprovements'] is List
          ? (json['pendingImprovements'] as List).whereType<String>().toSet()
          : const <String>{}),
      epicBoonAbility: Ability.values
          .where((ability) => ability.name == json['epicBoonAbility'])
          .firstOrNull,
      wizardSignatureSpellIds:
          (json['wizardSignatureSpellIds'] as List<Object?>? ?? const [])
              .whereType<String>()
              .toSet(),
      sorcererSpellIds: (json['sorcererSpellIds'] as List<Object?>? ?? const [])
          .cast<String>()
          .toSet(),
      draconicHpBonus: (json['draconicHpBonus'] as int?)?.clamp(0, 20),
      metamagicOptions: {
        for (final name
            in json['metamagicOptions'] as List<Object?>? ?? const [])
          for (final option in Metamagic.values)
            if (option.name == name) option,
      },
      elementalAffinity: DraconicAffinity.values
          .where((value) => value.name == json['elementalAffinity'])
          .firstOrNull,
      primalOrder: PrimalOrder.values
          .where((order) => order.name == json['primalOrder'])
          .firstOrNull,
      divineOrder: DivineOrder.values
          .where((order) => order.name == json['divineOrder'])
          .firstOrNull,
      subclasses:
          (json['subclasses'] as Map<String, Object?>?)
              ?.cast<String, String>() ??
          const {},
      additionalClassLevels:
          (json['additionalClassLevels'] as Map<String, Object?>?)
              ?.cast<String, int>() ??
          const {},
      savedClassRules: json['savedClassRules'],
      level: json['level'] as int,
      currentHp: json['currentHp'] as int,
      maxHp: json['maxHp'] as int,
      hitPointMethod: json['hitPointMethod'] == HitPointMethod.manual.name
          ? HitPointMethod.manual
          : HitPointMethod.average,
      armourClass: json['armourClass'] as int,
      initiativeModifier: json['initiativeModifier'] as int,
      walkingSpeedOverride: json['walkingSpeedOverride'] as int?,
      tracksHitDice: json['tracksHitDice'] as bool? ?? true,
      biography: CharacterBiography.fromJson(
        json['biography'] as Map<String, Object?>? ?? const {},
      ),
      status: json['status'] as String,
      abilityScores: abilityScoresJson.map(
        (ability, score) =>
            MapEntry(Ability.values.byName(ability), score as int),
      ),
      proficiencyBonus: json['proficiencyBonus'] as int,
      skillProficiencies: skillsJson.map(
        (skill, proficiency) => MapEntry(
          skill,
          SkillProficiency.values.byName(proficiency as String),
        ),
      ),
      weapons: (json['weapons'] as List<Object?>).map((value) {
        final weapon = value as Map<String, Object?>;
        return Weapon(
          id: weapon['id'] as String,
          name: weapon['name'] as String,
          attackModifier: weapon['attackModifier'] as int,
          damage: weapon['damage'] as String,
          damageFormula: weapon['damageFormula'] as String?,
          versatileDamageFormula: weapon['versatileDamageFormula'] as String?,
          usesStrength: weapon['usesStrength'] as bool? ?? false,
          ammunitionName: weapon['ammunitionName'] as String?,
          category: WeaponCategory.values.asNameMap()[weapon['category']],
          mastery: WeaponMastery.values.asNameMap()[weapon['mastery']],
          properties: (weapon['properties'] as List<Object?>? ?? const [])
              .whereType<String>()
              .toList(),
          normalRange: weapon['normalRange'] as int?,
          longRange: weapon['longRange'] as int?,
          damageType: weapon['damageType'] as String?,
          range: weapon['range'] as String?,
        );
      }).toList(),
      spells: (json['spells'] as List<Object?>).map((value) {
        final spell = value as Map<String, Object?>;
        return Spell(
          id: spell['id'] as String,
          name: spell['name'] as String,
          level: spell['level'] as int,
          prepared: spell['prepared'] as bool,
          concentration: spell['concentration'] as bool? ?? false,
          repeatableEffect: spell['repeatableEffect'] as bool? ?? false,
          rollEffectOnCast: spell['rollEffectOnCast'] as bool? ?? false,
          ritual: spell['ritual'] as bool? ?? false,
          castingAbility: _optionalAbility(spell['castingAbility']),
          deriveAttackModifier: spell['deriveAttackModifier'] as bool? ?? false,
          savingThrowAbility: _optionalAbility(spell['savingThrowAbility']),
          halfDamageOnSave: spell['halfDamageOnSave'] as bool? ?? false,
          scaleCantripDamage: spell['scaleCantripDamage'] as bool? ?? false,
          additionalDicePerSlotLevel:
              spell['additionalDicePerSlotLevel'] as int? ?? 0,
          addCastingModifierToDamage:
              spell['addCastingModifierToDamage'] as bool? ?? false,
          castingTime: spell['castingTime'] as String?,
          range: spell['range'] as String?,
          duration: spell['duration'] as String?,
          components: spell['components'] as String?,
          summary: spell['id'] == 'whetstone:quick:warlock:spell:eldritch-blast'
              ? (spell['summary'] as String).replaceFirst(
                  'At levels 5/11/17, resolve the additional beams at the table; this entry tracks one beam.',
                  'Additional beams unlock at character levels 5, 11 and 17.',
                )
              : spell['summary'] as String,
          rollModifier: spell['rollModifier'] as int?,
          damageFormula: spell['damageFormula'] as String?,
          damageType: spell['damageType'] as String?,
        ).recoverReferenceDamage();
      }).toList(),
      initiallyPinnedActionKeys:
          (json['initiallyPinnedActionKeys'] as List<Object?>)
              .cast<String>()
              .toSet(),
      savingThrowProficiencies:
          (json['savingThrowProficiencies'] as List<Object?>)
              .cast<String>()
              .map(Ability.values.byName)
              .toSet(),
      resources: (json['resources'] as List<Object?>).map((value) {
        final resource = value as Map<String, Object?>;
        return CharacterResource(
          id: resource['id'] as String,
          name: resource['name'] as String,
          maximum: resource['maximum'] as int,
          initialValue: resource['initialValue'] as int,
          rechargePeriod: RechargePeriod.values.byName(
            resource['rechargePeriod'] as String,
          ),
        );
      }).toList(),
      initialInventory: (json['initialInventory'] as List<Object?>)
          .map((value) => InventoryItem.fromJson(value as Map<String, Object?>))
          .toList(),
      features: (json['features'] as List<Object?>? ?? const []).map((value) {
        final feature = value as Map<String, Object?>;
        return Feature(
          id: feature['id'] as String,
          name: feature['name'] as String,
          summary: feature['summary'] as String,
          rollModifier: feature['rollModifier'] as int?,
        );
      }).toList(),
      journalEntries: (json['journalEntries'] as List<Object?>? ?? const [])
          .map((value) => JournalEntry.fromJson(value as Map<String, Object?>))
          .toList(),
    );
  }

  bool hasOriginFeat(String id) =>
      origin?.hasFeat(id) == true ||
      selectedWarlockLessonFeats(this).contains(id) ||
      features.any((feature) => feature.id == advancementFeatId(id));

  static String advancementFeatId(String id) => 'dnd-2024-feat-level-$id';

  int get originHpPerLevel =>
      (origin?.speciesId == 'dwarf' ? 1 : 0) + (hasOriginFeat('tough') ? 2 : 0);

  static const advancementToolPrefix = 'dnd-2024-training-tool:';

  Set<String> get toolProficiencies => {
    for (final feature in features)
      if (feature.id.startsWith(advancementToolPrefix) &&
          originToolChoices.contains(feature.name))
        feature.name,
    ...?origin?.toolProficiencies,
    if ((additionalClassLevels['Rogue'] ?? 0) > 0) 'Thieves’ Tools',
    if ((additionalClassLevels['Bard'] ?? 0) > 0)
      for (final instrument in musicalInstruments)
        if (features.any(
          (feature) => feature.id == multiclassInstrumentId(instrument),
        ))
          instrument,
    for (final choice in warlockLessonTraining(this))
      if (choice.startsWith('tool:')) choice.substring(5),
  };

  static String multiclassInstrumentId(String instrument) =>
      'whetstone:multiclass-instrument:$instrument';

  SkillProficiency proficiencyFor(Skill skill) {
    final saved = skillProficiencies[skill.id] ?? SkillProficiency.none;
    if (saved == SkillProficiency.none &&
        warlockLessonTraining(this).contains('skill:${skill.id}')) {
      return SkillProficiency.proficient;
    }
    return saved;
  }

  static Ability? _optionalAbility(Object? name) =>
      name == null ? null : Ability.values.byName(name as String);

  int? attackModifierFor(CharacterAction action) {
    if (action is Weapon && hasArchery && action.isRanged) {
      return action.attackModifier + 2;
    }
    if (action case Spell(
      deriveAttackModifier: true,
      castingAbility: final ability?,
    )) {
      return proficiencyBonus +
          abilityModifierFor(ability) +
          magicItemSpellAttackBonus;
    }
    if (action is Spell &&
        (action.isEldritchBlast ||
            action.isScorchingRay ||
            action.isGuidingBolt) &&
        action.rollModifier == null) {
      final ability =
          action.castingAbility ??
          (action.isEldritchBlast && levelInClass('Warlock') > 0
              ? Ability.charisma
              : null);
      if (ability != null) {
        return proficiencyBonus +
            abilityModifierFor(ability) +
            magicItemSpellAttackBonus;
      }
    }
    final modifier = action.rollModifier;
    return modifier == null
        ? null
        : modifier + (action is Spell ? magicItemSpellAttackBonus : 0);
  }

  bool get hasWardenTraining =>
      levelInClass('Druid') > 0 && primalOrder == PrimalOrder.warden;

  int get sneakAttackDice => (levelInClass('Rogue') + 1) ~/ 2;

  int get bardicInspirationDieSides => switch (levelInClass('Bard')) {
    >= 15 => 12,
    >= 10 => 10,
    >= 5 => 8,
    >= 1 => 6,
    _ => 0,
  };
  bool get hasFiendishResilience =>
      levelInClass('Warlock') >= 10 && subclasses['Warlock'] == 'Fiend Patron';
  bool get hasDragonWings =>
      levelInClass('Sorcerer') >= 14 &&
      subclasses['Sorcerer'] == 'Draconic Sorcery';
  bool get hasDraconicResilience =>
      levelInClass('Sorcerer') >= 3 &&
      subclasses['Sorcerer'] == 'Draconic Sorcery';
  bool get hasElementalAffinity =>
      levelInClass('Sorcerer') >= 6 &&
      subclasses['Sorcerer'] == 'Draconic Sorcery';
  bool get hasDragonCompanion =>
      levelInClass('Sorcerer') >= 18 &&
      subclasses['Sorcerer'] == 'Draconic Sorcery';
  bool knowsMetamagic(Metamagic option) =>
      Metamagic.capacity(levelInClass('Sorcerer')) > 0 &&
      metamagicOptions.length <= Metamagic.capacity(levelInClass('Sorcerer')) &&
      metamagicOptions.contains(option);
  bool benefitsFromDragonCompanion(Spell spell) =>
      hasDragonCompanion &&
      isDraconicClassSpell(spell) &&
      Spell.normalizedName(spell.name) == 'summon dragon';

  int get monkUnarmoredMovement => switch (levelInClass('Monk')) {
    >= 18 => 30,
    >= 14 => 25,
    >= 10 => 20,
    >= 6 => 15,
    >= 2 => 10,
    _ => 0,
  };

  int get martialArtsDieSides => switch (levelInClass('Monk')) {
    >= 17 => 12,
    >= 11 => 10,
    >= 5 => 8,
    >= 1 => 6,
    _ => 0,
  };

  static Feature grapplerFeature(Ability score) => Feature(
    id: Character.grapplerFeatureId,
    name: 'Grappler',
    summary:
        '${score.label} +1 applied. Once on your turn, a successful Unarmed Strike as part of the Attack action can also attempt a grapple. Attacks against a creature you grapple have Advantage. Fast Wrestler removes the extra movement cost when moving a grappled creature of your size or smaller.',
  );

  static const grapplerFeatureId = 'dnd-2024-feat-grappler';

  bool get hasGrappler =>
      level >= 4 && features.any((feature) => feature.id == grapplerFeatureId);

  int get attacksPerAction {
    final fighter = levelInClass('Fighter');
    if (fighter >= 20) return 4;
    if (fighter >= 11) return 3;
    if ([
      'Fighter',
      'Barbarian',
      'Monk',
      'Paladin',
      'Ranger',
    ].any((name) => levelInClass(name) >= 5)) {
      return 2;
    }
    return 1;
  }

  /// Class corrections can leave a subclass name in older saves.
  int subclassLevel(BuiltInClass type) {
    final rank = levelInClass(type.label);
    if (rank < 3 || subclasses[type.label] != type.basicRulesSubclass) return 0;
    return rank;
  }

  int get berserkerLevel => subclassLevel(BuiltInClass.barbarian);

  bool get hasPotentCantrip => subclassLevel(BuiltInClass.wizard) >= 3;
  bool get hasSculptSpells => subclassLevel(BuiltInClass.wizard) >= 6;
  bool get hasQuiveringPalm => subclassLevel(BuiltInClass.monk) >= 17;
  bool get hasOverchannel => subclassLevel(BuiltInClass.wizard) >= 14;
  bool get hasEmpoweredEvocation => subclassLevel(BuiltInClass.wizard) >= 10;

  bool get hasFrenzy => berserkerLevel >= 3;
  bool get hasMindlessRage => berserkerLevel >= 6;
  bool get hasRetaliation => berserkerLevel >= 10;
  bool get hasIntimidatingPresence => berserkerLevel >= 14;

  bool get hasRemarkableAthlete => championLevel >= 3;
  bool get hasHeroicWarrior => championLevel >= 10;
  bool get hasSurvivor => championLevel >= 18;

  int get championLevel => subclassLevel(BuiltInClass.fighter);

  int get weaponCriticalThreshold => switch (championLevel) {
    >= 15 => 18,
    >= 3 => 19,
    _ => 20,
  };

  /// Total level governs proficiency, but each class unlocks its own features.
  String get levelAndClasses {
    final secondary = additionalClassLevels.entries.where((e) => e.value > 0);
    if (secondary.isEmpty) return 'Level $level $characterClass';
    final breakdown = [
      '$characterClass ${levelInClass(characterClass)}',
      for (final item in secondary) '${item.key} ${item.value}',
    ];
    return 'Level $level · ${breakdown.join(' / ')}';
  }

  int levelInClass(String name) {
    final target = name.trim().toLowerCase();
    if (characterClass.trim().toLowerCase() == target) {
      return level -
          additionalClassLevels.values.fold<int>(
            0,
            (sum, count) => sum + count,
          );
    }
    for (final entry in additionalClassLevels.entries) {
      if (entry.key.trim().toLowerCase() == target) return entry.value;
    }
    return 0;
  }

  int rageDamageBonusFor(CharacterAction action) {
    if (action is! Weapon || !action.usesStrength) return 0;
    return rageDamageBonus;
  }

  int get rageDamageBonus {
    final barbarianLevel = levelInClass('Barbarian');
    return switch (barbarianLevel == 0 ? level : barbarianLevel) {
      >= 16 => 4,
      >= 9 => 3,
      _ => 2,
    };
  }

  String? damageFormulaFor(
    CharacterAction action, {
    int? slotLevel,
    bool raging = false,
    bool twoHanded = false,
    bool applyPotentSpellcasting = true,
    bool applyCantripInvocation = true,
  }) {
    if (action is Weapon) {
      final formula = twoHanded
          ? action.versatileDamageFormula
          : action.damageFormula;
      final bonus = raging ? rageDamageBonusFor(action) : 0;
      if (bonus == 0 || formula == null) return formula;
      return DiceExpression.tryParse(
            formula,
          )?.withModifierBonus(bonus).notation ??
          formula;
    }
    final formula = action is Spell && action.isEldritchBlast
        ? action.damageFormula ?? '1d10'
        : action is Spell && action.isScorchingRay
        ? action.damageFormula ?? '2d6'
        : action is Spell && action.isGuidingBolt
        ? action.damageFormula ?? '4d6'
        : action.damageFormula;
    if (action is! Spell || formula == null) return formula;

    final scales = action.isCantrip && action.scaleCantripDamage;
    final castingAbility = action.castingAbility;
    var bonus = action.addCastingModifierToDamage && castingAbility != null
        ? abilityModifierFor(castingAbility)
        : 0;
    if (applyPotentSpellcasting &&
        (benefitsFromPotentSpellcasting(action) ||
            benefitsFromClericPotentSpellcasting(action)) &&
        !(action.addCastingModifierToDamage &&
            castingAbility == Ability.wisdom)) {
      bonus += abilityModifierFor(Ability.wisdom);
    }
    if (applyCantripInvocation &&
        hasCantripInvocation(this, WarlockInvocation.agonizingBlast, action)) {
      bonus += abilityModifierFor(Ability.charisma);
    }
    final higherLevels = action.level <= 0 || action.level >= 9
        ? 0
        : ((slotLevel ?? action.level) - action.level).clamp(
            0,
            9 - action.level,
          );
    final slotDice =
        higherLevels *
        (action.isGuidingBolt
            ? 1
            : action.additionalDicePerSlotLevel.clamp(0, 9));
    if (!scales && bonus == 0 && slotDice == 0) return formula;
    final base = DiceExpression.tryParse(formula);
    if (base == null) return formula;
    final extra = scales
        ? switch (level) {
            >= 17 => 3,
            >= 11 => 2,
            >= 5 => 1,
            _ => 0,
          }
        : 0;
    return DiceExpression(
      diceCount: (base.diceCount + extra + slotDice).clamp(1, 20),
      dieSides: base.dieSides,
      modifier: base.modifier + bonus,
    ).notation;
  }

  bool benefitsFromPotentSpellcasting(Spell spell) =>
      elementalFury == ElementalFury.potentSpellcasting &&
      levelInClass('Druid') >= 7 &&
      spell.isCantrip &&
      (spell.isCircleGrant || druidCantripIds.contains(spell.id));

  bool benefitsFromClericPotentSpellcasting(Spell spell) =>
      blessedStrikes == BlessedStrikes.potentSpellcasting &&
      levelInClass('Cleric') >= 7 &&
      spell.isCantrip &&
      clericCantripIds.contains(spell.id);

  int clericCantripVitalityFor(Spell spell) =>
      levelInClass('Cleric') >= 14 &&
          benefitsFromClericPotentSpellcasting(spell)
      ? (2 * abilityModifierFor(Ability.wisdom)).clamp(0, 999)
      : 0;

  String? rangeForSpell(Spell spell) {
    final range = spell.range;
    final distance = invocationCantripRange(spell);
    if (distance == null || distance < 10) return range;
    final druidBonus =
        levelInClass('Druid') >= 15 && benefitsFromPotentSpellcasting(spell)
        ? 300
        : 0;
    final warlockBonus =
        hasCantripInvocation(this, WarlockInvocation.eldritchSpear, spell)
        ? levelInClass('Warlock') * 30
        : 0;
    return druidBonus + warlockBonus > 0
        ? '${distance + druidBonus + warlockBonus} feet'
        : range;
  }

  int? spellSaveDc(Spell spell) {
    if (spell.magicItemSaveDc case final dc?) return dc;
    final ability = spell.castingAbility;
    if (ability == null ||
        (spell.savingThrowAbility == null &&
            spell.areaControlSave == null &&
            !spell.isCounterspell &&
            !spell.isFleshToStone &&
            !spell.isPolymorph &&
            !spell.isEnlargeReduce &&
            !spell.isDetectThoughts &&
            !spell.isSanctuary &&
            !spell.isDisguiseSelf &&
            !spell.isSilentImage &&
            !spell.isConjureAnimals &&
            !spell.isConjureWoodlandBeings &&
            !spell.isConjureElemental &&
            !spell.isConjureCelestial &&
            !spell.isWallOfStone &&
            !spell.isDispelEvilAndGood &&
            !spell.isFlamingSphere &&
            !spell.isSpiritGuardians &&
            !spell.isBanishment &&
            !spell.isLevitate &&
            !spell.isHeatMetal &&
            !spell.tracksConcentrationTargets &&
            !spell.isEnsnaringStrike &&
            !spell.isSearingSmite)) {
      return null;
    }
    return 8 +
        proficiencyBonus +
        abilityModifierFor(ability) +
        magicItemSpellSaveDcBonus +
        (benefitsFromInnateSorcery(spell) ? 1 : 0);
  }

  bool benefitsFromInnateSorcery(Spell spell) =>
      innateSorceryActive &&
      levelInClass('Sorcerer') >= 1 &&
      (sorcererSpellIds.contains(spell.id) || isDraconicClassSpell(spell));

  bool isDraconicClassSpell(Spell spell) {
    final grant = Spell.draconicGrants[Spell.normalizedName(spell.name)];
    return grant != null &&
        subclasses['Sorcerer'] == 'Draconic Sorcery' &&
        levelInClass('Sorcerer') >= grant.$1 &&
        (spell.isDraconicGrant ||
            spell.castingAbility == Ability.charisma ||
            sorcererSpellIds.contains(spell.id));
  }

  bool isAlwaysPreparedSpell(Spell spell) =>
      isWizardMasteredSpell(spell) ||
      isWizardSignatureSpell(spell) ||
      (spell.isRangerGrant && levelInClass('Ranger') >= 1) ||
      spell.isPaladinGrant ||
      (spell.isBardDiscovery &&
          levelInClass('Bard') >= 6 &&
          subclasses['Bard'] == 'College of Lore') ||
      (spell.isBardCreationWord && levelInClass('Bard') >= 20) ||
      (spell.isFiendGrant &&
          subclasses['Warlock'] == 'Fiend Patron' &&
          levelInClass('Warlock') >=
              (Spell.fiendGrantLevels[spell.name] ?? 99)) ||
      (spell.isPatronContact && levelInClass('Warlock') >= 9) ||
      ((spell.isInvocationSpell || spell.isPactTomeSpell) &&
          levelInClass('Warlock') >= 1) ||
      (spell.isMysticArcanum &&
          warlockArcanumTiers(levelInClass('Warlock')).contains(spell.level)) ||
      (spell.isOriginGrant && origin?.managedGrants == true) ||
      spell.isCircleGrant ||
      isDraconicClassSpell(spell) ||
      (spell.isLifeDomainGrant &&
          subclasses['Cleric'] == 'Life Domain' &&
          levelInClass('Cleric') >=
              (Spell.lifeDomainGrants[Spell.normalizedName(spell.name)]?.$1 ??
                  99));

  bool isWizardMasteredSpell(Spell spell) =>
      levelInClass('Wizard') >= 18 &&
      spell.isWizardMasteryCandidate &&
      spells
              .where(
                (known) =>
                    known.level == spell.level &&
                    known.isWizardMasteryCandidate &&
                    wizardMasteredSpellIds.contains(known.id),
              )
              .firstOrNull
              ?.id ==
          spell.id;

  Iterable<Spell> get wizardSignatureSpells sync* {
    if (levelInClass('Wizard') < 20) return;
    final names = <String>{};
    for (final spell in spells) {
      if (spell.isWizardSignatureCandidate &&
          wizardSignatureSpellIds.contains(spell.id) &&
          names.add(Spell.normalizedName(spell.name))) {
        yield spell;
        if (names.length == 2) return;
      }
    }
  }

  bool isWizardSignatureSpell(Spell spell) =>
      spell.isWizardSignatureCandidate &&
      wizardSignatureSpells.any((known) => known.id == spell.id);

  int scoreFor(Ability ability) {
    return abilityScores[ability] ?? 10;
  }

  static const alternateBoonId = 'advancement:epic-boon-alternative';
  bool get choseAlternativeFeat => features.any((f) => f.id == alternateBoonId);

  bool get canChooseEpicBoon =>
      epicBoon == null &&
      !choseAlternativeFeat &&
      BuiltInClass.values.any((choice) => levelInClass(choice.label) >= 19);

  bool get qualifiesForSpellRecall => [
    'Bard',
    'Cleric',
    'Druid',
    'Paladin',
    'Ranger',
    'Sorcerer',
    'Wizard',
  ].any((className) => levelInClass(className) > 0);

  int abilityModifierFor(Ability ability) {
    return ((scoreFor(ability) - 10) / 2).floor();
  }

  SavingThrowCheck savingThrowFor(Ability ability) {
    final proficient =
        savingThrowProficiencies.contains(ability) ||
        levelInClass('Monk') >= 14 ||
        (hasSlipperyMind &&
            const {Ability.wisdom, Ability.charisma}.contains(ability));
    final modifier =
        abilityModifierFor(ability) + (proficient ? proficiencyBonus : 0);
    final minimum = saveModifierMinimums[ability];
    return SavingThrowCheck(
      ability: ability,
      modifier:
          (minimum != null && minimum > modifier ? minimum : modifier) +
          savingThrowBonus +
          magicItemSavingThrowBonus +
          (ability == Ability.dexterity ? dexteritySavingThrowBonus : 0),
      proficient: proficient || minimum != null,
    );
  }

  int jackOfAllTradesBonusFor(Skill skill) =>
      levelInClass('Bard') >= 2 &&
          proficiencyFor(skill) == SkillProficiency.none &&
          !skillModifierMinimums.containsKey(skill.id)
      ? proficiencyBonus ~/ 2
      : 0;

  int modifierFor(Skill skill) {
    final abilityModifier = abilityModifierFor(skill.ability);
    final proficiencyMultiplier = switch (proficiencyFor(skill)) {
      SkillProficiency.none => 0,
      SkillProficiency.proficient => 1,
      SkillProficiency.expertise => 2,
    };

    final wisdom = abilityModifierFor(Ability.wisdom);
    final primalBonus =
        primalOrder == PrimalOrder.magician &&
            levelInClass('Druid') > 0 &&
            (skill.id == 'arcana' || skill.id == 'nature')
        ? (wisdom < 1 ? 1 : wisdom)
        : 0;
    final divineBonus =
        divineOrder == DivineOrder.thaumaturge &&
            levelInClass('Cleric') > 0 &&
            skill.ability == Ability.intelligence &&
            (skill.id == 'arcana' || skill.id == 'religion')
        ? wisdom.clamp(1, 99)
        : 0;
    final modifier =
        abilityModifier +
        (proficiencyBonus * proficiencyMultiplier) +
        jackOfAllTradesBonusFor(skill) +
        primalBonus +
        divineBonus;
    final minimum = skillModifierMinimums[skill.id];
    return (minimum != null && minimum > modifier ? minimum : modifier) +
        magicItemAbilityCheckBonus +
        (skill.id == 'sleight_of_hand' && skill.ability == Ability.dexterity
            ? magicItemSleightOfHandBonus
            : 0);
  }

  SkillCheck checkFor(Skill skill) {
    final proficiency = proficiencyFor(skill);
    return SkillCheck(
      skill: skill,
      modifier: modifierFor(skill),
      proficiency:
          proficiency == SkillProficiency.none &&
              skillModifierMinimums.containsKey(skill.id)
          ? SkillProficiency.proficient
          : proficiency,
    );
  }

  List<CharacterAction> get availableCombatActions {
    return [
      ...weapons,
      ...spells.where((spell) => spell.isAvailableInCombat),
      ...features,
    ];
  }

  CharacterAction? actionForKey(String actionKey) {
    for (final action in [...weapons, ...spells, ...features]) {
      if (action.actionKey == actionKey) {
        return action;
      }
    }

    return null;
  }
}
