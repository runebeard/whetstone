import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/inventory_item.dart';

const beta5EquipmentReferencePath = 'assets/reference/beta5_equipment.json';

List<InventoryItem>? _equipmentReference;

Future<List<InventoryItem>> loadBeta5EquipmentReference() async {
  if (_equipmentReference case final cached?) return cached;
  final source =
      jsonDecode(await rootBundle.loadString(beta5EquipmentReferencePath))
          as Map<String, Object?>;
  final items = (source['items'] as List<Object?>)
      .map((entry) => InventoryItem.fromJson(entry as Map<String, Object?>))
      .toList();
  items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return _equipmentReference = List.unmodifiable(items);
}
