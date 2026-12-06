import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/widgets/inventory_item_editor_dialog.dart';

import 'draconic_spell_grants_test.dart' show tap;

void main() {
  testWidgets('equipment editor saves notes, price and equipped status', (
    tester,
  ) async {
    const original = InventoryItem(
      id: 'armour-one',
      name: 'Leather Armor',
      quantity: 1,
      weightPerItem: 10,
      category: ItemCategory.equipment,
      linkedWeaponId: 'training-item',
    );
    InventoryItem? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<InventoryItem>(
                  context: context,
                  builder: (_) =>
                      const InventoryItemEditorDialog(item: original),
                );
              },
              child: const Text('Edit gear'),
            ),
          ),
        ),
      ),
    );
    await tap(tester, find.text('Edit gear'));
    await tap(tester, find.byKey(const ValueKey('inventory-equipped')));
    await tester.enterText(
      find.byKey(const ValueKey('inventory-cost')),
      '10 GP',
    );
    await tester.enterText(
      find.byKey(const ValueKey('inventory-description')),
      'Patched at the guildhall.',
    );
    await tap(tester, find.byKey(const ValueKey('save-inventory-item')));
    final saved = InventoryItem.fromJson(
      result!.toJson(),
    ).copyWith(quantity: 2);
    expect(saved.id, original.id);
    expect(saved.linkedWeaponId, original.linkedWeaponId);
    expect(saved.cost, '10 GP');
    expect(saved.description, 'Patched at the guildhall.');
    expect(saved.equipped, isTrue);
    expect(saved.quantity, 2);
  });
}
