import 'package:flutter/material.dart';
import '../models/character_origin.dart';
import '../models/skill.dart';

class OriginSummary extends StatelessWidget {
  final CharacterOrigin origin;
  final bool largeForm;
  final int? baseWalkingSpeed;
  const OriginSummary({
    super.key,
    required this.origin,
    this.largeForm = false,
    this.baseWalkingSpeed,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${origin.speciesName} · ${origin.backgroundName}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (origin.lineage.isNotEmpty) Text(origin.lineage),
          if (origin.speciesId == 'elf' && origin.lineage == 'High Elf')
            Text(
              'Lineage cantrip: ${origin.highElfCantrip}. May be replaced after Long Rest.',
            ),
          Text(
            '${largeForm ? 'Large (Large Form)' : origin.size} · Speed ${(baseWalkingSpeed ?? origin.speed) + (largeForm ? 10 : 0)} feet · Darkvision ${origin.darkvision} feet',
          ),
          Text('Languages: Common, ${origin.languages.join(', ')}'),
          Text(
            'Origin skills: ${origin.skillIds.map((id) => standardSkills.where((s) => s.id == id).firstOrNull?.name ?? id).join(', ')}',
          ),
          if (origin.resistances.isNotEmpty)
            Text('Resistance: ${origin.resistances.join(', ')}'),
          Text(
            'Background increases: ${origin.abilityBonuses.entries.where((e) => e.value > 0).map((e) => '${e.key.label} +${e.value}').join(', ')}',
          ),
          Text(
            'Origin feats: ${origin.featSlots.entries.map((s) => '${originFeats[s.value]}${s.value == 'magicInitiate' ? ' (${origin.magicClassFor(s.key)})' : ''}').join(', ')}',
          ),
          for (final slot in origin.featSlots.entries.where(
            (s) => s.value == 'magicInitiate',
          ))
            Text(
              '${origin.magicClassFor(slot.key)} spells: ${[for (var n = 1; n <= 3; n++) origin.choices['${slot.key}.spell$n'] ?? 'Not chosen'].join(', ')}',
            ),
          if (origin.toolProficiencies.isNotEmpty)
            Text('Tool training: ${origin.toolProficiencies.join(', ')}'),
          if (origin.hpPerLevel > 0)
            Text(
              'Origin maximum HP bonus: +${origin.hpPerLevel} per character level.',
            ),
          if (origin.recordedOnly)
            const Text(
              'Recorded origin: existing scores, HP, skills and inventory were preserved.',
            ),
          if (!origin.managedGrants)
            const Text(
              'Origin spells and trait resources are managed manually.',
            ),
        ],
      ),
    ),
  );
}
