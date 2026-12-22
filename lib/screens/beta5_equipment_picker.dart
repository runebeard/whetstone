import 'package:flutter/material.dart';

import '../content/beta5_equipment_reference.dart';
import '../models/inventory_item.dart';

class Beta5EquipmentPicker extends StatefulWidget {
  const Beta5EquipmentPicker({super.key});

  @override
  State<Beta5EquipmentPicker> createState() => _Beta5EquipmentPickerState();
}

class _Beta5EquipmentPickerState extends State<Beta5EquipmentPicker> {
  late final Future<List<InventoryItem>> catalog =
      loadBeta5EquipmentReference();
  String query = '';
  bool magicOnly = false;

  Future<void> preview(InventoryItem item) async {
    final details = item.magicItemDetails;
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.name),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${item.weightPerItem} lb · ${item.cost ?? item.category.name}',
            ),
            if (details != null) ...[
              Text('Rarity: ${details.rarity}'),
              if (details.requiresAttunement) const Text('Requires attunement'),
              if (details.maximumCharges > 0)
                Text(
                  '${details.currentCharges}/${details.maximumCharges} charges',
                ),
            ],
            if (item.description != null) ...[
              const SizedBox(height: 12),
              Text(item.description!),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add to inventory'),
          ),
        ],
      ),
    );
    if (mounted && selected == true) Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SRD Equipment')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Search equipment',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) =>
                setState(() => query = value.trim().toLowerCase()),
          ),
        ),
        SwitchListTile(
          title: const Text('Magic items only'),
          value: magicOnly,
          onChanged: (value) => setState(() => magicOnly = value),
        ),
        Expanded(
          child: FutureBuilder<List<InventoryItem>>(
            future: catalog,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Equipment could not be loaded.'),
                );
              }
              final items = snapshot.data;
              if (items == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final matches = items
                  .where(
                    (item) =>
                        item.name.toLowerCase().contains(query) &&
                        (!magicOnly || item.magicItemDetails != null),
                  )
                  .toList();
              if (matches.isEmpty) {
                return const Center(child: Text('No matching equipment.'));
              }
              return ListView.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final item = matches[index];
                  return ListTile(
                    title: Text(item.name),
                    subtitle: Text(
                      [
                        item.cost ?? item.category.name,
                        if (item.magicItemDetails case final details?)
                          details.rarity,
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => preview(item),
                  );
                },
              );
            },
          ),
        ),
        const SafeArea(
          minimum: EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Text(
            'SRD 5.2.1 · Wizards of the Coast LLC · CC BY 4.0\nwww.dndbeyond.com/srd · creativecommons.org/licenses/by/4.0/',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}
