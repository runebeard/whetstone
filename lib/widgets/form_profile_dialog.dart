import 'package:flutter/material.dart';
import '../models/form_profile.dart';

class FormProfileDialog extends StatefulWidget {
  final FormProfile initial;
  final String recordLabel;
  const FormProfileDialog({
    super.key,
    required this.initial,
    this.recordLabel = 'form',
  });
  @override
  State<FormProfileDialog> createState() => _FormProfileDialogState();
}

class _FormProfileDialogState extends State<FormProfileDialog> {
  final formKey = GlobalKey<FormState>();
  late final fields = {
    for (final entry in widget.initial.toJson().entries)
      if (entry.key != 'formName')
        entry.key: TextEditingController(text: entry.value as String),
  };
  static const labels = {
    'displayName': 'Form name',
    'size': 'Size',
    'creatureType': 'Creature type',
    'senses': 'Senses',
    'languages': 'Languages',
    'notes': 'Notes',
  };
  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Edit ${widget.initial.formName} description'),
    scrollable: true,
    content: SizedBox(
      width: 440,
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.recordLabel == 'form'
                  ? 'Descriptive details only. Resolve size, type and senses at the table; attacks and check modifiers retain the selected Beast’s rules.'
                  : 'Descriptive details only. Resolve size, type, senses and languages at the table. Saved HP, canonical creature rules and reference traits remain separate.',
            ),
            for (final entry in fields.entries)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextFormField(
                  key: ValueKey('${widget.recordLabel}-profile-${entry.key}'),
                  controller: entry.value,
                  decoration: InputDecoration(
                    labelText:
                        entry.key == 'displayName' &&
                            widget.recordLabel != 'form'
                        ? 'Companion name'
                        : labels[entry.key],
                  ),
                  maxLines: entry.key == 'notes' ? 4 : 1,
                  validator: (value) => FormProfile.fieldError(
                    entry.key,
                    entry.key == 'notes' ? value! : value!.trim(),
                  ),
                ),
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
        onPressed: () {
          if (!formKey.currentState!.validate()) return;
          Navigator.pop(
            context,
            FormProfile.fromJson({
              'formName': widget.initial.formName,
              for (final entry in fields.entries)
                entry.key: entry.key == 'notes'
                    ? entry.value.text
                    : entry.value.text.trim(),
            }),
          );
        },
        child: const Text('Save description'),
      ),
    ],
  );
}
