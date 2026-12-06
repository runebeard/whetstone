import 'package:flutter/material.dart';
import '../models/turn_movement.dart';

class TurnMovementCard extends StatelessWidget {
  final int speed;
  final int dashes;
  final String actor;
  final String? blockedBy;
  final VoidCallback? onEdit;
  final VoidCallback? onDash;
  final VoidCallback? onSpellDash;
  final bool spellDashAvailable;
  const TurnMovementCard({
    super.key,
    required this.speed,
    required this.dashes,
    required this.actor,
    this.blockedBy,
    required this.onEdit,
    this.onDash,
    this.onSpellDash,
    this.spellDashAvailable = false,
  });

  @override
  Widget build(BuildContext context) => Card(
    key: const ValueKey('turn-movement-card'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Walking allowance this turn: ${speed * (1 + dashes)} ft.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text('$actor · Recorded walking Speed $speed ft. · Dashes $dashes'),
          if (blockedBy case final condition?)
            Text('$condition sets Speed to 0.')
          else
            const Text(
              'Confirm current Speed after class, equipment, condition or spell changes. Resolve terrain, distance moved and other movement modes at the table.',
            ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: onEdit,
                child: const Text('Edit turn walking Speed'),
              ),
              OutlinedButton(
                onPressed: onDash,
                child: Text('Dash +$speed ft.'),
              ),
              if (onSpellDash != null)
                OutlinedButton(
                  onPressed: spellDashAvailable ? onSpellDash : null,
                  child: const Text('Expeditious Retreat · Dash'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class TurnWalkingSpeedDialog extends StatefulWidget {
  final int initial;
  final int reference;
  final String actor;
  final String title;
  final String guidance;
  final String resetLabel;
  final String saveLabel;
  final String inputLabel;
  const TurnWalkingSpeedDialog({
    super.key,
    required this.initial,
    required this.reference,
    required this.actor,
    this.title = 'Current turn walking Speed',
    this.guidance =
        'Confirm current walking Speed, including any modifiers. This changes only this actor’s allowance for this turn. It does not edit character, form or companion statistics.',
    this.resetLabel = 'Use reference Speed',
    this.saveLabel = 'Save for turn',
    this.inputLabel = 'Current walking Speed (ft.)',
  });
  @override
  State<TurnWalkingSpeedDialog> createState() => _TurnWalkingSpeedDialogState();
}

class _TurnWalkingSpeedDialogState extends State<TurnWalkingSpeedDialog> {
  late final speed = TextEditingController(text: '${widget.initial}');
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    speed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${widget.actor} · Reference walking Speed ${widget.reference} ft.',
          ),
          Text(widget.guidance),
          TextFormField(
            key: const ValueKey('turn-walking-speed'),
            controller: speed,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: widget.inputLabel),
            validator: (text) {
              final value = int.tryParse(text?.trim() ?? '');
              return value == null || value < 0 || value > TurnMovement.limit
                  ? 'Enter a whole number from 0 to ${TurnMovement.limit}.'
                  : null;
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
      TextButton(
        onPressed: () => Navigator.pop(context, (true, 0)),
        child: Text(widget.resetLabel),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, (false, int.parse(speed.text.trim())));
          }
        },
        child: Text(widget.saveLabel),
      ),
    ],
  );
}
