import 'package:flutter/material.dart';
import '../content/druidic_warrior.dart';
import '../models/character.dart';

class DruidicWarriorDialog extends StatefulWidget {
  final Character character;
  final bool replacementAvailable;
  final int replacementsRemaining;
  const DruidicWarriorDialog({
    super.key,
    required this.character,
    required this.replacementAvailable,
    this.replacementsRemaining = 0,
  });
  @override
  State<DruidicWarriorDialog> createState() => _DruidicWarriorDialogState();
}

class _DruidicWarriorDialogState extends State<DruidicWarriorDialog> {
  late final selected = widget.character.druidicWarriorCantrips
      .where(druidicWarriorOptions.contains)
      .take(2)
      .toSet();
  bool confirmed = false;
  @override
  Widget build(BuildContext context) {
    final existing = hasDruidicWarrior(widget.character);
    final editable = !existing || widget.replacementAvailable;
    final valid =
        selected.length == 2 &&
        (!existing ||
            selected
                    .difference(widget.character.druidicWarriorCantrips)
                    .length <=
                1) &&
        (existing || confirmed);
    return AlertDialog(
      title: Text(
        existing
            ? 'Druidic Warrior · Cantrips'
            : 'Druidic Warrior · Choose two cantrips',
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            existing
                ? 'After gaining a Ranger level, you can replace one of these cantrips with another Druid cantrip. Keep at least one current choice. Rests do not grant a replacement.'
                : 'Choose two Druid cantrips. They count as Ranger spells using Wisdom. Druidic Warrior replaces this class’s Fighting Style feat option; review any older manually recorded style before selecting it.',
          ),
          if (existing && widget.replacementsRemaining > 0)
            Text(
              '${widget.replacementsRemaining} replacement(s) available. '
              'Change at most one cantrip per save; keeping both uses none.',
            ),
          if (!existing)
            CheckboxListTile(
              key: const ValueKey('druidic-warrior-style'),
              title: const Text(
                'Druidic Warrior is my Ranger Fighting Style choice',
              ),
              value: confirmed,
              onChanged: (v) => setState(() => confirmed = v == true),
            ),
          for (final name in druidicWarriorOptions)
            CheckboxListTile(
              key: ValueKey('druidic-warrior-$name'),
              title: Text(name),
              value: selected.contains(name),
              onChanged:
                  !editable ||
                      (!selected.contains(name) && selected.length >= 2)
                  ? null
                  : (v) => setState(() {
                      if (v == true) {
                        selected.add(name);
                      } else {
                        selected.remove(name);
                      }
                    }),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: editable && valid
              ? () => Navigator.pop(context, {...selected})
              : null,
          child: const Text('Save Druidic Warrior cantrips'),
        ),
      ],
    );
  }
}
