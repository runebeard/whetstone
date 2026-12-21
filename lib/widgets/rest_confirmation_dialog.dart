import 'package:flutter/material.dart';

import '../models/rest.dart';
import '../models/built_in_class.dart';

class RestConfirmationDialog extends StatefulWidget {
  final RestPlan plan;
  final bool fromPrayerOfHealing;
  final bool canChangeMastery;
  final bool canUseNaturalRecovery;
  final bool canChooseDruidLand;
  final List<String> additionalBenefits;
  final Map<int, int> availableHitDice;
  final int sorcerousRestorationAmount;
  final ValueChanged<bool>? onSorcerousRestorationChanged;
  final List<BuiltInClass> preparationClasses;
  final void Function(BuiltInClass, bool)? onPreparationChanged;
  final ValueChanged<bool>? onKnownFormReplacementChanged;

  const RestConfirmationDialog({
    super.key,
    required this.plan,
    this.fromPrayerOfHealing = false,
    this.canChangeMastery = false,
    this.canUseNaturalRecovery = false,
    this.canChooseDruidLand = false,
    this.additionalBenefits = const [],
    this.availableHitDice = const {},
    this.sorcerousRestorationAmount = 0,
    this.onSorcerousRestorationChanged,
    this.preparationClasses = const [],
    this.onPreparationChanged,
    this.onKnownFormReplacementChanged,
  });

  @override
  State<RestConfirmationDialog> createState() => _RestConfirmationDialogState();
}

class _RestConfirmationDialogState extends State<RestConfirmationDialog> {
  final hitDice = <int, int>{};
  bool useSorcerousRestoration = false;
  final reviewPreparations = <BuiltInClass>{};
  bool replaceKnownForm = false;
  RestPlan get plan => widget.plan;
  bool get canConfirm =>
      plan.hasChanges ||
      hitDice.values.any((count) => count > 0) ||
      widget.canChangeMastery ||
      widget.canUseNaturalRecovery ||
      widget.canChooseDruidLand ||
      reviewPreparations.isNotEmpty ||
      replaceKnownForm ||
      widget.additionalBenefits.isNotEmpty ||
      widget.sorcerousRestorationAmount > 0;

  @override
  Widget build(BuildContext context) {
    final isShortRest = plan.type == RestType.shortRest;
    final dice = widget.availableHitDice.entries
        .where((entry) => entry.value > 0)
        .toList();

    return AlertDialog(
      title: Text(
        widget.fromPrayerOfHealing
            ? 'Prayer of Healing · Short Rest benefits'
            : '${plan.type.label}?',
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              plan.hasChanges
                  ? 'This will recover:'
                  : dice.isNotEmpty
                  ? 'You can spend Hit Dice to recover HP.'
                  : widget.canUseNaturalRecovery
                  ? 'You can recover spell slots with Natural Recovery.'
                  : widget.canChooseDruidLand
                  ? 'You can choose your Circle of the Land terrain.'
                  : widget.preparationClasses.isNotEmpty
                  ? 'You can change your prepared spells.'
                  : widget.onKnownFormReplacementChanged != null
                  ? 'You can replace a known Wild Shape form.'
                  : widget.sorcerousRestorationAmount > 0
                  ? 'You can recover Sorcery Points with Sorcerous Restoration.'
                  : widget.additionalBenefits.isNotEmpty
                  ? 'This rest also offers:'
                  : 'Nothing currently needs to recover.',
            ),
            if (canConfirm) ...[
              const SizedBox(height: 12),
              for (final change in plan.changes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('• $change'),
                ),
              for (final benefit in widget.additionalBenefits)
                Text('• $benefit'),
            ],
            const SizedBox(height: 12),
            if (!isShortRest)
              for (final type in widget.preparationClasses)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Review prepared ${type.label} spells'),
                  value: reviewPreparations.contains(type),
                  onChanged: (value) {
                    final selected = value == true;
                    setState(() {
                      if (selected) {
                        reviewPreparations.add(type);
                      } else {
                        reviewPreparations.remove(type);
                      }
                    });
                    widget.onPreparationChanged?.call(type, selected);
                  },
                ),
            if (isShortRest && widget.sorcerousRestorationAmount > 0)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Sorcerous Restoration · Recover ${widget.sorcerousRestorationAmount} Sorcery Points',
                ),
                subtitle: const Text('Optional · Once per Long Rest'),
                value: useSorcerousRestoration,
                onChanged: (value) {
                  setState(() => useSorcerousRestoration = value ?? false);
                  widget.onSorcerousRestorationChanged?.call(
                    useSorcerousRestoration,
                  );
                },
              ),
            if (!isShortRest && widget.onKnownFormReplacementChanged != null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Replace a known Wild Shape form'),
                value: replaceKnownForm,
                onChanged: (value) {
                  setState(() => replaceKnownForm = value ?? false);
                  widget.onKnownFormReplacementChanged!(replaceKnownForm);
                },
              ),
            for (final die in dice)
              if (isShortRest)
                DropdownButtonFormField<int>(
                  key: ValueKey(
                    dice.length == 1
                        ? 'short-rest-hit-dice'
                        : 'short-rest-hit-dice-${die.key}',
                  ),
                  decoration: InputDecoration(
                    labelText:
                        'Spend Hit Dice (${die.value} d${die.key} available)',
                  ),
                  initialValue: 0,
                  items: [
                    for (var count = 0; count <= die.value; count++)
                      DropdownMenuItem(value: count, child: Text('$count')),
                  ],
                  onChanged: (count) =>
                      setState(() => hitDice[die.key] = count ?? 0),
                ),
            Text(
              'Conditions will not be removed.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(canConfirm ? 'Cancel' : 'Close'),
        ),
        if (canConfirm)
          FilledButton(
            onPressed: () => Navigator.pop(context, hitDice),
            child: Text(
              widget.fromPrayerOfHealing
                  ? 'Apply rest benefits'
                  : 'Take ${plan.type.label}',
            ),
          ),
      ],
    );
  }
}
