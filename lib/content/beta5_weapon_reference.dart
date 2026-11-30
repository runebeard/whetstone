import '../models/check_roll.dart';
import '../models/weapon.dart';
import 'beta5_weapon_reference_data.dart';

export 'beta5_weapon_reference_data.dart';

String beta5WeaponCategoryLabel(String category) => category == 'unarmed'
    ? 'Unarmed'
    : WeaponCategory.values
          .singleWhere((value) => value.name == category)
          .label;

/// Reference dice and equipment details, never character-specific modifiers.
/// The editor requires manual attack/damage review before these can be saved.
Weapon? beta5ReferenceWeapon(String name) {
  final data = beta5WeaponReferenceData[name];
  if (data == null) throw ArgumentError.value(name, 'name', 'Unknown weapon');
  final formula = data['damageFormula'] as String;
  // Preserve fixed damage in the reference. Do not invent dice to fit an editor
  // whose roll pipeline only accepts dice expressions.
  if (DiceExpression.tryParse(formula) == null) return null;
  final category = WeaponCategory.values
      .where((value) => value.name == data['category'])
      .single;
  return Weapon(
    id: 'weapon-${DateTime.now().microsecondsSinceEpoch}',
    name: name,
    attackModifier: 0,
    damage: data['damage'] as String,
    damageFormula: formula,
    damageType: data['damageType'] as String,
    range: data['range'] as String?,
    versatileDamageFormula: data['versatileDamageDice'] as String?,
    category: category,
    properties: (data['properties'] as List).cast<String>(),
    normalRange: data['normalRange'] as int?,
    longRange: data['longRange'] as int?,
    // Original ammunitionType is singular; inventory matching uses the exact
    // player-entered stack name. Leave that choice to the editor.
  );
}
