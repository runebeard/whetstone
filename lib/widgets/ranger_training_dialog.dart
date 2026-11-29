import 'package:flutter/material.dart';
import '../content/ranger_training.dart';
import '../models/character.dart';
import '../models/skill.dart';

class RangerTrainingDialog extends StatefulWidget {
  final Character character;
  final int milestone;
  const RangerTrainingDialog({
    super.key,
    required this.character,
    required this.milestone,
  });
  @override
  State<RangerTrainingDialog> createState() => _RangerTrainingDialogState();
}

class _RangerTrainingDialogState extends State<RangerTrainingDialog> {
  final skills = <String>{};
  final languages = <String>{};
  @override
  Widget build(BuildContext context) {
    final count = widget.milestone == 2 ? 1 : 2;
    final eligible = standardSkills
        .where(
          (s) =>
              widget.character.proficiencyFor(s) == SkillProficiency.proficient,
        )
        .toList();
    return AlertDialog(
      title: Text(
        widget.milestone == 2
            ? 'Deft Explorer · Training'
            : 'Ranger Expertise · Level 9',
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose $count proficient skill${count == 1 ? '' : 's'} without Expertise. These benefits are applied once. For an older save, review its existing grants before choosing again.',
          ),
          if (eligible.length < count)
            const Text(
              'Not enough eligible proficient skills. Review your skill training first.',
            ),
          for (final skill in eligible)
            CheckboxListTile(
              key: ValueKey('ranger-expertise-${skill.id}'),
              title: Text(skill.name),
              value: skills.contains(skill.id),
              onChanged: !skills.contains(skill.id) && skills.length >= count
                  ? null
                  : (v) => setState(() {
                      if (v == true) {
                        skills.add(skill.id);
                      } else {
                        skills.remove(skill.id);
                      }
                    }),
            ),
          if (widget.milestone == 2) ...[
            const Text(
              'Choose two different new languages. Known languages are excluded. Primordial covers its four dialects.',
            ),
            for (final language in rangerLanguageOptions.where(
              (l) => !widget.character.knownLanguages.contains(l),
            ))
              CheckboxListTile(
                key: ValueKey('ranger-language-$language'),
                title: Text(language),
                value: languages.contains(language),
                onChanged:
                    !languages.contains(language) && languages.length >= 2
                    ? null
                    : (v) => setState(() {
                        if (v == true) {
                          languages.add(language);
                        } else {
                          languages.remove(language);
                        }
                      }),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              skills.length == count &&
                  languages.length == (widget.milestone == 2 ? 2 : 0)
              ? () => Navigator.pop(context, ({...skills}, {...languages}))
              : null,
          child: const Text('Confirm Ranger training'),
        ),
      ],
    );
  }
}
