import 'package:flutter/material.dart';

import 'stat_edit_dialog.dart';

const standardConditions = [
  'Blinded',
  'Charmed',
  'Deafened',
  'Frightened',
  'Grappled',
  'Incapacitated',
  'Invisible',
  'Paralyzed',
  'Petrified',
  'Poisoned',
  'Prone',
  'Restrained',
  'Stunned',
  'Unconscious',
];

class ConditionsDialog extends StatefulWidget {
  final Set<String> activeConditions;
  final String title;
  final String? guidance;
  final Map<String, String> Function(Set<String>)? protectedConditions;
  final String? magicMovementWard;
  final bool webWard;
  final ValueChanged<Set<String>> onChanged;
  final Map<String, int> conditionTurns;
  final ValueChanged<Map<String, int>>? onTimersChanged;
  final int exhaustionLevel;
  final ValueChanged<int>? onExhaustionChanged;

  const ConditionsDialog({
    super.key,
    required this.activeConditions,
    this.title = 'Conditions',
    this.guidance,
    this.protectedConditions,
    this.magicMovementWard,
    this.webWard = false,
    required this.onChanged,
    this.conditionTurns = const {},
    this.onTimersChanged,
    this.exhaustionLevel = 0,
    this.onExhaustionChanged,
  });

  @override
  State<ConditionsDialog> createState() => _ConditionsDialogState();
}

class _ConditionsDialogState extends State<ConditionsDialog> {
  late final Set<String> selectedConditions;
  late final Map<String, int> timers;
  late int exhaustion;

  @override
  void initState() {
    super.initState();
    selectedConditions = {...widget.activeConditions};
    timers = {...widget.conditionTurns};
    exhaustion = widget.exhaustionLevel;
  }

  Future<void> toggleCondition(String condition, bool isSelected) async {
    final magicWard =
        isSelected && const {'Paralyzed', 'Restrained'}.contains(condition)
        ? widget.magicMovementWard
        : null;
    final webWard =
        isSelected &&
        widget.webWard &&
        const {'Restrained', 'Grappled'}.contains(condition);
    if (magicWard != null || webWard) {
      final apply = await showDialog<bool>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('$condition · Source'),
          children: [
            if (magicWard != null)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Magical effect · Prevented by $magicWard'),
              ),
            if (webWard)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Web · Prevented by Cloak of Arachnida'),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Other source · Record condition'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || apply != true) return;
    }
    setState(() {
      if (isSelected) {
        selectedConditions.add(condition);
      } else {
        selectedConditions.remove(condition);
        timers.remove(condition);
      }
    });
    widget.onChanged({...selectedConditions});
  }

  Future<void> editTimer(String condition) async {
    final turns = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        title: '$condition turns remaining (0 for no limit)',
        initialValue: timers[condition] ?? 0,
        allowZero: true,
      ),
    );
    if (!mounted || turns == null || !selectedConditions.contains(condition)) {
      return;
    }
    setState(() {
      if (turns == 0) {
        timers.remove(condition);
      } else {
        timers[condition] = turns;
      }
    });
    widget.onTimersChanged?.call({...timers});
  }

  @override
  Widget build(BuildContext context) {
    final protections =
        widget.protectedConditions?.call(selectedConditions) ??
        const <String, String>{};
    return AlertDialog(
      title: Text(widget.title, textAlign: TextAlign.center),
      content: SizedBox(
        width: 280,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: ListView(
            shrinkWrap: true,
            children: [
              if (widget.guidance case final guidance?) Text(guidance),
              if (widget.onExhaustionChanged != null) ...[
                Text('Exhaustion · $exhaustion / 6'),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Reduce Exhaustion',
                      onPressed: exhaustion > 0
                          ? () {
                              setState(() => exhaustion--);
                              widget.onExhaustionChanged!(exhaustion);
                            }
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    IconButton(
                      tooltip: 'Increase Exhaustion',
                      onPressed: exhaustion < 6
                          ? () {
                              setState(() => exhaustion++);
                              widget.onExhaustionChanged!(exhaustion);
                            }
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                Text(
                  exhaustion == 6
                      ? 'Six levels cause death. Resolve revival at the table; a rest cannot remove this.'
                      : 'D20 Tests: −${2 * exhaustion}. Speed is reduced by ${5 * exhaustion} feet. A Long Rest removes one level.',
                ),
                const Divider(),
              ],
              for (final condition in {
                ...standardConditions,
                ...widget.activeConditions,
              })
                CheckboxListTile(
                  value: selectedConditions.contains(condition),
                  onChanged:
                      protections.containsKey(condition) &&
                          !selectedConditions.contains(condition)
                      ? null
                      : (value) => toggleCondition(condition, value ?? false),
                  title: Text(condition),
                  subtitle: switch (protections[condition]) {
                    final aura? => Text(
                      selectedConditions.contains(condition)
                          ? 'Suppressed by $aura'
                          : 'Immune through $aura',
                    ),
                    null when timers.containsKey(condition) => Text(
                      '${timers[condition]} turns remaining',
                    ),
                    _ => null,
                  },
                  secondary:
                      widget.onTimersChanged != null &&
                          selectedConditions.contains(condition)
                      ? IconButton(
                          tooltip: 'Set $condition turn limit',
                          onPressed: () => editTimer(condition),
                          icon: const Icon(Icons.timer_outlined),
                        )
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
