import 'package:flutter/material.dart';

import '../content/warlock_invocations.dart';

class BookOfShadowsPicker extends StatefulWidget {
  const BookOfShadowsPicker({super.key, required this.options});

  final Map<String, int> options;

  @override
  State<BookOfShadowsPicker> createState() => _BookOfShadowsPickerState();
}

class _BookOfShadowsPickerState extends State<BookOfShadowsPicker> {
  final selected = <String>{};
  int level = 0;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final cantrips = selected.where((name) => widget.options[name] == 0).length;
    final rituals = selected.length - cantrips;
    final reachedLimit = level == 0 ? cantrips == 3 : rituals == 2;
    final filtered = widget.options.entries
        .where(
          (entry) =>
              entry.value == level &&
              entry.key.toLowerCase().contains(query.trim().toLowerCase()),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Book of Shadows')),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'You can conjure a book after this rest. Choose three '
                'cantrips and two level 1 Ritual spells. Skip to keep your '
                'current spellbook.',
              ),
            ),
            SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 0, label: Text('Cantrips · $cantrips/3')),
                ButtonSegment(value: 1, label: Text('Rituals · $rituals/2')),
              ],
              selected: {level},
              onSelectionChanged: (value) =>
                  setState(() => level = value.single),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: const InputDecoration(labelText: 'Search spells'),
                onChanged: (value) => setState(() => query = value),
              ),
            ),
            Expanded(
              child: ListView.builder(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final name = filtered[index].key;
                  return CheckboxListTile(
                    title: Text(name),
                    value: selected.contains(name),
                    onChanged: reachedLimit && !selected.contains(name)
                        ? null
                        : (checked) => setState(() {
                            if (checked == true) {
                              selected.add(name);
                            } else {
                              selected.remove(name);
                            }
                          }),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Skip'),
                  ),
                  FilledButton(
                    onPressed:
                        isCompletePactTomeSelection(widget.options, selected)
                        ? () => Navigator.pop(context, selected)
                        : null,
                    child: const Text('Conjure Book'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
