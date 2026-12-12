import 'package:flutter/material.dart';

import '../content/beta5_spell_reference.dart';

class Beta5SpellReferencePicker extends StatefulWidget {
  const Beta5SpellReferencePicker({super.key, this.scrollSpellNames});

  final Set<String>? scrollSpellNames;

  @override
  State<Beta5SpellReferencePicker> createState() =>
      _Beta5SpellReferencePickerState();
}

class _Beta5SpellReferencePickerState extends State<Beta5SpellReferencePicker> {
  String query = '';
  int? level;

  Future<void> preview(String name) async {
    final spell = beta5ReferenceSpell(name);
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name),
        content: SingleChildScrollView(
          child: Text(
            [
              'Level ${spell.level} · ${spell.castingTime}',
              '${spell.range} · ${spell.components}',
              '${spell.concentration ? 'Concentration · ' : ''}${spell.duration}'
                  '${spell.ritual ? ' · Ritual' : ''}',
              spell.summary,
            ].join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              widget.scrollSpellNames == null
                  ? 'Use spell details'
                  : 'Use this scroll spell',
            ),
          ),
        ],
      ),
    );
    if (mounted && selected == true) Navigator.pop(context, spell);
  }

  @override
  Widget build(BuildContext context) {
    final names = beta5SpellReferenceData.keys.where((name) {
      final data = beta5SpellReferenceData[name]!;
      return (widget.scrollSpellNames?.contains(name) ?? true) &&
          (level == null || data['level'] == level) &&
          '$name ${(data['classes'] as List).join(' ')}'.toLowerCase().contains(
            query.trim().toLowerCase(),
          );
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.scrollSpellNames == null
              ? 'Beta 5 spell reference'
              : 'Choose the scroll spell',
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      widget.scrollSpellNames == null
                          ? '339 SRD spells. Using details replaces your new-spell draft. '
                                'Review casting ability and preparation. Effects remain table-managed.'
                          : 'Choose the spell written on this scroll from your class spell list.',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      key: const ValueKey('reference-spell-search'),
                      decoration: const InputDecoration(
                        labelText: 'Search spell or class',
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                  ),
                  if (widget.scrollSpellNames == null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DropdownButtonFormField<int>(
                        decoration: const InputDecoration(
                          labelText: 'Spell level',
                        ),
                        items: [
                          const DropdownMenuItem(child: Text('All levels')),
                          for (var n = 0; n <= 9; n++)
                            DropdownMenuItem(
                              value: n,
                              child: Text(n == 0 ? 'Cantrips' : 'Level $n'),
                            ),
                        ],
                        onChanged: (value) => setState(() => level = value),
                      ),
                    ),
                  Text(
                    '${names.length} ${names.length == 1 ? 'spell' : 'spells'}',
                  ),
                ],
              ),
            ),
            SliverList.builder(
              itemCount: names.length,
              itemBuilder: (context, index) {
                final name = names[index];
                final data = beta5SpellReferenceData[name]!;
                return ListTile(
                  title: Text(name),
                  subtitle: Text(
                    'Level ${data['level']} · '
                    '${(data['classes'] as List).join(', ')}',
                  ),
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    preview(name);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
