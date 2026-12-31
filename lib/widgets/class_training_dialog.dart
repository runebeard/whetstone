import 'package:flutter/material.dart';
import '../models/character.dart';
import '../models/skill.dart';
import '../content/class_training.dart';
import '../content/rogue_language.dart';

extension ClassTrainingDialog on ClassTraining {
  Future<Set<String>?> choose(BuildContext context, Character character) {
    final skills = options(character);
    if (single) {
      final dialog = this == ClassTraining.primal
          ? _choosePrimal(context, skills)
          : _chooseScholar(context, skills);
      return dialog.then((skill) => skill == null ? null : {skill.id});
    }
    final confirm = loreBonus
        ? 'Confirm three proficiencies'
        : 'Confirm two Expertise skills';

    final selected = <String>{};
    return showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                loreBonus
                    ? 'Choose three skills in which you have no proficiency. Existing proficiency and Expertise are preserved. If an older save already includes this grant, review its proficiencies before making another choice.'
                    : 'Choose two skills in which you already have proficiency. Existing Expertise does not stack. If an older save already includes this grant, review its proficiencies before making another choice.',
              ),
              if (skills.length < count)
                Text(
                  loreBonus
                      ? 'Three eligible untrained skills are required. Review your skill proficiencies first.'
                      : 'Two eligible proficient skills are required. Review your skill proficiencies first.',
                ),
              for (final skill in skills)
                CheckboxListTile(
                  title: Text(skill.name),
                  value: selected.contains(skill.id),
                  onChanged:
                      !selected.contains(skill.id) && selected.length == count
                      ? null
                      : (value) => update(() {
                          if (value == true) {
                            selected.add(skill.id);
                          } else {
                            selected.remove(skill.id);
                          }
                        }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected.length == count
                  ? () => Navigator.pop(context, {...selected})
                  : null,
              child: Text(confirm),
            ),
          ],
        ),
      ),
    );
  }
}

Future<Skill?> _choosePrimal(BuildContext context, List<Skill> skills) {
  return showDialog<Skill>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Primal Knowledge · Choose proficiency'),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Choose one new skill proficiency from the Barbarian list. Existing proficiency and Expertise are preserved. If an older save already includes this grant, review its proficiencies before making another choice.',
          ),
        ),
        if (skills.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'No eligible untrained skills remain. Review your proficiencies first.',
            ),
          ),
        for (final skill in skills)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, skill),
            child: Text(skill.name),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

Future<Skill?> _chooseScholar(BuildContext context, List<Skill> skills) {
  return showDialog<Skill>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Scholar · Choose Expertise'),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Choose one listed skill in which you already have proficiency. Scholar grants Expertise; it does not grant a new skill proficiency.',
          ),
        ),
        if (skills.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'No eligible proficient skill without Expertise. Review your skill proficiencies before choosing.',
            ),
          ),
        for (final skill in skills)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, skill),
            child: Text('Expertise · ${skill.name}'),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

Future<String?> chooseExtraRogueLanguage(
  BuildContext context,
  Character character,
) {
  final options = rogueLanguageOptions
      .where((language) => !character.knownLanguages.contains(language))
      .toList();
  return showDialog<String>(
    context: context,
    builder: (_) => SimpleDialog(
      title: const Text('Thieves’ Cant · Choose a language'),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Choose one additional language. Thieves’ Cant is already known from your Rogue class. On an older save, review any previously applied manual language grant before choosing again.',
          ),
        ),
        if (options.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'No new language is available in this catalog. Your grant remains unused.',
            ),
          ),
        for (final option in options)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, option),
            child: Text(option),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
