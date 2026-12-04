import '../models/character.dart';
import '../models/feature.dart';
import 'ranger_training.dart' show rangerLanguageOptions;

const rogueLanguageGrantId = 'whetstone:class:rogue-language';
// Both class grants use the Standard and Rare language tables.
const rogueLanguageOptions = rangerLanguageOptions;

bool pendingRogueLanguage(Character character) =>
    character.levelInClass('Rogue') >= 1 &&
    !character.features.any((f) => f.id == rogueLanguageGrantId);

Character applyRogueLanguage(Character character, String language) {
  if (!pendingRogueLanguage(character) ||
      !rogueLanguageOptions.contains(language) ||
      character.knownLanguages.contains(language)) {
    throw ArgumentError(
      'Choose one eligible language you do not already know.',
    );
  }
  return character.copyWith(
    additionalLanguages: {...character.additionalLanguages, language},
    features: [
      ...character.features,
      Feature(
        id: rogueLanguageGrantId,
        name: 'Thieves’ Cant · Additional language',
        summary:
            '$language has already been added to additional languages. Thieves’ Cant is known from your Rogue class. Review an older character’s existing grants before choosing again.',
      ),
    ],
  );
}
