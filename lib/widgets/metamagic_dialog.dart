import 'package:flutter/material.dart';
import '../models/metamagic.dart';

bool validMetamagicChange(
  Set<Metamagic> original,
  Set<Metamagic> chosen,
  int capacity,
  int levelsGained,
) {
  final removed = original.difference(chosen).length;
  final corrections = (original.length - capacity).clamp(0, original.length);
  return chosen.length <= capacity &&
      removed <= corrections + levelsGained.clamp(0, 20);
}

Future<Set<Metamagic>?> chooseKnownMetamagic(
  BuildContext context,
  int capacity,
  Set<Metamagic> known, {
  Set<Metamagic>? original,
  int levelsGained = 0,
}) {
  final chosen = {...known};
  return showDialog<Set<Metamagic>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, updateDialog) => AlertDialog(
        title: const Text('Known Metamagic'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  original != null
                      ? 'Choose up to $capacity options. You can replace one known option per Sorcerer level gained. Undo excess choices if the class level dropped.'
                      : 'Choose up to $capacity options. Recovery corrections are allowed here; confirm level-up replacements at the table.',
                ),
                for (final option in Metamagic.values)
                  CheckboxListTile(
                    key: ValueKey('metamagic-${option.name}'),
                    title: Text(option.label),
                    subtitle: Text(
                      '${option.pointCost} Sorcery Points · ${option.usageHint}',
                    ),
                    value: chosen.contains(option),
                    onChanged:
                        chosen.contains(option) || chosen.length < capacity
                        ? (value) => updateDialog(() {
                            if (value == true) {
                              chosen.add(option);
                            } else {
                              chosen.remove(option);
                            }
                          })
                        : null,
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed:
                chosen.length <= capacity &&
                    (original == null ||
                        validMetamagicChange(
                          original,
                          chosen,
                          capacity,
                          levelsGained,
                        ))
                ? () => Navigator.pop(context, chosen)
                : null,
            child: const Text('Save Metamagic'),
          ),
        ],
      ),
    ),
  );
}
