import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_equipment_training.dart';
import 'package:whetstone/content/valhalla_horn.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/armour_details.dart';

void main() {
  test(
    'Catalog attack suggestions follow training, Finesse and Martial Arts only on eligible weapons',
    () {
      Weapon make(WeaponCategory category, List<String> properties) => Weapon(
        id: 'g',
        name: 'Trial',
        damage: '1d6',
        attackModifier: 99,
        category: category,
        properties: properties,
      );
      final staff = make(WeaponCategory.simpleMelee, []);
      final rapier = make(WeaponCategory.martialMelee, ['Finesse']);
      final blade = make(WeaponCategory.martialMelee, ['Light']);
      final bow = make(WeaponCategory.martialRanged, []);
      final hero = seedCharacters.first.copyWith(
        level: 5,
        additionalClassLevels: const {},
      );
      final simple = make(WeaponCategory.simpleRanged, []);
      final stock = ClassEquipmentTraining.of(
        hero.copyWith(characterClass: 'Wizard'),
      );
      final monkTraining = ClassEquipmentTraining.of(
        hero.copyWith(characterClass: 'Monk'),
      );
      final rogueTraining = ClassEquipmentTraining.of(
        hero.copyWith(characterClass: 'Rogue'),
      );
      final warrior = ClassEquipmentTraining.of(
        hero.copyWith(characterClass: 'Fighter'),
      );
      final guard = ClassEquipmentTraining.of(
        hero.copyWith(
          characterClass: 'Cleric',
          divineOrder: DivineOrder.protector,
        ),
      );
      ({int attack, int damage, bool usesStrength})? calculate(
        ClassEquipmentTraining training,
        Weapon weapon,
      ) => training.referenceModifiers(
        weapon,
        proficiency: 3,
        modifier: (a) => a == Ability.dexterity ? 4 : -1,
      );
      expect(calculate(stock, staff), (
        attack: 2,
        damage: -1,
        usesStrength: true,
      ));
      expect(calculate(stock, simple), (
        attack: 7,
        damage: 4,
        usesStrength: false,
      ));
      expect(calculate(stock, rapier), isNull);
      expect(calculate(rogueTraining, rapier), (
        attack: 7,
        damage: 4,
        usesStrength: false,
      ));
      expect(calculate(rogueTraining, bow), isNull);
      expect(calculate(monkTraining, staff), (
        attack: 7,
        damage: 4,
        usesStrength: false,
      ));
      expect(calculate(monkTraining, blade), (
        attack: 7,
        damage: 4,
        usesStrength: false,
      ));
      expect(calculate(monkTraining, rapier), isNull);
      expect(calculate(guard, bow), (
        attack: 7,
        damage: 4,
        usesStrength: false,
      ));
      expect(calculate(warrior, blade), (
        attack: 2,
        damage: -1,
        usesStrength: true,
      ));
      expect(blade.attackModifier, 99);
    },
  );

  Character hero(String label) => seedCharacters.first.copyWith(
    characterClass: label,
    level: 5,
    additionalClassLevels: const {},
    clearDivineOrder: true,
    clearPrimalOrder: true,
  );
  const shield = ArmourCategory.shield;
  const medium = ArmourCategory.medium;
  const heavy = ArmourCategory.heavy;
  const light = ArmourCategory.light;
  const training = {
    'Barbarian': {light, medium, shield},
    'Bard': {light},
    'Cleric': {light, medium, shield},
    'Druid': {light, shield},
    'Fighter': {light, medium, heavy, shield},
    'Monk': <ArmourCategory>{},
    'Paladin': {light, medium, heavy, shield},
    'Ranger': {light, medium, shield},
    'Rogue': {light},
    'Sorcerer': <ArmourCategory>{},
    'Warlock': {light},
    'Wizard': <ArmourCategory>{},
  };
  for (final c in BuiltInClass.values) {
    test('Base gear grants · ${c.label}', () {
      final prof = ClassEquipmentTraining.of(hero(c.label));
      expect(prof.armour, unorderedEquals(training[c.label]!));
      expect(prof.simple, isTrue);
      expect(
        prof.martial,
        ['Barbarian', 'Fighter', 'Paladin', 'Ranger'].contains(c.label),
      );
    });
  }
  test(
    'Barbarian multiclass adds martial and shield training, not Medium armour',
    () {
      final multiclass = hero(
        'Wizard',
      ).copyWith(additionalClassLevels: {'Barbarian': 1});
      expect(ClassEquipmentTraining.of(multiclass).armour, {shield});
      expect(HornMetal.bronze.trainedBy(multiclass), isFalse);
      expect(HornMetal.iron.trainedBy(multiclass), isTrue);
      expect(HornMetal.bronze.trainedBy(hero('Barbarian')), isTrue);
      expect(
        ClassEquipmentTraining.of(
          hero('Wizard').copyWith(additionalClassLevels: {'Fighter': 1}),
        ).armour,
        {light, medium, shield},
      );
    },
  );
  test('Orders affect full training only with the matching class', () {
    final cleric = hero('Cleric').copyWith(divineOrder: DivineOrder.protector);
    expect(ClassEquipmentTraining.of(cleric).armour, contains(heavy));
    expect(ClassEquipmentTraining.of(cleric).martial, isTrue);
    expect(
      ClassEquipmentTraining.of(
        hero('Druid').copyWith(primalOrder: PrimalOrder.warden),
      ).armour,
      contains(medium),
    );
    expect(
      ClassEquipmentTraining.of(
        hero('Wizard').copyWith(
          divineOrder: DivineOrder.protector,
          primalOrder: PrimalOrder.warden,
        ),
      ).armour,
      isEmpty,
    );
  });
  test(
    'Rogue and Monk partial weapon training does not imply proficiency with every Martial weapon',
    () {
      Weapon blade(List<String> properties) => Weapon(
        id: 'w',
        name: 'Blade',
        attackModifier: 7,
        damage: '1d6',
        category: WeaponCategory.martialMelee,
        properties: properties,
      );
      for (final c in ['Rogue', 'Monk']) {
        final profile = ClassEquipmentTraining.of(hero(c));
        expect(profile.trainedWith(blade(['Light'])), isTrue);
        expect(profile.trainedWith(blade(['finesse'])), c == 'Rogue');
        expect(profile.trainedWith(blade(['Heavy'])), isFalse);
        expect(profile.martial, isFalse);
      }
      expect(ClassEquipmentTraining.of(hero('Custom')).simple, isFalse);
    },
  );
}
