import 'package:flutter/material.dart';
import '../content/wild_shape_forms.dart';
import 'wild_shape_reference_card.dart';

class WildShapeKnownFormsDialog extends StatefulWidget {
  final int druidLevel;
  final List<String> initialForms;
  final bool afterLongRest;
  const WildShapeKnownFormsDialog({
    super.key,
    required this.druidLevel,
    required this.initialForms,
    this.afterLongRest = false,
  });

  @override
  State<WildShapeKnownFormsDialog> createState() =>
      _WildShapeKnownFormsDialogState();
}

class _WildShapeKnownFormsDialogState extends State<WildShapeKnownFormsDialog> {
  late final Set<String> selected;
  late final Set<String> original;
  String query = '';
  int get limit => wildShapeKnownFormLimit(widget.druidLevel);
  String details(String name) {
    final form = wildShapeFormNamed(name);
    return form == null
        ? 'Statistics and eligibility confirmed at the table'
        : '${form.reference == null ? '' : '${form.reference!.description} · HP ${form.reference!.hitPoints}\n'}AC ${form.armourClass} · ${form.speed}';
  }

  bool canToggle(String name) {
    if (!selected.contains(name)) return selected.length < limit;
    return !widget.afterLongRest ||
        !original.contains(name) ||
        original.every(selected.contains);
  }

  @override
  void initState() {
    super.initState();
    original = eligibleKnownWildShapeForms(
      widget.initialForms,
      widget.druidLevel,
    ).take(limit).toSet();
    selected = {...original};
  }

  @override
  Widget build(BuildContext context) {
    final removedOriginal = original.difference(selected).length;
    final catalog = <String>{
      ...suggestedWildShapeForms
          .where((f) => wildShapeFormAvailableAt(f, widget.druidLevel))
          .map((f) => f.name),
      ...selected,
      if (widget.afterLongRest) ...original,
    }.toList()..sort();
    final matching = catalog
        .where((name) => name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    final typedForm = wildShapeFormNamed(query);
    final canAddOther =
        eligibleKnownWildShapeForms([query], widget.druidLevel).isNotEmpty &&
        typedForm == null &&
        !catalog.any((name) => name.toLowerCase() == query.toLowerCase());
    return AlertDialog(
      title: const Text('Manage known Wild Shape forms'),
      scrollable: true,
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              selected.length == limit
                  ? 'All $limit forms selected'
                  : 'Choose ${limit - selected.length} more · ${selected.length}/$limit',
            ),
            Text(
              widget.afterLongRest
                  ? 'Replace one known form after this Long Rest. To choose a different form to replace, restore the original selection first.'
                  : 'Druid ${widget.druidLevel}: $limit known forms. Replacement timing and permission for other Beast sources are resolved at the table.',
            ),
            TextField(
              key: const ValueKey('known-forms-search'),
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Search or add a table-approved Beast',
              ),
              onChanged: (value) => setState(() => query = value.trim()),
            ),
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * .4).clamp(
                140.0,
                320.0,
              ),
              child: ListView(
                key: ValueKey(query),
                primary: false,
                children: [
                  for (final name in matching)
                    Row(
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            key: ValueKey('known-form-$name'),
                            contentPadding: EdgeInsets.zero,
                            title: Text(name),
                            subtitle: Text(details(name)),
                            value: selected.contains(name),
                            onChanged: canToggle(name)
                                ? (checked) => setState(() {
                                    if (checked == true) {
                                      selected.add(name);
                                    } else {
                                      selected.remove(name);
                                    }
                                  })
                                : null,
                          ),
                        ),
                        if (wildShapeFormNamed(name) case final form?)
                          IconButton(
                            tooltip: 'Preview $name',
                            onPressed: () =>
                                showWildShapeReferenceDialog(context, form),
                            icon: const Icon(Icons.info_outline),
                          ),
                      ],
                    ),
                  if (canAddOther)
                    TextButton(
                      onPressed: selected.length < limit
                          ? () => setState(() => selected.add(query))
                          : null,
                      child: Text('Add table-approved Beast: $query'),
                    ),
                  if (matching.isEmpty && !canAddOther)
                    const Text('No eligible forms match at this Druid level.'),
                ],
              ),
            ),
            Text(
              'Other Beasts must meet CR ${widget.druidLevel >= 8
                  ? '1'
                  : widget.druidLevel >= 4
                  ? '½'
                  : '¼'} or lower${widget.druidLevel < 8 ? ' and have no Fly Speed' : ''}. Saving choices spends no action or Wild Shape use.',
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
          key: const ValueKey('save-known-forms'),
          onPressed:
              selected.length == limit &&
                  limit > 0 &&
                  (!widget.afterLongRest || removedOriginal == 1)
              ? () => Navigator.pop(context, selected.toList()..sort())
              : null,
          child: const Text('Save known forms'),
        ),
      ],
    );
  }
}
