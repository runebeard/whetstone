import 'package:flutter/material.dart';

class WarriorCantripsDialog extends StatefulWidget {
  final String style;
  final String characterClass;
  final String sourceClass;
  final String castingAbility;
  final List<String> options;
  final Set<String> current;
  final bool existing;
  final int replacementsRemaining;
  const WarriorCantripsDialog({
    super.key,
    required this.style,
    required this.characterClass,
    required this.sourceClass,
    required this.castingAbility,
    required this.options,
    required this.current,
    required this.existing,
    this.replacementsRemaining = 0,
  });
  @override
  State<WarriorCantripsDialog> createState() => _WarriorCantripsDialogState();
}

class _WarriorCantripsDialogState extends State<WarriorCantripsDialog> {
  late final selected = widget.current
      .where(widget.options.contains)
      .take(2)
      .toSet();
  bool confirmed = false;
  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final editable = !existing || widget.replacementsRemaining > 0;
    final keyPrefix = widget.style.toLowerCase().replaceAll(' ', '-');
    final valid =
        selected.length == 2 &&
        (!existing || selected.difference(widget.current).length <= 1) &&
        (existing || confirmed);
    return AlertDialog(
      title: Text(
        existing
            ? '${widget.style} · Cantrips'
            : '${widget.style} · Choose two cantrips',
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            existing
                ? 'After gaining a ${widget.characterClass} level, you can replace one of these cantrips with another ${widget.sourceClass} cantrip. Keep at least one current choice.'
                : 'Choose two ${widget.sourceClass} cantrips. They count as ${widget.characterClass} spells using ${widget.castingAbility}. ${widget.style} is your Fighting Style choice. Review any manually recorded style before saving.',
          ),
          if (existing && widget.replacementsRemaining > 0)
            Text(
              '${widget.replacementsRemaining} replacement(s) available. '
              'Change at most one cantrip per save; keeping both uses none.',
            ),
          if (!existing)
            CheckboxListTile(
              key: ValueKey('$keyPrefix-style'),
              title: Text(
                '${widget.style} is my ${widget.characterClass} Fighting Style choice',
              ),
              value: confirmed,
              onChanged: (v) => setState(() => confirmed = v == true),
            ),
          for (final name in widget.options)
            CheckboxListTile(
              key: ValueKey('$keyPrefix-$name'),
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
          child: Text('Save ${widget.style} cantrips'),
        ),
      ],
    );
  }
}
