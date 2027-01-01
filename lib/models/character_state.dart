import 'ability.dart';
import 'character.dart';
import '../content/wild_shape_forms.dart';
import '../content/inventory_scroll_spells.dart';
import '../content/magic_item_spell_casting.dart';
import 'built_in_class.dart';
import 'epic_boon.dart';
import 'metamagic.dart';
import 'pact_weapon_bond.dart';
import 'spell.dart';
import 'spell_light.dart';

const gazeOfTwoMindsConditionPrefix = 'Gaze of Two Minds · ';
const wardingBondConditionPrefix = 'Warding Bond · ';
const etherealnessCondition = 'Etherealness';
const windWalkCondition = 'Wind Walk';
const windWalkCloudCondition = 'Wind Walk · Cloud';
const windWalkReturningCondition = 'Wind Walk · Reverting to normal';
const windWalkTransformingCondition = 'Wind Walk · Reverting to cloud';
const windWalkDescentCondition = 'Wind Walk · Safe descent';
const foresightCondition = 'Foresight';
const glibnessCondition = 'Glibness';
const nondetectionCondition = 'Nondetection';
const passwallCondition = 'Passwall';
const ropeTrickCondition = 'Rope Trick';
const magicCirclePrefix = 'Magic Circle · ';
const privateSanctumPrefix = 'Private Sanctum · ';
const forbiddancePrefix = 'Forbiddance · ';
const forcecagePrefix = 'Forcecage · ';
const hallowPrefix = 'Hallow · ';
const corpseConversationPrefix = 'Speak with Dead · ';
const boonPeerlessAimUsedCondition = 'Peerless Aim used';
const boonBlinkStepsReadyCondition = 'Blink Steps ready';
const boonNightSpiritShadowCondition = 'Night Spirit · Dim Light or Darkness';
const boonNightSpiritInvisibleCondition = 'Night Spirit · Invisible';
const potionHeroismCondition = 'Potion of Heroism';
const potionHeroismTemporaryHpCondition = 'Potion of Heroism · Temporary HP';
const potionResistancePrefix = 'Potion of Resistance · ';
const metalShellCondition = 'Armor of Invulnerability · Metal Shell';
const potionFlyingCondition = 'Potion of Flying';
const potionClimbingCondition = 'Potion of Climbing';
const potionSpeedCondition = 'Potion of Speed';
const potionInvisibilityCondition = 'Potion of Invisibility';
const potionInvulnerabilityCondition = 'Potion of Invulnerability';
const potionVitalityCondition = 'Potion of Vitality';
const potionWaterBreathingCondition = 'Potion of Water Breathing';
const potionGrowthCondition = 'Potion of Growth';
const potionDiminutionCondition = 'Potion of Diminution';
const potionGaseousCondition = 'Potion of Gaseous Form';
const potionGiantStrengthCondition = 'Potion of Giant Strength';
const potionClairvoyanceCondition = 'Potion of Clairvoyance';
const potionMindReadingCondition = 'Potion of Mind Reading';
const potionThoughtsReadThisTurn = 'Potion of Mind Reading · Read this turn';
const poisonPotionCondition = 'Potion of Poison · Poisoned';
const enemyDetectionWandCondition = 'Wand of Enemy Detection';
const ringInvisibilityCondition = 'Ring of Invisibility · Invisible';
const bootsSpeedCondition = 'Boots of Speed · Active';
const gemSeeingCondition = 'Gem of Seeing · Truesight';
const wingedBootsCondition = 'Winged Boots · Flying';
const broomLightLoadCondition = 'Broom of Flying · 50-ft. flight';
const broomHeavyLoadCondition = 'Broom of Flying · 30-ft. flight';
const batCloakFlightCondition = 'Cloak of the Bat · Flying';
const insectStaffCloudCondition = 'Staff of Swarming Insects · Insect Cloud';
const utilityPotionConditions = {
  potionFlyingCondition,
  potionClimbingCondition,
  potionSpeedCondition,
  potionInvisibilityCondition,
  potionInvulnerabilityCondition,
  potionVitalityCondition,
  potionWaterBreathingCondition,
  potionGrowthCondition,
  potionDiminutionCondition,
  potionGaseousCondition,
  potionGiantStrengthCondition,
  potionClairvoyanceCondition,
  potionMindReadingCondition,
};
const wandWonderShrinkCondition = 'Wand of Wonder · Reduced';
const corpseCooldownPrefix = 'Speak with Dead cooldown · ';
const permanentWardSuffix = ' · Permanent';
const telepathicBondCondition = 'Telepathic Bond';
const mindBlankCondition = 'Mind Blank';
const trueSeeingCondition = 'True Seeing';
const comprehendLanguagesCondition = 'Comprehend Languages';
const tonguesCondition = 'Tongues';
const speakWithAnimalsCondition = 'Speak with Animals';
const speakWithPlantsCondition = 'Speak with Plants';
const ragingCondition = 'Raging';
const recklessAttackCondition = 'Reckless Attack';
const dodgingCondition = 'Dodging';
const hasteLethargyCondition = 'Haste Lethargy';
const darkvisionSpellCondition = 'Darkvision';
const seeInvisibilityCondition = 'See Invisibility';
const featherFallCondition = 'Feather Fall';
const dashingCondition = 'Dashing';
const disengagingCondition = 'Disengaging';
const naturesSanctuaryCondition = 'Nature’s Sanctuary';
const freedomOfMovementCondition = 'Freedom of Movement';
const regenerateCondition = 'Regenerate';
const longstriderCondition = 'Longstrider';
const jumpSpellCondition = 'Jump';
const waterBreathingCondition = 'Water Breathing';
const waterWalkCondition = 'Water Walk';
const poisonProtectionCondition = 'Protection from Poison';
const mageArmorCondition = 'Mage Armor';
const mirrorImageCondition = 'Mirror Image';
const sanctuaryPrefix = 'Sanctuary · ';
const disguiseSelfPrefix = 'Disguise Self · ';
const blinkCondition = 'Blink';
const blinkRolledCondition = 'Blink · End-of-turn roll made';
const blinkEtherealCondition = 'Blink · Ethereal Plane';
const warmFireShieldCondition = 'Fire Shield · Warm';
const chillFireShieldCondition = 'Fire Shield · Chill';
const produceFlameCondition = 'Produce Flame';
const shillelaghCondition = 'Shillelagh';
const magicWeaponCondition = 'Magic Weapon';

typedef ShillelaghWeapon = ({String weaponId, Ability ability});
typedef MagicWeaponBonus = ({String weaponId, int bonus});
typedef SearingSmiteEffect = ({
  String target,
  int dice,
  int? dc,
  int turns,
  bool pendingSave,
});
const shieldSpellCondition = 'Shield spell';
const barkskinCondition = 'Barkskin';
const divineSenseCondition = 'Divine Sense';
const sacredWeaponCondition = 'Sacred Weapon';
const smiteOfProtectionCondition = 'Smite of Protection';
const holyNimbusCondition = 'Holy Nimbus';
const deathWardCondition = 'Death Ward';
const resistanceCantripUsedCondition = 'Resistance · Used this turn';
const steadyAimCondition = 'Steady Aim';
const superiorDefenseCondition = 'Superior Defense';
const innateSorceryCondition = 'Innate Sorcery';
const dragonWingsCondition = 'Dragon Wings';
const dragonCompanionCondition = 'Dragon Companion';
const stonecunningCondition = 'Stonecunning';
const draconicFlightCondition = 'Draconic Flight';
const largeFormCondition = 'Large Form';
const naturesVeilCondition = 'Nature’s Veil · Invisible';
const hunterMultiattackDefensePrefix = 'Multiattack Defense · ';
const hunterSuperiorDefensePrefix = 'Superior Hunter’s Defense · ';

enum IncomingDamageType {
  other('Other or unspecified'),
  bludgeoning('Bludgeoning'),
  piercing('Piercing'),
  slashing('Slashing'),
  fire('Fire'),
  cold('Cold'),
  lightning('Lightning'),
  poison('Poison'),
  acid('Acid'),
  force('Force'),
  necrotic('Necrotic'),
  psychic('Psychic'),
  radiant('Radiant'),
  thunder('Thunder');

  const IncomingDamageType(this.label);
  final String label;
}

enum DruidLand {
  arid('Arid', IncomingDamageType.fire),
  polar('Polar', IncomingDamageType.cold),
  temperate('Temperate', IncomingDamageType.lightning),
  tropical('Tropical', IncomingDamageType.poison);

  const DruidLand(this.label, this.resistance);
  final String label;
  final IncomingDamageType resistance;

  List<String> spellsAt(int level) {
    final names = switch (this) {
      arid => [
        'Blur',
        'Burning Hands',
        'Fire Bolt',
        'Fireball',
        'Blight',
        'Wall of Stone',
      ],
      polar => [
        'Fog Cloud',
        'Hold Person',
        'Ray of Frost',
        'Sleet Storm',
        'Ice Storm',
        'Cone of Cold',
      ],
      temperate => [
        'Misty Step',
        'Shocking Grasp',
        'Sleep',
        'Lightning Bolt',
        'Freedom of Movement',
        'Tree Stride',
      ],
      tropical => [
        'Acid Splash',
        'Ray of Sickness',
        'Web',
        'Stinking Cloud',
        'Polymorph',
        'Insect Plague',
      ],
    };
    return level < 3
        ? const []
        : names.take(3 + ((level - 3) ~/ 2).clamp(0, 3)).toList();
  }
}

class CharacterState {
  final int currentHp;
  final int maxHp;
  final Map<int, int> aidTurns;
  final Map<int, int> feastTurns;
  final bool feastPending;
  final bool prayerHealingReceived;
  final List<SpellLight> spellLights;
  int get aidBonus => aidTurns.keys.fold(
    0,
    (maximum, bonus) => bonus > maximum ? bonus : maximum,
  );
  int get feastBonus => feastTurns.keys.fold(
    0,
    (maximum, bonus) => bonus > maximum ? bonus : maximum,
  );
  int get maximumHpBonus => aidBonus + feastBonus;
  int get baseMaxHp => maxHp - maximumHpBonus;
  final int temporaryHp;
  final bool mageArmorShieldWielded;
  final int mirrorImageDuplicates;

  int get activeMirrorImageDuplicates =>
      hasTimedCondition(mirrorImageCondition) ? mirrorImageDuplicates : 0;
  final int exhaustionLevel;
  final int divineInterventionRestsRemaining;
  final int healerKitUsesRemaining;
  int get exhaustionPenalty => 2 * exhaustionLevel;
  int get exhaustionSpeedReduction => 5 * exhaustionLevel;
  final String? wildShapeForm;
  final int? wildShapeTurnsRemaining;
  final String? wildCompanion;
  final bool naturalRecoveryUsed;
  final bool memorizeSpellAvailable;
  final bool hunterPreyChoiceAvailable;
  final bool hunterDefenseChoiceAvailable;
  final int druidicWarriorReplacementsRemaining;
  bool get druidicWarriorReplacementAvailable =>
      druidicWarriorReplacementsRemaining > 0;
  final IncomingDamageType? fiendishResistance;
  final bool fiendishResilienceAvailable;
  final String? dragonCompanionSpellId;
  final bool naturalRecoveryCastUsed;
  final DruidLand? druidLand;
  final int armourClass;
  final int initiativeModifier;
  final int legacyHitDiceSpent;
  final Map<int, int> hitDiceSpentBySize;

  int get hitDiceSpent => hitDiceSpentBySize.values.fold(
    legacyHitDiceSpent,
    (total, count) => total + count,
  );
  final bool persistentRageRecoveryUsed;
  final int relentlessRageAttempts;
  final int rageTurnsElapsed;
  final String? concentrationSpellId;
  final bool antimagicFieldConcentration;
  final Map<String, String> spellSummons;
  final Map<String, String> spellDamageTypes;
  final Map<String, SpellSaveEffect> spellSaveEffects;
  final int? concentrationSlotLevel;
  final int? delayedBlastDice;
  final int? hideStealthDc;
  final bool etherealReturnPending;
  final bool windWalkDescentPending;
  final bool hideCoverPending;
  final String? hiddenAttackKey;
  final int? hiddenAttackDc;
  final String? concentrationTarget;
  final IncomingDamageType? concentrationDamageType;
  final bool concentrationFromScroll;
  final bool flameBladeReleased;
  final String? producedFlameSpellId;
  final ShillelaghWeapon? shillelaghWeapon;
  final MagicWeaponBonus? magicWeapon;
  final List<SearingSmiteEffect> searingSmites;
  final Set<String> concentrationAffectedTargets;
  final Set<String> potionSizeWeaponIds;
  final int? giantStrengthPotionScore;
  final String? potionClairvoyanceLocation;
  final String? potionClairvoyanceSense;
  final String? potionThoughtsTarget;
  final int longevityPotionUses;
  final int bootsSpeedTurnsAvailable;
  final Set<String> sleepingTargets;
  final int? concentrationTurnsRemaining;
  final bool extendedConcentration;
  final int deathSaveSuccesses;
  final int deathSaveFailures;
  final Set<String> activeConditions;
  final String? sacredWeaponId;
  final Set<String> giftOfTheProtectorsNames;
  final PactWeaponBond? pactWeaponBond;
  final Map<String, int> conditionTurns;
  final Set<String> pinnedActionKeys;
  final Map<String, int> resourceValues;

  const CharacterState({
    required this.currentHp,
    required this.maxHp,
    this.aidTurns = const {},
    this.feastTurns = const {},
    this.feastPending = false,
    this.prayerHealingReceived = false,
    this.spellLights = const [],
    required this.temporaryHp,
    this.mageArmorShieldWielded = false,
    this.mirrorImageDuplicates = 0,
    this.exhaustionLevel = 0,
    this.divineInterventionRestsRemaining = 0,
    this.healerKitUsesRemaining = 10,
    this.wildShapeForm,
    this.wildShapeTurnsRemaining,
    this.wildCompanion,
    this.naturalRecoveryUsed = false,
    this.memorizeSpellAvailable = false,
    this.hunterPreyChoiceAvailable = false,
    this.hunterDefenseChoiceAvailable = false,
    bool druidicWarriorReplacementAvailable = false,
    int? druidicWarriorReplacementsRemaining,
    this.fiendishResistance,
    this.fiendishResilienceAvailable = false,
    this.dragonCompanionSpellId,
    this.naturalRecoveryCastUsed = false,
    this.druidLand,
    required this.armourClass,
    required this.initiativeModifier,
    int hitDiceSpent = 0,
    this.hitDiceSpentBySize = const {},
    this.persistentRageRecoveryUsed = false,
    this.relentlessRageAttempts = 0,
    this.rageTurnsElapsed = 0,
    this.concentrationSpellId,
    this.antimagicFieldConcentration = false,
    this.spellSummons = const {},
    this.spellDamageTypes = const {},
    this.spellSaveEffects = const {},
    this.concentrationSlotLevel,
    this.delayedBlastDice,
    this.hideStealthDc,
    this.etherealReturnPending = false,
    this.windWalkDescentPending = false,
    this.hideCoverPending = false,
    this.hiddenAttackKey,
    this.hiddenAttackDc,
    this.concentrationTarget,
    this.concentrationDamageType,
    this.concentrationFromScroll = false,
    this.flameBladeReleased = false,
    this.producedFlameSpellId,
    this.shillelaghWeapon,
    this.magicWeapon,
    this.searingSmites = const [],
    this.concentrationAffectedTargets = const {},
    this.potionSizeWeaponIds = const {},
    this.giantStrengthPotionScore,
    this.potionClairvoyanceLocation,
    this.potionClairvoyanceSense,
    this.potionThoughtsTarget,
    this.longevityPotionUses = 0,
    this.bootsSpeedTurnsAvailable = 100,
    this.sleepingTargets = const {},
    this.concentrationTurnsRemaining,
    this.extendedConcentration = false,
    required this.deathSaveSuccesses,
    required this.deathSaveFailures,
    required this.activeConditions,
    this.sacredWeaponId,
    this.giftOfTheProtectorsNames = const {},
    this.pactWeaponBond,
    this.conditionTurns = const {},
    required this.pinnedActionKeys,
    required this.resourceValues,
  }) : druidicWarriorReplacementsRemaining =
           druidicWarriorReplacementsRemaining ??
           (druidicWarriorReplacementAvailable ? 1 : 0),
       assert(
         druidicWarriorReplacementsRemaining == null ||
             (druidicWarriorReplacementsRemaining >= 0 &&
                 druidicWarriorReplacementsRemaining <= 19),
       ),
       assert(exhaustionLevel >= 0 && exhaustionLevel <= 6),
       assert(
         divineInterventionRestsRemaining >= 0 &&
             divineInterventionRestsRemaining <= 8,
       ),
       legacyHitDiceSpent = hitDiceSpent;

  factory CharacterState.fromCharacter(Character character) {
    return CharacterState(
      currentHp: character.currentHp,
      maxHp: character.maxHp,
      temporaryHp: 0,
      fiendishResilienceAvailable: character.hasFiendishResilience,
      armourClass: character.armourClass,
      initiativeModifier: character.initiativeModifier,
      deathSaveSuccesses: 0,
      deathSaveFailures: 0,
      activeConditions: const {},
      pinnedActionKeys: {...character.initiallyPinnedActionKeys},
      resourceValues: {
        for (final resource in character.resources)
          resource.id: resource.initialValue,
      },
    );
  }

  Map<String, Object> toJson() {
    return {
      'currentHp': currentHp,
      'maxHp': maxHp,
      if (spellLights.isNotEmpty)
        'spellLights': spellLights.map((light) => light.toJson()).toList(),
      if (aidTurns.isNotEmpty)
        'aidTurns': {
          for (final entry in aidTurns.entries) '${entry.key}': entry.value,
        },
      if (feastTurns.isNotEmpty)
        'feastTurns': {
          for (final entry in feastTurns.entries) '${entry.key}': entry.value,
        },
      if (feastPending) 'feastPending': true,
      if (prayerHealingReceived) 'prayerHealingReceived': true,
      'temporaryHp': temporaryHp,
      if (mageArmorShieldWielded) 'mageArmorShieldWielded': true,
      if (activeMirrorImageDuplicates > 0)
        'mirrorImageDuplicates': activeMirrorImageDuplicates,
      if (exhaustionLevel > 0) 'exhaustionLevel': exhaustionLevel,
      if (divineInterventionRestsRemaining > 0)
        'divineInterventionRestsRemaining': divineInterventionRestsRemaining,
      'fiendishResistance': ?fiendishResistance?.name,
      if (fiendishResilienceAvailable) 'fiendishResilienceAvailable': true,
      'dragonCompanionSpellId': ?dragonCompanionSpellId,
      'wildShapeForm': ?wildShapeForm,
      'wildShapeTurnsRemaining': ?wildShapeTurnsRemaining,
      'wildCompanion': ?wildCompanion,
      if (naturalRecoveryUsed) 'naturalRecoveryUsed': true,
      if (memorizeSpellAvailable) 'memorizeSpellAvailable': true,
      if (hunterPreyChoiceAvailable) 'hunterPreyChoiceAvailable': true,
      if (hunterDefenseChoiceAvailable) 'hunterDefenseChoiceAvailable': true,
      if (druidicWarriorReplacementAvailable)
        'druidicWarriorReplacementAvailable': true,
      if (druidicWarriorReplacementsRemaining > 0)
        'druidicWarriorReplacementsRemaining':
            druidicWarriorReplacementsRemaining,
      if (naturalRecoveryCastUsed) 'naturalRecoveryCastUsed': true,
      'druidLand': ?druidLand?.name,
      'armourClass': armourClass,
      if (healerKitUsesRemaining != 10)
        'healerKitUsesRemaining': healerKitUsesRemaining,
      'initiativeModifier': initiativeModifier,
      if (legacyHitDiceSpent > 0) 'hitDiceSpent': legacyHitDiceSpent,
      if (hitDiceSpentBySize.isNotEmpty)
        'hitDiceSpentBySize': hitDiceSpentBySize.map(
          (size, count) => MapEntry('$size', count),
        ),
      if (persistentRageRecoveryUsed) 'persistentRageRecoveryUsed': true,
      if (isRaging && rageTurnsElapsed > 0)
        'rageTurnsElapsed': rageTurnsElapsed,
      if (relentlessRageAttempts > 0)
        'relentlessRageAttempts': relentlessRageAttempts,
      'concentrationSpellId': ?concentrationSpellId,
      if (concentrationSpellId != null && antimagicFieldConcentration)
        'antimagicFieldConcentration': true,
      if (concentrationSpellId != null && extendedConcentration)
        'extendedConcentration': true,
      if (spellSummons.isNotEmpty) 'spellSummons': spellSummons,
      if (spellDamageTypes.isNotEmpty) 'spellDamageTypes': spellDamageTypes,
      if (spellSaveEffects.isNotEmpty)
        'spellSaveEffects': spellSaveEffects.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
      'concentrationSlotLevel': ?concentrationSlotLevel,
      'delayedBlastDice': ?delayedBlastDice,
      'hideStealthDc': ?hideStealthDc,
      if (etherealReturnPending) 'etherealReturnPending': true,
      if (windWalkDescentPending) 'windWalkDescentPending': true,
      if (hideStealthDc != null && hideCoverPending) 'hideCoverPending': true,
      'hiddenAttackKey': ?hiddenAttackKey,
      'hiddenAttackDc': ?hiddenAttackDc,
      'concentrationTarget': ?concentrationTarget,
      'concentrationDamageType': ?concentrationDamageType?.name,
      if (concentrationFromScroll) 'concentrationFromScroll': true,
      if (flameBladeReleased) 'flameBladeReleased': true,
      if (hasTimedCondition(produceFlameCondition))
        'producedFlameSpellId': ?producedFlameSpellId,
      if (searingSmites.isNotEmpty)
        'searingSmites': [
          for (final effect in searingSmites)
            {
              'target': effect.target,
              'dice': effect.dice,
              'dc': ?effect.dc,
              'turns': effect.turns,
              if (effect.pendingSave) 'pendingSave': true,
            },
        ],
      if (magicWeapon case final weapon?
          when hasTimedCondition(magicWeaponCondition))
        'magicWeapon': {'weaponId': weapon.weaponId, 'bonus': weapon.bonus},
      if (shillelaghWeapon case final weapon?
          when hasTimedCondition(shillelaghCondition))
        'shillelaghWeapon': {
          'weaponId': weapon.weaponId,
          'ability': weapon.ability.name,
        },
      if (concentrationAffectedTargets.isNotEmpty)
        'concentrationAffectedTargets': concentrationAffectedTargets.toList(),
      if (potionSizeWeaponIds.isNotEmpty)
        'potionSizeWeaponIds': potionSizeWeaponIds.toList(),
      'giantStrengthPotionScore': ?giantStrengthPotionScore,
      'potionClairvoyanceLocation': ?potionClairvoyanceLocation,
      'potionClairvoyanceSense': ?potionClairvoyanceSense,
      'potionThoughtsTarget': ?potionThoughtsTarget,
      if (longevityPotionUses > 0) 'longevityPotionUses': longevityPotionUses,
      if (bootsSpeedTurnsAvailable != 100)
        'bootsSpeedTurnsAvailable': bootsSpeedTurnsAvailable,
      if (sleepingTargets.isNotEmpty)
        'sleepingTargets': sleepingTargets.toList(),
      'concentrationTurnsRemaining': ?concentrationTurnsRemaining,
      'deathSaveSuccesses': deathSaveSuccesses,
      'deathSaveFailures': deathSaveFailures,
      'activeConditions': activeConditions.toList()..sort(),
      'sacredWeaponId': ?sacredWeaponId,
      'pactWeaponBond': ?pactWeaponBond?.toJson(),
      if (giftOfTheProtectorsNames.isNotEmpty)
        'giftOfTheProtectorsNames': giftOfTheProtectorsNames.toList(),
      if (conditionTurns.isNotEmpty) 'conditionTurns': conditionTurns,
      'pinnedActionKeys': pinnedActionKeys.toList()..sort(),
      'resourceValues': resourceValues,
    };
  }

  factory CharacterState.fromJson(Map<String, Object?> json) {
    Set<String> stringSet(String key) {
      return (json[key] as List<Object?>).cast<String>().toSet();
    }

    Set<String> readConcentrationTargets(Object? raw) =>
        raw is List<Object?> && json['concentrationSpellId'] != null
        ? Set.unmodifiable(
            raw
                .whereType<String>()
                .map((name) => name.trim())
                .where((name) => name.isNotEmpty && name.length <= 60),
          )
        : const {};
    final affected = readConcentrationTargets(
      json['concentrationAffectedTargets'] ?? json['heldTargets'],
    );
    final savedLights = json['spellLights'];
    final lights = <String, SpellLight>{};
    if (savedLights is List) {
      for (final value in savedLights) {
        final light = SpellLight.fromJson(value);
        if (light == null) continue;
        if (light.kind == SpellLightKind.light) {
          lights.removeWhere(
            (_, previous) => previous.kind == SpellLightKind.light,
          );
        }
        lights[light.key] = light;
      }
    }
    final savedAid = json['aidTurns'];
    final aid = <int, int>{};
    if (savedAid is Map) {
      for (final entry in savedAid.entries) {
        final bonus = int.tryParse(entry.key.toString());
        final turns = entry.value;
        if (bonus != null &&
            bonus >= 5 &&
            bonus <= 40 &&
            bonus % 5 == 0 &&
            bonus < (json['maxHp'] as int) &&
            turns is int &&
            turns > 0 &&
            turns <= 9600) {
          aid[bonus] = turns;
        }
      }
    }
    final feast = <int, int>{};
    final aidMaximum = aid.keys.fold(
      0,
      (maximum, bonus) => bonus > maximum ? bonus : maximum,
    );
    final savedFeast = json['feastTurns'];
    if (savedFeast is Map) {
      for (final entry in savedFeast.entries) {
        final bonus = int.tryParse(entry.key.toString());
        final turns = entry.value;
        if (bonus != null &&
            bonus >= 2 &&
            bonus <= 20 &&
            bonus + aidMaximum < (json['maxHp'] as int) &&
            turns is int &&
            turns > 0 &&
            turns <= 14400) {
          feast[bonus] = turns;
        }
      }
    }
    return CharacterState(
      currentHp: json['currentHp'] as int,
      maxHp: json['maxHp'] as int,
      aidTurns: Map.unmodifiable(aid),
      feastTurns: Map.unmodifiable(feast),
      feastPending: json['feastPending'] == true,
      prayerHealingReceived: json['prayerHealingReceived'] == true,
      spellLights: List.unmodifiable(lights.values),
      temporaryHp: json['temporaryHp'] as int,
      mageArmorShieldWielded: json['mageArmorShieldWielded'] == true,
      mirrorImageDuplicates: switch (json['mirrorImageDuplicates']) {
        final int value => value.clamp(0, 3),
        _ => 0,
      },
      exhaustionLevel: (json['exhaustionLevel'] as int? ?? 0).clamp(0, 6),
      divineInterventionRestsRemaining:
          (json['divineInterventionRestsRemaining'] as int? ?? 0).clamp(0, 8),
      fiendishResistance: IncomingDamageType.values
          .where(
            (type) =>
                type.name == json['fiendishResistance'] &&
                type != IncomingDamageType.force &&
                type != IncomingDamageType.other,
          )
          .firstOrNull,
      fiendishResilienceAvailable:
          json['fiendishResilienceAvailable'] as bool? ?? false,
      dragonCompanionSpellId: json['dragonCompanionSpellId'] as String?,
      wildShapeForm: json['wildShapeForm'] as String?,
      wildShapeTurnsRemaining: json['wildShapeTurnsRemaining'] as int?,
      wildCompanion: json['wildCompanion'] as String?,
      naturalRecoveryUsed: json['naturalRecoveryUsed'] as bool? ?? false,
      memorizeSpellAvailable: json['memorizeSpellAvailable'] as bool? ?? false,
      hunterPreyChoiceAvailable:
          json['hunterPreyChoiceAvailable'] as bool? ?? false,
      hunterDefenseChoiceAvailable:
          json['hunterDefenseChoiceAvailable'] as bool? ?? false,
      druidicWarriorReplacementAvailable:
          json['druidicWarriorReplacementAvailable'] as bool? ?? false,
      druidicWarriorReplacementsRemaining:
          (json['druidicWarriorReplacementsRemaining'] as int?)?.clamp(0, 19),
      naturalRecoveryCastUsed:
          json['naturalRecoveryCastUsed'] as bool? ?? false,
      druidLand: DruidLand.values
          .where((land) => land.name == json['druidLand'])
          .firstOrNull,
      armourClass: json['armourClass'] as int,
      healerKitUsesRemaining: ((json['healerKitUsesRemaining'] as int?) ?? 10)
          .clamp(1, 10),
      initiativeModifier: json['initiativeModifier'] as int,
      hitDiceSpent: json['hitDiceSpent'] as int? ?? 0,
      hitDiceSpentBySize:
          (json['hitDiceSpentBySize'] as Map<String, Object?>?)?.map(
            (size, count) => MapEntry(int.parse(size), count as int),
          ) ??
          const {},
      persistentRageRecoveryUsed:
          json['persistentRageRecoveryUsed'] as bool? ?? false,
      relentlessRageAttempts: json['relentlessRageAttempts'] as int? ?? 0,
      rageTurnsElapsed: ((json['rageTurnsElapsed'] as int?) ?? 0).clamp(0, 100),
      concentrationSpellId: json['concentrationSpellId'] as String?,
      antimagicFieldConcentration:
          json['concentrationSpellId'] != null &&
          json['antimagicFieldConcentration'] == true,
      spellSaveEffects: {
        for (final entry
            in (json['spellSaveEffects'] as Map<String, Object?>? ?? const {})
                .entries)
          entry.key: ?SpellSaveEffect.fromJson(entry.value),
      },
      spellDamageTypes: {
        for (final entry
            in (json['spellDamageTypes'] as Map<String, Object?>? ?? const {})
                .entries)
          entry.key: ?Metamagic.transmutedType(
            entry.value is String ? entry.value as String : null,
          ),
      },
      extendedConcentration:
          json['concentrationSpellId'] != null &&
          (json['extendedConcentration'] as bool? ?? false),
      spellSummons:
          (json['spellSummons'] as Map<String, Object?>?)
              ?.cast<String, String>() ??
          const {},
      concentrationSlotLevel: json['concentrationSlotLevel'] as int?,
      delayedBlastDice: json['concentrationSpellId'] != null
          ? (json['delayedBlastDice'] as int?)?.clamp(12, 34)
          : null,
      etherealReturnPending: json['etherealReturnPending'] == true,
      windWalkDescentPending: json['windWalkDescentPending'] == true,
      hideStealthDc: (json['hideStealthDc'] as int? ?? 0) >= 15
          ? json['hideStealthDc'] as int
          : null,
      hideCoverPending:
          (json['hideStealthDc'] as int? ?? 0) >= 15 &&
          json['hideCoverPending'] == true,
      hiddenAttackKey: json['hiddenAttackKey'] as String?,
      hiddenAttackDc: (json['hiddenAttackDc'] as int? ?? 0) >= 15
          ? json['hiddenAttackDc'] as int
          : null,
      concentrationFromScroll: json['concentrationFromScroll'] == true,
      searingSmites: switch (json['searingSmites']) {
        final List<Object?> values => [
          for (final value in values.whereType<Map<Object?, Object?>>())
            if (value
                case {
                  'target': final String target,
                  'dice': final int dice,
                  'turns': final int turns,
                }
                when target.trim().isNotEmpty &&
                    target.length <= 60 &&
                    dice >= 1 &&
                    dice <= 9 &&
                    turns >= 1 &&
                    turns <= 20)
              (
                target: target.trim(),
                dice: dice,
                dc: value['dc'] is int ? value['dc'] as int : null,
                turns: turns,
                pendingSave: value['pendingSave'] == true,
              ),
        ],
        _ => const [],
      },
      magicWeapon: switch (json['magicWeapon']) {
        {'weaponId': final String id, 'bonus': final int bonus}
            when id.isNotEmpty && bonus >= 1 && bonus <= 3 =>
          (weaponId: id, bonus: bonus),
        _ => null,
      },
      shillelaghWeapon: switch (json['shillelaghWeapon']) {
        {'weaponId': final String id, 'ability': final String ability}
            when id.isNotEmpty &&
                Ability.values.any((value) => value.name == ability) =>
          (weaponId: id, ability: Ability.values.byName(ability)),
        _ => null,
      },
      producedFlameSpellId: json['producedFlameSpellId'] is String
          ? json['producedFlameSpellId'] as String
          : null,
      flameBladeReleased:
          json['concentrationSpellId'] != null &&
          json['flameBladeReleased'] == true,
      concentrationAffectedTargets: affected,
      potionSizeWeaponIds:
          (json['potionSizeWeaponIds'] as List?)?.whereType<String>().toSet() ??
          const {},
      giantStrengthPotionScore:
          const {21, 23, 25, 27, 29}.contains(json['giantStrengthPotionScore'])
          ? json['giantStrengthPotionScore'] as int
          : null,
      potionClairvoyanceLocation: json['potionClairvoyanceLocation'] as String?,
      potionClairvoyanceSense: json['potionClairvoyanceSense'] as String?,
      potionThoughtsTarget: json['potionThoughtsTarget'] as String?,
      longevityPotionUses: (json['longevityPotionUses'] as int? ?? 0).clamp(
        0,
        999999,
      ),
      bootsSpeedTurnsAvailable:
          (json['bootsSpeedTurnsAvailable'] as int? ?? 100).clamp(0, 100),
      sleepingTargets: Set.unmodifiable(
        readConcentrationTargets(
          json['sleepingTargets'],
        ).intersection(affected),
      ),
      concentrationTarget: json['concentrationTarget'] as String?,
      concentrationDamageType: switch (json['concentrationDamageType']) {
        'radiant' => IncomingDamageType.radiant,
        'necrotic' => IncomingDamageType.necrotic,
        'lightning' => IncomingDamageType.lightning,
        'thunder' => IncomingDamageType.thunder,
        'fire' => IncomingDamageType.fire,
        'cold' => IncomingDamageType.cold,
        _ => null,
      },
      concentrationTurnsRemaining: json['concentrationTurnsRemaining'] as int?,
      deathSaveSuccesses: json['deathSaveSuccesses'] as int,
      deathSaveFailures: json['deathSaveFailures'] as int,
      activeConditions: stringSet('activeConditions'),
      sacredWeaponId: json['sacredWeaponId'] as String?,
      pactWeaponBond: PactWeaponBond.tryFromJson(json['pactWeaponBond']),
      giftOfTheProtectorsNames: switch (json['giftOfTheProtectorsNames']) {
        final List<Object?> entries => entries.whereType<String>().toSet(),
        _ => const {},
      },
      conditionTurns:
          ((json['conditionTurns'] as Map<String, Object?>?) ??
                  const <String, Object?>{})
              .cast<String, int>(),
      pinnedActionKeys: stringSet('pinnedActionKeys'),
      resourceValues: {
        ...(json['resourceValues'] as Map<String, Object?>).map(
          (key, value) => MapEntry(key, value as int),
        ),
        if ((json['divineInterventionRestsRemaining'] as int? ?? 0) > 0)
          divineInterventionResourceId: 0,
      },
    );
  }

  CharacterState takeDamage(int damage, {bool critical = false}) {
    if (damage <= 0) return this;
    final absorbed = damage.clamp(0, temporaryHp).toInt();
    final remaining = damage - absorbed;
    final warded =
        currentHp > 0 &&
        remaining >= currentHp &&
        activeConditions.contains(deathWardCondition);
    final failedSave = currentHp == 0 && remaining > 0 && deathSaveFailures < 3;
    return copyWith(
      temporaryHp: temporaryHp - absorbed,
      clearConcentration: !warded && currentHp <= remaining,
      currentHp: warded ? 1 : (currentHp - remaining).clamp(0, maxHp).toInt(),
      activeConditions: warded
          ? ({...activeConditions}..remove(deathWardCondition))
          : null,
      conditionTurns: warded
          ? ({...conditionTurns}..remove(deathWardCondition))
          : null,
      deathSaveSuccesses: failedSave && deathSaveSuccesses == 3
          ? 0
          : deathSaveSuccesses,
      deathSaveFailures: failedSave
          ? (deathSaveFailures + (critical ? 2 : 1)).clamp(0, 3).toInt()
          : deathSaveFailures,
    );
  }

  IncomingDamageType? landResistanceFor(Character character) =>
      character.subclasses['Druid'] == 'Circle of the Land' &&
          character.levelInClass('Druid') >= 10
      ? druidLand?.resistance
      : null;

  CharacterState normalizeWildShape(Character character) {
    final form = wildShapeFormNamed(wildShapeForm ?? '');
    if (wildShapeForm != null &&
        (!canConcentrate ||
            (wildShapeTurnsRemaining != null &&
                wildShapeTurnsRemaining! <= 0) ||
            (form != null &&
                !wildShapeFormAvailableAt(
                  form,
                  character.levelInClass('Druid'),
                )))) {
      return copyWith(clearWildShape: true);
    }
    return this;
  }

  Set<IncomingDamageType> beastResistancesFor(Character character) {
    final form = wildShapeFormNamed(wildShapeForm ?? '');
    if (form == null ||
        !canConcentrate ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid')) ||
        (wildShapeTurnsRemaining != null && wildShapeTurnsRemaining! <= 0)) {
      return {};
    }
    return {
      for (final type in IncomingDamageType.values)
        if (form.resistances.contains(type.name)) type,
    };
  }

  static const resistanceCantripTypes = {
    IncomingDamageType.acid,
    IncomingDamageType.bludgeoning,
    IncomingDamageType.cold,
    IncomingDamageType.fire,
    IncomingDamageType.lightning,
    IncomingDamageType.necrotic,
    IncomingDamageType.piercing,
    IncomingDamageType.poison,
    IncomingDamageType.radiant,
    IncomingDamageType.slashing,
    IncomingDamageType.thunder,
  };

  static const protectedEnergyTypes = {
    IncomingDamageType.acid,
    IncomingDamageType.cold,
    IncomingDamageType.fire,
    IncomingDamageType.lightning,
    IncomingDamageType.thunder,
  };

  static const enhanceableAbilities = {
    Ability.strength,
    Ability.dexterity,
    Ability.intelligence,
    Ability.wisdom,
    Ability.charisma,
  };

  Spell? activeConcentrationSpellFor(Character character) =>
      character.spells
          .where((spell) => spell.id == concentrationSpellId)
          .firstOrNull ??
      scrollReferenceSpellById(character, concentrationSpellId) ??
      magicItemReferenceSpellById(concentrationSpellId);

  bool hasSelfInvisibilityFor(Character character) =>
      canConcentrate &&
      (concentrationTarget == 'Self' ||
          concentrationTarget == 'Self and others') &&
      (activeConcentrationSpellFor(character)?.isInvisibility == true ||
          activeConcentrationSpellFor(character)?.isGreaterInvisibility ==
              true ||
          activeConcentrationSpellFor(character)?.isMislead == true);

  Ability? enhancedAbilityFor(Character character) {
    if (!canConcentrate ||
        isRaging ||
        activeConcentrationSpellFor(character)?.isEnhanceAbility != true) {
      return null;
    }
    return enhanceableAbilities
        .where((ability) => concentrationTarget == 'Self · ${ability.label}')
        .firstOrNull;
  }

  IncomingDamageType? resistanceCantripTypeFor(Character character) =>
      canConcentrate &&
          !isRaging &&
          activeConcentrationSpellFor(character)?.isResistanceCantrip == true
      ? resistanceCantripTypes
            .where((type) => concentrationTarget == 'Self · ${type.label}')
            .firstOrNull
      : null;

  bool hasSelfResilientSphereFor(Character character) =>
      canConcentrate &&
      concentrationTarget == 'Self' &&
      activeConcentrationSpellFor(character)?.isResilientSphere == true;

  bool hasSelfGaseousFormFor(Character character) =>
      hasEffectiveTimedSpellCondition(potionGaseousCondition) ||
      (concentrationTarget == 'Self' &&
          canConcentrate &&
          activeConcentrationSpellFor(character)?.isGaseousForm == true);

  Set<IncomingDamageType> concentrationResistancesFor(Character character) {
    if (!canConcentrate || isRaging) return {};
    final spell = activeConcentrationSpellFor(character);
    if (spell?.isAuraOfLife == true) return {IncomingDamageType.necrotic};
    if (concentrationTarget == null) return {};
    if (concentrationTarget == 'Self' &&
        (spell?.isStoneskin == true || spell?.isGaseousForm == true)) {
      return const {
        IncomingDamageType.bludgeoning,
        IncomingDamageType.piercing,
        IncomingDamageType.slashing,
      };
    }
    return {
      if (spell?.isProtectionFromEnergy == true)
        for (final type in protectedEnergyTypes)
          if (concentrationTarget == 'Self · ${type.label}') type,
    };
  }

  bool hasNightSpiritFor(Character character) =>
      character.level >= 19 && character.epicBoon == EpicBoon.nightSpirit;

  bool hasNightSpiritShadowFor(Character character) =>
      hasNightSpiritFor(character) &&
      activeConditions.contains(boonNightSpiritShadowCondition);

  bool hasNightSpiritInvisibilityFor(Character character) =>
      hasNightSpiritFor(character) &&
      activeConditions.contains(boonNightSpiritInvisibleCondition);

  Set<IncomingDamageType> classResistancesFor(Character character) => {
    ...beastResistancesFor(character),
    ...concentrationResistancesFor(character),
    if (hasEffectiveTimedSpellCondition(potionGaseousCondition)) ...const {
      IncomingDamageType.bludgeoning,
      IncomingDamageType.piercing,
      IncomingDamageType.slashing,
    },
    if (hasNightSpiritShadowFor(character))
      for (final type in IncomingDamageType.values)
        if (type != IncomingDamageType.other &&
            type != IncomingDamageType.psychic &&
            type != IncomingDamageType.radiant)
          type,
    if (!antimagicFieldActive && feastBonus > 0) IncomingDamageType.poison,
    if (hasEffectiveTimedSpellCondition(warmFireShieldCondition))
      IncomingDamageType.cold,
    if (hasEffectiveTimedSpellCondition(chillFireShieldCondition))
      IncomingDamageType.fire,
    for (final type in IncomingDamageType.values)
      if (character.origin?.resistances.contains(type.name) ?? false) type,
    if (!antimagicFieldActive)
      for (final type in IncomingDamageType.values)
        if (type != IncomingDamageType.other &&
            (hasTimedCondition(potionInvulnerabilityCondition) ||
                character.magicItemResistances.contains(type.name) ||
                hasTimedCondition('$potionResistancePrefix${type.name}')))
          type,
    ?landResistanceFor(character),
    if (character.hasElementalAffinity && character.elementalAffinity != null)
      IncomingDamageType.values.byName(character.elementalAffinity!.name),
    if (character.hasHunterSubclass && character.levelInClass('Ranger') >= 15)
      ...hunterSuperiorDefenseTypes,
  };

  Set<String> get hunterSuperiorDefenseMarkers => activeConditions
      .where((c) => c.startsWith(hunterSuperiorDefensePrefix))
      .toSet();

  Set<IncomingDamageType> get hunterSuperiorDefenseTypes => {
    for (final type in IncomingDamageType.values)
      if (type != IncomingDamageType.other &&
          activeConditions.contains(
            '$hunterSuperiorDefensePrefix${type.label}',
          ))
        type,
  };

  CharacterState endSuperiorHunterDefense() =>
      hunterSuperiorDefenseMarkers.isEmpty
      ? this
      : copyWith(
          activeConditions: {...activeConditions}
            ..removeAll(hunterSuperiorDefenseMarkers),
        );

  bool get antimagicFieldActive =>
      antimagicFieldConcentration &&
      concentrationSpellId != null &&
      canConcentrate;

  bool hasEffectiveTimedSpellCondition(String condition) =>
      !antimagicFieldActive && hasTimedCondition(condition);

  bool hasTimedCondition(String condition) =>
      activeConditions.contains(condition) &&
      (conditionTurns[condition] ?? 0) > 0;

  bool get windWalkActive => hasTimedCondition(windWalkCondition);
  bool get windWalkCloud =>
      windWalkActive && activeConditions.contains(windWalkCloudCondition);
  String? get windWalkShiftCondition =>
      hasTimedCondition(windWalkReturningCondition)
      ? windWalkReturningCondition
      : hasTimedCondition(windWalkTransformingCondition)
      ? windWalkTransformingCondition
      : null;

  CharacterState startWindWalk(int turns) => copyWith(
    activeConditions: {...activeConditions}
      ..removeAll({'Prone', windWalkDescentCondition})
      ..addAll({windWalkCondition, windWalkCloudCondition}),
    conditionTurns: {...conditionTurns, windWalkCondition: turns},
    windWalkDescentPending: false,
  );

  CharacterState beginWindWalkShift() {
    if (!windWalkActive || windWalkShiftCondition != null || !canConcentrate) {
      return this;
    }
    final shift = windWalkCloud
        ? windWalkReturningCondition
        : windWalkTransformingCondition;
    return copyWith(
      clearConcentration: true,
      activeConditions: {...activeConditions, shift, 'Stunned'},
      conditionTurns: {...conditionTurns, shift: 10, 'Stunned': 10},
    );
  }

  Iterable<String> get activeMagicCircles => conditionTurns.keys.where(
    (condition) =>
        condition.startsWith(magicCirclePrefix) && hasTimedCondition(condition),
  );

  Iterable<String> get activePrivateSanctums => activeConditions.where(
    (condition) =>
        condition.startsWith(privateSanctumPrefix) &&
        (hasTimedCondition(condition) ||
            condition.endsWith(permanentWardSuffix)),
  );

  Iterable<String> get activeForbiddances => activeConditions.where(
    (condition) =>
        condition.startsWith(forbiddancePrefix) &&
        (hasTimedCondition(condition) ||
            condition.endsWith(permanentWardSuffix)),
  );

  Iterable<String> get activeForcecages => conditionTurns.keys.where(
    (condition) =>
        condition.startsWith(forcecagePrefix) && hasTimedCondition(condition),
  );

  Iterable<String> get activeHallows =>
      activeConditions.where((condition) => condition.startsWith(hallowPrefix));

  Iterable<String> get recentCorpseTargets => conditionTurns.keys.where(
    (condition) =>
        condition.startsWith(corpseCooldownPrefix) &&
        hasTimedCondition(condition),
  );

  Iterable<({String key, String corpse, int questions})>
  get activeCorpseConversations sync* {
    for (final key in conditionTurns.keys) {
      if (!key.startsWith(corpseConversationPrefix) ||
          !hasTimedCondition(key)) {
        continue;
      }
      final separator = key.lastIndexOf(' · ');
      if (separator < corpseConversationPrefix.length) continue;
      final questions = int.tryParse(key.substring(separator + 3));
      if (questions == null || questions < 1 || questions > 5) continue;
      yield (
        key: key,
        corpse: key.substring(corpseConversationPrefix.length, separator),
        questions: questions,
      );
    }
  }

  bool hasRecentCorpseTarget(String corpse) => recentCorpseTargets.any(
    (condition) =>
        condition.toLowerCase() == '$corpseCooldownPrefix$corpse'.toLowerCase(),
  );

  CharacterState beginCorpseConversation(String corpse, {required int turns}) {
    if (hasRecentCorpseTarget(corpse)) return this;
    final session = '$corpseConversationPrefix$corpse · 5';
    final cooldown = '$corpseCooldownPrefix$corpse';
    return copyWith(
      activeConditions: {...activeConditions, session, cooldown},
      conditionTurns: {...conditionTurns, session: turns, cooldown: 144000},
    );
  }

  CharacterState recordCorpseQuestion(String key) {
    final session = activeCorpseConversations
        .where((entry) => entry.key == key)
        .firstOrNull;
    if (session == null) return this;
    final conditions = {...activeConditions}..remove(key);
    final timers = {...conditionTurns}..remove(key);
    if (session.questions > 1) {
      final updated =
          '$corpseConversationPrefix${session.corpse} · ${session.questions - 1}';
      conditions.add(updated);
      timers[updated] = conditionTurns[key]!;
    }
    return copyWith(activeConditions: conditions, conditionTurns: timers);
  }

  List<String> get timedSpellGuidance => [
    for (final session in activeCorpseConversations)
      'Speak with Dead · ${session.corpse} · ${session.questions} questions remaining · ${conditionTurns[session.key]} turns.',
    if (antimagicFieldActive)
      'Antimagic Field · 10-ft. Emanation. Ordinary spell effects and magical damage are suppressed within the aura; timed effects keep counting down. Resolve external magic, Artifact/deity exceptions and magic-item properties at the table.',
    for (final hallow in activeHallows)
      '$hallow · Until dispelled. Warded creature types cannot willingly enter; their possession, Charmed and Frightened effects are suspended within the ward. Apply the selected extra effect to confirmed eligible creatures or the area.',
    for (final cage in activeForcecages)
      '$cage · ${conditionTurns[cage]} turns remain. Nonmagical and Ethereal escape are blocked; teleportation and planar travel require a Charisma save. Dispel Magic has no effect.',
    for (final ward in activeForbiddances)
      '$ward${conditionTurns[ward] == null ? ' · Until dispelled' : ' · ${conditionTurns[ward]} turns remain.'} Blocks teleportation into the ward and planar entry. Use Area wards to resolve 5d10 damage for chosen creature types.',
    for (final sanctum in activePrivateSanctums)
      '$sanctum${conditionTurns[sanctum] == null ? ' · Until dispelled' : ' · ${conditionTurns[sanctum]} turns remain.'}',
    for (final circle in activeMagicCircles)
      '$circle · ${conditionTurns[circle]} turns remain. Chosen creature types cannot cross in the barred direction willingly, require a Charisma save for planar travel, have Disadvantage on attacks against protected targets, and cannot possess, Charm or Frighten them.',
    if (hasTimedCondition(nondetectionCondition))
      'Nondetection · Divination spells cannot target you, and magical scrying sensors cannot perceive you.',
    if (hasTimedCondition(passwallCondition))
      'Passwall · Passage remains open until the timer ends. Anything inside is safely ejected to the nearest unoccupied space at the original surface.',
    if (hasTimedCondition(ropeTrickCondition))
      'Rope Trick · Extradimensional space holds up to eight Medium or smaller creatures. Attacks and effects cannot pass the portal. Contents drop out when it closes.',
    if (windWalkCloud)
      'Wind Walk · Cloud form · Fly Speed 300 ft., hover, physical Resistance and Prone immunity. Only Dash or reversion.',
    if (windWalkActive && !windWalkCloud)
      'Wind Walk · Normal form; may transform again while the spell lasts.',
    if (windWalkShiftCondition case final shift?)
      '$shift · ${conditionTurns[shift]} turns remaining · Stunned.',
    if (windWalkDescentPending)
      'Wind Walk ended · Confirm whether you were flying.',
    if (hasTimedCondition(windWalkDescentCondition))
      'Wind Walk · Descend 60 ft. per round and land safely within one minute.',
    if (hasTimedCondition(etherealnessCondition))
      'Etherealness · Border Ethereal; vertical movement costs twice the distance.',
    if (etherealReturnPending)
      'Etherealness ended · Confirm return location and any Force damage.',
    if (hideStealthDc != null)
      'Hide · Invisible · Detection DC $hideStealthDc${hideCoverPending ? ' · End-turn cover pending' : ''}',
    if (hasTimedCondition(mindBlankCondition))
      'Mind Blank · Immune to Psychic damage and Charmed.',
    if (hasTimedCondition(foresightCondition))
      'Foresight · Advantage on D20 Tests; attacks against you have Disadvantage.',
    if (hasTimedCondition(potionHeroismCondition))
      'Potion of Heroism · Bless effect (${conditionTurns[potionHeroismCondition]} turns remaining), no concentration.',
    if (hasTimedCondition(potionFlyingCondition))
      'Potion of Flying · Fly Speed equals Speed; hover. Confirm safe landing before expiry.',
    if (hasTimedCondition(potionClimbingCondition))
      'Potion of Climbing · Climb Speed equals Speed; Advantage on Strength (Athletics) checks to climb.',
    if (hasTimedCondition(potionSpeedCondition))
      'Potion of Speed · Haste without Concentration or expiry lethargy.',
    if (hasTimedCondition(potionInvisibilityCondition))
      'Potion of Invisibility · Invisible until expiry, an attack roll, dealing damage, or casting a spell.',
    if (hasTimedCondition(potionInvulnerabilityCondition))
      'Potion of Invulnerability · Resistance to every damage type.',
    if (hasTimedCondition(potionVitalityCondition))
      'Potion of Vitality · Spent Hit Dice restore their maximum HP.',
    if (hasTimedCondition(potionWaterBreathingCondition))
      'Potion of Water Breathing · Breathe underwater for the remaining duration.',
    if (hasTimedCondition(potionGrowthCondition))
      'Potion of Growth · Enlarge without Concentration.',
    if (hasTimedCondition(potionDiminutionCondition))
      'Potion of Diminution · Reduce without Concentration.',
    if (hasTimedCondition(potionGaseousCondition))
      'Potion of Gaseous Form · Hover and fly 10 ft.; resist physical damage. End as a Bonus Action.',
    if (hasTimedCondition(potionGiantStrengthCondition))
      'Potion of Giant Strength · Strength at least $giantStrengthPotionScore.',
    if (hasTimedCondition(potionClairvoyanceCondition))
      'Potion of Clairvoyance · $potionClairvoyanceSense at $potionClairvoyanceLocation.',
    if (hasTimedCondition(potionMindReadingCondition))
      'Potion of Mind Reading · ${potionThoughtsTarget ?? 'Sense Thoughts'} · DC 13.',
    if (hasTimedCondition(enemyDetectionWandCondition))
      'Wand of Enemy Detection · Direction of the nearest Hostile creature within 60 feet while holding the wand.',
    if (activeConditions.contains(ringInvisibilityCondition))
      'Ring of Invisibility · Invisible until removed or dismissed with a Bonus Action.',
    if (hasTimedCondition(bootsSpeedCondition))
      'Boots of Speed · Speed doubled. Opportunity Attacks against you have Disadvantage.',
    if (hasTimedCondition(gemSeeingCondition))
      'Gem of Seeing · Truesight 120 ft. only while peering through the gem.',
    if (hasTimedCondition(wingedBootsCondition))
      'Winged Boots · Fly Speed 30 ft. If duration expires while airborne, descend 30 ft. per round until landing.',
    if (activeConditions.contains(broomLightLoadCondition))
      'Broom of Flying · Fly Speed 50 ft. while carrying 200 lb. or less.',
    if (activeConditions.contains(broomHeavyLoadCondition))
      'Broom of Flying · Fly Speed 30 ft. while carrying over 200 lb., up to 400 lb.',
    if (activeConditions.contains(batCloakFlightCondition))
      'Cloak of the Bat · Fly Speed 40 ft. while holding the edges in Dim Light or Darkness. End flight if either requirement ceases.',
    if (hasTimedCondition(insectStaffCloudCondition))
      'Insect Cloud · The 30-ft. Emanation is Heavily Obscured for other creatures. Strong wind disperses the cloud.',
    if (hasTimedCondition(metalShellCondition))
      'Metal Shell · Immune to Bludgeoning, Piercing and Slashing damage while wearing the armor.',
    for (final condition in activeConditions.where(
      (value) => value.startsWith(potionResistancePrefix),
    ))
      if (hasTimedCondition(condition))
        '$condition · ${conditionTurns[condition]} turns remaining.',
    if (hasTimedCondition(wandWonderShrinkCondition))
      'Wand of Wonder · Reduced for ${conditionTurns[wandWonderShrinkCondition]} more turns.',
    if (hasTimedCondition(telepathicBondCondition))
      'Telepathic Bond · Linked creatures can communicate across any distance on the same plane for the spell duration.',
    if (hasTimedCondition(glibnessCondition))
      'Glibness · Charisma checks use at least 15 on the die. Magical truth detection indicates you are truthful.',
    if (hasTimedCondition(trueSeeingCondition))
      'True Seeing · Truesight to 120 ft.',
    if (hasTimedCondition(comprehendLanguagesCondition))
      'Comprehend Languages · Understand heard, signed and touched written language.',
    if (hasTimedCondition(tonguesCondition))
      'Tongues · Understand and communicate in spoken or signed languages.',
    if (hasTimedCondition(speakWithAnimalsCondition))
      'Speak with Animals · Communicate with Beasts and use Influence skills.',
    if (hasTimedCondition(speakWithPlantsCondition))
      'Speak with Plants · Communicate with plants within the fixed casting area.',
  ];

  String? get activeSanctuary => activeConditions
      .where(
        (condition) =>
            condition.startsWith(sanctuaryPrefix) &&
            hasTimedCondition(condition),
      )
      .firstOrNull;

  CharacterState withSanctuary(String? dc, {int turns = 10}) {
    final conditions = {...activeConditions}
      ..removeWhere((condition) => condition.startsWith(sanctuaryPrefix));
    final timers = {...conditionTurns}
      ..removeWhere((condition, _) => condition.startsWith(sanctuaryPrefix));
    if (dc != null) {
      final label = '$sanctuaryPrefix$dc';
      conditions.add(label);
      timers[label] = turns;
    }
    return copyWith(activeConditions: conditions, conditionTurns: timers);
  }

  String? get activeDisguiseSelf => activeConditions
      .where(
        (condition) =>
            condition.startsWith(disguiseSelfPrefix) &&
            hasTimedCondition(condition),
      )
      .firstOrNull;

  CharacterState withDisguiseSelf(String? description, {int turns = 600}) {
    final conditions = {...activeConditions}
      ..removeWhere((condition) => condition.startsWith(disguiseSelfPrefix));
    final timers = {...conditionTurns}
      ..removeWhere((condition, _) => condition.startsWith(disguiseSelfPrefix));
    if (description != null) {
      final label = '$disguiseSelfPrefix$description';
      conditions.add(label);
      timers[label] = turns;
    }
    return copyWith(activeConditions: conditions, conditionTurns: timers);
  }

  bool get blinkActive => hasTimedCondition(blinkCondition);
  bool get blinkRolled =>
      blinkActive && hasTimedCondition(blinkRolledCondition);
  bool get blinkEthereal =>
      blinkActive && hasTimedCondition(blinkEtherealCondition);

  CharacterState withBlink({int turns = 10}) {
    final conditions = {...activeConditions}
      ..removeAll({
        blinkCondition,
        blinkRolledCondition,
        blinkEtherealCondition,
      });
    final timers = {...conditionTurns}
      ..remove(blinkCondition)
      ..remove(blinkRolledCondition)
      ..remove(blinkEtherealCondition);
    if (turns > 0) {
      conditions.add(blinkCondition);
      timers[blinkCondition] = turns;
    }
    return copyWith(activeConditions: conditions, conditionTurns: timers);
  }

  CharacterState recordBlinkRoll(int die) {
    if (!blinkActive || blinkRolled || die < 1 || die > 6) return this;
    return copyWith(
      activeConditions: {
        ...activeConditions,
        blinkRolledCondition,
        if (die >= 4) blinkEtherealCondition,
      },
      conditionTurns: {
        ...conditionTurns,
        blinkRolledCondition: 1,
        if (die >= 4) blinkEtherealCondition: 1,
      },
    );
  }

  String? get activeFireShield =>
      hasEffectiveTimedSpellCondition(warmFireShieldCondition)
      ? warmFireShieldCondition
      : hasEffectiveTimedSpellCondition(chillFireShieldCondition)
      ? chillFireShieldCondition
      : null;

  CharacterState withFireShield(String? condition, {int turns = 100}) {
    final effects = {...activeConditions}
      ..removeAll({warmFireShieldCondition, chillFireShieldCondition});
    final timers = {...conditionTurns}
      ..remove(warmFireShieldCondition)
      ..remove(chillFireShieldCondition);
    if (condition == warmFireShieldCondition ||
        condition == chillFireShieldCondition) {
      effects.add(condition!);
      timers[condition] = turns;
    }
    return copyWith(activeConditions: effects, conditionTurns: timers);
  }

  bool get hasPoisonProtection =>
      hasEffectiveTimedSpellCondition(poisonProtectionCondition);

  int? mageArmorClassFor(Character character) =>
      hasEffectiveTimedSpellCondition(mageArmorCondition)
      ? 13 +
            character.abilityModifierFor(Ability.dexterity) +
            (mageArmorShieldWielded ? 2 : 0)
      : null;

  int get shieldSpellArmourBonus =>
      hasEffectiveTimedSpellCondition(shieldSpellCondition) ? 5 : 0;

  int armourClassWithSpellEffects(int adjustedArmourClass) {
    final shielded = adjustedArmourClass + shieldSpellArmourBonus;
    return hasEffectiveTimedSpellCondition(barkskinCondition) && shielded < 17
        ? 17
        : shielded;
  }

  int shieldOfFaithBonusFor(Character character) {
    if (!canConcentrate || isRaging || concentrationTarget != 'Self') return 0;
    final spell = activeConcentrationSpellFor(character);
    return spell != null &&
            spell.concentration &&
            spell.level == 1 &&
            Spell.normalizedName(spell.name) == 'shield of faith'
        ? 2
        : 0;
  }

  bool hasConcentratingHasteFor(Character character) =>
      canConcentrate &&
      !isRaging &&
      concentrationTarget == 'Self' &&
      activeConcentrationSpellFor(character)?.isHaste == true;

  bool hasSelfHasteFor(Character character) =>
      hasEffectiveTimedSpellCondition(potionSpeedCondition) ||
      hasConcentratingHasteFor(character);

  int get bootsSpeedRemaining => hasTimedCondition(bootsSpeedCondition)
      ? (conditionTurns[bootsSpeedCondition] ?? 0).clamp(0, 100)
      : bootsSpeedTurnsAvailable;

  int concentrationArmourBonusFor(Character character) =>
      (hasSelfHasteFor(character) ? 2 : 0) + shieldOfFaithBonusFor(character);

  bool immuneToDamage(IncomingDamageType type) =>
      (type == IncomingDamageType.psychic &&
          hasEffectiveTimedSpellCondition(mindBlankCondition)) ||
      (const {
            IncomingDamageType.bludgeoning,
            IncomingDamageType.piercing,
            IncomingDamageType.slashing,
          }.contains(type) &&
          hasEffectiveTimedSpellCondition(metalShellCondition));

  int damageAfterResistance(
    int amount,
    IncomingDamageType type, {
    IncomingDamageType? additionalResistance,
    Set<IncomingDamageType> additionalResistances = const {},
  }) => immuneToDamage(type)
      ? 0
      : type == additionalResistance ||
            additionalResistances.contains(type) ||
            hasEffectiveTimedSpellCondition(potionInvulnerabilityCondition) ||
            (hasEffectiveTimedSpellCondition(potionGaseousCondition) &&
                const {
                  IncomingDamageType.bludgeoning,
                  IncomingDamageType.piercing,
                  IncomingDamageType.slashing,
                }.contains(type)) ||
            (type == IncomingDamageType.poison &&
                (hasPoisonProtection ||
                    (!antimagicFieldActive && feastBonus > 0))) ||
            (fiendishResistance != null &&
                fiendishResistance != IncomingDamageType.force &&
                fiendishResistance != IncomingDamageType.other &&
                type == fiendishResistance) ||
            (canConcentrate &&
                activeConditions.contains(superiorDefenseCondition) &&
                type != IncomingDamageType.force &&
                type != IncomingDamageType.other) ||
            ((isRaging || windWalkCloud) &&
                const {
                  IncomingDamageType.bludgeoning,
                  IncomingDamageType.piercing,
                  IncomingDamageType.slashing,
                }.contains(type))
      ? amount ~/ 2
      : amount;

  bool get isRaging => activeConditions.contains(ragingCondition);

  CharacterState endRage() => !isRaging
      ? this
      : copyWith(
          activeConditions: {...activeConditions}..remove(ragingCondition),
        );

  CharacterState normalizeRageFor(Character character) {
    if (!isRaging) return this;
    final barbarianLevel = character.levelInClass('Barbarian');
    final persistent = barbarianLevel >= 15;
    if (character.heavyArmourConfirmed ||
        currentHp <= 0 ||
        exhaustionLevel >= 6 ||
        activeConditions.contains('Unconscious') ||
        (!persistent && !canConcentrate) ||
        rageTurnsElapsed >= 100) {
      return endRage();
    }
    final immune = character.hasMindlessRage
        ? const {'Charmed', 'Frightened'}
        : const <String>{};
    final remaining = 100 - rageTurnsElapsed;
    final rounds = persistent
        ? (conditionTurns[ragingCondition] ?? remaining).clamp(1, remaining)
        : (conditionTurns[ragingCondition] ?? 2).clamp(
            1,
            remaining < 2 ? remaining : 2,
          );
    if (conditionTurns[ragingCondition] == rounds &&
        !activeConditions.any(immune.contains) &&
        concentrationSpellId == null) {
      return this;
    }
    return copyWith(
      activeConditions: activeConditions.difference(immune),
      conditionTurns: {...conditionTurns, ragingCondition: rounds}
        ..removeWhere((condition, _) => immune.contains(condition)),
      clearConcentration: concentrationSpellId != null,
    );
  }

  bool get canConcentrate => !isIncapacitated;

  bool elusiveActiveFor(Character character) =>
      character.hasElusive && !isIncapacitated;

  bool get isIncapacitated =>
      currentHp <= 0 ||
      exhaustionLevel >= 6 ||
      activeConditions.any(
        const {
          'Incapacitated',
          hasteLethargyCondition,
          'Paralyzed',
          'Petrified',
          'Stunned',
          'Unconscious',
        }.contains,
      );

  Map<String, String> paladinConditionAurasFor(Character character) {
    if (!canConcentrate) return const {};
    final level = character.levelInClass('Paladin');
    return {
      if (level >= 7 && character.subclasses['Paladin'] == 'Oath of Devotion')
        'Charmed': 'Aura of Devotion',
      if (level >= 10) 'Frightened': 'Aura of Courage',
    };
  }

  bool hasSelfHeroismFor(Character character) =>
      canConcentrate &&
      !isRaging &&
      concentrationTarget == 'Self' &&
      activeConcentrationSpellFor(character)?.isHeroism == true;

  Map<String, String> conditionProtectionsFor(Character character) => {
    if (!antimagicFieldActive && character.magicItemPoisonImmunity)
      'Poisoned': 'Periapt of Proof against Poison',
    if (hasSelfHeroismFor(character)) 'Frightened': 'Heroism',
    ...paladinConditionAurasFor(character),
    if (hasEffectiveTimedSpellCondition(mindBlankCondition))
      'Charmed': 'Mind Blank',
    if (windWalkCloud) 'Prone': 'Wind Walk',
    if (!antimagicFieldActive && feastBonus > 0) 'Frightened': 'Heroes’ Feast',
    if (!antimagicFieldActive && feastBonus > 0) 'Poisoned': 'Heroes’ Feast',
  };

  int heroismTemporaryHpFor(Character character) {
    if (!hasSelfHeroismFor(character)) return 0;
    final spell = activeConcentrationSpellFor(character)!;
    if (spell.isInventoryScrollReference) return 0;
    final ability =
        spell.castingAbility ??
        (character.levelInClass('Bard') > 0 ||
                character.levelInClass('Paladin') > 0
            ? Ability.charisma
            : null);
    if (ability == null) return 0;
    final amount = character.abilityModifierFor(ability);
    return amount > 0 ? amount : 0;
  }

  bool get canRollDeathSave =>
      currentHp == 0 &&
      exhaustionLevel < 6 &&
      deathSaveSuccesses < 3 &&
      deathSaveFailures < 3;

  CharacterState applyDeathSave(int roll) {
    if (!canRollDeathSave || roll < 1 || roll > 20) return this;
    return switch (roll) {
      20 => copyWith(currentHp: 1, deathSaveSuccesses: 0, deathSaveFailures: 0),
      >= 10 => copyWith(deathSaveSuccesses: deathSaveSuccesses + 1),
      1 => copyWith(
        deathSaveFailures: (deathSaveFailures + 2).clamp(0, 3).toInt(),
      ),
      _ => copyWith(deathSaveFailures: deathSaveFailures + 1),
    };
  }

  CharacterState normalizeSpellDamageTypes(Character character) =>
      spellDamageTypes.isEmpty && spellSaveEffects.isEmpty
      ? this
      : copyWith(
          spellSaveEffects: {
            for (final spell in character.spells)
              if (spell.savingThrowAbility != null)
                spell.id: ?spellSaveEffects[spell.id],
          },
          spellDamageTypes: {
            for (final spell in character.spells)
              if (Metamagic.transmutedType(spell.damageType) != null)
                spell.id: ?Metamagic.transmutedType(spellDamageTypes[spell.id]),
          },
        );

  CharacterState endDragonCompanion() => copyWith(
    clearDragonCompanion: true,
    activeConditions: {...activeConditions}..remove(dragonCompanionCondition),
    spellSummons: {...spellSummons}..remove(dragonCompanionSpellId),
  );

  CharacterState normalizeDragonCompanion(Character character) =>
      !character.hasDragonCompanion ||
          !activeConditions.contains(dragonCompanionCondition)
      ? endDragonCompanion()
      : this;

  Set<String> get hunterDefenseMarkers => activeConditions
      .where((c) => c.startsWith(hunterMultiattackDefensePrefix))
      .toSet();

  CharacterState recordHunterDefenseTarget(String target) {
    final name = target.trim();
    if (name.isEmpty || name.length > 100) {
      throw ArgumentError('Enter a creature name of 1 to 100 characters.');
    }
    final marker =
        hunterDefenseMarkers
            .where(
              (m) =>
                  m
                      .substring(hunterMultiattackDefensePrefix.length)
                      .toLowerCase() ==
                  name.toLowerCase(),
            )
            .firstOrNull ??
        '$hunterMultiattackDefensePrefix$name';
    return copyWith(
      activeConditions: {...activeConditions, marker},
      conditionTurns: {...conditionTurns, marker: 1},
    );
  }

  CharacterState endHunterMultiattackDefense() => copyWith(
    activeConditions: {...activeConditions}..removeAll(hunterDefenseMarkers),
  );

  CharacterState endNaturesVeil() => copyWith(
    activeConditions: {...activeConditions}..remove(naturesVeilCondition),
  );

  CharacterState endNaturesVeilAfterOwnTurn() =>
      conditionTurns[naturesVeilCondition] == 1 ? endNaturesVeil() : this;

  String? get activeWardingBond => conditionTurns.keys
      .where(
        (condition) =>
            condition.startsWith(wardingBondConditionPrefix) &&
            hasTimedCondition(condition) &&
            activeConditions.contains(condition),
      )
      .firstOrNull;

  CharacterState endWardingBond() => copyWith(
    activeConditions: activeConditions
        .where((condition) => !condition.startsWith(wardingBondConditionPrefix))
        .toSet(),
  );

  CharacterState castWardingBond(String target, {int turns = 600}) {
    final name = target.trim();
    if (name.isEmpty || turns <= 0 || currentHp <= 0) return this;
    final cleared = endWardingBond();
    final condition = '$wardingBondConditionPrefix$name';
    return cleared.copyWith(
      activeConditions: {...cleared.activeConditions, condition},
      conditionTurns: {...cleared.conditionTurns, condition: turns},
    );
  }

  String? get gazeOfTwoMindsConnection => conditionTurns.keys
      .where((condition) => condition.startsWith(gazeOfTwoMindsConditionPrefix))
      .firstOrNull;

  CharacterState endGazeOfTwoMinds() {
    final connection = gazeOfTwoMindsConnection;
    if (connection == null) return this;
    return copyWith(
      activeConditions: {...activeConditions}..remove(connection),
      conditionTurns: {...conditionTurns}..remove(connection),
    );
  }

  CharacterState castSpellLight(SpellLight light) => copyWith(
    spellLights: List.unmodifiable([
      for (final existing in spellLights)
        if (existing.key != light.key &&
            !(light.kind == SpellLightKind.light &&
                existing.kind == SpellLightKind.light))
          existing,
      light,
    ]),
  );

  CharacterState changeSpellLight(
    String key, {
    bool? covered,
    bool end = false,
  }) => copyWith(
    spellLights: List.unmodifiable([
      for (final light in spellLights)
        if (light.key != key)
          light
        else if (!end)
          light.copyWith(covered: light.kind.canCover ? covered : false),
    ]),
  );

  CharacterState advanceSpellLights(int elapsedTurns) {
    if (elapsedTurns <= 0 || spellLights.isEmpty) return this;
    return copyWith(
      spellLights: List.unmodifiable([
        for (final light in spellLights)
          if (light.turns > elapsedTurns)
            light.copyWith(turns: light.turns - elapsedTurns),
      ]),
    );
  }

  CharacterState applyAid(int bonus, int turns) {
    if (bonus < 5 ||
        bonus > 40 ||
        bonus % 5 != 0 ||
        turns < 1 ||
        turns > 9600 ||
        deathSaveFailures >= 3) {
      return this;
    }
    final previous = aidTurns[bonus] ?? 0;
    return _withAid({...aidTurns, bonus: turns > previous ? turns : previous});
  }

  CharacterState advanceAidTime(int turns) {
    if (turns <= 0 || aidTurns.isEmpty) return this;
    return _withAid({
      for (final entry in aidTurns.entries)
        if (entry.value > turns) entry.key: entry.value - turns,
    });
  }

  CharacterState endAid(int bonus) => !aidTurns.containsKey(bonus)
      ? this
      : _withAid({...aidTurns}..remove(bonus));

  CharacterState applyHeroesFeast(int bonus, int turns) {
    if (bonus < 2 ||
        bonus > 20 ||
        turns < 1 ||
        turns > 14400 ||
        deathSaveFailures >= 3) {
      return this;
    }
    final previous = feastTurns[bonus] ?? 0;
    return _withMaximumHpBonuses(aidTurns, {
      ...feastTurns,
      bonus: turns > previous ? turns : previous,
    }).copyWith(
      feastPending: false,
      activeConditions: activeConditions.difference({'Frightened', 'Poisoned'}),
    );
  }

  CharacterState advanceFeastTime(int turns) {
    if (turns <= 0 || feastTurns.isEmpty) return this;
    return _withMaximumHpBonuses(aidTurns, {
      for (final entry in feastTurns.entries)
        if (entry.value > turns) entry.key: entry.value - turns,
    });
  }

  CharacterState endHeroesFeast(int bonus) => !feastTurns.containsKey(bonus)
      ? this
      : _withMaximumHpBonuses(aidTurns, {...feastTurns}..remove(bonus));

  CharacterState _withAid(Map<int, int> next) =>
      _withMaximumHpBonuses(next, feastTurns);

  CharacterState _withMaximumHpBonuses(Map<int, int> aid, Map<int, int> feast) {
    final newAidBonus = aid.keys.fold(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );
    final newFeastBonus = feast.keys.fold(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );
    final delta = newAidBonus + newFeastBonus - maximumHpBonus;
    final maximum = maxHp + delta;
    final hp = (currentHp + delta).clamp(0, maximum);
    final changedDownedState = (currentHp == 0) != (hp == 0);
    return copyWith(
      maxHp: maximum,
      currentHp: hp,
      aidTurns: Map.unmodifiable(aid),
      feastTurns: Map.unmodifiable(feast),
      deathSaveSuccesses: changedDownedState ? 0 : deathSaveSuccesses,
      deathSaveFailures: changedDownedState ? 0 : deathSaveFailures,
    );
  }

  CharacterState advanceConditionTurn() {
    if (conditionTurns.isEmpty &&
        aidTurns.isEmpty &&
        feastTurns.isEmpty &&
        spellLights.isEmpty &&
        searingSmites.isEmpty &&
        !isRaging) {
      return this;
    }
    final updated = copyWith(
      rageTurnsElapsed: isRaging ? rageTurnsElapsed + 1 : 0,
      searingSmites: [
        for (final effect in searingSmites)
          if (effect.turns > 1)
            (
              target: effect.target,
              dice: effect.dice,
              dc: effect.dc,
              turns: effect.turns - 1,
              pendingSave: effect.pendingSave,
            ),
      ],
      activeConditions: {
        for (final condition in activeConditions)
          if (conditionTurns[condition] != 1) condition,
      },
      conditionTurns: {
        for (final entry in conditionTurns.entries)
          if (entry.value > 1) entry.key: entry.value - 1,
      },
    );
    final advanced = updated
        .advanceAidTime(1)
        .advanceFeastTime(1)
        .advanceSpellLights(1);
    return advanced.isRaging && advanced.rageTurnsElapsed >= 100
        ? advanced.endRage()
        : advanced;
  }

  CharacterState advanceConcentrationTurn() {
    final remaining = concentrationTurnsRemaining;
    if (concentrationSpellId == null || remaining == null) return this;
    return remaining <= 1
        ? copyWith(clearConcentration: true)
        : copyWith(
            concentrationTurnsRemaining: remaining - 1,
            delayedBlastDice: delayedBlastDice == null
                ? null
                : (delayedBlastDice! + 1).clamp(12, 34),
          );
  }

  CharacterState copyWith({
    IncomingDamageType? fiendishResistance,
    bool clearFiendishResistance = false,
    bool? fiendishResilienceAvailable,
    String? dragonCompanionSpellId,
    bool clearDragonCompanion = false,
    int? currentHp,
    int? maxHp,
    Map<int, int>? aidTurns,
    Map<int, int>? feastTurns,
    bool? feastPending,
    bool? prayerHealingReceived,
    List<SpellLight>? spellLights,
    int? temporaryHp,
    bool renewPotionHeroismTemporaryHp = false,
    bool? mageArmorShieldWielded,
    int? mirrorImageDuplicates,
    int? exhaustionLevel,
    int? divineInterventionRestsRemaining,
    String? wildShapeForm,
    int? wildShapeTurnsRemaining,
    bool clearWildShape = false,
    String? wildCompanion,
    bool clearWildCompanion = false,
    bool? naturalRecoveryUsed,
    bool? memorizeSpellAvailable,
    bool? hunterPreyChoiceAvailable,
    bool? hunterDefenseChoiceAvailable,
    bool? druidicWarriorReplacementAvailable,
    int? druidicWarriorReplacementsRemaining,
    bool? naturalRecoveryCastUsed,
    DruidLand? druidLand,
    int? armourClass,
    int? healerKitUsesRemaining,
    int? initiativeModifier,
    int? hitDiceSpent,
    Map<int, int>? hitDiceSpentBySize,
    bool? persistentRageRecoveryUsed,
    int? relentlessRageAttempts,
    int? rageTurnsElapsed,
    String? concentrationSpellId,
    bool? antimagicFieldConcentration,
    Map<String, String>? spellSummons,
    Map<String, String>? spellDamageTypes,
    Map<String, SpellSaveEffect>? spellSaveEffects,
    int? concentrationSlotLevel,
    int? delayedBlastDice,
    int? hideStealthDc,
    bool? etherealReturnPending,
    bool? windWalkDescentPending,
    bool? hideCoverPending,
    bool clearHide = false,
    String? hiddenAttackKey,
    int? hiddenAttackDc,
    bool clearHiddenAttack = false,
    String? concentrationTarget,
    IncomingDamageType? concentrationDamageType,
    bool? concentrationFromScroll,
    bool? flameBladeReleased,
    String? producedFlameSpellId,
    ShillelaghWeapon? shillelaghWeapon,
    MagicWeaponBonus? magicWeapon,
    List<SearingSmiteEffect>? searingSmites,
    Set<String>? concentrationAffectedTargets,
    Set<String>? potionSizeWeaponIds,
    int? giantStrengthPotionScore,
    String? potionClairvoyanceLocation,
    String? potionClairvoyanceSense,
    String? potionThoughtsTarget,
    int? longevityPotionUses,
    int? bootsSpeedTurnsAvailable,
    Set<String>? sleepingTargets,
    int? concentrationTurnsRemaining,
    bool? extendedConcentration,
    bool clearConcentration = false,
    int? deathSaveSuccesses,
    int? deathSaveFailures,
    Set<String>? activeConditions,
    String? sacredWeaponId,
    Set<String>? giftOfTheProtectorsNames,
    PactWeaponBond? pactWeaponBond,
    bool clearPactWeaponBond = false,
    Map<String, int>? conditionTurns,
    Set<String>? pinnedActionKeys,
    Map<String, int>? resourceValues,
  }) {
    final currentConditions = activeConditions ?? this.activeConditions;
    final currentTimers = conditionTurns ?? this.conditionTurns;
    if (bootsSpeedTurnsAvailable == null &&
        hasTimedCondition(bootsSpeedCondition) &&
        (!currentConditions.contains(bootsSpeedCondition) ||
            (currentTimers[bootsSpeedCondition] ?? 0) <= 0)) {
      bootsSpeedTurnsAvailable = 0;
    }
    if (currentConditions.contains(poisonPotionCondition) &&
        (!currentConditions.contains('Poisoned') ||
            currentTimers[poisonPotionCondition] !=
                currentTimers['Poisoned'])) {
      activeConditions = {...currentConditions}..remove(poisonPotionCondition);
      conditionTurns = {...currentTimers}..remove(poisonPotionCondition);
    }
    if (hasTimedCondition(potionHeroismTemporaryHpCondition)) {
      final conditions = {...activeConditions ?? this.activeConditions};
      final timers = {...conditionTurns ?? this.conditionTurns};
      final remaining = timers[potionHeroismTemporaryHpCondition] ?? 0;
      final nextTemporary = temporaryHp ?? this.temporaryHp;
      if (!conditions.contains(potionHeroismTemporaryHpCondition) ||
          remaining <= 0) {
        if (nextTemporary <= this.temporaryHp) temporaryHp = 0;
        conditions.remove(potionHeroismTemporaryHpCondition);
        timers.remove(potionHeroismTemporaryHpCondition);
      } else if (nextTemporary == 0 ||
          (nextTemporary > this.temporaryHp &&
              !renewPotionHeroismTemporaryHp)) {
        conditions.remove(potionHeroismTemporaryHpCondition);
        timers.remove(potionHeroismTemporaryHpCondition);
      }
      activeConditions = conditions;
      conditionTurns = timers;
    }
    if (windWalkActive ||
        activeConditions?.contains(windWalkCondition) == true) {
      final conditions = {...activeConditions ?? this.activeConditions};
      final timers = {...conditionTurns ?? this.conditionTurns};
      final remains =
          conditions.contains(windWalkCondition) &&
          (timers[windWalkCondition] ?? 0) > 0;
      final shift = windWalkShiftCondition;
      final finishesShift =
          shift != null &&
          (!conditions.contains(shift) ||
              (timers[shift] ?? 0) <= 0 ||
              !remains);
      if (!remains) {
        if (windWalkCloud) windWalkDescentPending = true;
        conditions.removeAll({
          windWalkCondition,
          windWalkCloudCondition,
          windWalkReturningCondition,
          windWalkTransformingCondition,
        });
      } else if (finishesShift) {
        if (shift == windWalkReturningCondition) {
          conditions.remove(windWalkCloudCondition);
        } else {
          conditions.add(windWalkCloudCondition);
          conditions.remove('Prone');
        }
      }
      if (finishesShift) {
        conditions.remove(shift);
        final imposedStun =
            this.conditionTurns['Stunned'] == this.conditionTurns[shift];
        if (imposedStun &&
            (timers['Stunned'] ?? 0) <= (this.conditionTurns[shift] ?? 0)) {
          conditions.remove('Stunned');
        }
      }
      activeConditions = conditions;
      conditionTurns = timers;
    }
    final interventionRests =
        (divineInterventionRestsRemaining ??
                this.divineInterventionRestsRemaining)
            .clamp(0, 8);
    return CharacterState(
      fiendishResistance: clearFiendishResistance
          ? null
          : fiendishResistance ?? this.fiendishResistance,
      fiendishResilienceAvailable:
          fiendishResilienceAvailable ?? this.fiendishResilienceAvailable,
      dragonCompanionSpellId: clearDragonCompanion
          ? null
          : dragonCompanionSpellId ?? this.dragonCompanionSpellId,
      currentHp: currentHp ?? this.currentHp,
      maxHp: maxHp ?? this.maxHp,
      aidTurns: aidTurns ?? this.aidTurns,
      feastTurns: feastTurns ?? this.feastTurns,
      feastPending: feastPending ?? this.feastPending,
      prayerHealingReceived:
          prayerHealingReceived ?? this.prayerHealingReceived,
      spellLights: spellLights ?? this.spellLights,
      temporaryHp: temporaryHp ?? this.temporaryHp,
      mirrorImageDuplicates:
          (activeConditions ?? this.activeConditions).contains(
            mirrorImageCondition,
          )
          ? mirrorImageDuplicates ?? this.mirrorImageDuplicates
          : 0,
      mageArmorShieldWielded:
          (activeConditions ?? this.activeConditions).contains(
            mageArmorCondition,
          ) &&
          (mageArmorShieldWielded ?? this.mageArmorShieldWielded),
      exhaustionLevel: (exhaustionLevel ?? this.exhaustionLevel).clamp(0, 6),
      divineInterventionRestsRemaining: interventionRests,
      wildShapeForm: clearWildShape
          ? null
          : wildShapeForm ?? this.wildShapeForm,
      wildShapeTurnsRemaining: clearWildShape
          ? null
          : wildShapeTurnsRemaining ?? this.wildShapeTurnsRemaining,
      wildCompanion: clearWildCompanion
          ? null
          : wildCompanion ?? this.wildCompanion,
      naturalRecoveryUsed: naturalRecoveryUsed ?? this.naturalRecoveryUsed,
      memorizeSpellAvailable:
          memorizeSpellAvailable ?? this.memorizeSpellAvailable,
      hunterPreyChoiceAvailable:
          hunterPreyChoiceAvailable ?? this.hunterPreyChoiceAvailable,
      hunterDefenseChoiceAvailable:
          hunterDefenseChoiceAvailable ?? this.hunterDefenseChoiceAvailable,
      druidicWarriorReplacementsRemaining:
          (druidicWarriorReplacementsRemaining ??
                  (druidicWarriorReplacementAvailable == null
                      ? this.druidicWarriorReplacementsRemaining
                      : druidicWarriorReplacementAvailable
                      ? (this.druidicWarriorReplacementsRemaining > 0
                            ? this.druidicWarriorReplacementsRemaining
                            : 1)
                      : 0))
              .clamp(0, 19),
      naturalRecoveryCastUsed:
          naturalRecoveryCastUsed ?? this.naturalRecoveryCastUsed,
      druidLand: druidLand ?? this.druidLand,
      armourClass: armourClass ?? this.armourClass,
      healerKitUsesRemaining:
          (healerKitUsesRemaining ?? this.healerKitUsesRemaining).clamp(1, 10),
      initiativeModifier: initiativeModifier ?? this.initiativeModifier,
      hitDiceSpent: hitDiceSpent ?? legacyHitDiceSpent,
      hitDiceSpentBySize: hitDiceSpentBySize ?? this.hitDiceSpentBySize,
      persistentRageRecoveryUsed:
          persistentRageRecoveryUsed ?? this.persistentRageRecoveryUsed,
      relentlessRageAttempts:
          relentlessRageAttempts ?? this.relentlessRageAttempts,
      rageTurnsElapsed:
          (activeConditions ?? this.activeConditions).contains(ragingCondition)
          ? (rageTurnsElapsed ?? this.rageTurnsElapsed)
          : 0,
      concentrationSpellId: clearConcentration
          ? null
          : concentrationSpellId ?? this.concentrationSpellId,
      antimagicFieldConcentration: clearConcentration
          ? false
          : antimagicFieldConcentration ??
                ((concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId) &&
                    this.antimagicFieldConcentration),
      spellDamageTypes: spellDamageTypes ?? this.spellDamageTypes,
      spellSaveEffects: spellSaveEffects ?? this.spellSaveEffects,
      extendedConcentration:
          clearConcentration ||
              (concentrationSpellId ?? this.concentrationSpellId) == null
          ? false
          : extendedConcentration ??
                (concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId
                    ? this.extendedConcentration
                    : false),
      spellSummons: {
        for (final entry in (spellSummons ?? this.spellSummons).entries)
          if (entry.key != this.concentrationSpellId ||
              (!clearConcentration &&
                  (concentrationSpellId == null ||
                      concentrationSpellId == this.concentrationSpellId)))
            entry.key: entry.value,
      },
      delayedBlastDice:
          clearConcentration ||
              (concentrationSpellId != null &&
                  concentrationSpellId != this.concentrationSpellId &&
                  delayedBlastDice == null)
          ? null
          : delayedBlastDice ?? this.delayedBlastDice,
      windWalkDescentPending:
          windWalkDescentPending ?? this.windWalkDescentPending,
      etherealReturnPending:
          etherealReturnPending ??
          (this.etherealReturnPending ||
              (hasTimedCondition(etherealnessCondition) &&
                  (!(activeConditions ?? this.activeConditions).contains(
                        etherealnessCondition,
                      ) ||
                      ((conditionTurns ??
                                  this.conditionTurns)[etherealnessCondition] ??
                              0) <=
                          0))),
      hideStealthDc: clearHide ? null : hideStealthDc ?? this.hideStealthDc,
      hideCoverPending: clearHide
          ? false
          : hideCoverPending ?? this.hideCoverPending,
      hiddenAttackKey:
          hiddenAttackKey ?? (clearHiddenAttack ? null : this.hiddenAttackKey),
      hiddenAttackDc:
          hiddenAttackDc ?? (clearHiddenAttack ? null : this.hiddenAttackDc),
      concentrationTurnsRemaining:
          clearConcentration || concentrationTurnsRemaining == 0
          ? null
          : concentrationTurnsRemaining ??
                (concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId
                    ? this.concentrationTurnsRemaining
                    : null),
      concentrationTarget: clearConcentration || concentrationTarget == ''
          ? null
          : concentrationTarget ??
                (concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId
                    ? this.concentrationTarget
                    : null),
      concentrationAffectedTargets: clearConcentration
          ? const {}
          : concentrationAffectedTargets ??
                (concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId
                    ? this.concentrationAffectedTargets
                    : const {}),
      potionSizeWeaponIds:
          (activeConditions ?? this.activeConditions).any(
            const {potionGrowthCondition, potionDiminutionCondition}.contains,
          )
          ? potionSizeWeaponIds ?? this.potionSizeWeaponIds
          : const {},
      giantStrengthPotionScore:
          (activeConditions ?? this.activeConditions).contains(
            potionGiantStrengthCondition,
          )
          ? giantStrengthPotionScore ?? this.giantStrengthPotionScore
          : null,
      potionClairvoyanceLocation:
          (activeConditions ?? this.activeConditions).contains(
            potionClairvoyanceCondition,
          )
          ? potionClairvoyanceLocation ?? this.potionClairvoyanceLocation
          : null,
      potionClairvoyanceSense:
          (activeConditions ?? this.activeConditions).contains(
            potionClairvoyanceCondition,
          )
          ? potionClairvoyanceSense ?? this.potionClairvoyanceSense
          : null,
      potionThoughtsTarget:
          (activeConditions ?? this.activeConditions).contains(
            potionMindReadingCondition,
          )
          ? potionThoughtsTarget ?? this.potionThoughtsTarget
          : null,
      longevityPotionUses: longevityPotionUses ?? this.longevityPotionUses,
      bootsSpeedTurnsAvailable:
          bootsSpeedTurnsAvailable ?? this.bootsSpeedTurnsAvailable,
      sleepingTargets:
          clearConcentration ||
              (concentrationSpellId != null &&
                  concentrationSpellId != this.concentrationSpellId)
          ? const {}
          : Set.unmodifiable(
              (sleepingTargets ?? this.sleepingTargets).intersection(
                concentrationAffectedTargets ??
                    this.concentrationAffectedTargets,
              ),
            ),
      searingSmites: searingSmites ?? this.searingSmites,
      magicWeapon:
          (activeConditions ?? this.activeConditions).contains(
            magicWeaponCondition,
          )
          ? magicWeapon ?? this.magicWeapon
          : null,
      shillelaghWeapon:
          (activeConditions ?? this.activeConditions).contains(
            shillelaghCondition,
          )
          ? shillelaghWeapon ?? this.shillelaghWeapon
          : null,
      producedFlameSpellId:
          (activeConditions ?? this.activeConditions).contains(
            produceFlameCondition,
          )
          ? producedFlameSpellId ?? this.producedFlameSpellId
          : null,
      flameBladeReleased:
          !clearConcentration &&
          (flameBladeReleased ??
              (this.flameBladeReleased &&
                  (concentrationSpellId == null ||
                      concentrationSpellId == this.concentrationSpellId))),
      concentrationFromScroll:
          !clearConcentration &&
          (concentrationFromScroll ??
              (this.concentrationFromScroll &&
                  (concentrationSpellId == null ||
                      concentrationSpellId == this.concentrationSpellId))),
      concentrationDamageType: clearConcentration
          ? null
          : concentrationDamageType ??
                (concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId
                    ? this.concentrationDamageType
                    : null),
      concentrationSlotLevel: clearConcentration
          ? null
          : concentrationSlotLevel ??
                (concentrationSpellId == null ||
                        concentrationSpellId == this.concentrationSpellId
                    ? this.concentrationSlotLevel
                    : null),
      deathSaveSuccesses: deathSaveSuccesses ?? this.deathSaveSuccesses,
      deathSaveFailures: deathSaveFailures ?? this.deathSaveFailures,
      activeConditions: activeConditions ?? this.activeConditions,
      pactWeaponBond: clearPactWeaponBond
          ? null
          : pactWeaponBond ?? this.pactWeaponBond,
      giftOfTheProtectorsNames:
          giftOfTheProtectorsNames ?? this.giftOfTheProtectorsNames,
      sacredWeaponId:
          (activeConditions ?? this.activeConditions).contains(
            sacredWeaponCondition,
          )
          ? sacredWeaponId ?? this.sacredWeaponId
          : null,
      conditionTurns: {
        for (final entry in (conditionTurns ?? this.conditionTurns).entries)
          if ((activeConditions ?? this.activeConditions).contains(entry.key) &&
              entry.value > 0)
            entry.key: entry.value,
      },
      pinnedActionKeys: pinnedActionKeys ?? this.pinnedActionKeys,
      resourceValues: {
        ...(resourceValues ?? this.resourceValues),
        if (interventionRests > 0) divineInterventionResourceId: 0,
      },
    );
  }
}
