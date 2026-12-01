import 'package:flutter/material.dart';
import '../content/wild_shape_forms.dart';
import '../models/skill.dart';

Future<void> showWildShapeReferenceDialog(
  BuildContext context,
  WildShapeForm form,
) {
  // Do not restore the search field/keyboard when the preview closes.
  FocusManager.instance.primaryFocus?.unfocus();
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(form.name),
      scrollable: true,
      content: WildShapeStatBlock(form: form),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// Read-only reference, separate from the character's HP controls.
class WildShapeReferenceCard extends StatelessWidget {
  final WildShapeForm form;
  final VoidCallback onDetails;
  const WildShapeReferenceCard({
    super.key,
    required this.form,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final reference = form.reference;
    return Card(
      key: const ValueKey('wild-shape-reference-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wild Shape · ${form.name}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (reference != null) ...[
              Text(reference.description),
              Text(
                'Stat-block HP ${reference.hitPoints} · AC ${form.armourClass}',
              ),
            ],
            Text('Speed ${form.speed}'),
            const Text('Use your character’s HP and temporary HP above.'),
            TextButton(onPressed: onDetails, child: const Text('Form details')),
          ],
        ),
      ),
    );
  }
}

class WildShapeStatBlock extends StatelessWidget {
  final WildShapeForm form;
  const WildShapeStatBlock({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    final reference = form.reference;
    String signed(int value) => value >= 0 ? '+$value' : '$value';
    final additionalRules = <String>[
      if (form.skillModifiers.isNotEmpty)
        'Beast skills: ${form.skillModifiers.entries.map((entry) {
          final label = standardSkills.where((skill) => skill.id == entry.key).firstOrNull?.name ?? entry.key;
          return '$label ${signed(entry.value)}';
        }).join(', ')}',
      if (form.saveModifiers.isNotEmpty)
        'Beast saving throws: ${form.saveModifiers.entries.map((entry) => '${entry.key.label} ${signed(entry.value)}').join(', ')}',
      if (form.resistances.isNotEmpty)
        'Damage Resistances: ${form.resistances.join(', ')}',
      if (form.onHitEffect case final effect?) 'On hit: $effect',
      if (form.saveAction case final action?)
        '${action.name}: DC ${action.dc} ${action.saveAbility.label} saving throw · ${action.target}. '
            '${action.damageFormula == null ? '' : '${action.damageFormula} ${action.damageType} damage. '}'
            '${action.failureEffect}',
      if (form.swallow case final swallow?) 'Swallow: ${swallow.rules}',
    ];
    return Text(
      '${reference == null ? '' : '${reference.description}\nStat-block HP ${reference.hitPoints} · '}'
      'AC ${form.armourClass} · Speed ${form.speed}\n'
      'STR ${form.strength} · DEX ${form.dexterity} · CON ${form.constitution}\n\n'
      '${form.senses.isEmpty ? '' : '${form.senses}\n\n'}'
      '${form.attack}${form.trait == null ? '' : '\n\n${form.trait}'}\n\n'
      '${additionalRules.isEmpty ? '' : '${additionalRules.join('\n\n')}\n\n'}'
      'Stat-block HP is a reference. Keep using your character’s HP and temporary HP.',
    );
  }
}
