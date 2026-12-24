import 'package:flutter/material.dart';

class RangerArcheryDialog extends StatefulWidget {
  final String source;
  const RangerArcheryDialog({super.key, this.source = 'Ranger'});
  @override
  State<RangerArcheryDialog> createState() => _RangerArcheryDialogState();
}

class _RangerArcheryDialogState extends State<RangerArcheryDialog> {
  bool confirmed = false;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.source} Fighting Style · Archery'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Archery adds +2 to attack rolls with Ranged weapons. It does '
          'not increase damage or spell attacks, and throwing a Melee weapon '
          'does not qualify. Categorize custom Ranged weapons in their editor. '
          'Review any older manually recorded styles and weapon modifiers first. '
          'Base attack numbers must include your ordinary bonuses but exclude '
          'Archery, which the app will add once. This uses your ${widget.source} '
          'Fighting Style choice.',
        ),
        CheckboxListTile(
          key: const ValueKey('ranger-archery-confirmation'),
          title: Text(
            'Archery is my ${widget.source} style; base numbers exclude its +2',
          ),
          value: confirmed,
          onChanged: (v) => setState(() => confirmed = v == true),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('choose-ranger-archery'),
        onPressed: confirmed ? () => Navigator.pop(context, true) : null,
        child: const Text('Choose Archery'),
      ),
    ],
  );
}
