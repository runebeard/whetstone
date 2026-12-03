import 'package:flutter/material.dart';
import '../models/form_hit_points.dart';

class FormHpMaximumDialog extends StatefulWidget {
  final FormHitPoints initial;
  final String recordLabel;
  const FormHpMaximumDialog({
    super.key,
    required this.initial,
    this.recordLabel = 'form',
  });
  @override
  State<FormHpMaximumDialog> createState() => _FormHpMaximumDialogState();
}

class _FormHpMaximumDialogState extends State<FormHpMaximumDialog> {
  late String entered = '${widget.initial.maximum}';
  @override
  Widget build(BuildContext context) {
    final label = widget.recordLabel;
    final displayLabel = '${label[0].toUpperCase()}${label.substring(1)}';
    final maximum = int.tryParse(entered);
    final valid =
        maximum != null && maximum >= 1 && maximum <= FormHitPoints.limit;
    final preview = valid ? widget.initial.resize(maximum) : null;
    return AlertDialog(
      title: Text('${widget.initial.formName} $label HP maximum'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Keeps the same amount of missing $label HP, stopping at zero. Character HP, temporary HP and reference statistics stay separate.',
          ),
          TextFormField(
            key: ValueKey('$label-hp-maximum'),
            initialValue: entered,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Maximum $label HP',
              errorText: valid
                  ? null
                  : 'Enter a whole number from 1 to ${FormHitPoints.limit}',
            ),
            onChanged: (value) => setState(() => entered = value),
          ),
          if (preview != null)
            Text(
              '$displayLabel HP ${widget.initial.current}/${widget.initial.maximum} → ${preview.current}/${preview.maximum}',
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, maximum) : null,
          child: const Text('Save maximum'),
        ),
      ],
    );
  }
}
