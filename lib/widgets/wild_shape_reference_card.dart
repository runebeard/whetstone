import 'package:flutter/material.dart';
import '../content/wild_shape_forms.dart';

Future<void> showWildShapeReferenceDialog(
  BuildContext context,
  WildShapeForm form,
) => showDialog<void>(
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
    return Text(
      '${reference == null ? '' : '${reference.description}\nStat-block HP ${reference.hitPoints} · '}'
      'AC ${form.armourClass} · Speed ${form.speed}\n'
      'STR ${form.strength} · DEX ${form.dexterity} · CON ${form.constitution}\n\n'
      '${form.senses.isEmpty ? '' : '${form.senses}\n\n'}'
      '${form.attack}${form.trait == null ? '' : '\n\n${form.trait}'}\n\n'
      'Stat-block HP is a reference. Keep using your character’s HP and temporary HP.',
    );
  }
}
