import 'package:flutter/material.dart';
import '../models/otherworldly_steed.dart';

class OtherworldlySteedsSection extends StatelessWidget {
  final List<OtherworldlySteed> steeds;
  final VoidCallback onAdd;
  final void Function(OtherworldlySteed, int) onAdjustHp;
  final ValueChanged<OtherworldlySteed> onConditions;
  final ValueChanged<OtherworldlySteed> onRemove;
  final ValueChanged<OtherworldlySteed> onEditMaximum;
  final ValueChanged<OtherworldlySteed> onEditProfile;
  final ValueChanged<OtherworldlySteed> onEditCardStats;
  const OtherworldlySteedsSection({
    super.key,
    required this.steeds,
    required this.onAdd,
    required this.onAdjustHp,
    required this.onConditions,
    required this.onRemove,
    required this.onEditMaximum,
    required this.onEditProfile,
    required this.onEditCardStats,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton(
        onPressed: steeds.length < OtherworldlySteed.maximumCards
            ? onAdd
            : null,
        child: const Text('Add Otherworldly Steed'),
      ),
      if (steeds.length >= OtherworldlySteed.maximumCards)
        const Text('Steed list full. Remove a card before adding another.'),
      for (final steed in steeds)
        Card(
          child: ExpansionTile(
            key: ValueKey('steed-card-${steed.id}'),
            title: Text('${steed.displayName} · Companion'),
            subtitle: Text(
              'HP ${steed.hitPoints.current}/${steed.hitPoints.maximum} · AC ${steed.effectiveCardStats.armourClass}',
            ),
            childrenPadding: const EdgeInsets.all(12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (steed.profile != null)
                Text('Base companion: ${steed.name} · Descriptive'),
              Text(
                '${steed.effectiveProfile.size} ${steed.effectiveProfile.creatureType}',
              ),
              Text('Find Steed level ${steed.slotLevel} statblock'),
              Text('Speed ${steed.speed}'),
              Text('Senses: ${steed.effectiveProfile.senses}'),
              Text('Languages: ${steed.effectiveProfile.languages}'),
              const Text(OtherworldlySteed.lifeBond),
              Text(steed.typeFeature),
              const Text('Otherworldly Slam — Melee attack • reach 5 ft'),
              const Text(
                'Manual companion record. Resolve casting, attacks and traits at the table. Character, familiar and Wild Shape HP are separate.',
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    key: ValueKey('steed-lose-${steed.id}'),
                    tooltip: 'Lose 1 steed HP',
                    onPressed: steed.hitPoints.current > 0
                        ? () => onAdjustHp(steed, -1)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text(
                    'Steed HP ${steed.hitPoints.current}/${steed.hitPoints.maximum}',
                  ),
                  IconButton(
                    key: ValueKey('steed-restore-${steed.id}'),
                    tooltip: 'Restore 1 steed HP',
                    onPressed: steed.hitPoints.current < steed.hitPoints.maximum
                        ? () => onAdjustHp(steed, 1)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              if (steed.effectiveProfile.notes.isNotEmpty)
                Text('Notes: ${steed.effectiveProfile.notes}'),
              if (steed.cardStats != null) ...[
                Text('Reference AC ${steed.armourClass}'),
                Text(
                  'Manual card: AC ${steed.effectiveCardStats.armourClass} · Walking ${steed.effectiveCardStats.walkingSpeed} ft. · Flying ${steed.effectiveCardStats.flyingSpeed == null ? 'None' : '${steed.effectiveCardStats.flyingSpeed} ft.'} · Swimming ${steed.effectiveCardStats.swimmingSpeed == null ? 'None' : '${steed.effectiveCardStats.swimmingSpeed} ft.'}',
                ),
              ],
              Text(
                'Steed conditions: ${steed.conditions.isEmpty ? 'None' : (steed.conditions.toList()..sort()).join(', ')}',
              ),
              Wrap(
                children: [
                  TextButton(
                    key: ValueKey('steed-stats-${steed.id}'),
                    onPressed: () => onEditCardStats(steed),
                    child: const Text('Edit steed card AC and speed'),
                  ),
                  TextButton(
                    key: ValueKey('steed-profile-${steed.id}'),
                    onPressed: () => onEditProfile(steed),
                    child: const Text('Edit steed description'),
                  ),
                  TextButton(
                    key: ValueKey('steed-maximum-${steed.id}'),
                    onPressed: () => onEditMaximum(steed),
                    child: const Text('Edit steed HP maximum'),
                  ),
                  TextButton(
                    key: ValueKey('steed-conditions-${steed.id}'),
                    onPressed: () => onConditions(steed),
                    child: const Text('Steed conditions'),
                  ),
                  TextButton(
                    key: ValueKey('steed-remove-${steed.id}'),
                    onPressed: () => onRemove(steed),
                    child: const Text('Remove steed'),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}
