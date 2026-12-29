import '../models/inventory_item.dart';

// Original Gray, Rust and Tan tables in beta5_equipment.json, ordered by d8.
const trickBagTables = <String, List<String>>{
  "Gray": [
    "Weasel",
    "Giant Rat",
    "Badger",
    "Boar",
    "Panther",
    "Giant Badger",
    "Dire Wolf",
    "Giant Elk",
  ],
  "Rust": [
    "Rat",
    "Owl",
    "Mastiff",
    "Goat",
    "Giant Goat",
    "Giant Boar",
    "Lion",
    "Brown Bear",
  ],
  "Tan": [
    "Jackal",
    "Ape",
    "Baboon",
    "Axe Beak",
    "Black Bear",
    "Giant Weasel",
    "Giant Hyena",
    "Tiger",
  ],
};
const trickBagLimit = 3;

extension TrickBag on InventoryItem {
  bool get isTrickBag =>
      magicItemDetails != null &&
      magicItemDetails!.maximumCharges == 0 &&
      (normalizedEquipmentName == 'bag of tricks' ||
          trickBagTables.keys.any(
            (colour) =>
                normalizedEquipmentName ==
                '${colour.toLowerCase()} bag of tricks',
          ));

  String? get trickBagColour {
    if (!isTrickBag) return null;
    for (final colour in trickBagTables.keys) {
      if (normalizedEquipmentName.startsWith(colour.toLowerCase())) {
        return colour;
      }
    }
    final chosen = magicItemDetails!.trickBagColour;
    return trickBagTables.containsKey(chosen) ? chosen : null;
  }

  List<String> get trickBagDraws => [
    if (isTrickBag)
      for (final property in magicItemDetails!.usedDailyProperties)
        if (property.startsWith('Bag of Tricks · '))
          property.substring('Bag of Tricks · '.length),
  ];

  List<String> get activeTricks => [
    for (final draw in trickBagDraws)
      if (!magicItemDetails!.usedDailyProperties.contains('Bag defeat · $draw'))
        draw,
  ];

  InventoryItem endTrick(String draw) {
    if (!activeTricks.contains(draw)) {
      throw ArgumentError('Choose an active creature.');
    }
    final details = magicItemDetails!;
    return copyWith(
      magicItemDetails: details.copyWith(
        usedDailyProperties: {
          ...details.usedDailyProperties,
          'Bag defeat · $draw',
        },
      ),
    );
  }

  InventoryItem drawTrick(String colour, int roll) {
    final table = trickBagTables[colour];
    if (!isTrickBag ||
        quantity != 1 ||
        table == null ||
        roll < 1 ||
        roll > 8 ||
        (trickBagColour != null && trickBagColour != colour) ||
        trickBagDraws.length >= trickBagLimit) {
      throw ArgumentError('Choose an available bag and a valid d8 result.');
    }
    final details = magicItemDetails!;
    return copyWith(
      magicItemDetails: details.copyWith(
        trickBagColour: colour,
        usedDailyProperties: {
          ...details.usedDailyProperties,
          'Bag of Tricks · ${trickBagDraws.length + 1} · ${table[roll - 1]}',
        },
      ),
    );
  }

  Set<String> get remainingDailyProperties => magicItemDetails!
      .usedDailyProperties
      .where(
        (entry) =>
            !entry.startsWith('Bag of Tricks · ') &&
            !entry.startsWith('Bag defeat · '),
      )
      .toSet();

  InventoryItem restoreTricksAtDawn() {
    final details = magicItemDetails!;
    return copyWith(
      magicItemDetails: details.copyWith(
        usedDailyProperties: remainingDailyProperties,
      ),
    );
  }
}
