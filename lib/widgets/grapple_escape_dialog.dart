import 'package:flutter/material.dart';

class GrappleEscapeChoice {
  final String skill;
  final int dc;
  final bool onlyGrapple;
  const GrappleEscapeChoice(this.skill, this.dc, this.onlyGrapple);
}

class GrappleEscapeDialog extends StatefulWidget {
  final bool powerfulBuild;
  const GrappleEscapeDialog({super.key, this.powerfulBuild = false});
  @override
  State<GrappleEscapeDialog> createState() => _GrappleEscapeDialogState();
}

class _GrappleEscapeDialogState extends State<GrappleEscapeDialog> {
  final form = GlobalKey<FormState>();
  final dc = TextEditingController();
  String skill = 'athletics';
  bool onlyGrapple = false;
  @override
  void dispose() {
    dc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Escape Grapple'),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Spend your Action to attempt one grapple escape. Enter the grappler’s escape DC and choose Strength (Athletics) or Dexterity (Acrobatics). A successful check ends this grapple. ${widget.powerfulBuild ? 'Powerful Build grants Advantage with either choice. ' : ''}If other grapples remain, the shared Grappled condition stays. Resolve any later post-roll bonuses or special grapple rules at the table.',
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const ValueKey('escape-skill'),
            initialValue: skill,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Escape check'),
            items: const [
              DropdownMenuItem(
                value: 'athletics',
                child: Text('Strength · Athletics'),
              ),
              DropdownMenuItem(
                value: 'acrobatics',
                child: Text('Dexterity · Acrobatics'),
              ),
            ],
            onChanged: (value) => setState(() => skill = value ?? skill),
          ),
          TextFormField(
            key: const ValueKey('escape-dc'),
            controller: dc,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Grapple escape DC'),
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              return parsed == null || parsed < 1 || parsed > 999
                  ? 'Enter a DC from 1 to 999.'
                  : null;
            },
          ),
          CheckboxListTile(
            key: const ValueKey('escape-only-grapple'),
            contentPadding: EdgeInsets.zero,
            value: onlyGrapple,
            title: const Text('This is my only remaining grapple'),
            subtitle: const Text(
              'Clear Grappled on success only when this is checked.',
            ),
            onChanged: (value) => setState(() => onlyGrapple = value ?? false),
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
          if (!form.currentState!.validate()) return;
          Navigator.pop(
            context,
            GrappleEscapeChoice(skill, int.parse(dc.text.trim()), onlyGrapple),
          );
        },
        child: const Text('Spend Action · Attempt escape'),
      ),
    ],
  );
}
