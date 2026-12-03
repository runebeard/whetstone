import 'package:flutter/material.dart';
import '../models/otherworldly_steed.dart';

typedef SteedChoice = ({int slotLevel, SteedCreatureType creatureType});

class OtherworldlySteedDialog extends StatefulWidget {
  const OtherworldlySteedDialog({super.key});
  @override
  State<OtherworldlySteedDialog> createState() =>
      _OtherworldlySteedDialogState();
}

class _OtherworldlySteedDialogState extends State<OtherworldlySteedDialog> {
  int slotLevel = 2;
  SteedCreatureType creatureType = SteedCreatureType.celestial;
  @override
  Widget build(BuildContext context) {
    final preview = OtherworldlySteed.create(
      'preview',
      slotLevel,
      creatureType,
    );
    return AlertDialog(
      title: const Text('Otherworldly Steed'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Record an existing steed. Resolve Find Steed eligibility, summoning and casting costs at the table.',
          ),
          DropdownButtonFormField<int>(
            isExpanded: true,
            key: const ValueKey('steed-slot-level'),
            initialValue: slotLevel,
            decoration: const InputDecoration(labelText: 'Spell slot level'),
            items: [
              for (var level = 2; level <= 9; level++)
                DropdownMenuItem(value: level, child: Text('Level $level')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => slotLevel = value);
            },
          ),
          DropdownButtonFormField<SteedCreatureType>(
            isExpanded: true,
            key: const ValueKey('steed-creature-type'),
            initialValue: creatureType,
            decoration: const InputDecoration(labelText: 'Creature type'),
            items: [
              for (final type in SteedCreatureType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => creatureType = value);
            },
          ),
          const SizedBox(height: 16),
          Text(
            'HP ${preview.referenceHitPoints} · AC ${preview.armourClass}',
            key: const ValueKey('steed-preview'),
          ),
          Text('Speed ${preview.speed}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop<SteedChoice>(context, (
            slotLevel: slotLevel,
            creatureType: creatureType,
          )),
          child: const Text('Add Steed'),
        ),
      ],
    );
  }
}
