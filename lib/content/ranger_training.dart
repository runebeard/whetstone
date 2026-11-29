import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/feature.dart';
import '../models/skill.dart';

const rangerTrainingPrefix = 'whetstone:class:ranger-training:';
const rangerLanguageOptions = [
  ...standardOriginLanguages,
  'Abyssal',
  'Celestial',
  'Deep Speech',
  'Druidic',
  'Infernal',
  'Primordial',
  'Sylvan',
  'Thieves’ Cant',
  'Undercommon',
];
int? pendingRangerTraining(Character character) {
  for (final level in [2, 9]) {
    if (character.levelInClass('Ranger') >= level &&
        !character.features.any((f) => f.id == '$rangerTrainingPrefix$level')) {
      return level;
    }
  }
  return null;
}

Character applyRangerTraining(
  Character character,
  int milestone,
  Set<String> skills,
  Set<String> languages,
) {
  final count = milestone == 2 ? 1 : 2;
  if (pendingRangerTraining(character) != milestone ||
      skills.length != count ||
      !skills.every(
        (id) => standardSkills.any(
          (s) =>
              s.id == id &&
              character.proficiencyFor(s) == SkillProficiency.proficient,
        ),
      ) ||
      languages.length != (milestone == 2 ? 2 : 0) ||
      !languages.every(
        (l) =>
            rangerLanguageOptions.contains(l) &&
            !character.knownLanguages.contains(l),
      )) {
    throw ArgumentError(
      'Choose eligible Ranger training skills and new languages.',
    );
  }
  final names = standardSkills
      .where((s) => skills.contains(s.id))
      .map((s) => s.name)
      .join(', ');
  return character.copyWith(
    skillProficiencies: {
      ...character.skillProficiencies,
      for (final skill in skills) skill: SkillProficiency.expertise,
    },
    additionalLanguages: {...character.additionalLanguages, ...languages},
    features: [
      ...character.features,
      Feature(
        id: '$rangerTrainingPrefix$milestone',
        name: milestone == 2
            ? 'Deft Explorer · Training chosen'
            : 'Ranger Expertise · Level 9',
        summary:
            'Expertise already applied to $names.${languages.isEmpty ? '' : ' Additional languages: ${languages.join(', ')}.'} Review an older character’s existing grants before making further training choices.',
      ),
    ],
  );
}
