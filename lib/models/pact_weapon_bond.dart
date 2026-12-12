enum PactWeaponDamage {
  normal('Normal damage'),
  necrotic('Necrotic'),
  psychic('Psychic'),
  radiant('Radiant');

  const PactWeaponDamage(this.label);
  final String label;
}

class PactWeaponBond {
  final String weaponName;
  final String? ownedWeaponId;
  final bool useCharisma;
  final bool addProficiency;
  final PactWeaponDamage damageType;

  const PactWeaponBond({
    required this.weaponName,
    this.ownedWeaponId,
    this.useCharisma = true,
    this.addProficiency = false,
    this.damageType = PactWeaponDamage.normal,
  });

  PactWeaponBond withRollChoices(bool charisma, PactWeaponDamage damage) =>
      PactWeaponBond(
        weaponName: weaponName,
        ownedWeaponId: ownedWeaponId,
        useCharisma: charisma,
        addProficiency: addProficiency,
        damageType: damage,
      );

  Map<String, Object> toJson() => {
    'weaponName': weaponName,
    'ownedWeaponId': ?ownedWeaponId,
    'useCharisma': useCharisma,
    'addProficiency': addProficiency,
    'damageType': damageType.name,
  };

  static PactWeaponBond? tryFromJson(Object? data) {
    if (data is! Map<String, Object?> ||
        data['weaponName'] is! String ||
        (data['weaponName'] as String).trim().isEmpty ||
        (data['ownedWeaponId'] != null && data['ownedWeaponId'] is! String)) {
      return null;
    }
    return PactWeaponBond(
      weaponName: data['weaponName'] as String,
      ownedWeaponId: data['ownedWeaponId'] as String?,
      useCharisma: data['useCharisma'] != false,
      addProficiency: data['addProficiency'] == true,
      damageType:
          PactWeaponDamage.values
              .where((type) => type.name == data['damageType'])
              .firstOrNull ??
          PactWeaponDamage.normal,
    );
  }
}
