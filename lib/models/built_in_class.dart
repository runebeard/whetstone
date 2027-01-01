import 'ability.dart';
import 'character_resource.dart';
import 'spell_slots.dart';
import 'weapon.dart';

const rageResourceId = 'whetstone:class:rage';
const intimidatingPresenceResourceId =
    'whetstone:subclass:intimidating-presence';
const secondWindResourceId = 'whetstone:class:second-wind';
const strokeOfLuckResourceId = 'whetstone:class:stroke-of-luck';
const indomitableResourceId = 'whetstone:class:indomitable';
const actionSurgeResourceId = 'whetstone:class:action-surge';
const focusResourceId = 'whetstone:class:focus';
const uncannyMetabolismResourceId = 'whetstone:class:uncanny-metabolism';
const wholenessOfBodyResourceId = 'whetstone:subclass:wholeness-of-body';
const overchannelResourceId = 'whetstone:class:wizard-overchannel-safe-use';
const arcaneRecoveryResourceId = 'arcane_recovery';
const magicalCunningResourceId = 'whetstone:class:magical-cunning';
const contactPatronResourceId = 'whetstone:class:contact-patron';
const _mysticArcanumResourceIds = [
  'whetstone:class:mystic-arcanum:6',
  'whetstone:class:mystic-arcanum:7',
  'whetstone:class:mystic-arcanum:8',
  'whetstone:class:mystic-arcanum:9',
];
String mysticArcanumResourceId(int tier) => _mysticArcanumResourceIds[tier - 6];
List<int> warlockArcanumTiers(int level) => [
  for (final tier in [6, 7, 8, 9])
    if (level >= 2 * tier - 1) tier,
];
const darkOnesOwnLuckResourceId = 'whetstone:subclass:dark-ones-own-luck';
const hurlThroughHellResourceId = 'whetstone:subclass:hurl-through-hell';
const sorceryPointsResourceId = 'whetstone:class:sorcery-points';
const sorcerousRestorationResourceId = 'whetstone:class:sorcerous-restoration';
const innateSorceryResourceId = 'whetstone:class:innate-sorcery';
const dragonWingsResourceId = 'whetstone:subclass:dragon-wings';
const dragonCompanionResourceId = 'whetstone:subclass:dragon-companion';
const wildShapeResourceId = 'whetstone:class:wild-shape';
const bardicInspirationResourceId = 'whetstone:class:bardic-inspiration';
const layOnHandsResourceId = 'whetstone:class:lay-on-hands';
const favoredEnemyResourceId = 'whetstone:class:favored-enemy';
const tirelessResourceId = 'whetstone:class:tireless';
const naturesVeilResourceId = 'whetstone:class:natures-veil';

int favoredEnemyUses(int rangerLevel) => rangerLevel < 1
    ? 0
    : rangerLevel >= 17
    ? 6
    : rangerLevel >= 13
    ? 5
    : rangerLevel >= 9
    ? 4
    : rangerLevel >= 5
    ? 3
    : 2;
const clericChannelDivinityId = 'whetstone:class:cleric-channel-divinity';
const divineInterventionResourceId = 'whetstone:class:divine-intervention';
const paladinChannelDivinityId = 'whetstone:class:paladin-channel-divinity';

extension ClassResourceRecovery on CharacterResource {
  bool get regainsOneOnShortRest =>
      rechargePeriod == RechargePeriod.longRest &&
      const {
        rageResourceId,
        wildShapeResourceId,
        secondWindResourceId,
        clericChannelDivinityId,
        paladinChannelDivinityId,
      }.contains(id);

  String get classRecoveryLabel => regainsOneOnShortRest
      ? '1 per Short rest · All on Long rest'
      : rechargePeriod.label;
}

const progressingClassResourceIds = {
  rageResourceId,
  intimidatingPresenceResourceId,
  secondWindResourceId,
  strokeOfLuckResourceId,
  indomitableResourceId,
  actionSurgeResourceId,
  focusResourceId,
  uncannyMetabolismResourceId,
  wholenessOfBodyResourceId,
  arcaneRecoveryResourceId,
  overchannelResourceId,
  magicalCunningResourceId,
  contactPatronResourceId,
  ..._mysticArcanumResourceIds,
  darkOnesOwnLuckResourceId,
  hurlThroughHellResourceId,
  sorceryPointsResourceId,
  sorcerousRestorationResourceId,
  innateSorceryResourceId,
  dragonWingsResourceId,
  dragonCompanionResourceId,
  wildShapeResourceId,
  bardicInspirationResourceId,
  layOnHandsResourceId,
  favoredEnemyResourceId,
  tirelessResourceId,
  naturesVeilResourceId,
  clericChannelDivinityId,
  divineInterventionResourceId,
  paladinChannelDivinityId,
};

enum BuiltInClass {
  barbarian('Barbarian', 12, Ability.strength, Ability.constitution),
  bard('Bard', 8, Ability.dexterity, Ability.charisma),
  cleric('Cleric', 8, Ability.wisdom, Ability.charisma),
  druid('Druid', 8, Ability.intelligence, Ability.wisdom),
  fighter('Fighter', 10, Ability.strength, Ability.constitution),
  monk('Monk', 8, Ability.strength, Ability.dexterity),
  paladin('Paladin', 10, Ability.wisdom, Ability.charisma),
  ranger('Ranger', 10, Ability.strength, Ability.dexterity),
  rogue('Rogue', 8, Ability.dexterity, Ability.intelligence),
  sorcerer('Sorcerer', 6, Ability.constitution, Ability.charisma),
  warlock('Warlock', 8, Ability.wisdom, Ability.charisma),
  wizard('Wizard', 6, Ability.intelligence, Ability.wisdom);

  const BuiltInClass(this.label, this.hitDie, this.firstSave, this.secondSave);

  final String label;
  final int hitDie;
  final Ability firstSave;
  final Ability secondSave;

  Set<Ability> get saves => {firstSave, secondSave};

  String get basicRulesSubclass => switch (this) {
    barbarian => 'Path of the Berserker',
    bard => 'College of Lore',
    cleric => 'Life Domain',
    druid => 'Circle of the Land',
    fighter => 'Champion',
    monk => 'Warrior of the Open Hand',
    paladin => 'Oath of Devotion',
    ranger => 'Hunter',
    rogue => 'Thief',
    sorcerer => 'Draconic Sorcery',
    warlock => 'Fiend Patron',
    wizard => 'Evoker',
  };

  Iterable<int> get abilityImprovementLevels => [
    4,
    if (this == fighter) 6,
    8,
    if (this == rogue) 10,
    12,
    if (this == fighter) 14,
    16,
  ];

  String? unmetMulticlassRequirement(int Function(Ability) score) {
    final abilities = switch (this) {
      barbarian => [Ability.strength],
      bard || sorcerer || warlock => [Ability.charisma],
      cleric || druid => [Ability.wisdom],
      fighter => const <Ability>[],
      monk || ranger => [Ability.dexterity, Ability.wisdom],
      paladin => [Ability.strength, Ability.charisma],
      rogue => [Ability.dexterity],
      wizard => [Ability.intelligence],
    };
    if (this == fighter) {
      return score(Ability.strength) >= 13 || score(Ability.dexterity) >= 13
          ? null
          : 'Strength or Dexterity 13';
    }
    final missing = abilities.where((ability) => score(ability) < 13).toList();
    return missing.isEmpty
        ? null
        : missing.map((ability) => '${ability.label} 13').join(' and ');
  }

  bool get hasWeaponMastery => switch (this) {
    barbarian || fighter || paladin || ranger || rogue => true,
    _ => false,
  };

  bool allowsMastery(String name) {
    if (!hasWeaponMastery || WeaponMastery.forWeapon(name) == null) {
      return false;
    }
    if (this != rogue) return true;
    return const {
      'club',
      'dagger',
      'greatclub',
      'handaxe',
      'javelin',
      'light hammer',
      'mace',
      'quarterstaff',
      'sickle',
      'spear',
      'dart',
      'light crossbow',
      'shortbow',
      'sling',
      'rapier',
      'scimitar',
      'shortsword',
      'whip',
      'hand crossbow',
    }.contains(WeaponMastery.weaponType(name));
  }

  int weaponMasteryLimit(int level) => switch (this) {
    fighter => switch (level) {
      >= 16 => 6,
      >= 10 => 5,
      >= 4 => 4,
      _ => 3,
    },
    barbarian => switch (level) {
      >= 10 => 4,
      >= 4 => 3,
      _ => 2,
    },
    paladin || ranger || rogue => 2,
    _ => 0,
  };

  String? get multiclassEquipmentTraining => switch (this) {
    barbarian => 'Martial weapons and Shields',
    bard || warlock => 'Light armour',
    cleric => 'Light and Medium armour and Shields',
    druid => 'Light armour and Shields',
    fighter ||
    paladin ||
    ranger => 'Martial weapons, Light and Medium armour and Shields',
    rogue => 'Light armour and Thieves’ Tools',
    monk || sorcerer || wizard => null,
  };

  int get skillCount => switch (this) {
    bard || ranger => 3,
    rogue => 4,
    _ => 2,
  };

  bool allowsSkill(String id) {
    final choices = switch (this) {
      barbarian =>
        'animal_handling athletics intimidation nature perception survival',
      bard => null,
      cleric => 'history insight medicine persuasion religion',
      druid =>
        'arcana animal_handling insight medicine nature perception religion survival',
      fighter =>
        'acrobatics animal_handling athletics history insight intimidation persuasion perception survival',
      monk => 'acrobatics athletics history insight religion stealth',
      paladin => 'athletics insight intimidation medicine persuasion religion',
      ranger =>
        'animal_handling athletics insight investigation nature perception stealth survival',
      rogue =>
        'acrobatics athletics deception insight intimidation investigation perception persuasion sleight_of_hand stealth',
      sorcerer => 'arcana deception insight intimidation persuasion religion',
      warlock =>
        'arcana deception history intimidation investigation nature religion',
      wizard => 'arcana history insight investigation medicine nature religion',
    };
    return choices == null || choices.split(' ').contains(id);
  }

  List<CharacterResource> startingResources({required int charismaModifier}) =>
      [
        ...spellSlotsForClass(label, 1),
        ...classResources(1, charismaModifier: charismaModifier),
      ];

  List<CharacterResource> classResources(
    int level, {
    required int charismaModifier,
    int wisdomModifier = 0,
    String? subclass,
  }) {
    if (level < 1) return [];
    final personalResource = switch (this) {
      barbarian => (
        rageResourceId,
        'Rage',
        switch (level) {
          >= 17 => 6,
          >= 12 => 5,
          >= 6 => 4,
          >= 3 => 3,
          _ => 2,
        },
      ),
      fighter => (
        secondWindResourceId,
        'Second Wind',
        switch (level) {
          >= 10 => 4,
          >= 4 => 3,
          _ => 2,
        },
      ),
      bard => (
        bardicInspirationResourceId,
        'Bardic Inspiration',
        charismaModifier.clamp(1, 10),
      ),
      paladin => (layOnHandsResourceId, 'Lay on Hands', 5 * level),
      ranger => (
        favoredEnemyResourceId,
        'Favored Enemy · Hunter’s Mark',
        favoredEnemyUses(level),
      ),
      sorcerer => (innateSorceryResourceId, 'Innate Sorcery', 2),
      _ => null,
    };
    return [
      if (this == ranger && level >= 14)
        CharacterResource(
          id: naturesVeilResourceId,
          name: 'Nature’s Veil',
          maximum: wisdomModifier.clamp(1, 10),
          initialValue: wisdomModifier.clamp(1, 10),
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == ranger && level >= 10)
        CharacterResource(
          id: tirelessResourceId,
          name: 'Tireless',
          maximum: wisdomModifier.clamp(1, 10),
          initialValue: wisdomModifier.clamp(1, 10),
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == sorcerer && level >= 18 && subclass == 'Draconic Sorcery')
        const CharacterResource(
          id: dragonCompanionResourceId,
          name: 'Dragon Companion',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == sorcerer && level >= 14 && subclass == 'Draconic Sorcery')
        const CharacterResource(
          id: dragonWingsResourceId,
          name: 'Dragon Wings',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == sorcerer && level >= 2)
        CharacterResource(
          id: sorceryPointsResourceId,
          name: 'Sorcery Points',
          maximum: level,
          initialValue: level,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == sorcerer && level >= 5)
        const CharacterResource(
          id: sorcerousRestorationResourceId,
          name: 'Sorcerous Restoration',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == rogue && level >= 20)
        const CharacterResource(
          id: strokeOfLuckResourceId,
          name: 'Stroke of Luck',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.shortRest,
        ),
      if (this == warlock && level >= 14 && subclass == 'Fiend Patron')
        const CharacterResource(
          id: hurlThroughHellResourceId,
          name: 'Hurl Through Hell',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == warlock && level >= 6 && subclass == 'Fiend Patron')
        CharacterResource(
          id: darkOnesOwnLuckResourceId,
          name: 'Dark One’s Own Luck',
          maximum: charismaModifier.clamp(1, 10),
          initialValue: charismaModifier.clamp(1, 10),
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == warlock && level >= 2)
        const CharacterResource(
          id: magicalCunningResourceId,
          name: 'Magical Cunning',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == warlock && level >= 9)
        const CharacterResource(
          id: contactPatronResourceId,
          name: 'Contact Patron',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == warlock)
        for (final tier in warlockArcanumTiers(level))
          CharacterResource(
            id: mysticArcanumResourceId(tier),
            name: 'Mystic Arcanum · Level $tier',
            maximum: 1,
            initialValue: 1,
            rechargePeriod: RechargePeriod.longRest,
          ),
      if (this == barbarian &&
          level >= 14 &&
          subclass == 'Path of the Berserker')
        const CharacterResource(
          id: intimidatingPresenceResourceId,
          name: 'Intimidating Presence',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == wizard &&
          level >= 14 &&
          subclass == wizard.basicRulesSubclass)
        const CharacterResource(
          id: overchannelResourceId,
          name: 'Safe Overchannel',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == wizard)
        const CharacterResource(
          id: arcaneRecoveryResourceId,
          name: 'Arcane Recovery',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == monk && level >= 6 && subclass == 'Warrior of the Open Hand')
        CharacterResource(
          id: wholenessOfBodyResourceId,
          name: 'Wholeness of Body',
          maximum: wisdomModifier.clamp(1, 10),
          initialValue: wisdomModifier.clamp(1, 10),
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == monk && level >= 2)
        const CharacterResource(
          id: uncannyMetabolismResourceId,
          name: 'Uncanny Metabolism',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == monk && level >= 2)
        CharacterResource(
          id: focusResourceId,
          name: 'Focus Points',
          maximum: level,
          initialValue: level,
          rechargePeriod: RechargePeriod.shortRest,
        ),
      if (personalResource case (final id, final name, final uses))
        CharacterResource(
          id: id,
          name: name,
          maximum: uses,
          initialValue: uses,
          rechargePeriod: this == bard && level >= 5
              ? RechargePeriod.shortRest
              : RechargePeriod.longRest,
        ),
      if (this == cleric && level >= 10)
        const CharacterResource(
          id: divineInterventionResourceId,
          name: 'Divine Intervention',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == cleric && level >= 2)
        _channelDivinity(
          clericChannelDivinityId,
          level >= 18
              ? 4
              : level >= 6
              ? 3
              : 2,
        ),
      if (this == paladin && level >= 3)
        _channelDivinity(paladinChannelDivinityId, level >= 11 ? 3 : 2),
      if (this == druid && level >= 2)
        CharacterResource(
          id: wildShapeResourceId,
          name: 'Wild Shape',
          maximum: level >= 17
              ? 4
              : level >= 6
              ? 3
              : 2,
          initialValue: level >= 17
              ? 4
              : level >= 6
              ? 3
              : 2,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (this == fighter && level >= 2)
        CharacterResource(
          id: actionSurgeResourceId,
          name: 'Action Surge',
          maximum: level >= 17 ? 2 : 1,
          initialValue: level >= 17 ? 2 : 1,
          rechargePeriod: RechargePeriod.shortRest,
        ),
      if (this == fighter && level >= 9)
        CharacterResource(
          id: indomitableResourceId,
          name: 'Indomitable',
          maximum: level >= 17
              ? 3
              : level >= 13
              ? 2
              : 1,
          initialValue: level >= 17
              ? 3
              : level >= 13
              ? 2
              : 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
    ];
  }

  static CharacterResource _channelDivinity(String id, int uses) =>
      CharacterResource(
        id: id,
        name: id == clericChannelDivinityId
            ? 'Cleric Channel Divinity'
            : 'Paladin Channel Divinity',
        maximum: uses,
        initialValue: uses,
        rechargePeriod: RechargePeriod.longRest,
      );

  static BuiltInClass? named(String name) {
    final normalized = name.trim().toLowerCase();
    for (final entry in values) {
      if (entry.name == normalized) return entry;
    }
    return null;
  }
}
