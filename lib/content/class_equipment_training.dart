import '../models/armour_details.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/weapon.dart';
import '../models/ability.dart';

/// Class-wide grants only. Individual feats, imports and table rulings may
/// grant additional proficiency. Never rewrite an entered attack modifier.
class ClassEquipmentTraining {
  final bool simple;
  final bool martial;
  final bool monk;
  final bool lightWeapons;
  final bool finesseWeapons;
  final Set<ArmourCategory> armour;
  const ClassEquipmentTraining._(
    this.simple,
    this.martial,
    this.monk,
    this.lightWeapons,
    this.finesseWeapons,
    this.armour,
  );

  factory ClassEquipmentTraining.of(Character hero) {
    return ClassEquipmentTraining.forBuild(
      first: BuiltInClass.named(hero.characterClass),
      additional: hero.additionalClassLevels,
      divineOrder: hero.divineOrder,
      primalOrder: hero.primalOrder,
    );
  }

  factory ClassEquipmentTraining.forBuild({
    required BuiltInClass? first,
    required Map<String, int> additional,
    DivineOrder? divineOrder,
    PrimalOrder? primalOrder,
  }) {
    final classes = {
      ?first,
      for (final entry in additional.entries)
        if (entry.value > 0) ?BuiltInClass.named(entry.key),
    };
    bool has(BuiltInClass c) => classes.contains(c);
    final warden = has(BuiltInClass.druid) && primalOrder == PrimalOrder.warden;
    final warrior =
        has(BuiltInClass.fighter) ||
        has(BuiltInClass.paladin) ||
        has(BuiltInClass.ranger);
    final barbarian = has(BuiltInClass.barbarian);
    final cleric = has(BuiltInClass.cleric);
    final druid = has(BuiltInClass.druid);
    final rogue = has(BuiltInClass.rogue);
    final protector = cleric && divineOrder == DivineOrder.protector;
    final medium =
        warrior || cleric || first == BuiltInClass.barbarian || warden;
    return ClassEquipmentTraining._(
      BuiltInClass.values.any(has),
      warrior || barbarian || protector || warden,
      has(BuiltInClass.monk),
      rogue || has(BuiltInClass.monk),
      rogue,
      {
        if (medium ||
            druid ||
            rogue ||
            has(BuiltInClass.warlock) ||
            has(BuiltInClass.bard))
          ArmourCategory.light,
        if (medium) ArmourCategory.medium,
        if (first == BuiltInClass.fighter ||
            first == BuiltInClass.paladin ||
            protector)
          ArmourCategory.heavy,
        if (warrior || barbarian || cleric || druid) ArmourCategory.shield,
      },
    );
  }

  bool trainedWith(Weapon weapon) {
    bool has(String tag) =>
        weapon.properties.any((p) => p.trim().toLowerCase() == tag);
    return switch (weapon.category) {
      WeaponCategory.simpleMelee || WeaponCategory.simpleRanged => simple,
      WeaponCategory.martialMelee || WeaponCategory.martialRanged =>
        martial ||
            (lightWeapons && has('light')) ||
            (finesseWeapons && has('finesse')),
      null => false,
    };
  }

  /// Suggest only base values on explicit catalog selection. The player
  /// reviews enchantments, Fighting Styles and custom modifiers separately.
  ({int attack, int damage, bool usesStrength})? referenceModifiers(
    Weapon weapon, {
    required int proficiency,
    required int Function(Ability) modifier,
  }) {
    if (!trainedWith(weapon)) return null;
    final str = modifier(Ability.strength);
    final dex = modifier(Ability.dexterity);
    final finesse = weapon.properties.any(
      (tag) => tag.trim().toLowerCase() == 'finesse',
    );
    final martialArts =
        monk &&
        weapon.isMelee &&
        (weapon.category == WeaponCategory.simpleMelee ||
            weapon.properties.any(
              (tag) => tag.trim().toLowerCase() == 'light',
            ));
    final usesStrength = (finesse || martialArts)
        ? str >= dex
        : !weapon.isRanged;
    final bonus = usesStrength ? str : dex;
    return (
      attack: bonus + proficiency,
      damage: bonus,
      usesStrength: usesStrength,
    );
  }

  String get weaponSummary => [
    if (simple) 'Simple weapons',
    if (martial)
      'Martial weapons'
    else if (finesseWeapons)
      'Martial weapons with Finesse or Light'
    else if (lightWeapons)
      'Martial weapons with Light',
  ].join(' · ');

  String get armourSummary => [
    if (armour.contains(ArmourCategory.light)) 'Light',
    if (armour.contains(ArmourCategory.medium)) 'Medium',
    if (armour.contains(ArmourCategory.heavy)) 'Heavy',
    if (armour.contains(ArmourCategory.shield)) 'Shields',
  ].join(' · ');
}
