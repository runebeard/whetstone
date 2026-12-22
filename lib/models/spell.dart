import 'ability.dart';
import 'character_action.dart';

typedef _ReferenceDamage = ({
  String formula,
  String type,
  Ability? save,
  bool repeat,
});

class Spell extends CharacterAction {
  static Ability? areaControlSaveFor(String name) =>
      switch (normalizedName(name)) {
        'entangle' => Ability.strength,
        'gust of wind' => Ability.strength,
        'faerie fire' || 'sleet storm' || 'web' => Ability.dexterity,
        'stinking cloud' => Ability.constitution,
        'bane' => Ability.charisma,
        'slow' || 'confusion' || 'compulsion' => Ability.wisdom,
        _ => null,
      };

  Ability? get areaControlSave {
    final spellName = normalizedName(name);
    final expectedLevel = switch (spellName) {
      'web' || 'gust of wind' => 2,
      'sleet storm' || 'stinking cloud' || 'slow' => 3,
      'confusion' || 'compulsion' => 4,
      _ => 1,
    };
    final ability = areaControlSaveFor(spellName);
    return level == expectedLevel &&
            concentration &&
            damageFormula == null &&
            (savingThrowAbility == null || savingThrowAbility == ability)
        ? ability
        : null;
  }

  bool get isPassWithoutTrace =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'pass without trace';

  bool get isTreeStride =>
      level == 5 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'tree stride';

  bool get isAntimagicField =>
      level == 8 && concentration && normalizedName(name) == 'antimagic field';

  bool get isTimeStop =>
      level == 9 && !concentration && normalizedName(name) == 'time stop';

  bool get isArcaneEye =>
      level == 4 && concentration && normalizedName(name) == 'arcane eye';

  bool get isLocateCreature =>
      level == 4 && concentration && normalizedName(name) == 'locate creature';

  bool get isLocateObject =>
      level == 2 && concentration && normalizedName(name) == 'locate object';

  bool get isLocateNature =>
      level == 2 &&
      !concentration &&
      normalizedName(name) == 'locate animals or plants';

  bool get isLocateSpell =>
      isLocateCreature || isLocateObject || isLocateNature;

  bool get isNearDetection =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      const {
        'detect magic',
        'detect evil and good',
        'detect poison and disease',
      }.contains(normalizedName(name));

  bool get isInvisibility =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'invisibility';

  bool get isWindWalk =>
      level == 6 && !concentration && normalizedName(name) == 'wind walk';

  bool get isEtherealness =>
      level == 7 && !concentration && normalizedName(name) == 'etherealness';

  bool get isDelayedBlastFireball =>
      level == 7 &&
      concentration &&
      normalizedName(name) == 'delayed blast fireball';

  bool get isWardingBond =>
      level == 2 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'warding bond';

  bool get isMislead =>
      level == 5 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'mislead';

  bool get isGreaterInvisibility =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'greater invisibility';

  bool get isSpiderClimb =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'spider climb';

  bool get isTrueStrike =>
      isCantrip &&
      !concentration &&
      normalizedName(name) == 'true strike' &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier;

  bool get isChillTouch =>
      isCantrip &&
      !concentration &&
      normalizedName(name) == 'chill touch' &&
      damageFormula == '1d10' &&
      damageType?.toLowerCase() == 'necrotic';

  bool get isEldritchBlast =>
      isCantrip &&
      !concentration &&
      savingThrowAbility == null &&
      !scaleCantripDamage &&
      (damageFormula == null || damageFormula == '1d10') &&
      normalizedName(name) == 'eldritch blast';

  bool get isMagicMissile =>
      level == 1 &&
      !concentration &&
      savingThrowAbility == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      damageFormula == null &&
      normalizedName(name) == 'magic missile';

  bool get isGuidingBolt =>
      level == 1 &&
      !concentration &&
      savingThrowAbility == null &&
      (damageFormula == null || damageFormula == '4d6') &&
      normalizedName(name) == 'guiding bolt';

  bool get isScorchingRay =>
      level == 2 &&
      !concentration &&
      savingThrowAbility == null &&
      additionalDicePerSlotLevel == 0 &&
      (damageFormula == null || damageFormula == '2d6') &&
      normalizedName(name) == 'scorching ray';

  bool get isLevitate =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'levitate';

  bool get isHaste =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'haste';

  bool get isSpikeGrowth =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'spike growth';

  bool get isFogCloud =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'fog cloud';

  bool get isPrayerOfHealing =>
      level == 2 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'prayer of healing';

  bool get isHeroesFeast =>
      level == 6 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == "heroes' feast";

  bool get isBeaconOfHope =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'beacon of hope';
  bool get isMassHeal =>
      level == 9 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'mass heal';

  bool get isFleshToStone =>
      level == 6 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'flesh to stone';
  bool get isPolymorph =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'polymorph';

  bool get isEnlargeReduce =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'enlarge/reduce';

  bool get isDancingLights =>
      level == 0 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'dancing lights';

  bool get isDetectThoughts =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'detect thoughts';

  bool get isSanctuary =>
      level == 1 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'sanctuary';

  bool get isBlur =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'blur';

  bool get isDisguiseSelf =>
      level == 1 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'disguise self';

  bool get isSilentImage =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'silent image';

  bool get isBlink =>
      level == 3 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'blink';

  bool get isAlterSelf =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'alter self';

  bool get isLightCantrip =>
      level == 0 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'light';

  bool get isDaylight =>
      level == 3 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'daylight';

  bool get isDarkness =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'darkness';

  bool get isSilence =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'silence';

  bool get isSleetStorm =>
      normalizedName(name) == 'sleet storm' && areaControlSave != null;

  bool get isWeb => normalizedName(name) == 'web' && areaControlSave != null;

  bool get isStinkingCloud =>
      normalizedName(name) == 'stinking cloud' && areaControlSave != null;

  bool get isGustOfWind =>
      normalizedName(name) == 'gust of wind' && areaControlSave != null;

  bool get isCounterspell =>
      level == 3 &&
      !concentration &&
      !ritual &&
      damageFormula == null &&
      normalizedName(name) == 'counterspell' &&
      (savingThrowAbility == null ||
          savingThrowAbility == Ability.constitution) &&
      (castingTime == null ||
          castingTime!.trim().toLowerCase().startsWith('reaction'));

  bool get isDispelMagic =>
      level == 3 &&
      !concentration &&
      !ritual &&
      damageFormula == null &&
      normalizedName(name) == 'dispel magic' &&
      (castingTime == null ||
          const {
            'action',
            '1 action',
          }.contains(castingTime!.trim().toLowerCase()));

  bool get hasTriggeredAreaSave =>
      isSleetStorm || isWeb || isStinkingCloud || isGustOfWind;

  bool get _hasIceStormIdentity =>
      level == 4 && !concentration && normalizedName(name) == 'ice storm';
  bool get _hasReferenceAttribution =>
      summary.contains('SRD 5.2.1 · Wizards of the Coast LLC · CC BY 4.0');

  bool get isFlameStrike =>
      level == 5 &&
      !concentration &&
      normalizedName(name) == 'flame strike' &&
      damageFormula == '5d6' &&
      damageType == 'fire' &&
      savingThrowAbility == Ability.dexterity &&
      (_hasReferenceAttribution || isClassGrant);

  bool get isMeteorSwarm =>
      level == 9 &&
      !concentration &&
      normalizedName(name) == 'meteor swarm' &&
      damageFormula == '20d6' &&
      damageType == 'fire' &&
      savingThrowAbility == Ability.dexterity &&
      (_hasReferenceAttribution || isClassGrant);

  bool get isIceStorm =>
      _hasIceStormIdentity &&
      (isCircleGrant || _hasReferenceAttribution) &&
      damageFormula == '2d10' &&
      damageType?.toLowerCase() == 'bludgeoning' &&
      savingThrowAbility == Ability.dexterity;

  bool get isWallOfFire =>
      normalizedName(name) == 'wall of fire' &&
      level == 4 &&
      concentration &&
      _hasReferenceAttribution &&
      damageFormula == '5d8' &&
      savingThrowAbility == Ability.dexterity;

  bool get isRegenerate =>
      level == 7 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'regenerate';

  bool get isDispelEvilAndGood =>
      level == 5 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'dispel evil and good';

  bool get isGuidance =>
      level == 0 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'guidance';

  bool get isResistanceCantrip =>
      level == 0 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'resistance';

  bool get isBless =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'bless';

  bool get isAid =>
      level == 2 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'aid';

  bool get isMistyStep =>
      level == 2 && !concentration && normalizedName(name) == 'misty step';

  bool get isDimensionDoor =>
      level == 4 && !concentration && normalizedName(name) == 'dimension door';

  bool get isTeleport =>
      level == 7 && !concentration && normalizedName(name) == 'teleport';

  bool get isSpeakWithDead =>
      level == 3 && !concentration && normalizedName(name) == 'speak with dead';

  bool get isHallow =>
      level == 5 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'hallow';

  bool get isForcecage =>
      level == 7 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'forcecage';

  bool get isForbiddance =>
      level == 6 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'forbiddance';

  bool get isPrivateSanctum =>
      level == 4 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'private sanctum';

  bool get isMagicCircle =>
      level == 3 &&
      !concentration &&
      damageFormula == null &&
      normalizedName(name) == 'magic circle';

  bool get isResilientSphere =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'resilient sphere';

  bool get isGlobeOfInvulnerability =>
      level == 6 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'globe of invulnerability';

  bool get isAuraOfLife =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'aura of life';

  bool get isDeathWard =>
      level == 4 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'death ward';

  bool get isPowerWordHeal =>
      level == 9 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'power word heal';

  bool get isWallOfStone =>
      level == 5 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'wall of stone';

  bool get isAntilifeShell =>
      level == 5 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'antilife shell';

  bool get isWallOfThorns =>
      normalizedName(name) == 'wall of thorns' &&
      level == 6 &&
      concentration &&
      _hasReferenceAttribution &&
      damageFormula == '7d8' &&
      savingThrowAbility == Ability.dexterity;

  bool get isBladeBarrier =>
      normalizedName(name) == 'blade barrier' &&
      level == 6 &&
      concentration &&
      _hasReferenceAttribution &&
      damageFormula == '6d10' &&
      savingThrowAbility == Ability.dexterity;

  bool get isIncendiaryCloud =>
      normalizedName(name) == 'incendiary cloud' &&
      level == 8 &&
      concentration &&
      _hasReferenceAttribution &&
      damageFormula == '10d8' &&
      savingThrowAbility == Ability.dexterity;

  bool get isCloudkill =>
      normalizedName(name) == 'cloudkill' &&
      level == 5 &&
      concentration &&
      _hasReferenceAttribution &&
      damageFormula == '5d8' &&
      savingThrowAbility == Ability.constitution;

  bool get isInsectPlague =>
      normalizedName(name) == 'insect plague' &&
      level == 5 &&
      concentration &&
      (isCircleGrant || _hasReferenceAttribution) &&
      damageFormula == '4d10' &&
      savingThrowAbility == Ability.constitution;

  bool get isMoonbeam =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'moonbeam';

  bool get isCallLightning =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'call lightning';

  bool get isConjureCelestial =>
      level == 7 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'conjure celestial';

  bool get isConjureElemental =>
      level == 5 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'conjure elemental';

  bool get isConjureMinorElementals =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'conjure minor elementals';

  bool get isConjureFey =>
      level == 6 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'conjure fey';

  bool get isConjureWoodlandBeings =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'conjure woodland beings';

  bool get isConjureAnimals =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'conjure animals';

  bool get isHypnoticPattern =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      (savingThrowAbility == null || savingThrowAbility == Ability.wisdom) &&
      normalizedName(name) == 'hypnotic pattern';

  bool get isFireShield =>
      level == 4 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'fire shield';

  bool get isMirrorImage =>
      level == 2 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'mirror image';

  bool get isGaseousForm =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'gaseous form';

  bool get isEnsnaringStrike =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      (savingThrowAbility == null || savingThrowAbility == Ability.strength) &&
      normalizedName(name) == 'ensnaring strike';

  bool get isSleep =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      (savingThrowAbility == null || savingThrowAbility == Ability.wisdom) &&
      normalizedName(name) == 'sleep';

  bool get isEntangle =>
      normalizedName(name) == 'entangle' && areaControlSave == Ability.strength;

  bool get isFaerieFire =>
      normalizedName(name) == 'faerie fire' &&
      areaControlSave == Ability.dexterity;

  bool get isBane =>
      normalizedName(name) == 'bane' && areaControlSave == Ability.charisma;
  bool get isSlowSpell =>
      normalizedName(name) == 'slow' && areaControlSave == Ability.wisdom;
  bool get isConfusion =>
      normalizedName(name) == 'confusion' && areaControlSave == Ability.wisdom;
  bool get isCompulsion =>
      normalizedName(name) == 'compulsion' && areaControlSave == Ability.wisdom;

  bool get tracksConcentrationTargets =>
      isHoldSpell ||
      isHypnoticPattern ||
      isSleep ||
      isFaerieFire ||
      isEntangle ||
      isBane ||
      isSlowSpell ||
      isConfusion ||
      isCompulsion;

  bool get isHoldSpell =>
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      (savingThrowAbility == null || savingThrowAbility == Ability.wisdom) &&
      switch ((normalizedName(name), level)) {
        ('hold person', 2) || ('hold monster', 5) => true,
        _ => false,
      };

  bool get isHeatMetal =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'heat metal';

  bool get isFlamingSphere =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'flaming sphere';

  bool get isSpiritGuardians =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'spirit guardians';

  bool get isBanishment =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'banishment';

  bool get isSearingSmite =>
      level == 1 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      (savingThrowAbility == null ||
          savingThrowAbility == Ability.constitution) &&
      normalizedName(name) == 'searing smite';

  bool get isShiningSmite =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'shining smite';

  bool get isMagicWeapon =>
      level == 2 &&
      !concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'magic weapon';

  bool get isShillelagh =>
      isCantrip &&
      !concentration &&
      rollModifier == null &&
      !deriveAttackModifier &&
      damageFormula == null &&
      normalizedName(name) == 'shillelagh';

  bool get isProduceFlame =>
      isCantrip &&
      !concentration &&
      savingThrowAbility == null &&
      rollModifier == null &&
      (damageFormula == null || damageFormula == '1d8') &&
      normalizedName(name) == 'produce flame';

  bool get isVampiricTouch =>
      level == 3 &&
      concentration &&
      savingThrowAbility == null &&
      (damageFormula == null || damageFormula == '3d6') &&
      normalizedName(name) == 'vampiric touch';

  bool get isFlameBlade =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'flame blade';

  bool get isSpiritualWeapon =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      rollModifier == null &&
      !deriveAttackModifier &&
      normalizedName(name) == 'spiritual weapon';

  bool get isSunbeam =>
      level == 6 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'sunbeam';

  bool get isHeroism =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'heroism';

  bool get isEnhanceAbility =>
      level == 2 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'enhance ability';

  bool get isProtectionFromEnergy =>
      level == 3 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'protection from energy';

  bool get isStoneskin =>
      level == 4 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'stoneskin';

  bool get isProtectionFromEvilAndGood =>
      level == 1 &&
      concentration &&
      damageFormula == null &&
      normalizedName(name) == 'protection from evil and good';
  static const originGrantPrefix = 'whetstone:origin:';
  bool get isOriginGrant => id.startsWith(originGrantPrefix);
  static const circleGrantPrefix = 'whetstone:circle-spell:';
  bool get isCircleGrant => id.startsWith(circleGrantPrefix);
  static const draconicGrantPrefix = 'whetstone:draconic-spell:';
  bool get isDraconicGrant => id.startsWith(draconicGrantPrefix);
  static const lifeDomainGrantPrefix = 'whetstone:life-domain-spell:';
  bool get isLifeDomainGrant => id.startsWith(lifeDomainGrantPrefix);
  static const rangerGrantPrefix = 'whetstone:ranger-spell:';
  bool get isRangerGrant => id.startsWith(rangerGrantPrefix);
  static const paladinGrantPrefix = 'whetstone:paladin-spell:';
  bool get isPaladinGrant => id.startsWith(paladinGrantPrefix);
  static const bardDiscoveryPrefix = 'whetstone:bard-discovery:';
  bool get isBardDiscovery => id.startsWith(bardDiscoveryPrefix);
  static const bardWordsPrefix = 'whetstone:bard-words:';
  bool get isBardCreationWord => id.startsWith(bardWordsPrefix);
  static const fiendGrantPrefix = 'whetstone:fiend-spell:';
  bool get isFiendGrant => id.startsWith(fiendGrantPrefix);
  static const contactPatronSpellId =
      'whetstone:warlock-spell:contact-other-plane';
  bool get isPatronContact => id == contactPatronSpellId;
  static const mysticArcanumPrefix = 'whetstone:mystic-arcanum:';
  bool get isMysticArcanum => id.startsWith(mysticArcanumPrefix);
  static const invocationSpellPrefix = 'whetstone:invocation-spell:';
  bool get isInvocationSpell => id.startsWith(invocationSpellPrefix);
  static const pactTomeSpellPrefix = 'whetstone:pact-tome:';
  bool get isPactTomeSpell => id.startsWith(pactTomeSpellPrefix);
  static const inventoryScrollReferencePrefix = 'whetstone:inventory-scroll:';
  bool get isInventoryScrollReference =>
      id.startsWith(inventoryScrollReferencePrefix);
  static const magicItemReferencePrefix = 'whetstone:magic-item-spell:';
  bool get isMagicItemReference => id.startsWith(magicItemReferencePrefix);
  int? get magicItemSaveDc {
    if (!isMagicItemReference) return null;
    final dc = int.tryParse(
      id.substring(magicItemReferencePrefix.length).split(':').first,
    );
    return dc != null && dc >= 1 && dc <= 30 ? dc : null;
  }

  String get freeCastResourceId => 'whetstone:free-cast:$id';
  bool get isClassGrant =>
      isCircleGrant ||
      isDraconicGrant ||
      isLifeDomainGrant ||
      isOriginGrant ||
      isRangerGrant ||
      isPaladinGrant ||
      isBardDiscovery ||
      isBardCreationWord ||
      isFiendGrant ||
      isPatronContact ||
      isMysticArcanum ||
      isInvocationSpell ||
      isPactTomeSpell;
  bool get isWizardMasteryCandidate =>
      !isClassGrant &&
      (level == 1 || level == 2) &&
      castingAbility == Ability.intelligence &&
      {'action', '1 action'}.contains(castingTime?.trim().toLowerCase());
  bool get isWizardSignatureCandidate =>
      !isClassGrant && level == 3 && castingAbility == Ability.intelligence;
  static const fiendGrantLevels = {
    'Burning Hands': 3,
    'Command': 3,
    'Scorching Ray': 3,
    'Suggestion': 3,
    'Fireball': 5,
    'Stinking Cloud': 5,
    'Fire Shield': 7,
    'Wall of Fire': 7,
    'Geas': 9,
    'Insect Plague': 9,
  };
  static const lifeDomainGrants = {
    'aid': (3, 2),
    'bless': (3, 1),
    'cure wounds': (3, 1),
    'lesser restoration': (3, 2),
    'mass healing word': (5, 3),
    'revivify': (5, 3),
    'aura of life': (7, 4),
    'death ward': (7, 4),
    'greater restoration': (9, 5),
    'mass cure wounds': (9, 5),
  };
  static String normalizedName(String name) =>
      name.trim().toLowerCase().replaceAll('’', "'");
  static const draconicGrants = {
    'alter self': (3, 2),
    'chromatic orb': (3, 1),
    'command': (3, 1),
    "dragon's breath": (3, 2),
    'fear': (5, 3),
    'fly': (5, 3),
    'arcane eye': (7, 4),
    'charm monster': (7, 4),
    'legend lore': (9, 5),
    'summon dragon': (9, 5),
  };

  bool get hasCostlyOrConsumedMaterial {
    final description = components;
    if (description == null) return false;
    final material = description.replaceAll(
      RegExp(
        r'\b(?:(?:is|are|do|does)\s+)?not\s+(?:consume|consumed)\b'
        r'|\b(?:doesn.t|isn.t|aren.t|don.t)\s+(?:consume|consumed)\b',
        caseSensitive: false,
      ),
      '',
    );
    return RegExp(
      r'\b\d[\d,]*(?:\.\d+)?\+?\s*(?:[csegp]p|(?:copper|silver|electrum|gold|platinum) pieces?)\b'
      r'|\b(?:consumes?|consumed|consuming)\b',
      caseSensitive: false,
    ).hasMatch(material);
  }

  @override
  final String id;

  @override
  final String name;

  final int level;
  final bool prepared;
  final bool concentration;
  final bool repeatableEffect;
  final bool rollEffectOnCast;
  final bool ritual;
  final Ability? castingAbility;
  final bool deriveAttackModifier;
  final bool scaleCantripDamage;
  final int additionalDicePerSlotLevel;
  final bool addCastingModifierToDamage;
  final Ability? savingThrowAbility;
  final bool halfDamageOnSave;
  final String? castingTime;
  final String? range;
  final String? duration;
  final String? components;

  @override
  final int? rollModifier;

  @override
  final String? damageFormula;

  @override
  final String? damageType;

  @override
  final String summary;

  const Spell({
    required this.id,
    required this.name,
    required this.level,
    required this.prepared,
    this.concentration = false,
    this.repeatableEffect = false,
    this.rollEffectOnCast = false,
    this.ritual = false,
    this.castingAbility,
    this.deriveAttackModifier = false,
    this.scaleCantripDamage = false,
    this.additionalDicePerSlotLevel = 0,
    this.addCastingModifierToDamage = false,
    this.savingThrowAbility,
    this.halfDamageOnSave = false,
    this.castingTime,
    this.range,
    this.duration,
    this.components,
    required this.summary,
    this.rollModifier,
    this.damageFormula,
    this.damageType,
  });

  bool get canMoveConcentrationTarget =>
      concentration &&
      switch (name.trim().toLowerCase().replaceAll('’', "'")) {
        'hex' || "hunter's mark" || 'delayed blast fireball' => true,
        _ => false,
      };

  bool get isCantrip => level == 0;
  Spell withPrepared(bool value) => _copyPrepared(value);

  String? get areaDamageGuidance {
    if (!rollEffectOnCast ||
        !halfDamageOnSave ||
        !(_hasReferenceAttribution ||
            isOriginGrant ||
            isCircleGrant ||
            id.startsWith('whetstone:quick:'))) {
      return null;
    }
    return switch ((normalizedName(name), level, savingThrowAbility)) {
      ('flame strike', 5, Ability.dexterity) =>
        'Confirm creatures inside the 10-ft.-radius, 40-ft.-high Cylinder.',
      ('meteor swarm', 9, Ability.dexterity) =>
        'Choose four visible points within one mile. A creature in overlapping 40-ft.-radius Spheres is affected once. Unattended nonmagical objects take damage and ignite if flammable.',
      ('burning hands', 1, Ability.dexterity) =>
        'Confirm creatures in the 15-ft. cone. Unattended flammable objects in the cone ignite.',
      ('fireball', 3, Ability.dexterity) =>
        'Confirm creatures in the 20-ft.-radius Sphere. Unattended flammable objects in the area ignite.',
      ('lightning bolt', 3, Ability.dexterity) =>
        'Confirm creatures in the 100-ft. by 5-ft. Line. Unattended flammable objects in the line ignite.',
      ('shatter', 2, Ability.constitution) =>
        'Confirm creatures in the 10-ft.-radius Sphere. Constructs have Disadvantage. Unattended nonmagical objects there also take the damage.',
      ('thunderwave', 1, Ability.constitution) =>
        'Confirm creatures in the 15-ft. Cube. Push each failed-save creature and each unsecured object entirely inside 10 ft. away. The boom carries 300 ft.',
      _ => null,
    };
  }

  Spell recoverReferenceDamage() {
    if (damageFormula != null ||
        rollModifier != null ||
        deriveAttackModifier ||
        !(_hasReferenceAttribution ||
            isOriginGrant ||
            id.startsWith('whetstone:quick:'))) {
      return this;
    }
    final _ReferenceDamage? damage = switch ((
      normalizedName(name),
      level,
      concentration,
    )) {
      ('chill touch', 0, false) => (
        formula: '1d10',
        type: 'necrotic',
        save: null,
        repeat: false,
      ),
      ('poison spray', 0, false) => (
        formula: '1d12',
        type: 'poison',
        save: null,
        repeat: false,
      ),
      ('burning hands', 1, false) => (
        formula: '3d6',
        type: 'fire',
        save: Ability.dexterity,
        repeat: false,
      ),
      ('fireball', 3, false) => (
        formula: '8d6',
        type: 'fire',
        save: Ability.dexterity,
        repeat: false,
      ),
      ('lightning bolt', 3, false) => (
        formula: '8d6',
        type: 'lightning',
        save: Ability.dexterity,
        repeat: false,
      ),
      ('shatter', 2, false) => (
        formula: '3d8',
        type: 'thunder',
        save: Ability.constitution,
        repeat: false,
      ),
      ('thunderwave', 1, false) => (
        formula: '2d8',
        type: 'thunder',
        save: Ability.constitution,
        repeat: false,
      ),
      ('ice storm', 4, false) => (
        formula: '2d10',
        type: 'bludgeoning',
        save: Ability.dexterity,
        repeat: false,
      ),
      ('wall of fire', 4, true) => (
        formula: '5d8',
        type: 'fire',
        save: Ability.dexterity,
        repeat: true,
      ),
      ('flame strike', 5, false) => (
        formula: '5d6',
        type: 'fire',
        save: Ability.dexterity,
        repeat: false,
      ),
      ('meteor swarm', 9, false) => (
        formula: '20d6',
        type: 'fire',
        save: Ability.dexterity,
        repeat: false,
      ),
      ('wall of thorns', 6, true) => (
        formula: '7d8',
        type: 'piercing',
        save: Ability.dexterity,
        repeat: true,
      ),
      ('blade barrier', 6, true) => (
        formula: '6d10',
        type: 'force',
        save: Ability.dexterity,
        repeat: true,
      ),
      ('incendiary cloud', 8, true) => (
        formula: '10d8',
        type: 'fire',
        save: Ability.dexterity,
        repeat: true,
      ),
      ('cloudkill', 5, true) => (
        formula: '5d8',
        type: 'poison',
        save: Ability.constitution,
        repeat: true,
      ),
      ('insect plague', 5, true) => (
        formula: '4d10',
        type: 'piercing',
        save: Ability.constitution,
        repeat: true,
      ),
      _ => null,
    };
    if (damage == null ||
        (savingThrowAbility != null && savingThrowAbility != damage.save)) {
      return this;
    }
    return _copyPrepared(prepared, referenceDamage: damage);
  }

  Spell _copyPrepared(bool value, {_ReferenceDamage? referenceDamage}) => Spell(
    id: id,
    name: name,
    level: level,
    prepared: value,
    summary: referenceDamage != null
        ? summary.replaceFirst(
            'Resolve effects at the table; this template does not add automatic damage or healing.',
            'Use the spell’s damage controls and confirm affected creatures at the table.',
          )
        : summary,
    concentration: concentration,
    repeatableEffect: referenceDamage?.repeat ?? repeatableEffect,
    rollEffectOnCast:
        (referenceDamage != null && referenceDamage.save != null) ||
        rollEffectOnCast,
    ritual: ritual,
    castingAbility: castingAbility,
    deriveAttackModifier:
        (referenceDamage != null && referenceDamage.save == null) ||
        deriveAttackModifier,
    scaleCantripDamage:
        (referenceDamage != null && isCantrip) || scaleCantripDamage,
    additionalDicePerSlotLevel: referenceDamage == null
        ? additionalDicePerSlotLevel
        : isCantrip ||
              {
                'blade barrier',
                'incendiary cloud',
              }.contains(normalizedName(name))
        ? 0
        : 1,
    addCastingModifierToDamage: addCastingModifierToDamage,
    savingThrowAbility: referenceDamage?.save ?? savingThrowAbility,
    halfDamageOnSave:
        (referenceDamage != null && referenceDamage.save != null) ||
        halfDamageOnSave,
    castingTime: castingTime,
    range: range,
    duration: duration,
    components: components,
    rollModifier: rollModifier,
    damageFormula: referenceDamage?.formula ?? damageFormula,
    damageType: referenceDamage?.type ?? damageType,
  );
  bool get isAvailableInCombat => isCantrip || prepared;

  String get levelLabel => isCantrip ? 'Cantrip' : 'Level $level';

  int get scrollSaveDc => switch (level) {
    <= 2 => 13,
    <= 4 => 15,
    <= 6 => 17,
    <= 8 => 18,
    _ => 19,
  };

  int get scrollAttackBonus => scrollSaveDc - 8;

  @override
  CharacterActionType get type => CharacterActionType.spell;
}
