import '../models/character.dart';
import '../models/armour_details.dart';
import 'class_equipment_training.dart';
import '../models/inventory_item.dart';

enum HornMetal {
  silver('Silver', 2, 'None'),
  brass('Brass', 3, 'Proficiency with all Simple weapons'),
  bronze('Bronze', 4, 'Training with all Medium armor'),
  iron('Iron', 5, 'Proficiency with all Martial weapons');

  final String label;
  final int spirits;
  final String requirement;
  const HornMetal(this.label, this.spirits, this.requirement);

  static HornMetal forRoll(int roll) {
    RangeError.checkValueInInterval(roll, 1, 100);
    return switch (roll) {
      <= 40 => silver,
      <= 75 => brass,
      <= 90 => bronze,
      _ => iron,
    };
  }

  // Training granted by the built-in classes. Imported features and table
  // rulings are confirmed by the player before resolving allegiance.
  bool trainedBy(Character hero) {
    final granted = ClassEquipmentTraining.of(hero);
    return switch (this) {
      silver => true,
      brass => granted.simple,
      bronze => granted.armour.contains(ArmourCategory.medium),
      iron => granted.martial,
    };
  }
}

extension ValhallaHorn on InventoryItem {
  bool get isValhallaHorn =>
      magicItemDetails != null && normalizedEquipmentName == 'horn of valhalla';
  HornMetal? get hornMetal => HornMetal.values
      .where((m) => m.name == magicItemDetails?.hornMetal)
      .firstOrNull;
}
