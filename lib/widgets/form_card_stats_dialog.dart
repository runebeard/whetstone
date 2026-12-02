import 'package:flutter/material.dart';
import '../models/form_card_stats.dart';

class FormCardStatsDialog extends StatefulWidget {
  final FormCardStats initial;
  const FormCardStatsDialog({super.key, required this.initial});
  @override
  State<FormCardStatsDialog> createState() => _FormCardStatsDialogState();
}

class _FormCardStatsDialogState extends State<FormCardStatsDialog> {
  final formKey = GlobalKey<FormState>();
  late final ac = TextEditingController(text: '${widget.initial.armourClass}');
  late final speed = TextEditingController(
    text: '${widget.initial.walkingSpeed}',
  );
  late final flying = TextEditingController(
    text: '${widget.initial.flyingSpeed ?? ''}',
  );
  late final swimming = TextEditingController(
    text: '${widget.initial.swimmingSpeed ?? ''}',
  );
  @override
  void dispose() {
    ac.dispose();
    speed.dispose();
    flying.dispose();
    swimming.dispose();
    super.dispose();
  }

  String? validate(String? value, int minimum) {
    final text = value!.trim();
    final number = int.tryParse(text);
    return RegExp(r'^\d+$').hasMatch(text) &&
            number != null &&
            number >= minimum &&
            number <= FormCardStats.limit
        ? null
        : 'Enter a whole number from $minimum to ${FormCardStats.limit}.';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.initial.formName} card AC and speed'),
    scrollable: true,
    content: Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Manual form-card values for use at the table. These do not change your character summary, attacks, checks or the Beast reference.',
          ),
          TextFormField(
            key: const ValueKey('form-card-ac'),
            controller: ac,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Form card AC'),
            validator: (value) => validate(value, 1),
          ),
          TextFormField(
            key: const ValueKey('form-card-speed'),
            controller: speed,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Walking speed (ft.)'),
            validator: (value) => validate(value, 0),
          ),
          const Text(
            'Leave flying or swimming speed blank to record none. These manual values do not grant movement or change form eligibility.',
          ),
          TextFormField(
            key: const ValueKey('form-card-flying-speed'),
            controller: flying,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Flying speed (ft., optional)',
            ),
            validator: (value) =>
                value!.trim().isEmpty ? null : validate(value, 0),
          ),
          TextFormField(
            key: const ValueKey('form-card-swimming-speed'),
            controller: swimming,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Swimming speed (ft., optional)',
            ),
            validator: (value) =>
                value!.trim().isEmpty ? null : validate(value, 0),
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
          if (!formKey.currentState!.validate()) return;
          Navigator.pop(
            context,
            FormCardStats(
              formName: widget.initial.formName,
              armourClass: int.parse(ac.text.trim()),
              walkingSpeed: int.parse(speed.text.trim()),
              hasAdditionalMovement: true,
              flyingSpeed: int.tryParse(flying.text.trim()),
              swimmingSpeed: int.tryParse(swimming.text.trim()),
            ),
          );
        },
        child: const Text('Save card values'),
      ),
    ],
  );
}
