import '../models/ability.dart';
import '../models/character.dart';
import '../models/check_roll.dart';
import '../models/pact_weapon_bond.dart';
import '../models/weapon.dart';
import 'beta5_weapon_reference.dart';
import 'warlock_invocations.dart';

List<String> get pactConjurableWeaponNames => [
  for (final entry in beta5WeaponReferenceData.entries)
    if (const {'simpleMelee', 'martialMelee'}.contains(entry.value['category']))
      entry.key,
];

bool hasPactOfTheBlade(Character character) => knownWarlockInvocations(
  character,
).contains(WarlockInvocation.pactOfTheBlade);

Weapon? resolvePactWeapon(Character character, PactWeaponBond bond) {
  if (!hasPactOfTheBlade(character)) return null;
  final owned = bond.ownedWeaponId;
  final Weapon? base;
  if (owned == null) {
    if (!pactConjurableWeaponNames.contains(bond.weaponName)) return null;
    base = beta5ReferenceWeapon(bond.weaponName);
  } else {
    base = character.weapons.where((weapon) => weapon.id == owned).firstOrNull;
  }
  if (base == null) return null;

  final strength = character.abilityModifierFor(Ability.strength);
  final dexterity = character.abilityModifierFor(Ability.dexterity);
  final normalUsesStrength = owned == null
      ? strength >= dexterity ||
            !base.properties.any(
              (property) => property.toLowerCase() == 'finesse',
            )
      : base.usesStrength;
  final normalModifier = normalUsesStrength ? strength : dexterity;
  final modifier = bond.useCharisma
      ? character.abilityModifierFor(Ability.charisma)
      : normalModifier;
  final weaponModifier = owned == null ? modifier : modifier - normalModifier;
  final attack =
      base.attackModifier +
      weaponModifier +
      (owned == null || bond.addProficiency ? character.proficiencyBonus : 0);
  final type = bond.damageType == PactWeaponDamage.normal
      ? base.damageType
      : bond.damageType.label;

  String? adjusted(String? formula) => formula == null
      ? null
      : DiceExpression.tryParse(
              formula,
            )?.withModifierBonus(weaponModifier).notation ??
            formula;

  final damage = adjusted(base.damageFormula);
  final baseType = WeaponMastery.weaponType(base.name);
  final mastery = owned == null
      ? character.weapons
            .where(
              (weapon) =>
                  WeaponMastery.weaponType(weapon.name) == baseType &&
                  weapon.mastery != null,
            )
            .firstOrNull
            ?.mastery
      : base.mastery;
  return Weapon(
    id: owned ?? 'whetstone:pact-weapon:$baseType',
    name: base.name,
    attackModifier: attack,
    damage: damage == null
        ? base.damage
        : '$damage${type == null ? '' : ' $type'}',
    damageFormula: damage,
    damageType: type,
    versatileDamageFormula: adjusted(base.versatileDamageFormula),
    usesStrength: !bond.useCharisma && normalUsesStrength,
    attackAbilityOverride: bond.useCharisma ? Ability.charisma : null,
    range: base.range,
    ammunitionName: base.ammunitionName,
    category: base.category,
    mastery: mastery,
    properties: base.properties,
    normalRange: base.normalRange,
    longRange: base.longRange,
  );
}
