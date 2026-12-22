import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/inventory_item.dart';

class InventoryItemEditorDialog extends StatefulWidget {
  final InventoryItem? item;

  const InventoryItemEditorDialog({super.key, this.item});

  @override
  State<InventoryItemEditorDialog> createState() =>
      _InventoryItemEditorDialogState();
}

class _InventoryItemEditorDialogState extends State<InventoryItemEditorDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController nameController;
  late final TextEditingController quantityController;
  late final TextEditingController weightController;
  late final TextEditingController costController;
  late final TextEditingController descriptionController;
  late ItemCategory category;
  late bool equipped;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.item?.name ?? '');
    quantityController = TextEditingController(
      text: '${widget.item?.quantity ?? 1}',
    );
    weightController = TextEditingController(
      text: '${widget.item?.weightPerItem ?? 0}',
    );
    costController = TextEditingController(text: widget.item?.cost ?? '');
    descriptionController = TextEditingController(
      text: widget.item?.description ?? '',
    );
    category = widget.item?.category ?? ItemCategory.general;
    equipped = widget.item?.equipped ?? false;
  }

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    weightController.dispose();
    costController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final quantity = int.parse(quantityController.text);
    final cost = costController.text.trim();
    final description = descriptionController.text.trim();
    Navigator.pop(
      context,
      InventoryItem(
        id: widget.item?.id,
        name: nameController.text.trim(),
        quantity: quantity,
        weightPerItem: double.parse(weightController.text),
        category: category,
        cost: cost.isEmpty ? null : cost,
        description: description.isEmpty ? null : description,
        equipped:
            category == ItemCategory.equipment && quantity > 0 && equipped,
        linkedWeaponId: category == ItemCategory.equipment
            ? widget.item?.linkedWeaponId
            : null,
        magicItemDetails: quantity == 0
            ? widget.item?.magicItemDetails?.copyWith(attuned: false)
            : widget.item?.magicItemDetails,
        armourDetails: widget.item?.armourDetails,
      ),
    );
  }

  String categoryLabel(ItemCategory value) {
    return switch (value) {
      ItemCategory.consumable => 'Consumable',
      ItemCategory.equipment => 'Equipment',
      ItemCategory.tool => 'Tool',
      ItemCategory.quest => 'Quest Item',
      ItemCategory.general => 'General',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Add Item' : 'Edit Item'),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const ValueKey('inventory-name'),
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Item name'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ItemCategory>(
                key: const ValueKey('inventory-category'),
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final value in ItemCategory.values)
                    DropdownMenuItem(
                      value: value,
                      child: Text(categoryLabel(value)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('inventory-quantity'),
                controller: quantityController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Quantity'),
                validator: (value) {
                  final quantity = int.tryParse(value ?? '');
                  if (quantity != null &&
                      quantity > 1 &&
                      widget
                              .item
                              ?.magicItemDetails
                              ?.requiresIndividualTracking ==
                          true) {
                    return 'Track each magic item separately';
                  }
                  return quantity == null || quantity < 0 || quantity > 999
                      ? '0–999'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('inventory-weight'),
                controller: weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'\d*\.?\d*')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Weight per item',
                  suffixText: 'lb',
                ),
                validator: (value) {
                  final weight = double.tryParse(value ?? '');
                  return weight == null || weight < 0 || weight > 999
                      ? '0–999'
                      : null;
                },
              ),
              if (category == ItemCategory.equipment)
                SwitchListTile(
                  key: const ValueKey('inventory-equipped'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Equipped'),
                  value: equipped,
                  onChanged: (value) => setState(() => equipped = value),
                ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('inventory-cost'),
                controller: costController,
                decoration: const InputDecoration(labelText: 'Cost'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('inventory-description'),
                controller: descriptionController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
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
          key: const ValueKey('save-inventory-item'),
          onPressed: save,
          child: Text(widget.item == null ? 'Add Item' : 'Save Item'),
        ),
      ],
    );
  }
}
