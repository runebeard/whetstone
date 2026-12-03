import 'package:flutter/material.dart';
import '../models/srd_familiar.dart';

class SrdFamiliarsSection extends StatelessWidget {
  final List<SrdFamiliar> familiars;
  final VoidCallback onAdd;
  final void Function(SrdFamiliar, int) onAdjustHp;
  final ValueChanged<SrdFamiliar> onConditions;
  final ValueChanged<SrdFamiliar> onRemove;
  final ValueChanged<SrdFamiliar> onEditMaximum;
  const SrdFamiliarsSection({
    super.key,
    required this.familiars,
    required this.onAdd,
    required this.onAdjustHp,
    required this.onConditions,
    required this.onRemove,
    required this.onEditMaximum,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton.icon(
        onPressed: familiars.length < SrdFamiliar.maximumCards ? onAdd : null,
        icon: const Icon(Icons.pets),
        label: const Text('Add SRD familiar'),
      ),
      if (familiars.length >= SrdFamiliar.maximumCards)
        const Text('Familiar list full. Remove a card before adding another.'),
      for (final familiar in familiars)
        Card(
          child: ExpansionTile(
            key: ValueKey('familiar-card-${familiar.id}'),
            title: Text('${familiar.formName} · Familiar'),
            subtitle: Text(
              'HP ${familiar.hitPoints.current}/${familiar.hitPoints.maximum} · AC ${familiar.reference.armourClass}',
            ),
            childrenPadding: const EdgeInsets.all(12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(familiar.reference.description),
              Text('Speed ${familiar.reference.speed}'),
              if (familiar.reference.senses.isNotEmpty)
                Text('Senses: ${familiar.reference.senses}'),
              Text('Languages: ${familiar.reference.languages}'),
              for (final note in familiar.reference.referenceNotes) Text(note),
              for (final action in familiar.reference.referenceActions)
                Text(action),
              const Text(
                'Manual familiar record. Resolve eligibility, summoning, costs, traits and attacks at the table. Character and Wild Shape HP are separate.',
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    key: ValueKey('familiar-lose-${familiar.id}'),
                    tooltip: 'Lose 1 familiar HP',
                    onPressed: familiar.hitPoints.current > 0
                        ? () => onAdjustHp(familiar, -1)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text(
                    'Familiar HP ${familiar.hitPoints.current}/${familiar.hitPoints.maximum}',
                  ),
                  IconButton(
                    key: ValueKey('familiar-restore-${familiar.id}'),
                    tooltip: 'Restore 1 familiar HP',
                    onPressed:
                        familiar.hitPoints.current < familiar.hitPoints.maximum
                        ? () => onAdjustHp(familiar, 1)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              Text(
                'Familiar conditions: ${familiar.conditions.isEmpty ? 'None' : (familiar.conditions.toList()..sort()).join(', ')}',
              ),
              Wrap(
                children: [
                  TextButton(
                    key: ValueKey('familiar-maximum-${familiar.id}'),
                    onPressed: () => onEditMaximum(familiar),
                    child: const Text('Edit familiar HP maximum'),
                  ),
                  TextButton(
                    key: ValueKey('familiar-conditions-${familiar.id}'),
                    onPressed: () => onConditions(familiar),
                    child: const Text('Familiar conditions'),
                  ),
                  TextButton(
                    key: ValueKey('familiar-remove-${familiar.id}'),
                    onPressed: () => onRemove(familiar),
                    child: const Text('Remove familiar'),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}
