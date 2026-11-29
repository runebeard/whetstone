import 'package:flutter/material.dart';

class MusicianPerformance {
  final String instrument;
  final List<String> allies;
  const MusicianPerformance(this.instrument, this.allies);
}

class MusicianPerformanceDialog extends StatefulWidget {
  final String performer;
  final int maximumAllies;
  final List<String> instruments;
  const MusicianPerformanceDialog({
    super.key,
    required this.performer,
    required this.maximumAllies,
    required this.instruments,
  });

  @override
  State<MusicianPerformanceDialog> createState() =>
      _MusicianPerformanceDialogState();
}

class _MusicianPerformanceDialogState extends State<MusicianPerformanceDialog> {
  final form = GlobalKey<FormState>();
  final recipients = TextEditingController();
  late String instrument = widget.instruments.first;
  bool confirmed = false;

  List<String> get allies => recipients.text
      .split('\n')
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .toList();

  @override
  void dispose() {
    recipients.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Musician · Encouraging Song'),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your rest is complete. Optionally perform on a proficient instrument, including one borrowed for the song. Each listening ally gains Heroic Inspiration; it does not stack. Update their sheets and resolve any transfer at the table. Your own Inspiration is unchanged by this song.',
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const ValueKey('musician-instrument'),
            initialValue: instrument,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Proficient instrument',
            ),
            items: [
              for (final name in widget.instruments)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => instrument = value);
            },
          ),
          TextFormField(
            key: const ValueKey('musician-allies'),
            controller: recipients,
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: 'Listening allies · Up to ${widget.maximumAllies}',
              helperText: 'One distinct ally per line',
            ),
            validator: (_) {
              final names = allies.map((name) => name.toLowerCase()).toList();
              if (names.isEmpty || names.length > widget.maximumAllies) {
                return 'Enter 1–${widget.maximumAllies} allies.';
              }
              if (names.toSet().length != names.length) {
                return 'Enter each ally only once.';
              }
              if (names.contains(widget.performer.trim().toLowerCase())) {
                return 'Choose allies other than yourself.';
              }
              return null;
            },
          ),
          CheckboxListTile(
            key: const ValueKey('musician-confirm-hearing'),
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'I played this instrument as the rest ended, and these allies heard the song.',
            ),
            value: confirmed,
            onChanged: (value) => setState(() => confirmed = value ?? false),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Skip performance'),
      ),
      FilledButton(
        onPressed: !confirmed
            ? null
            : () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(context, MusicianPerformance(instrument, allies));
              },
        child: const Text('Record Heroic Inspiration'),
      ),
    ],
  );
}
