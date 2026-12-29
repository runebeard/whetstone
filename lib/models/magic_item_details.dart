class MagicItemDetails {
  final String rarity;
  final bool requiresAttunement;
  final bool attuned;
  final int maximumCharges;
  final int currentCharges;
  final String rechargeTrigger;
  final int? rechargeAmount;
  final String? rechargeFormula;
  final String? useActionCost;
  final String? useReminder;
  final String? healingFormula;
  final int armourClassBonus;
  final int attackBonus;
  final int damageBonus;
  final int savingThrowBonus;
  final int spellAttackBonus;
  final int spellSaveDcBonus;
  final int temporaryHitPoints;
  final bool applyPassiveBonuses;
  final String? resistanceType;
  final bool dailyPropertyUsed;
  final int? giantStrengthScore;
  final String? hornMetal;
  final bool hornSpent;
  final String? trickBagColour;
  final String? broomDestination;
  final Set<String> usedDailyProperties;
  final bool staffTreeForm;

  const MagicItemDetails({
    required this.rarity,
    this.requiresAttunement = false,
    this.attuned = false,
    this.maximumCharges = 0,
    this.currentCharges = 0,
    this.rechargeTrigger = 'manual',
    this.rechargeAmount,
    this.rechargeFormula,
    this.useActionCost,
    this.useReminder,
    this.healingFormula,
    this.armourClassBonus = 0,
    this.attackBonus = 0,
    this.damageBonus = 0,
    this.savingThrowBonus = 0,
    this.spellAttackBonus = 0,
    this.spellSaveDcBonus = 0,
    this.temporaryHitPoints = 0,
    this.applyPassiveBonuses = false,
    this.resistanceType,
    this.dailyPropertyUsed = false,
    this.giantStrengthScore,
    this.hornMetal,
    this.hornSpent = false,
    this.trickBagColour,
    this.broomDestination,
    this.usedDailyProperties = const {},
    this.staffTreeForm = false,
  });

  bool get requiresIndividualTracking =>
      requiresAttunement || maximumCharges > 0 || hasPassiveBonuses;

  bool get hasPassiveBonuses =>
      armourClassBonus != 0 ||
      savingThrowBonus != 0 ||
      spellAttackBonus != 0 ||
      spellSaveDcBonus != 0;

  bool get hasWeaponBonuses => attackBonus != 0 || damageBonus != 0;

  MagicItemDetails copyWith({
    bool? attuned,
    int? currentCharges,
    bool? applyPassiveBonuses,
    String? resistanceType,
    bool? dailyPropertyUsed,
    int? giantStrengthScore,
    String? hornMetal,
    bool? hornSpent,
    String? trickBagColour,
    String? broomDestination,
    bool clearBroomDestination = false,
    Set<String>? usedDailyProperties,
    bool? staffTreeForm,
  }) => MagicItemDetails(
    rarity: rarity,
    requiresAttunement: requiresAttunement,
    attuned: requiresAttunement && (attuned ?? this.attuned),
    maximumCharges: maximumCharges,
    currentCharges: (currentCharges ?? this.currentCharges).clamp(
      0,
      maximumCharges,
    ),
    rechargeTrigger: rechargeTrigger,
    rechargeAmount: rechargeAmount,
    rechargeFormula: rechargeFormula,
    useActionCost: useActionCost,
    useReminder: useReminder,
    healingFormula: healingFormula,
    armourClassBonus: armourClassBonus,
    attackBonus: attackBonus,
    damageBonus: damageBonus,
    savingThrowBonus: savingThrowBonus,
    spellAttackBonus: spellAttackBonus,
    spellSaveDcBonus: spellSaveDcBonus,
    temporaryHitPoints: temporaryHitPoints,
    applyPassiveBonuses: applyPassiveBonuses ?? this.applyPassiveBonuses,
    resistanceType: resistanceType ?? this.resistanceType,
    dailyPropertyUsed: dailyPropertyUsed ?? this.dailyPropertyUsed,
    giantStrengthScore: giantStrengthScore ?? this.giantStrengthScore,
    hornMetal: hornMetal ?? this.hornMetal,
    hornSpent: hornSpent ?? this.hornSpent,
    trickBagColour: trickBagColour ?? this.trickBagColour,
    broomDestination: clearBroomDestination
        ? null
        : broomDestination ?? this.broomDestination,
    usedDailyProperties: usedDailyProperties ?? this.usedDailyProperties,
    staffTreeForm: staffTreeForm ?? this.staffTreeForm,
  );

  factory MagicItemDetails.fromJson(Map<String, Object?> json) {
    int integer(String key) => json[key] is int ? json[key] as int : 0;
    final maximum = integer('maximumCharges').clamp(0, 999999);
    final requiresAttunement = json['requiresAttunement'] == true;
    return MagicItemDetails(
      rarity: json['rarity'] as String? ?? 'unknown',
      requiresAttunement: requiresAttunement,
      attuned: requiresAttunement && json['attuned'] == true,
      maximumCharges: maximum,
      currentCharges:
          (json['currentCharges'] is int ? integer('currentCharges') : maximum)
              .clamp(0, maximum),
      rechargeTrigger: json['rechargeTrigger'] as String? ?? 'manual',
      rechargeAmount: json['rechargeAmount'] as int?,
      rechargeFormula: json['rechargeFormula'] as String?,
      useActionCost: json['useActionCost'] as String?,
      useReminder: json['useReminder'] as String?,
      healingFormula: json['healingFormula'] as String?,
      armourClassBonus: integer('armourClassBonus'),
      attackBonus: integer('attackBonus'),
      damageBonus: integer('damageBonus'),
      savingThrowBonus: integer('savingThrowBonus'),
      spellAttackBonus: integer('spellAttackBonus'),
      spellSaveDcBonus: integer('spellSaveDcBonus'),
      temporaryHitPoints: integer('temporaryHitPoints'),
      applyPassiveBonuses: json['applyPassiveBonuses'] == true,
      resistanceType: json['resistanceType'] as String?,
      dailyPropertyUsed: json['dailyPropertyUsed'] == true,
      giantStrengthScore:
          const {21, 23, 25, 27, 29}.contains(json['giantStrengthScore'])
          ? json['giantStrengthScore'] as int
          : null,
      hornMetal: json['hornMetal'] is String
          ? json['hornMetal'] as String
          : null,
      hornSpent: json['hornSpent'] == true,
      trickBagColour: json['trickBagColour'] is String
          ? json['trickBagColour'] as String
          : null,
      broomDestination:
          json['broomDestination'] is String &&
              (json['broomDestination'] as String).trim().isNotEmpty
          ? (json['broomDestination'] as String).trim()
          : null,
      usedDailyProperties: (json['usedDailyProperties'] is List
          ? (json['usedDailyProperties'] as List).whereType<String>().toSet()
          : const {}),
      staffTreeForm: json['staffTreeForm'] == true,
    );
  }

  Map<String, Object> toJson() => {
    'rarity': rarity,
    'requiresAttunement': requiresAttunement,
    'attuned': attuned,
    'maximumCharges': maximumCharges,
    'currentCharges': currentCharges,
    'rechargeTrigger': rechargeTrigger,
    'rechargeAmount': ?rechargeAmount,
    'rechargeFormula': ?rechargeFormula,
    'useActionCost': ?useActionCost,
    'useReminder': ?useReminder,
    'healingFormula': ?healingFormula,
    'armourClassBonus': armourClassBonus,
    'attackBonus': attackBonus,
    'damageBonus': damageBonus,
    'savingThrowBonus': savingThrowBonus,
    'spellAttackBonus': spellAttackBonus,
    'spellSaveDcBonus': spellSaveDcBonus,
    'temporaryHitPoints': temporaryHitPoints,
    if (applyPassiveBonuses) 'applyPassiveBonuses': true,
    'resistanceType': ?resistanceType,
    if (dailyPropertyUsed) 'dailyPropertyUsed': true,
    'giantStrengthScore': ?giantStrengthScore,
    'hornMetal': ?hornMetal,
    if (hornSpent) 'hornSpent': true,
    'trickBagColour': ?trickBagColour,
    'broomDestination': ?broomDestination,
    if (usedDailyProperties.isNotEmpty)
      'usedDailyProperties': usedDailyProperties.toList(),
    if (staffTreeForm) 'staffTreeForm': true,
  };
}
