import 'dart:math' as math;

enum ArmourCategory { light, medium, heavy, shield }

class ArmourDetails {
  final ArmourCategory category;
  final int baseArmourClass;
  final int armourClassBonus;
  final int? dexterityModifierCap;
  final int? strengthRequirement;
  final bool stealthDisadvantage;

  const ArmourDetails({
    required this.category,
    required this.baseArmourClass,
    this.armourClassBonus = 0,
    this.dexterityModifierCap,
    this.strengthRequirement,
    this.stealthDisadvantage = false,
  });

  bool get isShield => category == ArmourCategory.shield;

  int wornArmourClass(int dexterityModifier) {
    final dexterity = switch (category) {
      ArmourCategory.heavy || ArmourCategory.shield => 0,
      ArmourCategory.medium => math.min(
        dexterityModifier,
        dexterityModifierCap ?? 2,
      ),
      ArmourCategory.light => dexterityModifier,
    };
    return baseArmourClass + armourClassBonus + dexterity;
  }

  factory ArmourDetails.fromJson(Map<String, Object?> json) => ArmourDetails(
    category: ArmourCategory.values.byName(json['category'] as String),
    baseArmourClass: json['baseArmourClass'] as int,
    armourClassBonus: json['armourClassBonus'] as int? ?? 0,
    dexterityModifierCap: json['dexterityModifierCap'] as int?,
    strengthRequirement: json['strengthRequirement'] as int?,
    stealthDisadvantage: json['stealthDisadvantage'] == true,
  );

  Map<String, Object> toJson() => {
    'slot': isShield ? 'shield' : 'body',
    'category': category.name,
    'baseArmourClass': baseArmourClass,
    'armourClassBonus': armourClassBonus,
    'dexterityModifierCap': ?dexterityModifierCap,
    'strengthRequirement': ?strengthRequirement,
    'stealthDisadvantage': stealthDisadvantage,
  };
}
