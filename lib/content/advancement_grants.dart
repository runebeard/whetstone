import '../models/character_state.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/metamagic.dart';
import 'class_spells.dart';
import 'warlock_invocations.dart';

/// Compare engine grants, not the level total. Manual features and spells are
/// not level awards, and an earlier incomplete save is not a new unlock.
List<String> newClassGrants(
  Character before,
  Character after, {
  DruidLand? previousTerrain,
  DruidLand? terrain,
}) {
  final previousSpells = withClassSpells(
    before,
    previousTerrain,
  ).map((s) => s.id).toSet();
  final previousPools = {
    for (final pool in before.resources) pool.id,
    for (final type in BuiltInClass.values)
      for (final pool in type.classResources(
        before.levelInClass(type.label),
        charismaModifier: 0,
        subclass: before.subclasses[type.label],
      ))
        pool.id,
  };
  final gained = <String>{};
  for (final type in BuiltInClass.values) {
    final name = type.label;
    final oldLevel = before.levelInClass(name);
    final level = after.levelInClass(name);
    if (level <= 0) continue;
    if (oldLevel == 0) gained.add(name);
    final subclass = after.subclasses[name];
    if (level >= 3 &&
        subclass != null &&
        (oldLevel < 3 || before.subclasses[name] != subclass)) {
      gained.add('$name · $subclass');
    }
    if (name == after.characterClass &&
        level > oldLevel &&
        type.hasWeaponMastery) {
      final limit = type.weaponMasteryLimit(level);
      if (oldLevel == 0 || limit > type.weaponMasteryLimit(oldLevel)) {
        gained.add('$name · Weapon Mastery ($limit)');
      }
    }
  }
  final beforeNames = before.knownLanguages;
  for (final language in after.knownLanguages.difference(beforeNames)) {
    gained.add(language);
  }
  final earlier = progressionBenefits(before);
  for (final entry in progressionBenefits(after).entries) {
    if (earlier[entry.key] != entry.value) {
      gained.add(
        entry.value.isEmpty ? entry.key : '${entry.key} · ${entry.value}',
      );
    }
  }
  for (final pool in after.resources) {
    if (progressingClassResourceIds.contains(pool.id) &&
        !previousPools.contains(pool.id)) {
      gained.add(pool.name);
    }
  }
  final spells = <String>{
    for (final spell in withClassSpells(after, terrain))
      if (spell.isClassGrant && !previousSpells.contains(spell.id)) spell.name,
  };
  if (spells.isNotEmpty) {
    gained.add('Granted spells · ${(spells.toList()..sort()).join(', ')}');
  }
  return gained.toList();
}

Map<String, String> progressionBenefits(Character hero) {
  final invocations = warlockInvocationLimit(hero.levelInClass('Warlock'));
  final metamagic = Metamagic.capacity(hero.levelInClass('Sorcerer'));
  return {
    if (hero.attacksPerAction > 1)
      'Extra Attack': '${hero.attacksPerAction} attacks',
    if (hero.weaponCriticalThreshold < 20)
      'Champion critical range': '${hero.weaponCriticalThreshold}–20',
    if (hero.sneakAttackDice > 0) 'Sneak Attack': '${hero.sneakAttackDice}d6',
    if (hero.hasSecondStoryWork) 'Second-Story Work': '',
    if (hero.hasSupremeSneak) 'Supreme Sneak': '',
    if (hero.hasThiefReflexes) 'Thief’s Reflexes': '',
    if (hero.hasHunterSubclass) 'Hunter’s Prey': '',
    if (hero.hasDefensiveTactics) 'Defensive Tactics': '',
    if (hero.hasRoving) 'Roving': '',
    if (hero.hasFastMovement) 'Fast Movement': '',
    if (hero.monkUnarmoredMovement > 0)
      'Unarmored Movement': '+${hero.monkUnarmoredMovement} ft',
    if (hero.martialArtsDieSides > 0)
      'Martial Arts': '1d${hero.martialArtsDieSides}',
    if (hero.hasFiendishResilience) 'Fiendish Resilience': '',
    if (hero.hasDraconicResilience) 'Draconic Resilience': '',
    if (hero.hasElementalAffinity) 'Elemental Affinity': '',
    if (hero.hasDragonWings) 'Dragon Wings': '',
    if (hero.hasDragonCompanion) 'Dragon Companion': '',
    if (invocations > 0) 'Eldritch Invocations': '$invocations options',
    if (metamagic > 0) 'Metamagic': '$metamagic options',
  };
}
