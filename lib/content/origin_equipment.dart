import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/ability.dart';
import '../models/character_origin.dart';
import '../models/character.dart';
import '../models/inventory_item.dart';
import '../models/weapon.dart';
import 'origin_equipment_metadata.dart';

class StartingGear {
  final String label;
  final Map<String, int> items;
  final int gold;
  const StartingGear(this.label, this.items, this.gold);
}

const startingClassGear = {
  'Barbarian': {
    'A': StartingGear('Greataxe, Handaxes and Explorer’s Pack', {
      'Greataxe': 1,
      'Handaxe': 4,
      'Explorer’s Pack': 1,
    }, 15),
    'B': StartingGear('75 GP', {}, 75),
  },
  'Bard': {
    'A': StartingGear(
      'Leather Armor, Daggers, instrument and Entertainer’s Pack',
      {
        'Leather Armor': 1,
        'Dagger': 2,
        '@classTool': 1,
        'Entertainer’s Pack': 1,
      },
      19,
    ),
    'B': StartingGear('90 GP', {}, 90),
  },
  'Cleric': {
    'A': StartingGear(
      'Chain Shirt, Shield, Mace, Holy Symbol and Priest’s Pack',
      {
        'Chain Shirt': 1,
        'Shield': 1,
        'Mace': 1,
        'Holy Symbol': 1,
        'Priest’s Pack': 1,
      },
      7,
    ),
    'B': StartingGear('110 GP', {}, 110),
  },
  'Druid': {
    'A': StartingGear(
      'Leather Armor, Shield, Sickle, focus and Explorer’s Pack',
      {
        'Leather Armor': 1,
        'Shield': 1,
        'Sickle': 1,
        'Druidic Focus (Quarterstaff)': 1,
        'Explorer’s Pack': 1,
        'Herbalism Kit': 1,
      },
      9,
    ),
    'B': StartingGear('50 GP', {}, 50),
  },
  'Fighter': {
    'A': StartingGear('Chain Mail, Greatsword, Flail, Javelins and pack', {
      'Chain Mail': 1,
      'Greatsword': 1,
      'Flail': 1,
      'Javelin': 8,
      'Dungeoneer’s Pack': 1,
    }, 4),
    'B': StartingGear('Studded Leather, blades, Longbow, arrows and pack', {
      'Studded Leather Armor': 1,
      'Scimitar': 1,
      'Shortsword': 1,
      'Longbow': 1,
      'Arrows': 20,
      'Quiver': 1,
      'Dungeoneer’s Pack': 1,
    }, 11),
    'C': StartingGear('155 GP', {}, 155),
  },
  'Monk': {
    'A': StartingGear(
      'Spear, Daggers, tool or instrument and Explorer’s Pack',
      {'Spear': 1, 'Dagger': 5, '@classTool': 1, 'Explorer’s Pack': 1},
      11,
    ),
    'B': StartingGear('50 GP', {}, 50),
  },
  'Paladin': {
    'A': StartingGear(
      'Chain Mail, Shield, Longsword, Javelins and Priest’s Pack',
      {
        'Chain Mail': 1,
        'Shield': 1,
        'Longsword': 1,
        'Javelin': 6,
        'Holy Symbol': 1,
        'Priest’s Pack': 1,
      },
      9,
    ),
    'B': StartingGear('150 GP', {}, 150),
  },
  'Ranger': {
    'A': StartingGear(
      'Studded Leather, blades, Longbow, focus and Explorer’s Pack',
      {
        'Studded Leather Armor': 1,
        'Scimitar': 1,
        'Shortsword': 1,
        'Longbow': 1,
        'Arrows': 20,
        'Quiver': 1,
        'Druidic Focus (sprig of mistletoe)': 1,
        'Explorer’s Pack': 1,
      },
      7,
    ),
    'B': StartingGear('150 GP', {}, 150),
  },
  'Rogue': {
    'A': StartingGear(
      'Leather Armor, blades, Shortbow, tools and Burglar’s Pack',
      {
        'Leather Armor': 1,
        'Dagger': 2,
        'Shortsword': 1,
        'Shortbow': 1,
        'Arrows': 20,
        'Quiver': 1,
        'Thieves’ Tools': 1,
        'Burglar’s Pack': 1,
      },
      8,
    ),
    'B': StartingGear('100 GP', {}, 100),
  },
  'Sorcerer': {
    'A': StartingGear('Spear, Daggers, crystal focus and Dungeoneer’s Pack', {
      'Spear': 1,
      'Dagger': 2,
      'Arcane Focus (crystal)': 1,
      'Dungeoneer’s Pack': 1,
    }, 28),
    'B': StartingGear('50 GP', {}, 50),
  },
  'Warlock': {
    'A': StartingGear(
      'Leather Armor, blades, orb focus, book and Scholar’s Pack',
      {
        'Leather Armor': 1,
        'Sickle': 1,
        'Dagger': 2,
        'Arcane Focus (orb)': 1,
        'Book (occult lore)': 1,
        'Scholar’s Pack': 1,
      },
      15,
    ),
    'B': StartingGear('100 GP', {}, 100),
  },
  'Wizard': {
    'A': StartingGear(
      'Daggers, staff focus, Robe, Spellbook and Scholar’s Pack',
      {
        'Dagger': 2,
        'Arcane Focus (Quarterstaff)': 1,
        'Robe': 1,
        'Spellbook': 1,
        'Scholar’s Pack': 1,
      },
      5,
    ),
    'B': StartingGear('55 GP', {}, 55),
  },
};
const startingBackgroundGear = {
  'acolyte': StartingGear('Acolyte equipment', {
    'Calligrapher’s Supplies': 1,
    'Book (prayers)': 1,
    'Holy Symbol': 1,
    'Parchment': 10,
    'Robe': 1,
  }, 8),
  'criminal': StartingGear('Criminal equipment', {
    'Dagger': 2,
    'Thieves’ Tools': 1,
    'Crowbar': 1,
    'Pouch': 2,
    'Traveler’s Clothes': 1,
  }, 16),
  'sage': StartingGear('Sage equipment', {
    'Quarterstaff': 1,
    'Calligrapher’s Supplies': 1,
    'Book (history)': 1,
    'Parchment': 8,
    'Robe': 1,
  }, 8),
  'soldier': StartingGear('Soldier equipment', {
    'Spear': 1,
    'Shortbow': 1,
    'Arrows': 20,
    '@backgroundTool': 1,
    'Healer’s Kit': 1,
    'Quiver': 1,
    'Traveler’s Clothes': 1,
  }, 14),
};
const startingPacks = {
  'Explorer’s Pack': {
    'Backpack': 1,
    'Bedroll': 1,
    'Oil': 2,
    'Rations': 10,
    'Rope': 1,
    'Tinderbox': 1,
    'Torch': 10,
    'Waterskin': 1,
  },
  'Dungeoneer’s Pack': {
    'Backpack': 1,
    'Caltrops': 1,
    'Crowbar': 1,
    'Oil': 2,
    'Rations': 10,
    'Rope': 1,
    'Tinderbox': 1,
    'Torch': 10,
    'Waterskin': 1,
  },
  'Scholar’s Pack': {
    'Backpack': 1,
    'Book': 1,
    'Ink': 1,
    'Ink Pen': 1,
    'Lamp': 1,
    'Oil': 10,
    'Parchment': 10,
    'Tinderbox': 1,
  },
  'Priest’s Pack': {
    'Backpack': 1,
    'Blanket': 1,
    'Holy Water': 1,
    'Lamp': 1,
    'Rations': 7,
    'Robe': 1,
    'Tinderbox': 1,
  },
  'Burglar’s Pack': {
    'Backpack': 1,
    'Ball Bearings': 1,
    'Bell': 1,
    'Candle': 10,
    'Crowbar': 1,
    'Hooded Lantern': 1,
    'Oil': 7,
    'Rations': 5,
    'Rope': 1,
    'Tinderbox': 1,
    'Waterskin': 1,
  },
  'Entertainer’s Pack': {
    'Backpack': 1,
    'Bedroll': 1,
    'Bell': 1,
    'Bullseye Lantern': 1,
    'Costume': 3,
    'Mirror': 1,
    'Oil': 8,
    'Rations': 9,
    'Tinderbox': 1,
    'Waterskin': 1,
  },
};

Map<String, int> originStartingItems(CharacterOrigin origin) {
  final result = <String, int>{};
  void add(String key, int count) {
    final name = key == '@classTool'
        ? origin.choices['classTool1'] ?? 'Musical Instrument'
        : key == '@backgroundTool'
        ? origin.choices['backgroundTool'] ?? 'Gaming Set'
        : key;
    final pack = startingPacks[name];
    if (pack != null) {
      for (final item in pack.entries) {
        add(item.key, count * item.value);
      }
    } else {
      result.update(name, (v) => v + count, ifAbsent: () => count);
    }
  }

  final gear = startingClassGear[origin.equipmentClass]?[origin.classEquipment];
  final background = origin.backgroundEquipment == 'B'
      ? const StartingGear('50 GP', {}, 50)
      : startingBackgroundGear[origin.backgroundId];
  for (final source in [gear, background].whereType<StartingGear>()) {
    for (final item in source.items.entries) {
      add(item.key, item.value);
    }
    if (source.gold > 0) add('Gold Pieces', source.gold);
  }
  return result;
}

String startingWeaponName(String name) =>
    name.contains('Quarterstaff') ? 'Quarterstaff' : name;
double startingItemWeight(String name) {
  if (name == 'Traveler’s Clothes') {
    return originItemWeights['Clothes, Traveler’s'] ?? 4;
  }
  if (name == 'Gold Pieces') return 0.02;
  if (name == 'Arrows') return 0.05;
  if (name == 'Holy Symbol') return 1;
  if (name.startsWith('Book (')) return originItemWeights['Book'] ?? 5;
  if (name.startsWith('Arcane Focus') || name.startsWith('Druidic Focus')) {
    if (name.contains('Quarterstaff')) return 4;
    return name.contains('crystal')
        ? 1
        : name.contains('orb')
        ? 3
        : 0;
  }
  return originItemWeights[name] ?? 0;
}

List<InventoryItem> startingInventory(CharacterOrigin origin) => [
  for (final item in originStartingItems(origin).entries)
    InventoryItem(
      name: item.key,
      quantity: item.value,
      equipped:
          origin.choices['equipArmour'] != 'no' &&
          InventoryItem.knownArmourNames.contains(item.key.toLowerCase()),
      weightPerItem: startingItemWeight(item.key),
      category: origin.toolProficiencies.contains(item.key)
          ? ItemCategory.tool
          : ItemCategory.equipment,
    ),
];

List<Weapon> startingWeapons(Character character) {
  final origin = character.origin;
  if (origin == null) return [];
  final names = originStartingItems(
    origin,
  ).keys.map(startingWeaponName).toSet();
  return [
    for (final name in names)
      if (originWeaponMetadata[name] case final data?)
        _startingWeapon(character, name, data),
  ];
}

/// Update untouched starting weapon numbers after an ability or proficiency change.
/// Manual weapon entries and player edits have no reliable calculation baseline.
Character refreshStartingWeaponModifiers(
  Character previous,
  Character updated,
) {
  final origin = previous.origin;
  if (origin == null ||
      !origin.managedGrants ||
      origin.recordedOnly ||
      previous.characterClass != updated.characterClass ||
      (previous.proficiencyBonus == updated.proficiencyBonus &&
          previous.abilityModifierFor(Ability.strength) ==
              updated.abilityModifierFor(Ability.strength) &&
          previous.abilityModifierFor(Ability.dexterity) ==
              updated.abilityModifierFor(Ability.dexterity))) {
    return updated;
  }
  final baseline = {for (final w in startingWeapons(previous)) w.id: w};
  final recalculated = {for (final w in startingWeapons(updated)) w.id: w};
  return updated.copyWith(
    weapons: [
      for (final w in updated.weapons)
        if (_matchesGeneratedWeapon(w, baseline[w.id]) &&
            recalculated.containsKey(w.id))
          recalculated[w.id]!.withMastery(w.mastery)
        else
          w,
    ],
  );
}

bool _matchesGeneratedWeapon(Weapon weapon, Weapon? original) =>
    original != null &&
    weapon.name == original.name &&
    weapon.attackModifier == original.attackModifier &&
    weapon.damage == original.damage &&
    weapon.damageFormula == original.damageFormula &&
    weapon.versatileDamageFormula == original.versatileDamageFormula &&
    weapon.damageType == original.damageType &&
    weapon.usesStrength == original.usesStrength &&
    weapon.category == original.category &&
    weapon.range == original.range &&
    weapon.normalRange == original.normalRange &&
    weapon.longRange == original.longRange &&
    weapon.ammunitionName == original.ammunitionName &&
    listEquals(weapon.properties, original.properties);

Weapon _startingWeapon(
  Character character,
  String name,
  Map<String, String> data,
) {
  final props = data['properties']!;
  final category = WeaponCategory.values.firstWhere(
    (c) => c.name == data['category'],
  );
  final ranged =
      category == WeaponCategory.simpleRanged ||
      category == WeaponCategory.martialRanged;
  final canDex =
      ranged || props.contains('Finesse') || character.characterClass == 'Monk';
  final strength = character.abilityModifierFor(Ability.strength);
  final dexterity = character.abilityModifierFor(Ability.dexterity);
  final usesStrength = !ranged && (!canDex || strength >= dexterity);
  final modifier = usesStrength ? strength : dexterity;
  final formula =
      '${data['dice']}${modifier == 0
          ? ''
          : modifier > 0
          ? ' + $modifier'
          : ' - ${modifier.abs()}'}';
  final range = RegExp(r'Range (\d+)/(\d+)').firstMatch(props);
  final versatile = RegExp(r'Versatile\s*\((\d+d\d+)\)').firstMatch(props);
  return Weapon(
    id: 'whetstone:starting:${name.toLowerCase().replaceAll(' ', '-')}',
    name: name,
    attackModifier: modifier + character.proficiencyBonus,
    damage: '$formula ${data['type']}',
    damageFormula: formula,
    damageType: data['type'],
    usesStrength: usesStrength,
    category: category,
    properties: props == '—'
        ? const []
        : props.split(',').map((p) => p.trim()).toList(),
    normalRange: int.tryParse(range?.group(1) ?? ''),
    longRange: int.tryParse(range?.group(2) ?? ''),
    range: ranged
        ? '${range?.group(1) ?? ''}/${range?.group(2) ?? ''} feet'
        : 'Melee${range == null ? '' : ' · Thrown ${range.group(1)}/${range.group(2)} feet'}',
    versatileDamageFormula: versatile == null
        ? null
        : '${versatile.group(1)}${modifier == 0
              ? ''
              : modifier > 0
              ? ' + $modifier'
              : ' - ${modifier.abs()}'}',
    ammunitionName: props.contains('Ammunition')
        ? props.contains('Arrow')
              ? 'Arrows'
              : props.contains('Bolt')
              ? 'Bolts'
              : 'Bullets'
        : null,
  );
}

int startingArmourClass(Character character) {
  final origin = character.origin;
  final dex = character.abilityModifierFor(Ability.dexterity);
  final items = origin == null
      ? const <String, int>{}
      : originStartingItems(origin);
  final shield = items.containsKey('Shield') ? 2 : 0;
  if (items.containsKey('Chain Mail')) return 16 + shield;
  if (items.containsKey('Chain Shirt')) {
    return 13 + min(dex, 2).toInt() + shield;
  }
  if (items.containsKey('Studded Leather Armor')) return 12 + dex + shield;
  if (items.containsKey('Leather Armor')) return 11 + dex + shield;
  return 10 +
      dex +
      shield +
      (character.characterClass == 'Barbarian'
          ? character.abilityModifierFor(Ability.constitution)
          : character.characterClass == 'Monk'
          ? character.abilityModifierFor(Ability.wisdom)
          : character.hasDraconicResilience
          ? character.abilityModifierFor(Ability.charisma)
          : 0);
}
