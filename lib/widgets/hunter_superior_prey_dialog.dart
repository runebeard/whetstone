import 'package:flutter/material.dart';

class HunterSuperiorPreyDialog extends StatefulWidget {
  final String? markedTarget;
  const HunterSuperiorPreyDialog({super.key, this.markedTarget});

  @override
  State<HunterSuperiorPreyDialog> createState() =>
      _HunterSuperiorPreyDialogState();
}

class _HunterSuperiorPreyDialogState extends State<HunterSuperiorPreyDialog> {
  final form = GlobalKey<FormState>();
  final target = TextEditingController();

  @override
  void dispose() {
    target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Superior Hunter’s Prey'),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Confirm you just dealt damage to '
            '${widget.markedTarget ?? 'the creature marked by your Hunter’s Mark'}. '
            'Choose a different creature you can see within 30 feet of that '
            'marked creature. Roll the spell’s extra Force damage once for '
            'the second creature. This is once per turn, uses no extra action '
            'or resource, and is not a separate attack or critical hit. '
            'Resolve target HP and resistance at the table.',
          ),
          TextFormField(
            key: const ValueKey('superior-hunter-prey-target'),
            controller: target,
            decoration: const InputDecoration(
              labelText: 'Different visible creature',
            ),
            maxLength: 100,
            validator: (text) {
              final value = text?.trim() ?? '';
              if (value.isEmpty) return 'Name the second creature';
              if (value.toLowerCase() ==
                  widget.markedTarget?.trim().toLowerCase()) {
                return 'Choose a different creature';
              }
              return null;
            },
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
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, target.text.trim());
          }
        },
        child: const Text('Confirmed damage · Apply to second creature'),
      ),
    ],
  );
}
