import '../models/weapon.dart';
import '../models/ability.dart';
import 'wild_shape_references.dart';

class BeastDamagePart {
  final String damageType;
  final String? formula;
  final int? fixedDamage;

  const BeastDamagePart({
    required this.damageType,
    this.formula,
    this.fixedDamage,
  }) : assert((formula == null) != (fixedDamage == null));
}

enum BeastBubbleDash { bonusHalfSpeed, actionFullSpeed }

class BeastInkCloud {
  final int cubeFeet;
  final String trigger;
  const BeastInkCloud({required this.cubeFeet, required this.trigger});
}

class BeastSwallow {
  final String targetSize;
  final String acidFormula;
  final String acidTiming;
  final String afterAcid;
  final bool acidOnNextTurnOnly;
  const BeastSwallow({
    required this.targetSize,
    required this.acidFormula,
    required this.acidTiming,
    required this.afterAcid,
    this.acidOnNextTurnOnly = false,
  });
  String get rules =>
      'Swallow a $targetSize or smaller target you are already grappling. The target is no longer Grappled, but is Blinded and Restrained and has Total Cover against attacks and other effects outside you. You cannot use Bite while a target is swallowed; keep at most one swallowed target. If you die, the target is no longer Restrained and can escape using 5 feet of movement, exiting Prone. $acidTiming: $acidFormula Acid damage. $afterAcid';
}

class WildShapeForm {
  WildShapeReference? get reference => wildShapeReferences[name];

  final String name;
  final int armourClass;
  final String speed;
  final int strength;
  final int dexterity;
  final int constitution;
  final String attack;
  final String? trait;
  final Weapon? combatAttack;
  final Map<String, int> skillModifiers;
  final Map<Ability, int> saveModifiers;
  final bool flies;
  final int? fixedDamage;
  final String senses;
  final int minimumDruidLevel;
  final bool nimbleEscape;
  final bool packTactics;
  final bool woundedTargetAdvantage;
  final Set<String> resistances;
  final bool bloodiedFury;
  final String? bloodiedTargetDamageFormula;
  final String? chargeDamageFormula;
  final String? chargeTargetSize;
  final String? onHitEffect;
  final String? movingHitDamageFormula;
  final BeastBubbleDash? bubbleDash;
  final List<BeastDamagePart> damageParts;
  final BeastSaveAction? saveAction;
  final Map<String, int> multiattack;
  final List<Weapon> additionalCombatAttacks;
  final Map<String, String> attackHitEffects;
  final Map<String, int> attackRecharge;
  final BeastInkCloud? inkCloud;
  final bool rampage;
  final BeastSwallow? swallow;
  final ({int long, int high})? standingLeap;
  final int? runningLongJump;

  const WildShapeForm({
    required this.name,
    required this.armourClass,
    required this.speed,
    required this.strength,
    required this.dexterity,
    required this.constitution,
    required this.attack,
    this.trait,
    this.combatAttack,
    this.skillModifiers = const {},
    this.saveModifiers = const {},
    this.flies = false,
    this.fixedDamage,
    this.senses = '',
    this.minimumDruidLevel = 2,
    this.nimbleEscape = false,
    this.packTactics = false,
    this.woundedTargetAdvantage = false,
    this.resistances = const {},
    this.bloodiedFury = false,
    this.bloodiedTargetDamageFormula,
    this.chargeDamageFormula,
    this.chargeTargetSize,
    this.onHitEffect,
    this.movingHitDamageFormula,
    this.bubbleDash,
    this.damageParts = const [],
    this.saveAction,
    this.multiattack = const {},
    this.additionalCombatAttacks = const [],
    this.attackHitEffects = const {},
    this.attackRecharge = const {},
    this.inkCloud,
    this.rampage = false,
    this.swallow,
    this.standingLeap,
    this.runningLongJump,
  });

  int? get climbingSpeed =>
      int.tryParse(RegExp(r'climb (\d+) ft').firstMatch(speed)?.group(1) ?? '');

  List<Weapon> get combatAttacks => [?combatAttack, ...additionalCombatAttacks];

  bool hasAttack(String id) => combatAttacks.any((attack) => attack.id == id);

  String? hitEffectFor(String id) =>
      attackHitEffects[id] ?? (id == combatAttack?.id ? onHitEffect : null);

  String? get saveActionKey => saveAction == null
      ? null
      : 'beast-save:${combatAttack?.id ?? name}:${saveAction!.name}';

  String? get inkCloudKey =>
      inkCloud == null ? null : 'beast-daily:$name:ink-cloud';
  String? get rampageKey => rampage ? 'beast-daily:$name:rampage' : null;
  Set<String> get dailyAbilityKeys => {?inkCloudKey, ?rampageKey};

  Map<String, ({String name, int minimum})> get rechargeAbilities => {
    for (final entry in attackRecharge.entries)
      entry.key: (
        name: combatAttacks.singleWhere((a) => a.id == entry.key).name,
        minimum: entry.value,
      ),
    if (saveAction?.rechargeMinimum != null)
      saveActionKey!: (
        name: '$name ${saveAction!.name}',
        minimum: saveAction!.rechargeMinimum!,
      ),
  };

  String describeAttacks(Map<String, int> counts) => counts.entries
      .map(
        (entry) =>
            '${entry.value} ${combatAttacks.singleWhere((attack) => attack.id == entry.key).name}',
      )
      .join(' · ');
}

class BeastSaveAction {
  final String name;
  final Ability saveAbility;
  final int dc;
  final String? damageFormula;
  final String? damageType;
  final String? replacesMultiattackAttackId;
  final int? rechargeMinimum;
  final String target;
  final String failureEffect;

  const BeastSaveAction({
    required this.name,
    required this.saveAbility,
    required this.dc,
    this.damageFormula,
    this.damageType,
    this.replacesMultiattackAttackId,
    this.rechargeMinimum,
    required this.target,
    required this.failureEffect,
  }) : assert((damageFormula == null) == (damageType == null));
}

bool wildShapeFormAvailableAt(WildShapeForm form, int level) =>
    level >= form.minimumDruidLevel && (!form.flies || level >= 8);

int wildShapeKnownFormLimit(int druidLevel) => switch (druidLevel) {
  >= 8 => 8,
  >= 4 => 6,
  >= 2 => 4,
  _ => 0,
};

// Unknown names remain table-approved Beast references, not authored content.
List<String> eligibleKnownWildShapeForms(Iterable<String> names, int level) {
  final result = <String, String>{};
  for (final raw in names) {
    final name = raw.trim();
    if (name.isEmpty ||
        name.length > 60 ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(name) ||
        level < 2) {
      continue;
    }
    final form = wildShapeFormNamed(name);
    if (form != null && !wildShapeFormAvailableAt(form, level)) continue;
    final canonical = form?.name ?? name;
    result.putIfAbsent(canonical.toLowerCase(), () => canonical);
  }
  return result.values.toList()..sort((a, b) => a.compareTo(b));
}

Map<String, int> validBeastMultiattack({
  required Map<String, int> remaining,
  required String? formName,
  required int druidLevel,
  required bool inCombat,
  required bool canAct,
  required bool actionPaid,
  required int? formTurnsRemaining,
}) {
  final form = wildShapeFormNamed(formName ?? '');
  if (!inCombat ||
      !canAct ||
      !actionPaid ||
      (formTurnsRemaining != null && formTurnsRemaining <= 0) ||
      form == null ||
      !wildShapeFormAvailableAt(form, druidLevel) ||
      remaining.isEmpty ||
      remaining.entries.any(
        (entry) =>
            !form.hasAttack(entry.key) ||
            entry.value < 1 ||
            entry.value > (form.multiattack[entry.key] ?? 0),
      )) {
    return const {};
  }
  return {...remaining};
}

const suggestedWildShapeForms = [
  WildShapeForm(
    name: 'Giant Frog',
    standingLeap: (long: 20, high: 10),
    armourClass: 11,
    speed: '30 ft., swim 30 ft.',
    strength: 12,
    dexterity: 13,
    constitution: 11,
    skillModifiers: {'perception': 2, 'stealth': 4},
    senses: 'Darkvision 30 ft; Passive Perception 12',
    attack: 'Bite +3, reach 5 ft., 1d6 + 2 piercing damage.',
    trait:
        'Amphibious: breathe air and water. Standing Leap: Long Jump up to 20 feet and High Jump up to 10 feet, with or without a running start. Swallow requires a Small or smaller grappled target; no Bite while swallowing. Acid occurs at the end of your next turn, with surviving target disgorged Prone. Manage swallowed target and timing at the table.',
    onHitEffect:
        'On a hit, a Medium or smaller creature is Grappled (escape DC 11). Resolve the actual hit, target size and escape at the table. You cannot use Bite while a target is swallowed.',
    swallow: BeastSwallow(
      targetSize: 'Small',
      acidFormula: '2d4',
      acidOnNextTurnOnly: true,
      acidTiming: 'At the end of your next turn after swallowing',
      afterAcid:
          'If this damage does not kill the target, disgorge it; it exits Prone. This is not repeating damage every turn.',
    ),
    combatAttack: Weapon(
      id: 'wild-shape-giant-frog',
      name: 'Giant Frog Bite',
      attackModifier: 3,
      damage: '1d6 + 2 piercing',
      damageFormula: '1d6 + 2',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Toad',
    standingLeap: (long: 20, high: 10),
    minimumDruidLevel: 8,
    armourClass: 11,
    speed: '30 ft., swim 30 ft.',
    strength: 15,
    dexterity: 13,
    constitution: 13,
    senses: 'Darkvision 60 ft; Passive Perception 10',
    attack: 'Bite +4, reach 5 ft., 1d6 + 2 piercing plus 2d4 poison damage.',
    trait:
        'Amphibious: breathe air and water. Standing Leap: Long Jump up to 20 feet and High Jump up to 10 feet, with or without a running start. Swallow requires a Medium or smaller grappled target; only one swallowed target, and no Bite while swallowing. Acid occurs at the end of each of your turns. Manage swallowed target and timing at the table.',
    onHitEffect:
        'On a hit, a Medium or smaller creature is Grappled (escape DC 12). Resolve the actual hit, target size and escape at the table. You cannot use Bite while a target is swallowed.',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', formula: '1d6 + 2'),
      BeastDamagePart(damageType: 'poison', formula: '2d4'),
    ],
    swallow: BeastSwallow(
      targetSize: 'Medium',
      acidFormula: '3d6',
      acidTiming:
          'At the end of each of your turns while the target is swallowed',
      afterAcid:
          'The target remains swallowed until it leaves or another table-resolved effect ends Swallow; this damage does not automatically disgorge it.',
    ),
    combatAttack: Weapon(
      id: 'wild-shape-giant-toad',
      name: 'Giant Toad Bite',
      attackModifier: 4,
      damage: '1d6 + 2 piercing plus 2d4 poison',
      damageFormula: '1d6 + 2',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Hyena',
    minimumDruidLevel: 8,
    armourClass: 12,
    speed: '50 ft.',
    strength: 16,
    dexterity: 14,
    constitution: 14,
    skillModifiers: {'perception': 3},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    attack: 'Bite +5, reach 5 ft., 2d6 + 3 piercing damage.',
    trait:
        'Rampage (1/Day): immediately after dealing damage to a creature that was already Bloodied, use a Bonus Action to move up to half your Speed and make one Bite attack. Confirm the trigger and resolve actual movement at the table.',
    rampage: true,
    combatAttack: Weapon(
      id: 'wild-shape-giant-hyena',
      name: 'Giant Hyena Bite',
      attackModifier: 5,
      damage: '2d6 + 3 piercing',
      damageFormula: '2d6 + 3',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Octopus',
    armourClass: 12,
    speed: '5 ft., swim 30 ft.',
    strength: 4,
    dexterity: 15,
    constitution: 11,
    skillModifiers: {'perception': 2, 'stealth': 6},
    senses: 'Darkvision 30 ft; Passive Perception 12',
    fixedDamage: 1,
    attack: 'Tentacles +4, reach 5 ft., 1 bludgeoning damage.',
    trait:
        'Compression: move through spaces as narrow as 1 inch without extra movement. Water Breathing: breathe only underwater. Ink Cloud (1/Day): Reaction when a creature ends its turn within 5 feet while you are underwater; create a 5-foot Cube of ink and move up to your Swim Speed.',
    inkCloud: BeastInkCloud(
      cubeFeet: 5,
      trigger:
          'a creature just ended its turn within 5 feet of you while you are underwater',
    ),
    combatAttack: Weapon(
      id: 'wild-shape-octopus',
      name: 'Octopus Tentacles',
      attackModifier: 4,
      damage: '1 bludgeoning',
      damageFormula: '1d1',
      damageType: 'bludgeoning',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Octopus',
    minimumDruidLevel: 8,
    armourClass: 11,
    speed: '10 ft., swim 60 ft.',
    strength: 17,
    dexterity: 13,
    constitution: 13,
    skillModifiers: {'perception': 4, 'stealth': 5},
    senses: 'Darkvision 60 ft; Passive Perception 14',
    attack: 'Tentacles +5, reach 10 ft., 2d6 + 3 bludgeoning damage.',
    trait:
        'Water Breathing: breathe only underwater, but hold breath for 1 hour outside water. Ink Cloud (1/Day): Reaction when you take damage underwater; create a 10-foot Cube of ink and move up to your Swim Speed.',
    onHitEffect:
        'On a hit, a Medium or smaller creature is Grappled (escape DC 13) by all eight tentacles. While Grappled, it is Restrained. Resolve the actual hit, target size, tentacle availability and escape at the table.',
    inkCloud: BeastInkCloud(
      cubeFeet: 10,
      trigger:
          'you just took damage while underwater; enter that damage separately before using this Reaction',
    ),
    combatAttack: Weapon(
      id: 'wild-shape-giant-octopus',
      name: 'Giant Octopus Tentacles',
      attackModifier: 5,
      damage: '2d6 + 3 bludgeoning',
      damageFormula: '2d6 + 3',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '10 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Spider',
    minimumDruidLevel: 8,
    armourClass: 14,
    speed: '30 ft., climb 30 ft.',
    strength: 14,
    dexterity: 16,
    constitution: 12,
    skillModifiers: {'perception': 4, 'stealth': 7},
    senses: 'Darkvision 60 ft; Passive Perception 14',
    attack:
        'Bite +5, reach 5 ft., 1d8 + 3 piercing plus 2d6 poison. Web (Recharge 5–6): DC 13 Dexterity save, one visible creature within 60 feet.',
    trait:
        'Spider Climb: climb difficult surfaces, including ceilings, without an ability check. Web Walker: ignore movement restrictions caused by webs and know the location of other creatures in contact with the same web. Resolve contact and movement at the table.',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', formula: '1d8 + 3'),
      BeastDamagePart(damageType: 'poison', formula: '2d6'),
    ],
    saveAction: BeastSaveAction(
      name: 'Web',
      saveAbility: Ability.dexterity,
      dc: 13,
      rechargeMinimum: 5,
      target: 'one creature you can see within 60 feet',
      failureEffect:
          'The target is Restrained until the web is destroyed. Web: AC 10, HP 5, Vulnerability to Fire damage, Immunity to Poison and Psychic damage. Resolve target conditions, the web object and its destruction at the table.',
    ),
    combatAttack: Weapon(
      id: 'wild-shape-giant-spider',
      name: 'Giant Spider Bite',
      attackModifier: 5,
      damage: '1d8 + 3 piercing plus 2d6 poison',
      damageFormula: '1d8 + 3',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Ape',
    minimumDruidLevel: 4,
    armourClass: 12,
    speed: '30 ft., climb 30 ft.',
    strength: 16,
    dexterity: 14,
    constitution: 14,
    skillModifiers: {'athletics': 5, 'perception': 3},
    senses: 'Passive Perception 13',
    attack:
        'Fist +5, reach 5 ft., 1d4 + 3 bludgeoning. Rock +5, range 25/50 ft., 2d6 + 3 bludgeoning (Recharge 6). Multiattack: two Fists.',
    trait:
        'Rock recharges on a 6 at the start of your turn or after a completed Short or Long Rest. Resolve rock availability, target range and actual hits at the table.',
    multiattack: {'wild-shape-ape-fist': 2},
    attackRecharge: {'wild-shape-ape-rock': 6},
    combatAttack: Weapon(
      id: 'wild-shape-ape-fist',
      name: 'Ape Fist',
      attackModifier: 5,
      damage: '1d4 + 3 bludgeoning',
      damageFormula: '1d4 + 3',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
    additionalCombatAttacks: [
      Weapon(
        id: 'wild-shape-ape-rock',
        name: 'Ape Rock',
        attackModifier: 5,
        damage: '2d6 + 3 bludgeoning',
        damageFormula: '2d6 + 3',
        damageType: 'bludgeoning',
        usesStrength: true,
        range: '25/50 feet',
        category: WeaponCategory.simpleRanged,
      ),
    ],
  ),
  WildShapeForm(
    name: 'Frog',
    standingLeap: (long: 10, high: 5),
    armourClass: 11,
    speed: '20 ft., swim 20 ft.',
    strength: 1,
    dexterity: 13,
    constitution: 8,
    skillModifiers: {'perception': 1, 'stealth': 3},
    senses: 'Darkvision 30 ft; Passive Perception 11',
    fixedDamage: 1,
    attack: 'Bite +3, reach 5 ft., 1 piercing damage.',
    trait:
        'Amphibious: breathe air and water. Standing Leap: Long Jump up to 10 feet and High Jump up to 5 feet, with or without a running start. Resolve movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-frog',
      name: 'Frog Bite',
      attackModifier: 3,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Seahorse',
    armourClass: 12,
    speed: '5 ft., swim 20 ft.',
    strength: 1,
    dexterity: 12,
    constitution: 8,
    skillModifiers: {'perception': 2, 'stealth': 5},
    senses: 'Passive Perception 12',
    attack:
        'No listed weapon attacks. Bubble Dash (Action): while underwater, move up to your Swim Speed without provoking Opportunity Attacks during that movement.',
    trait:
        'Water Breathing: breathe only underwater. Resolve actual movement, terrain, Speed changes and later Opportunity Attacks at the table.',
    bubbleDash: BeastBubbleDash.actionFullSpeed,
  ),
  WildShapeForm(
    name: 'Lion',
    runningLongJump: 25,
    minimumDruidLevel: 8,
    armourClass: 12,
    speed: '50 ft.',
    strength: 17,
    dexterity: 15,
    constitution: 11,
    skillModifiers: {'perception': 3, 'stealth': 4},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    packTactics: true,
    attack:
        'Rend +5, reach 5 ft., 1d8 + 3 slashing. Multiattack: two Rends, replacing at most one with Roar.',
    trait:
        'Pack Tactics. Running Leap: with a 10-foot running start, Long Jump up to 25 feet; resolve movement at the table.',
    multiattack: {'wild-shape-lion': 2},
    saveAction: BeastSaveAction(
      name: 'Roar',
      saveAbility: Ability.wisdom,
      dc: 11,
      target: 'one creature within 15 feet',
      failureEffect:
          'The target is Frightened until the start of your next turn. Resolve the target condition and expiry at the table.',
      replacesMultiattackAttackId: 'wild-shape-lion',
    ),
    combatAttack: Weapon(
      id: 'wild-shape-lion',
      name: 'Lion Rend',
      attackModifier: 5,
      damage: '1d8 + 3 slashing',
      damageFormula: '1d8 + 3',
      damageType: 'slashing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Brown Bear',
    minimumDruidLevel: 8,
    armourClass: 11,
    speed: '40 ft., climb 30 ft.',
    strength: 17,
    dexterity: 12,
    constitution: 15,
    skillModifiers: {'perception': 3},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    attack:
        'Bite +5, reach 5 ft., 1d8 + 3 piercing. Claw +5, reach 5 ft., 1d4 + 3 slashing. Multiattack: one Bite and one Claw.',
    trait:
        'On a Claw hit, a Large or smaller creature falls Prone. Resolve the actual hit and target size at the table.',
    multiattack: {
      'wild-shape-brown-bear-bite': 1,
      'wild-shape-brown-bear-claw': 1,
    },
    attackHitEffects: {
      'wild-shape-brown-bear-claw':
          'On a hit, a Large or smaller creature falls Prone.',
    },
    combatAttack: Weapon(
      id: 'wild-shape-brown-bear-bite',
      name: 'Brown Bear Bite',
      attackModifier: 5,
      damage: '1d8 + 3 piercing',
      damageFormula: '1d8 + 3',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
    additionalCombatAttacks: [
      Weapon(
        id: 'wild-shape-brown-bear-claw',
        name: 'Brown Bear Claw',
        attackModifier: 5,
        damage: '1d4 + 3 slashing',
        damageFormula: '1d4 + 3',
        damageType: 'slashing',
        usesStrength: true,
        range: '5 feet',
      ),
    ],
  ),
  WildShapeForm(
    name: 'Black Bear',
    minimumDruidLevel: 4,
    armourClass: 11,
    speed: '30 ft., climb 30 ft., swim 30 ft.',
    strength: 15,
    dexterity: 12,
    constitution: 14,
    skillModifiers: {'perception': 5},
    senses: 'Darkvision 60 ft; Passive Perception 15',
    attack:
        'Rend +4, reach 5 ft., 1d6 + 2 slashing. Multiattack: two Rend attacks.',
    trait:
        'Multiattack is its own Action. Each Rend is resolved separately; it does not use the Attack action or grant extra readied attacks.',
    multiattack: {'wild-shape-black-bear': 2},
    combatAttack: Weapon(
      id: 'wild-shape-black-bear',
      name: 'Black Bear Rend',
      attackModifier: 4,
      damage: '1d6 + 2 slashing',
      damageFormula: '1d6 + 2',
      damageType: 'slashing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  // Preserve the original Beta 5 Hawk export, which differs from SRD Hawk.
  // See recovery/ORIGINAL-HAWK.md before changing this profile.
  WildShapeForm(
    name: 'Hawk',
    armourClass: 12,
    speed: '10 ft., fly 60 ft.',
    strength: 6,
    dexterity: 14,
    constitution: 10,
    flies: true,
    packTactics: true,
    skillModifiers: {'perception': 6},
    senses: 'Passive Perception 16',
    bloodiedTargetDamageFormula: '1d8 + 2',
    attack:
        'Beak +4, reach 5 ft., 1d4 + 2 piercing; 1d8 + 2 against a Bloodied target',
    trait:
        'Pack Tactics. Confirm an able ally within 5 feet of the target. Beak uses its larger damage die against a target that was already Bloodied before this damage.',
    combatAttack: Weapon(
      id: 'wild-shape-hawk',
      name: 'Hawk Beak',
      attackModifier: 4,
      damage: '1d4 + 2 piercing',
      damageFormula: '1d4 + 2',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Constrictor Snake',
    armourClass: 13,
    speed: '30 ft., swim 30 ft.',
    strength: 15,
    dexterity: 14,
    constitution: 12,
    skillModifiers: {'perception': 2, 'stealth': 4},
    senses: 'Blindsight 10 ft; Passive Perception 12',
    attack:
        'Bite +4, reach 5 ft., 1d8 + 2 piercing. Constrict: Action, DC 12 Strength save, 3d4 bludgeoning and Grappled (escape DC 12) on failure.',
    saveAction: BeastSaveAction(
      name: 'Constrict',
      saveAbility: Ability.strength,
      dc: 12,
      damageFormula: '3d4',
      damageType: 'bludgeoning',
      target: 'one Medium or smaller creature you can see within 5 feet',
      failureEffect:
          'The target is Grappled (escape DC 12). Resolve target defenses, escape and ending the grapple at the table.',
    ),
    trait:
        'Constrict is a separate Action with a target saving throw. It is not an extra Bite or a replacement for one Attack-action attack. Resolve movement and target state at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-constrictor-snake',
      name: 'Constrictor Snake Bite',
      attackModifier: 4,
      damage: '1d8 + 2 piercing',
      damageFormula: '1d8 + 2',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Crocodile',
    minimumDruidLevel: 4,
    armourClass: 12,
    speed: '20 ft., swim 30 ft.',
    strength: 15,
    dexterity: 10,
    constitution: 13,
    saveModifiers: {Ability.constitution: 3},
    skillModifiers: {'stealth': 2},
    senses: 'Passive Perception 10',
    attack: 'Bite +4, reach 5 ft., 1d8 + 2 piercing',
    trait:
        'Hold Breath. Hold your breath for up to 1 hour. Resolve breathing, movement and targets at the table.',
    onHitEffect:
        'On a hit, a Medium or smaller creature is Grappled (escape DC 12) and is Restrained while Grappled. Resolve target defenses, escape and ending the grapple at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-crocodile',
      name: 'Crocodile Bite',
      attackModifier: 4,
      damage: '1d8 + 2 piercing',
      damageFormula: '1d8 + 2',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Crab',
    armourClass: 15,
    speed: '30 ft., swim 30 ft.',
    strength: 13,
    dexterity: 13,
    constitution: 11,
    skillModifiers: {'stealth': 3},
    senses: 'Blindsight 30 ft; Passive Perception 9',
    attack: 'Claw +3, reach 5 ft., 1d6 + 1 bludgeoning',
    trait:
        'Amphibious. Breathe air and water. Track which of your two claws holds a creature at the table; this does not grant an extra attack.',
    onHitEffect:
        'On a hit, a Medium or smaller creature is Grappled (escape DC 11) from one of two claws. Resolve claw availability, target defenses, escape and ending the grapple at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-crab',
      name: 'Giant Crab Claw',
      attackModifier: 3,
      damage: '1d6 + 1 bludgeoning',
      damageFormula: '1d6 + 1',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Reef Shark',
    minimumDruidLevel: 4,
    armourClass: 12,
    speed: '5 ft., swim 30 ft.',
    strength: 14,
    dexterity: 15,
    constitution: 13,
    packTactics: true,
    skillModifiers: {'perception': 2},
    senses: 'Blindsight 30 ft; Passive Perception 12',
    attack: 'Bite +4, reach 5 ft., 2d4 + 2 piercing',
    trait:
        'Pack Tactics. Water Breathing: breathe only underwater. Resolve breathing and swimming at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-reef-shark',
      name: 'Reef Shark Bite',
      attackModifier: 4,
      damage: '2d4 + 2 piercing',
      damageFormula: '2d4 + 2',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Piranha',
    armourClass: 13,
    speed: '5 ft., swim 40 ft.',
    strength: 2,
    dexterity: 16,
    constitution: 9,
    woundedTargetAdvantage: true,
    fixedDamage: 1,
    senses: 'Darkvision 60 ft; Passive Perception 8',
    attack:
        'Bite +5, reach 5 ft., 1 piercing; Advantage against a creature below its maximum HP',
    trait:
        'Water Breathing: breathe only underwater. Confirm the target is missing HP before applying Bite Advantage. Resolve breathing and movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-piranha',
      name: 'Piranha Bite',
      attackModifier: 5,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Panther',
    armourClass: 13,
    speed: '50 ft., climb 40 ft.',
    strength: 14,
    dexterity: 16,
    constitution: 10,
    nimbleEscape: true,
    skillModifiers: {'perception': 4, 'stealth': 7},
    senses: 'Darkvision 60 ft; Passive Perception 14',
    attack: 'Rend +5, reach 5 ft., 1d6 + 3 slashing',
    trait:
        'Nimble Escape. Take Disengage or Hide as a Bonus Action. Resolve movement and hiding eligibility at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-panther',
      name: 'Panther Rend',
      attackModifier: 5,
      damage: '1d6 + 3 slashing',
      damageFormula: '1d6 + 3',
      damageType: 'slashing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Badger',
    armourClass: 13,
    speed: '30 ft., burrow 10 ft.',
    strength: 13,
    dexterity: 10,
    constitution: 17,
    skillModifiers: {'perception': 3},
    resistances: {'poison'},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    attack: 'Bite +3, reach 5 ft., 2d4 + 1 piercing',
    combatAttack: Weapon(
      id: 'wild-shape-giant-badger',
      name: 'Giant Badger Bite',
      attackModifier: 3,
      damage: '2d4 + 1 piercing',
      damageFormula: '2d4 + 1',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Bat',
    armourClass: 13,
    speed: '10 ft., fly 60 ft.',
    strength: 15,
    dexterity: 16,
    constitution: 11,
    flies: true,
    senses: 'Blindsight 120 ft; Passive Perception 11',
    attack: 'Bite +5, reach 5 ft., 1d6 + 3 piercing',
    combatAttack: Weapon(
      id: 'wild-shape-giant-bat',
      name: 'Giant Bat Bite',
      attackModifier: 5,
      damage: '1d6 + 3 piercing',
      damageFormula: '1d6 + 3',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Centipede',
    armourClass: 14,
    speed: '30 ft., climb 30 ft.',
    strength: 5,
    dexterity: 14,
    constitution: 12,
    senses: 'Blindsight 30 ft; Passive Perception 8',
    attack: 'Bite +4, reach 5 ft., 1d4 + 2 piercing',
    onHitEffect:
        'On a hit, the target is Poisoned until the start of your next turn. Resolve target defenses and expiry at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-centipede',
      name: 'Giant Centipede Bite',
      attackModifier: 4,
      damage: '1d4 + 2 piercing',
      damageFormula: '1d4 + 2',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Mule',
    armourClass: 10,
    speed: '40 ft.',
    strength: 14,
    dexterity: 10,
    constitution: 13,
    saveModifiers: {Ability.strength: 4},
    senses: 'Passive Perception 10',
    attack: 'Hooves +4, reach 5 ft., 1d4 + 2 bludgeoning',
    trait:
        'Beast of Burden. Count as one size larger for carrying capacity. Resolve carrying capacity and movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-mule',
      name: 'Mule Hooves',
      attackModifier: 4,
      damage: '1d4 + 2 bludgeoning',
      damageFormula: '1d4 + 2',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Pony',
    armourClass: 10,
    speed: '40 ft.',
    strength: 15,
    dexterity: 10,
    constitution: 13,
    saveModifiers: {Ability.strength: 4},
    senses: 'Passive Perception 10',
    attack: 'Hooves +4, reach 5 ft., 1d4 + 2 bludgeoning',
    combatAttack: Weapon(
      id: 'wild-shape-pony',
      name: 'Pony Hooves',
      attackModifier: 4,
      damage: '1d4 + 2 bludgeoning',
      damageFormula: '1d4 + 2',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Pteranodon',
    armourClass: 13,
    speed: '10 ft., fly 60 ft.',
    strength: 12,
    dexterity: 15,
    constitution: 10,
    flies: true,
    skillModifiers: {'perception': 1},
    senses: 'Passive Perception 11',
    attack: 'Bite +4, reach 5 ft., 1d8 + 2 piercing',
    trait:
        'Flyby. Flying out of an enemy’s reach does not provoke an Opportunity Attack. Resolve actual flying movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-pteranodon',
      name: 'Pteranodon Bite',
      attackModifier: 4,
      damage: '1d8 + 2 piercing',
      damageFormula: '1d8 + 2',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Scorpion',
    armourClass: 11,
    speed: '10 ft.',
    strength: 2,
    dexterity: 11,
    constitution: 8,
    senses: 'Blindsight 10 ft; Passive Perception 9',
    attack: 'Sting +2, reach 5 ft., 1 piercing plus 1d6 poison',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', fixedDamage: 1),
      BeastDamagePart(damageType: 'poison', formula: '1d6'),
    ],
    combatAttack: Weapon(
      id: 'wild-shape-scorpion',
      name: 'Scorpion Sting',
      attackModifier: 2,
      damage: '1 piercing plus 1d6 poison',
      damageFormula: '1d6 + 1',
      damageType: 'mixed piercing and poison',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Venomous Snake',
    armourClass: 14,
    speed: '40 ft., swim 40 ft.',
    strength: 10,
    dexterity: 18,
    constitution: 13,
    skillModifiers: {'perception': 2},
    senses: 'Blindsight 10 ft; Passive Perception 12',
    attack: 'Bite +6, reach 10 ft., 1d4 + 4 piercing plus 1d8 poison',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', formula: '1d4 + 4'),
      BeastDamagePart(damageType: 'poison', formula: '1d8'),
    ],
    combatAttack: Weapon(
      id: 'wild-shape-giant-venomous-snake',
      name: 'Giant Venomous Snake Bite',
      attackModifier: 6,
      damage: '1d4 + 4 piercing plus 1d8 poison',
      damageFormula: '1d4 + 4',
      damageType: 'piercing',
      range: '10 feet',
    ),
  ),
  WildShapeForm(
    name: 'Venomous Snake',
    armourClass: 12,
    speed: '30 ft., swim 30 ft.',
    strength: 2,
    dexterity: 15,
    constitution: 11,
    senses: 'Blindsight 10 ft; Passive Perception 10',
    attack: 'Bite +4, reach 5 ft., 1d4 + 2 piercing plus 1d6 poison',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', formula: '1d4 + 2'),
      BeastDamagePart(damageType: 'poison', formula: '1d6'),
    ],
    combatAttack: Weapon(
      id: 'wild-shape-venomous-snake',
      name: 'Venomous Snake Bite',
      attackModifier: 4,
      damage: '1d4 + 2 piercing plus 1d6 poison',
      damageFormula: '1d4 + 2',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Wolf Spider',
    armourClass: 13,
    speed: '40 ft., climb 40 ft.',
    strength: 12,
    dexterity: 16,
    constitution: 13,
    skillModifiers: {'perception': 3, 'stealth': 7},
    senses: 'Blindsight 10 ft; Darkvision 60 ft; Passive Perception 13',
    attack: 'Bite +5, reach 5 ft., 1d4 + 3 piercing plus 2d4 poison',
    trait:
        'Spider Climb. Climb difficult surfaces, including ceilings, without an ability check. Resolve movement and position at the table.',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', formula: '1d4 + 3'),
      BeastDamagePart(damageType: 'poison', formula: '2d4'),
    ],
    combatAttack: Weapon(
      id: 'wild-shape-giant-wolf-spider',
      name: 'Giant Wolf Spider Bite',
      attackModifier: 5,
      damage: '1d4 + 3 piercing plus 2d4 poison',
      damageFormula: '1d4 + 3',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Wasp',
    minimumDruidLevel: 4,
    armourClass: 13,
    speed: '10 ft., fly 50 ft.',
    strength: 10,
    dexterity: 14,
    constitution: 10,
    flies: true,
    senses: 'Passive Perception 10',
    attack: 'Sting +4, reach 5 ft., 1d6 + 2 piercing plus 2d4 poison',
    trait:
        'Flyby. Flying out of an enemy’s reach does not provoke an Opportunity Attack. Other movement and actual eligibility are resolved at the table.',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', formula: '1d6 + 2'),
      BeastDamagePart(damageType: 'poison', formula: '2d4'),
    ],
    combatAttack: Weapon(
      id: 'wild-shape-giant-wasp',
      name: 'Giant Wasp Sting',
      attackModifier: 4,
      damage: '1d6 + 2 piercing plus 2d4 poison',
      damageFormula: '1d6 + 2',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Goat',
    armourClass: 10,
    speed: '40 ft., climb 30 ft.',
    strength: 11,
    dexterity: 10,
    constitution: 11,
    skillModifiers: {'perception': 2},
    saveModifiers: {Ability.strength: 2},
    senses: 'Darkvision 60 ft; Passive Perception 12',
    fixedDamage: 1,
    movingHitDamageFormula: '1d4',
    attack:
        'Ram +2, reach 5 ft., 1 bludgeoning; 1d4 after moving 20 feet straight toward the target immediately before the hit',
    trait:
        'Confirm qualifying movement before rolling Ram damage. This replaces the base damage; it adds no extra attack or Prone effect. Resolve movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-goat',
      name: 'Goat Ram',
      attackModifier: 2,
      damage: '1 bludgeoning',
      damageFormula: '1d1',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Seahorse',
    minimumDruidLevel: 4,
    armourClass: 14,
    speed: '5 ft., swim 40 ft.',
    strength: 15,
    dexterity: 12,
    constitution: 11,
    senses: 'Passive Perception 11',
    movingHitDamageFormula: '2d8 + 2',
    bubbleDash: BeastBubbleDash.bonusHalfSpeed,
    attack:
        'Ram +4, reach 5 ft., 2d6 + 2 bludgeoning; 2d8 + 2 after moving 20 feet straight toward the target immediately before the hit',
    trait:
        'Water Breathing: breathe only underwater. Bubble Dash: while underwater, spend a Bonus Action to move up to half your current Swim Speed without provoking Opportunity Attacks during that movement. Resolve position, terrain and breathing at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-seahorse',
      name: 'Giant Seahorse Ram',
      attackModifier: 4,
      damage: '2d6 + 2 bludgeoning',
      damageFormula: '2d6 + 2',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Lizard',
    armourClass: 12,
    speed: '40 ft., climb 40 ft.',
    strength: 15,
    dexterity: 12,
    constitution: 13,
    saveModifiers: {Ability.dexterity: 3},
    senses: 'Darkvision 60 ft; Passive Perception 10',
    attack: 'Bite +4, reach 5 ft., 1d8 + 2 piercing',
    trait:
        'Spider Climb. Climb difficult surfaces, including ceilings, without an ability check. Resolve position and movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-lizard',
      name: 'Giant Lizard Bite',
      attackModifier: 4,
      damage: '1d8 + 2 piercing',
      damageFormula: '1d8 + 2',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Rat',
    armourClass: 13,
    speed: '30 ft., climb 30 ft.',
    strength: 7,
    dexterity: 16,
    constitution: 11,
    saveModifiers: {Ability.dexterity: 5},
    skillModifiers: {'perception': 2},
    packTactics: true,
    senses: 'Darkvision 60 ft; Passive Perception 12',
    attack: 'Bite +5, reach 5 ft., 1d4 + 3 piercing',
    trait:
        'Pack Tactics. Confirm an ally within 5 feet of the target is not Incapacitated.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-rat',
      name: 'Giant Rat Bite',
      attackModifier: 5,
      damage: '1d4 + 3 piercing',
      damageFormula: '1d4 + 3',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Weasel',
    armourClass: 13,
    speed: '40 ft., climb 30 ft.',
    strength: 11,
    dexterity: 17,
    constitution: 10,
    skillModifiers: {'acrobatics': 5, 'perception': 3, 'stealth': 5},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    attack: 'Bite +5, reach 5 ft., 1d4 + 3 piercing',
    combatAttack: Weapon(
      id: 'wild-shape-giant-weasel',
      name: 'Giant Weasel Bite',
      attackModifier: 5,
      damage: '1d4 + 3 piercing',
      damageFormula: '1d4 + 3',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Hyena',
    armourClass: 11,
    speed: '50 ft.',
    strength: 11,
    dexterity: 13,
    constitution: 12,
    packTactics: true,
    skillModifiers: {'perception': 3},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    attack: 'Bite +2, reach 5 ft., 1d6 piercing',
    trait:
        'Pack Tactics. Confirm an ally within 5 feet of the target is not Incapacitated.',
    combatAttack: Weapon(
      id: 'wild-shape-hyena',
      name: 'Hyena Bite',
      attackModifier: 2,
      damage: '1d6 piercing',
      damageFormula: '1d6',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Jackal',
    armourClass: 12,
    speed: '40 ft.',
    strength: 8,
    dexterity: 15,
    constitution: 11,
    skillModifiers: {'perception': 5, 'stealth': 4},
    senses: 'Darkvision 90 ft; Passive Perception 15',
    attack: 'Bite +1, reach 5 ft., 1d4 - 1 piercing',
    combatAttack: Weapon(
      id: 'wild-shape-jackal',
      name: 'Jackal Bite',
      attackModifier: 1,
      damage: '1d4 - 1 piercing',
      damageFormula: '1d4 - 1',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Mastiff',
    armourClass: 12,
    speed: '40 ft.',
    strength: 13,
    dexterity: 14,
    constitution: 12,
    saveModifiers: {Ability.wisdom: 3},
    skillModifiers: {'perception': 5},
    senses: 'Darkvision 60 ft; Passive Perception 15',
    attack: 'Bite +3, reach 5 ft., 1d6 + 1 piercing',
    onHitEffect:
        'On a hit, a Medium or smaller target falls Prone. Resolve target eligibility at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-mastiff',
      name: 'Mastiff Bite',
      attackModifier: 3,
      damage: '1d6 + 1 piercing',
      damageFormula: '1d6 + 1',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Blood Hawk',
    armourClass: 12,
    speed: '10 ft., fly 60 ft.',
    strength: 6,
    dexterity: 14,
    constitution: 10,
    flies: true,
    packTactics: true,
    skillModifiers: {'perception': 6},
    senses: 'Passive Perception 16',
    bloodiedTargetDamageFormula: '1d8 + 2',
    attack:
        'Beak +4, reach 5 ft., 1d4 + 2 piercing; 1d8 + 2 against a Bloodied target',
    trait:
        'Pack Tactics. Beak uses its larger damage die against a Bloodied target; confirm the target’s state before rolling damage.',
    combatAttack: Weapon(
      id: 'wild-shape-blood-hawk',
      name: 'Blood Hawk Beak',
      attackModifier: 4,
      damage: '1d4 + 2 piercing',
      damageFormula: '1d4 + 2',
      damageType: 'piercing',
      range: '5 feet',
      properties: ['Bloodied target: 1d8 + 2 piercing'],
    ),
  ),
  WildShapeForm(
    name: 'Boar',
    armourClass: 11,
    speed: '40 ft.',
    strength: 13,
    dexterity: 11,
    constitution: 14,
    senses: 'Passive Perception 9',
    bloodiedFury: true,
    chargeDamageFormula: '1d6',
    chargeTargetSize: 'Medium',
    attack: 'Gore +3, reach 5 ft., 1d6 + 1 piercing',
    trait:
        'Bloodied Fury gives attack Advantage while your retained character HP is at most half maximum. Charge requires a confirmed hit on a Medium or smaller creature immediately after moving 20 feet straight toward it; add 1d6 Piercing and Prone.',
    combatAttack: Weapon(
      id: 'wild-shape-boar',
      name: 'Boar Gore',
      attackModifier: 3,
      damage: '1d6 + 1 piercing',
      damageFormula: '1d6 + 1',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Dire Wolf',
    minimumDruidLevel: 8,
    armourClass: 14,
    speed: '50 ft.',
    strength: 17,
    dexterity: 15,
    constitution: 15,
    packTactics: true,
    skillModifiers: {'perception': 5, 'stealth': 4},
    senses: 'Darkvision 60 ft; Passive Perception 15',
    attack: 'Bite +5, reach 5 ft., 1d10 + 3 piercing',
    onHitEffect:
        'On a hit, a Large or smaller target falls Prone. Resolve target eligibility at the table.',
    trait: 'Pack Tactics. Bite can knock a Large or smaller target Prone.',
    combatAttack: Weapon(
      id: 'wild-shape-dire-wolf',
      name: 'Dire Wolf Bite',
      attackModifier: 5,
      damage: '1d10 + 3 piercing',
      damageFormula: '1d10 + 3',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Elk',
    armourClass: 10,
    speed: '50 ft.',
    strength: 16,
    dexterity: 10,
    constitution: 11,
    skillModifiers: {'perception': 2},
    senses: 'Darkvision 60 ft; Passive Perception 12',
    chargeDamageFormula: '1d6',
    chargeTargetSize: 'Large',
    attack: 'Ram +5, reach 5 ft., 1d6 + 3 bludgeoning',
    trait:
        'Charge: confirm a hit on a Large or smaller creature immediately after moving at least 20 feet straight toward it; add 1d6 Bludgeoning and Prone.',
    combatAttack: Weapon(
      id: 'wild-shape-elk',
      name: 'Elk Ram',
      attackModifier: 5,
      damage: '1d6 + 3 bludgeoning',
      damageFormula: '1d6 + 3',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Goat',
    minimumDruidLevel: 4,
    armourClass: 11,
    speed: '40 ft., climb 30 ft.',
    strength: 17,
    dexterity: 13,
    constitution: 12,
    skillModifiers: {'perception': 3},
    saveModifiers: {Ability.strength: 5},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    chargeDamageFormula: '2d4',
    chargeTargetSize: 'Large',
    attack: 'Ram +5, reach 5 ft., 1d6 + 3 bludgeoning',
    trait:
        'Charge: confirm a hit on a Large or smaller creature immediately after moving at least 20 feet straight toward it; add 2d4 Bludgeoning and Prone.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-goat',
      name: 'Giant Goat Ram',
      attackModifier: 5,
      damage: '1d6 + 3 bludgeoning',
      damageFormula: '1d6 + 3',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Giant Fire Beetle',
    armourClass: 13,
    speed: '30 ft., climb 30 ft.',
    strength: 8,
    dexterity: 10,
    constitution: 12,
    resistances: {'fire'},
    fixedDamage: 1,
    senses: 'Blindsight 30 ft; Passive Perception 8',
    attack: 'Bite +1, reach 5 ft., 1 Fire',
    trait:
        'Illumination: Bright Light within 10 feet and Dim Light for another 10 feet. Resolve light, sight and climbing at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-giant-fire-beetle',
      name: 'Giant Fire Beetle Bite',
      attackModifier: 1,
      damage: '1 fire',
      damageFormula: '1d1',
      damageType: 'fire',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Deer',
    armourClass: 13,
    speed: '50 ft.',
    strength: 11,
    dexterity: 16,
    constitution: 11,
    skillModifiers: {'perception': 4},
    senses: 'Darkvision 60 ft; Passive Perception 14',
    attack: 'Ram +2, reach 5 ft., 1d4 bludgeoning',
    trait:
        'Agile. Moving out of an enemy’s reach does not provoke an Opportunity Attack. Resolve actual movement at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-deer',
      name: 'Deer Ram',
      attackModifier: 2,
      damage: '1d4 bludgeoning',
      damageFormula: '1d4',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Draft Horse',
    armourClass: 10,
    speed: '40 ft.',
    strength: 18,
    dexterity: 10,
    constitution: 15,
    senses: 'Passive Perception 10',
    attack: 'Hooves +6, reach 5 ft., 1d4 + 4 bludgeoning',
    combatAttack: Weapon(
      id: 'wild-shape-draft-horse',
      name: 'Draft Horse Hooves',
      attackModifier: 6,
      damage: '1d4 + 4 bludgeoning',
      damageFormula: '1d4 + 4',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Baboon',
    armourClass: 12,
    speed: '30 ft., climb 30 ft.',
    strength: 8,
    dexterity: 14,
    constitution: 11,
    packTactics: true,
    senses: 'Passive Perception 11',
    attack: 'Bite +1, reach 5 ft., 1d4 - 1 piercing',
    trait:
        'Pack Tactics. Confirm an ally within 5 feet of the target is not Incapacitated.',
    combatAttack: Weapon(
      id: 'wild-shape-baboon',
      name: 'Baboon Bite',
      attackModifier: 1,
      damage: '1d4 - 1 piercing',
      damageFormula: '1d4 - 1',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Badger',
    armourClass: 11,
    speed: '20 ft., burrow 5 ft.',
    strength: 10,
    dexterity: 11,
    constitution: 16,
    skillModifiers: {'perception': 3},
    resistances: {'poison'},
    senses: 'Darkvision 30 ft; Passive Perception 13',
    fixedDamage: 1,
    attack: 'Bite +2, reach 5 ft., 1 piercing',
    trait: 'Poison resistance. Resolve burrowing and sight at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-badger',
      name: 'Badger Bite',
      attackModifier: 2,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Camel',
    armourClass: 10,
    speed: '50 ft.',
    strength: 15,
    dexterity: 8,
    constitution: 17,
    saveModifiers: {Ability.constitution: 5},
    senses: 'Darkvision 60 ft; Passive Perception 10',
    attack: 'Bite +4, reach 5 ft., 1d4 + 2 bludgeoning',
    combatAttack: Weapon(
      id: 'wild-shape-camel',
      name: 'Camel Bite',
      attackModifier: 4,
      damage: '1d4 + 2 bludgeoning',
      damageFormula: '1d4 + 2',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  // Full statistics reconstructed from SRD 5.2.1, pp. 363-364;
  // names/CR/AC/movement corroborated by the original APK selector.
  WildShapeForm(
    name: 'Vulture',
    armourClass: 10,
    speed: '10 ft., fly 50 ft.',
    strength: 7,
    dexterity: 10,
    constitution: 13,
    flies: true,
    packTactics: true,
    skillModifiers: {'perception': 3},
    senses: 'Passive Perception 13',
    attack: 'Beak +2, reach 5 ft., 1d4 piercing',
    trait:
        'Pack Tactics. Confirm an ally is within 5 feet of the target and is not Incapacitated before applying attack Advantage.',
    combatAttack: Weapon(
      id: 'wild-shape-vulture',
      name: 'Vulture Beak',
      attackModifier: 2,
      damage: '1d4 piercing',
      damageFormula: '1d4',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Weasel',
    armourClass: 13,
    speed: '30 ft., climb 30 ft.',
    strength: 3,
    dexterity: 16,
    constitution: 8,
    skillModifiers: {'acrobatics': 5, 'perception': 3, 'stealth': 5},
    senses: 'Darkvision 60 ft; Passive Perception 13',
    fixedDamage: 1,
    attack: 'Bite +5, reach 5 ft., 1 piercing',
    combatAttack: Weapon(
      id: 'wild-shape-weasel',
      name: 'Weasel Bite',
      attackModifier: 5,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Warhorse',
    chargeDamageFormula: '2d4',
    chargeTargetSize: 'Large',
    minimumDruidLevel: 4,
    armourClass: 11,
    speed: '60 ft.',
    strength: 18,
    dexterity: 12,
    constitution: 13,
    saveModifiers: {Ability.wisdom: 3},
    senses: 'Passive Perception 11',
    attack: 'Hooves +6, reach 5 ft., 2d4 + 4 bludgeoning',
    trait:
        'Charge. On a hit against a Large or smaller creature immediately after moving at least 20 feet straight toward it, add 2d4 Bludgeoning damage and the target is Prone. Confirm movement, hit and target eligibility at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-warhorse',
      name: 'Warhorse Hooves',
      attackModifier: 6,
      damage: '2d4 + 4 bludgeoning',
      damageFormula: '2d4 + 4',
      damageType: 'bludgeoning',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  // Directly retained from the original APK's synthetic Druid 8 Tiger export.
  // See recovery/BETA5-DRUID8-TIGER.md. Skills use SRD 5.2.1, p. 363.
  WildShapeForm(
    name: 'Tiger',
    onHitEffect:
        'On a hit, a Large or smaller target falls Prone. Resolve target eligibility at the table.',
    skillModifiers: {'perception': 3, 'stealth': 7},
    minimumDruidLevel: 8,
    nimbleEscape: true,
    armourClass: 13,
    speed: '40 ft.',
    strength: 17,
    dexterity: 16,
    constitution: 14,
    senses: 'Darkvision 60 ft; Passive Perception 13',
    attack: 'Rend +5, reach 5 ft., 2d6 + 3 slashing',
    trait:
        'Nimble Escape: Disengage or Hide as a Bonus Action. Rend can knock a Large or smaller target Prone; resolve target eligibility and the effect at the table.',
    combatAttack: Weapon(
      id: 'wild-shape-tiger',
      name: 'Tiger Rend',
      attackModifier: 5,
      damage: '2d6 + 3 slashing',
      damageFormula: '2d6 + 3',
      damageType: 'slashing',
      usesStrength: true,
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Owl',
    armourClass: 11,
    speed: '5 ft., fly 60 ft.',
    strength: 3,
    dexterity: 13,
    constitution: 8,
    skillModifiers: {'perception': 5, 'stealth': 5},
    flies: true,
    fixedDamage: 1,
    senses: 'Darkvision 120 feet',
    attack: 'Talons +3, reach 5 ft., 1 slashing',
    trait:
        'Flyby. Flying out of an enemy’s reach does not provoke an opportunity attack.',
    combatAttack: Weapon(
      id: 'wild-shape-owl',
      name: 'Owl Talons',
      attackModifier: 3,
      damage: '1 slashing',
      damageFormula: '1d1',
      damageType: 'slashing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Raven',
    armourClass: 12,
    speed: '10 ft., fly 50 ft.',
    strength: 2,
    dexterity: 14,
    constitution: 10,
    skillModifiers: {'perception': 3},
    flies: true,
    fixedDamage: 1,
    attack: 'Beak +4, reach 5 ft., 1 piercing',
    trait:
        'Mimicry. Copy simple sounds. A listener can identify the imitation with a DC 10 Wisdom (Insight) check.',
    combatAttack: Weapon(
      id: 'wild-shape-raven',
      name: 'Raven Beak',
      attackModifier: 4,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Cat',
    saveModifiers: {Ability.dexterity: 4},
    armourClass: 12,
    speed: '40 ft., climb 40 ft.',
    strength: 3,
    dexterity: 15,
    constitution: 10,
    skillModifiers: {'perception': 3, 'stealth': 4},
    fixedDamage: 1,
    attack: 'Scratch +4, reach 5 ft., 1 slashing',
    trait: 'Jumper. Use Dexterity to determine jump distance.',
    combatAttack: Weapon(
      id: 'wild-shape-cat',
      name: 'Cat Scratch',
      attackModifier: 4,
      damage: '1 slashing',
      damageFormula: '1d1',
      damageType: 'slashing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Eagle',
    armourClass: 12,
    speed: '10 ft., fly 60 ft.',
    strength: 6,
    dexterity: 15,
    constitution: 12,
    skillModifiers: {'perception': 6},
    flies: true,
    attack: 'Talons +4, reach 5 ft., 1d4 + 2 slashing',
    combatAttack: Weapon(
      id: 'wild-shape-eagle',
      name: 'Eagle Talons',
      attackModifier: 4,
      damage: '1d4 + 2 slashing',
      damageFormula: '1d4 + 2',
      damageType: 'slashing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Rat',
    senses: 'Darkvision 30 feet',
    fixedDamage: 1,
    skillModifiers: {'perception': 2},
    combatAttack: Weapon(
      id: 'wild-shape-rat',
      name: 'Rat Bite',
      attackModifier: 2,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
    armourClass: 10,
    speed: '20 ft., climb 20 ft.',
    strength: 2,
    dexterity: 11,
    constitution: 9,
    attack: 'Bite +2, reach 5 ft., 1 piercing',
    trait:
        'Agile. Leaving an enemy’s reach does not provoke an opportunity attack.',
  ),
  WildShapeForm(
    name: 'Riding Horse',
    combatAttack: Weapon(
      id: 'wild-shape-horse',
      name: 'Horse Hooves',
      attackModifier: 5,
      damage: '1d8 + 3 bludgeoning',
      damageFormula: '1d8 + 3',
      damageType: 'bludgeoning',
      range: '5 feet',
    ),
    armourClass: 11,
    speed: '60 ft.',
    strength: 16,
    dexterity: 13,
    constitution: 12,
    attack: 'Hooves +5, reach 5 ft., 1d8 + 3 bludgeoning',
  ),
  WildShapeForm(
    name: 'Spider',
    damageParts: [
      BeastDamagePart(damageType: 'piercing', fixedDamage: 1),
      BeastDamagePart(damageType: 'poison', formula: '1d4'),
    ],
    senses: 'Darkvision 30 feet',
    skillModifiers: {'stealth': 4},
    combatAttack: Weapon(
      id: 'wild-shape-spider',
      name: 'Spider Bite',
      attackModifier: 4,
      damage: '1 piercing plus 1d4 poison',
      damageFormula: '1d4 + 1',
      damageType: 'mixed piercing and poison',
      range: '5 feet',
    ),
    armourClass: 12,
    speed: '20 ft., climb 20 ft.',
    strength: 2,
    dexterity: 14,
    constitution: 8,
    attack: 'Bite +4, reach 5 ft., 1 piercing plus 1d4 poison',
    trait:
        'Spider Climb. Climb difficult surfaces and ceilings without a check.',
  ),
  WildShapeForm(
    name: 'Wolf',
    onHitEffect: 'On a hit, a Medium or smaller target falls Prone.',
    packTactics: true,
    senses: 'Darkvision 60 feet',
    skillModifiers: {'perception': 5, 'stealth': 4},
    combatAttack: Weapon(
      id: 'wild-shape-wolf',
      name: 'Wolf Bite',
      attackModifier: 4,
      damage: '1d6 + 2 piercing',
      damageFormula: '1d6 + 2',
      damageType: 'piercing',
      range: '5 feet',
      properties: [
        'Medium or smaller targets fall Prone on a hit',
        'Pack Tactics',
      ],
    ),
    armourClass: 12,
    speed: '40 ft.',
    strength: 14,
    dexterity: 15,
    constitution: 12,
    attack:
        'Bite +4, reach 5 ft., 1d6 + 2 piercing. Medium or smaller targets fall Prone.',
    trait:
        'Pack Tactics. Attack with advantage if a non-incapacitated ally is within 5 ft. of the target.',
  ),
  WildShapeForm(
    name: 'Crab',
    armourClass: 11,
    speed: '20 ft., swim 20 ft.',
    strength: 6,
    dexterity: 11,
    constitution: 12,
    skillModifiers: {'stealth': 2},
    fixedDamage: 1,
    senses: 'Blindsight 30 feet',
    attack: 'Claw +2, reach 5 ft., 1 bludgeoning',
    trait: 'Amphibious. Breathe both underwater and on land.',
    combatAttack: Weapon(
      id: 'wild-shape-crab',
      name: 'Crab Claw',
      attackModifier: 2,
      damage: '1 bludgeoning',
      damageFormula: '1d1',
      damageType: 'bludgeoning',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Lizard',
    armourClass: 10,
    speed: '20 ft., climb 20 ft.',
    strength: 2,
    dexterity: 11,
    constitution: 10,
    fixedDamage: 1,
    senses: 'Darkvision 30 feet',
    attack: 'Bite +2, reach 5 ft., 1 piercing',
    trait:
        'Spider Climb. Traverse difficult climbing surfaces and ceilings without a check.',
    combatAttack: Weapon(
      id: 'wild-shape-lizard',
      name: 'Lizard Bite',
      attackModifier: 2,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
  WildShapeForm(
    name: 'Bat',
    armourClass: 12,
    speed: '5 ft., fly 30 ft.',
    strength: 2,
    dexterity: 15,
    constitution: 8,
    flies: true,
    fixedDamage: 1,
    senses: 'Blindsight 60 feet',
    attack: 'Bite +4, reach 5 ft., 1 piercing',
    combatAttack: Weapon(
      id: 'wild-shape-bat',
      name: 'Bat Bite',
      attackModifier: 4,
      damage: '1 piercing',
      damageFormula: '1d1',
      damageType: 'piercing',
      range: '5 feet',
    ),
  ),
];

WildShapeForm? wildShapeFormNamed(String name) => suggestedWildShapeForms
    .where((form) => form.name.toLowerCase() == name.trim().toLowerCase())
    .firstOrNull;
