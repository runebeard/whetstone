import 'package:flutter/material.dart';
import '../models/srd_familiar.dart';

class SrdFamiliarsSection extends StatelessWidget {
  final List<SrdFamiliar> familiars;
  final VoidCallback onAdd;
  final void Function(SrdFamiliar, int) onAdjustHp;
  final ValueChanged<SrdFamiliar> onConditions;
  final ValueChanged<SrdFamiliar> onRemove;
  final ValueChanged<SrdFamiliar> onEditMaximum;
  final ValueChanged<SrdFamiliar> onEditProfile;
  final ValueChanged<SrdFamiliar> onEditCardStats;
  final Widget? Function(SrdFamiliar)? pactInvestment;
  const SrdFamiliarsSection({
    super.key,
    required this.familiars,
    required this.onAdd,
    required this.onAdjustHp,
    required this.onConditions,
    required this.onRemove,
    required this.onEditMaximum,
    required this.onEditProfile,
    required this.onEditCardStats,
    this.pactInvestment,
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
            title: Text('${familiar.displayName} · Familiar'),
            subtitle: Text(
              'HP ${familiar.hitPoints.current}/${familiar.hitPoints.maximum} · AC ${familiar.effectiveCardStats.armourClass}',
            ),
            childrenPadding: const EdgeInsets.all(12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (familiar.profile != null)
                Text('Base familiar: ${familiar.formName} · Descriptive'),
              Text(
                '${familiar.effectiveProfile.size} ${familiar.effectiveProfile.creatureType}',
              ),
              Text('Speed ${familiar.reference.speed}'),
              ?pactInvestment?.call(familiar),
              if (familiar.effectiveProfile.senses.isNotEmpty)
                Text('Senses: ${familiar.effectiveProfile.senses}'),
              Text('Languages: ${familiar.effectiveProfile.languages}'),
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
              if (familiar.effectiveProfile.notes.isNotEmpty)
                Text('Notes: ${familiar.effectiveProfile.notes}'),
              if (familiar.cardStats != null) ...[
                Text('Reference AC ${familiar.reference.armourClass}'),
                Text(
                  'Manual card: AC ${familiar.effectiveCardStats.armourClass} · Walking ${familiar.effectiveCardStats.walkingSpeed} ft. · Flying ${familiar.effectiveCardStats.flyingSpeed == null ? 'None' : '${familiar.effectiveCardStats.flyingSpeed} ft.'} · Swimming ${familiar.effectiveCardStats.swimmingSpeed == null ? 'None' : '${familiar.effectiveCardStats.swimmingSpeed} ft.'}',
                ),
              ],
              Text(
                'Familiar conditions: ${familiar.conditions.isEmpty ? 'None' : (familiar.conditions.toList()..sort()).join(', ')}',
              ),
              Wrap(
                children: [
                  TextButton(
                    key: ValueKey('familiar-stats-${familiar.id}'),
                    onPressed: () => onEditCardStats(familiar),
                    child: const Text('Edit familiar card AC and speed'),
                  ),
                  TextButton(
                    key: ValueKey('familiar-profile-${familiar.id}'),
                    onPressed: () => onEditProfile(familiar),
                    child: const Text('Edit familiar description'),
                  ),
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
