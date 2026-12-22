import 'magic_item_details.dart';
import 'armour_details.dart';

enum ItemCategory { consumable, equipment, tool, quest, general }

class InventoryItem {
  final String? id;
  final String name;
  final int quantity;
  final double weightPerItem;
  final ItemCategory category;
  final String? cost;
  final String? description;
  final bool equipped;
  final String? linkedWeaponId;
  final MagicItemDetails? magicItemDetails;
  final ArmourDetails? armourDetails;

  const InventoryItem({
    this.id,
    required this.name,
    required this.quantity,
    required this.weightPerItem,
    required this.category,
    this.cost,
    this.description,
    this.equipped = false,
    this.linkedWeaponId,
    this.magicItemDetails,
    this.armourDetails,
  });

  InventoryItem copyWith({
    String? name,
    int? quantity,
    double? weightPerItem,
    ItemCategory? category,
    bool? equipped,
    String? linkedWeaponId,
    bool clearLinkedWeaponId = false,
    MagicItemDetails? magicItemDetails,
    ArmourDetails? armourDetails,
  }) {
    final updatedQuantity = quantity ?? this.quantity;
    final details = magicItemDetails ?? this.magicItemDetails;
    return InventoryItem(
      id: id,
      name: name ?? this.name,
      quantity: updatedQuantity,
      weightPerItem: weightPerItem ?? this.weightPerItem,
      category: category ?? this.category,
      cost: cost,
      description: description,
      equipped: equipped ?? this.equipped,
      linkedWeaponId: clearLinkedWeaponId
          ? null
          : linkedWeaponId ?? this.linkedWeaponId,
      magicItemDetails: updatedQuantity == 0
          ? details?.copyWith(attuned: false, applyPassiveBonuses: false)
          : details,
      armourDetails: armourDetails ?? this.armourDetails,
    );
  }

  Map<String, Object> toJson() {
    return {
      'id': ?id,
      'name': name,
      'quantity': quantity,
      'weightPerItem': weightPerItem,
      'category': category.name,
      'cost': ?cost,
      'description': ?description,
      if (equipped) 'equipped': true,
      'linkedWeaponId': ?linkedWeaponId,
      if (magicItemDetails != null)
        'magicItemDetails': magicItemDetails!.toJson(),
      if (armourDetails != null) 'armourDetails': armourDetails!.toJson(),
    };
  }

  factory InventoryItem.fromJson(Map<String, Object?> json) {
    return InventoryItem(
      id: json['id'] as String?,
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      weightPerItem: (json['weightPerItem'] as num).toDouble(),
      category: switch (json['category']) {
        'weapon' || 'armour' => ItemCategory.equipment,
        'transport' => ItemCategory.general,
        _ => ItemCategory.values.byName(json['category'] as String),
      },
      cost: json['cost'] as String?,
      description: json['description'] as String?,
      equipped: json['equipped'] as bool? ?? false,
      linkedWeaponId: json['linkedWeaponId'] as String?,
      magicItemDetails: json['magicItemDetails'] is Map<String, Object?>
          ? MagicItemDetails.fromJson(
              json['magicItemDetails'] as Map<String, Object?>,
            )
          : null,
      armourDetails: json['armourDetails'] is Map<String, Object?>
          ? ArmourDetails.fromJson(
              json['armourDetails'] as Map<String, Object?>,
            )
          : null,
    );
  }

  double get totalWeight => weightPerItem * quantity;
  bool get isDepleted => quantity == 0;

  bool get canLinkMagicWeapon =>
      quantity == 1 &&
      category == ItemCategory.equipment &&
      magicItemDetails?.hasWeaponBonuses == true &&
      !normalizedEquipmentName.startsWith('ammunition ');

  bool get requiresSeparateMagicItem =>
      magicItemDetails?.requiresIndividualTracking == true ||
      hasReadinessEffect ||
      (category == ItemCategory.equipment &&
          magicItemDetails?.hasWeaponBonuses == true &&
          !normalizedEquipmentName.startsWith('ammunition '));

  bool get hasReadinessEffect =>
      magicItemDetails != null &&
      const {
        'weapon of warning',
        'sentinel shield',
      }.contains(normalizedEquipmentName);

  String get normalizedEquipmentName =>
      name.trim().toLowerCase().replaceAll('armour', 'armor');

  bool get isKnownArmour =>
      armourDetails != null ||
      (category == ItemCategory.equipment &&
          const {
            'padded armor',
            'leather armor',
            'studded leather armor',
            'hide armor',
            'chain shirt',
            'scale mail',
            'breastplate',
            'half plate armor',
            'ring mail',
            'chain mail',
            'splint armor',
            'plate armor',
            'shield',
          }.contains(normalizedEquipmentName));
}
