import '../models/character.dart';
import '../models/built_in_class.dart';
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
    final martial =
        [
          'Barbarian',
          'Fighter',
          'Paladin',
          'Ranger',
        ].any((name) => hero.levelInClass(name) > 0) ||
        (hero.levelInClass('Cleric') > 0 &&
            hero.divineOrder == DivineOrder.protector) ||
        hero.hasWardenTraining;
    return switch (this) {
      silver => true,
      brass => BuiltInClass.values.any((c) => hero.levelInClass(c.label) > 0),
      bronze => martial || hero.levelInClass('Cleric') > 0,
      iron => martial,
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
