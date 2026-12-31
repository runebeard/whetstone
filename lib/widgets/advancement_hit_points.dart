import 'package:flutter/material.dart';
import '../models/built_in_class.dart';

/// Each die belongs to the class level gained, including during a multiclass jump.
typedef HitPointGain = ({BuiltInClass type, int tier});

int advancementHitPoints(int constitution, int dieResult) =>
    (dieResult + constitution).clamp(1, 999);

Future<int?> enterAdvancementRolls(
  BuildContext context,
  List<HitPointGain> gains,
  int constitution,
  int currentMaximum,
) {
  final values = List<int?>.filled(gains.length, null);
  return showDialog<int>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        final complete = values.every((v) => v != null);
        final maximum =
            currentMaximum +
            values.nonNulls.fold<int>(
              0,
              (total, value) =>
                  total + advancementHitPoints(constitution, value),
            );
        return AlertDialog(
          scrollable: true,
          title: const Text('Enter Hit Dice'),
          content: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Enter one die result per level before modifiers. Constitution ${constitution >= 0 ? "+" : ""}$constitution applies to each roll, with a minimum gain of 1 HP.',
                ),
                const SizedBox(height: 12),
                for (final (index, award) in gains.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      key: ValueKey(
                        'advancement-hp-roll-${award.type.name}-${award.tier}',
                      ),
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            '${award.type.label} ${award.tier} · d${award.type.hitDie}',
                      ),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) =>
                          validDie(value, award.type.hitDie) == null
                          ? 'Enter 1 to ${award.type.hitDie}'
                          : null,
                      onChanged: (value) => refresh(
                        () =>
                            values[index] = validDie(value, award.type.hitDie),
                      ),
                    ),
                  ),
                if (complete && maximum > 999)
                  const Text(
                    'Maximum HP exceeds 999. Review the entered dice or use a manual maximum.',
                  )
                else if (complete)
                  Text(
                    'Maximum HP · $currentMaximum → $maximum before other adjustments',
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('advancement-confirm-rolls'),
              onPressed: complete && maximum <= 999
                  ? () => Navigator.pop(context, maximum)
                  : null,
              child: const Text('Use rolls'),
            ),
          ],
        );
      },
    ),
  );
}

int? validDie(String? raw, int sides) {
  final result = int.tryParse(raw?.trim() ?? '', radix: 10);
  return result != null && result >= 1 && result <= sides ? result : null;
}
