import 'package:flutter/material.dart';
import '../models/turn_movement.dart';

class TurnMovementCard extends StatelessWidget {
  final int speed;
  final int? dashSpeed;
  final TurnMovement movement;
  final Map<String, int> alternateSpeeds;
  final String actor;
  final String? blockedBy;
  final VoidCallback? onEdit;
  final VoidCallback onEditSpent;
  final VoidCallback? onRecordMovement;
  final VoidCallback? onRecordFall;
  final int? standCost;
  final VoidCallback? onStand;
  final VoidCallback? onDash;
  final VoidCallback? onSpellDash;
  final bool spellDashAvailable;
  final VoidCallback? onSpellJump;
  final bool jumpActive;
  final bool bootJumpActive;
  final VoidCallback? onBootJump;
  final bool treeStrideActive;
  final VoidCallback? onTreeStride;
  final bool waterWalkActive;
  final VoidCallback? onWaterWalkCrossing;
  const TurnMovementCard({
    super.key,
    required this.speed,
    this.dashSpeed,
    required this.movement,
    required this.alternateSpeeds,
    required this.actor,
    this.blockedBy,
    required this.onEdit,
    required this.onEditSpent,
    this.onRecordMovement,
    this.onRecordFall,
    this.standCost,
    this.onStand,
    this.onDash,
    this.onSpellDash,
    this.spellDashAvailable = false,
    this.onSpellJump,
    this.jumpActive = false,
    this.bootJumpActive = false,
    this.onBootJump,
    this.treeStrideActive = false,
    this.onTreeStride,
    this.waterWalkActive = false,
    this.onWaterWalkCrossing,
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
            'Walking allowance this turn: ${movement.allowanceFor(speed)} ft.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '$actor · Recorded walking Speed $speed ft. · Dashes ${movement.dashes}',
          ),
          if (movement.spentFeet > 0)
            Text(
              'Spent ${movement.spentFeet} ft. · Walking remaining: ${movement.remainingFor(speed)} ft.',
            ),
          for (final entry in alternateSpeeds.entries)
            Text(
              '${entry.key} remaining: ${movement.remainingFor(entry.value)} ft. '
              '(${entry.value} ft. Speed)',
            ),
          if (blockedBy case final condition?)
            Text('$condition sets Speed to 0.')
          else
            const Text(
              'Record each movement segment or correct the total spent across modes.',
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
                child: Text('Dash +${dashSpeed ?? speed} ft.'),
              ),
              if (standCost case final cost?)
                OutlinedButton(
                  onPressed: onStand,
                  child: Text('Stand Up · Spend $cost ft.'),
                ),
              if (onRecordMovement != null)
                OutlinedButton(
                  onPressed: onRecordMovement,
                  child: const Text('Record movement'),
                ),
              if (onRecordFall != null)
                TextButton(
                  onPressed: onRecordFall,
                  child: const Text('Record a fall'),
                ),
              TextButton(
                onPressed: onEditSpent,
                child: const Text('Edit movement spent'),
              ),
              if (jumpActive)
                OutlinedButton(
                  onPressed: onSpellJump,
                  child: Text(
                    movement.spellJumpUsed
                        ? 'Jump used this turn'
                        : 'Jump · Spend 10 ft.',
                  ),
                ),
              if (bootJumpActive)
                OutlinedButton(
                  onPressed: onBootJump,
                  child: Text(
                    movement.bootJumpUsed
                        ? 'Boots jump used this turn'
                        : 'Striding and Springing · Spend 10 ft.',
                  ),
                ),
              if (treeStrideActive)
                OutlinedButton(
                  onPressed: onTreeStride,
                  child: Text(
                    movement.treeStrideUsed
                        ? 'Tree Stride used this turn'
                        : 'Tree Stride · Enter a tree',
                  ),
                ),
              if (waterWalkActive)
                OutlinedButton(
                  onPressed: onWaterWalkCrossing,
                  child: const Text('Water Walk · Cross surface'),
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

class RecordTurnMovementDialog extends StatefulWidget {
  const RecordTurnMovementDialog({
    super.key,
    required this.modes,
    required this.ignoresDifficultTerrain,
    this.ignoresIceSnowTerrain = false,
    this.difficultTerrainSource = 'Freedom of Movement',
    required this.jumpLimitFor,
    this.beastForm = false,
  });

  final Map<MovementMode, MovementAllowance> modes;
  final bool ignoresDifficultTerrain;
  final bool ignoresIceSnowTerrain;
  final String difficultTerrainSource;
  final int Function(MovementMode, bool) jumpLimitFor;
  final bool beastForm;

  @override
  State<RecordTurnMovementDialog> createState() =>
      _RecordTurnMovementDialogState();
}

class _RecordTurnMovementDialogState extends State<RecordTurnMovementDialog> {
  late MovementMode mode = widget.modes.keys.first;
  int feet = 0;
  bool difficult = false;
  bool iceSnowOnly = false;
  bool runningStart = false;

  @override
  Widget build(BuildContext context) {
    final allowance = widget.modes[mode]!;
    final multiplier = mode.costPerFoot(
      hasMatchingSpeed: allowance.hasMatchingSpeed,
      difficult:
          !mode.isJump &&
          difficult &&
          !widget.ignoresDifficultTerrain &&
          !(iceSnowOnly && widget.ignoresIceSnowTerrain),
    );
    final cost = feet * multiplier;
    final jumpLimit = mode.isJump
        ? widget.jumpLimitFor(mode, runningStart)
        : null;
    final withinJumpLimit = jumpLimit == null || feet <= jumpLimit;
    return AlertDialog(
      title: const Text('Record movement'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<MovementMode>(
            initialValue: mode,
            decoration: const InputDecoration(labelText: 'Movement mode'),
            items: [
              for (final entry in widget.modes.keys)
                DropdownMenuItem(value: entry, child: Text(entry.label)),
            ],
            onChanged: (value) => setState(() => mode = value ?? mode),
          ),
          TextField(
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: mode == MovementMode.highJump
                  ? 'Height (ft.)'
                  : 'Feet traveled',
            ),
            onChanged: (value) {
              final parsed = int.tryParse(value.trim());
              setState(
                () => feet =
                    parsed != null && parsed > 0 && parsed <= TurnMovement.limit
                    ? parsed
                    : 0,
              );
            },
          ),
          if (mode.isJump) ...[
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: runningStart,
              title: const Text(
                'At least 10 ft. on foot immediately before jumping',
              ),
              onChanged: (value) =>
                  setState(() => runningStart = value ?? false),
            ),
            Text(
              widget.beastForm
                  ? 'Maximum form jump: $jumpLimit ft.'
                  : 'Maximum standard jump: $jumpLimit ft.',
            ),
            const Text(
              'Record the approach separately. Resolve obstacles, landing and feature bonuses at the table.',
            ),
          ] else if (widget.ignoresDifficultTerrain)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '${widget.difficultTerrainSource} waives the Difficult Terrain cost.',
              ),
            )
          else ...[
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: difficult,
              title: const Text('Difficult Terrain'),
              onChanged: (value) => setState(() => difficult = value ?? false),
            ),
            if (difficult && widget.ignoresIceSnowTerrain)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ice or snow only'),
                subtitle: const Text(
                  'Boots of the Winterlands waive this terrain cost.',
                ),
                value: iceSnowOnly,
                onChanged: (value) =>
                    setState(() => iceSnowOnly = value ?? false),
              ),
          ],
          Text(
            'Costs $multiplier ft. per foot · ${allowance.remaining} ft. available',
          ),
          if (!withinJumpLimit)
            const Text('This exceeds the standard jump distance.')
          else if (feet > 0)
            Text(
              cost <= allowance.remaining
                  ? 'Spend $cost ft.'
                  : '$cost ft. exceeds the available movement.',
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: feet > 0 && cost <= allowance.remaining && withinJumpLimit
              ? () => Navigator.pop(context, (
                  mode,
                  feet,
                  !mode.isJump && difficult,
                  runningStart,
                  iceSnowOnly && !mode.isJump && difficult,
                ))
              : null,
          child: const Text('Save movement'),
        ),
      ],
    );
  }
}
