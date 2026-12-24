import '../models/character.dart';

Character chooseRangerArchery(
  Character character, {
  required bool confirmedBaseModifiers,
}) => chooseArchery(
  character,
  'Ranger',
  confirmedBaseModifiers: confirmedBaseModifiers,
);

Character chooseArchery(
  Character character,
  String source, {
  required bool confirmedBaseModifiers,
}) {
  if (confirmedBaseModifiers &&
      character.hasArchery &&
      character.archerySource == source) {
    return character;
  }
  if (!confirmedBaseModifiers || !character.archeryOptions.contains(source)) {
    throw ArgumentError(
      'Choose an available Fighting Style grant and review base weapon modifiers.',
    );
  }
  if (source == 'Ranger') return character.copyWith(rangerArchery: true);
  return character.copyWith(archeryClass: source);
}
