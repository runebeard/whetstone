import '../models/character.dart';

enum FightingStyleChoice {
  later('Choose later'),
  archery('Archery'),
  defense('Defense'),
  greatWeapon('Great Weapon Fighting'),
  twoWeapon('Two-Weapon Fighting');

  final String label;
  const FightingStyleChoice(this.label);

  String get featSource => Character.styleFeatSource(label);

  bool availableOn(Character hero) => switch (this) {
    later => true,
    archery => hero.archerySource == null,
    defense => hero.defenseStyleClass == null,
    greatWeapon => hero.greatWeaponStyleClass == null,
    twoWeapon => hero.twoWeaponFightingClass == null,
  };

  Character grant(Character hero, String source) => switch (this) {
    later => hero,
    archery =>
      source == 'Ranger'
          ? hero.copyWith(rangerArchery: true)
          : hero.copyWith(archeryClass: source),
    defense => hero.copyWith(defenseStyleClass: source),
    greatWeapon => hero.copyWith(greatWeaponStyleClass: source),
    twoWeapon => hero.copyWith(twoWeaponFightingClass: source),
  };
}
