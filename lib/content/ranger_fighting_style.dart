import '../models/character.dart';

Character chooseRangerArchery(
  Character character, {
  required bool confirmedBaseModifiers,
}) {
  if (character.levelInClass('Ranger') < 2 ||
      character.druidicWarriorCantrips.isNotEmpty ||
      (character.hasTwoWeaponFighting &&
          character.twoWeaponFightingClass == 'Ranger') ||
      !confirmedBaseModifiers) {
    throw ArgumentError(
      'Confirm this Ranger Fighting Style choice and review base weapon modifiers.',
    );
  }
  return character.copyWith(rangerArchery: true);
}
