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
    var magic = json['magicItemDetails'] is Map<String, Object?>
        ? MagicItemDetails.fromJson(
            json['magicItemDetails'] as Map<String, Object?>,
          )
        : null;
    if ((json['name'] as String).trim().toLowerCase() ==
            'ring of three wishes' &&
        magic != null &&
        magic.maximumCharges == 0) {
      magic = MagicItemDetails(
        rarity: magic.rarity,
        maximumCharges: 3,
        currentCharges: 3,
      );
    }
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
      magicItemDetails: magic,
      armourDetails: json['armourDetails'] is Map<String, Object?>
          ? ArmourDetails.fromJson(
              json['armourDetails'] as Map<String, Object?>,
            )
          : null,
    );
  }

  double get totalWeight => weightPerItem * quantity;
  bool get isDepleted => quantity == 0;
  bool get isLiveAttunement => !isDepleted && magicItemDetails?.attuned == true;

  bool get canLinkMagicWeapon =>
      quantity == 1 &&
      category == ItemCategory.equipment &&
      magicItemDetails?.staffTreeForm != true &&
      (magicItemDetails?.hasWeaponBonuses == true || hasOnHitMagicStaff) &&
      !normalizedEquipmentName.startsWith('ammunition ');

  bool get requiresSeparateMagicItem =>
      (magicItemDetails != null &&
          const {
            'gray bag of tricks',
            'rust bag of tricks',
            'tan bag of tricks',
            'horn of valhalla',
            'bag of tricks',
          }.contains(normalizedEquipmentName)) ||
      magicItemDetails?.requiresIndividualTracking == true ||
      hasReadinessEffect ||
      hasMagicResistance ||
      hasMagicMovementEffect ||
      hasMagicSkillEffect ||
      hasMagicDefenseEffect ||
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

  bool get choosesMagicResistance =>
      magicItemDetails != null &&
      const {
        'armor of resistance',
        'ring of resistance',
      }.contains(normalizedEquipmentName);

  Set<String> get fixedMagicResistanceNames => magicItemDetails == null
      ? const {}
      : switch (normalizedEquipmentName) {
          'armor of invulnerability' => const {
            'bludgeoning',
            'piercing',
            'slashing',
          },
          'staff of fire' ||
          'frost brand' ||
          'helm of brilliance' => const {'fire'},
          'staff of frost' || 'boots of the winterlands' => const {'cold'},
          'brooch of shielding' => const {'force'},
          'cloak of arachnida' || 'belt of dwarvenkind' => const {'poison'},
          _ => const {},
        };

  bool get hasMagicResistance =>
      choosesMagicResistance || fixedMagicResistanceNames.isNotEmpty;

  bool get hasMagicMovementEffect =>
      magicItemDetails != null &&
      const {
        'ring of swimming',
        'cloak of the manta ray',
        'ring of feather falling',
        'ring of free action',
        'boots of striding and springing',
        'slippers of spider climbing',
        'cloak of arachnida',
      }.contains(normalizedEquipmentName);

  bool get hasMagicDefenseEffect =>
      magicItemDetails != null &&
      const {
        'ring of warmth',
        'ring of evasion',
        'periapt of proof against poison',
        'mantle of spell resistance',
        'staff of the magi',
        'ring of spell turning',
        'spellguard shield',
        'circlet of blasting',
        'cape of the mountebank',
        'periapt of health',
        'periapt of wound closure',
      }.contains(normalizedEquipmentName);

  bool get hasMagicSkillEffect =>
      magicItemDetails != null &&
      const {
        'boots of elvenkind',
        'cloak of elvenkind',
        'cloak of the bat',
        'gloves of thievery',
        'eyes of the eagle',
        'eyes of minute seeing',
      }.contains(normalizedEquipmentName);

  bool get choosesGiantStrength =>
      magicItemDetails != null &&
      normalizedEquipmentName == 'belt of giant strength';

  bool get hasAbilityScoreEffect =>
      choosesGiantStrength ||
      (magicItemDetails != null &&
          const {
            'gauntlets of ogre power',
            'headband of intellect',
          }.contains(normalizedEquipmentName));

  bool get hasMetalShell =>
      magicItemDetails != null &&
      normalizedEquipmentName == 'armor of invulnerability';

  bool get hasOnHitMagicStaff =>
      magicItemDetails != null &&
      const {
        'staff of striking',
        'staff of withering',
        'staff of thunder and lightning',
      }.contains(normalizedEquipmentName);

  static const knownArmourNames = {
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
  };

  String? get armourReferenceName {
    if (category != ItemCategory.equipment) return null;
    if (knownArmourNames.contains(normalizedEquipmentName)) {
      return normalizedEquipmentName;
    }
    if (magicItemDetails == null) return null;
    final type = RegExp(r'^armou?r \(([^)]+)\)', caseSensitive: false)
        .firstMatch(description ?? '')
        ?.group(1)
        ?.trim()
        .toLowerCase()
        .replaceAll('armour', 'armor');
    return knownArmourNames.contains(type) ? type : null;
  }

  bool get needsMagicArmourType =>
      category == ItemCategory.equipment &&
      magicItemDetails != null &&
      armourDetails == null &&
      armourReferenceName == null &&
      RegExp(
        r'^armou?r \(any ',
        caseSensitive: false,
      ).hasMatch(description ?? '');

  bool get isKnownArmour =>
      armourDetails != null || armourReferenceName != null;
}
