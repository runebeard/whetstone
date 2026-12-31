import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/feature.dart';
import '../models/skill.dart';

enum ClassTraining {
  primal('Barbarian', 3),
  scholar('Wizard', 2),
  lore('Bard', 3),
  bardTwo('Bard', 2),
  bardNine('Bard', 9),
  rogueOne('Rogue', 1),
  rogueSix('Rogue', 6);

  const ClassTraining(this.className, this.milestone);
  final String className;
  final int milestone;
  bool get loreBonus => this == lore;
  String get id => this == primal
      ? 'whetstone:class:primal-knowledge-skill'
      : this == scholar
      ? 'whetstone:class:scholar'
      : loreBonus
      ? 'whetstone:class:lore-proficiencies'
      : 'whetstone:class:${className.toLowerCase()}-expertise:$milestone';
  String get title => this == primal
      ? 'Primal Knowledge · Skill proficiency'
      : this == scholar
      ? 'Scholar'
      : loreBonus
      ? 'Lore Bard · Bonus Proficiencies'
      : '$className Expertise · Level $milestone';
  int get count => single
      ? 1
      : loreBonus
      ? 3
      : 2;
  bool get single => this == primal || this == scholar;
  SkillProficiency get eligible => loreBonus || this == primal
      ? SkillProficiency.none
      : SkillProficiency.proficient;
  SkillProficiency get granted => loreBonus || this == primal
      ? SkillProficiency.proficient
      : SkillProficiency.expertise;

  bool pending(Character character) =>
      character.levelInClass(className) >= milestone &&
      (!loreBonus || character.subclasses['Bard'] == 'College of Lore') &&
      !character.features.any(
        (f) =>
            f.id == id ||
            (this == scholar && f.name.trim().toLowerCase() == 'scholar'),
      );

  static ClassTraining? next(Character character, String name) => values
      .where(
        (item) =>
            !item.loreBonus &&
            item.className == name &&
            item.pending(character),
      )
      .firstOrNull;

  bool accepts(Character character, Set<String> choices) =>
      pending(character) &&
      (loreBonus || next(character, className) == this) &&
      choices.length == count &&
      options(character).map((s) => s.id).toSet().containsAll(choices);

  List<Skill> options(Character character) => standardSkills
      .where(
        (skill) =>
            character.proficiencyFor(skill) == eligible &&
            (this != primal || BuiltInClass.barbarian.allowsSkill(skill.id)) &&
            (this != scholar ||
                const {
                  'arcana',
                  'history',
                  'investigation',
                  'medicine',
                  'nature',
                  'religion',
                }.contains(skill.id)),
      )
      .toList();

  static String names(Set<String> choices) => standardSkills
      .where((skill) => choices.contains(skill.id))
      .map((skill) => skill.name)
      .join(', ');

  Character apply(Character character, Set<String> choices) {
    if (!accepts(character, choices)) {
      throw ArgumentError('Review $title skills.');
    }
    return character.copyWith(
      skillProficiencies: {
        ...character.skillProficiencies,
        for (final skill in choices) skill: granted,
      },
      features: [
        ...character.features,
        Feature(
          id: id,
          name: title,
          summary: this == primal
              ? '${names(choices)} proficiency has already been applied. While raging, Primal Knowledge also allows Strength checks with Acrobatics, Intimidation, Perception, Stealth and Survival.'
              : this == scholar
              ? 'Expertise in ${names(choices)}. The skill proficiency has already been updated.'
              : "${loreBonus ? 'Proficiency' : 'Expertise'} applied to ${names(choices)}. The skill proficiencies have already been updated.",
        ),
      ],
    );
  }
}
