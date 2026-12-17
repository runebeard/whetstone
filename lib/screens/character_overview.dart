import 'dart:async';
import 'dart:math' as math;
import '../models/turn_movement.dart';
import '../widgets/turn_movement_card.dart';

import 'package:flutter/foundation.dart' show mapEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/class_spells.dart';
import '../content/beta5_spell_reference.dart';
import '../content/inventory_scroll_spells.dart';
import '../widgets/beta5_spell_reference_picker.dart';
import '../content/quick_create.dart'
    show
        fullPreparationClasses,
        preparedCatalogOptions,
        preparedCatalogSpell,
        preparedCatalogSpellPrefix,
        preparedCatalogSpellLevel,
        quickCastingAbility,
        quickSpellCount;
import '../content/epic_boon_grants.dart';
import '../content/origin_grants.dart';
import '../content/origin_timed_traits.dart';
import '../content/origin_combat_traits.dart';
import '../content/ranger_spells.dart';
import '../content/paladin_spells.dart';
import '../content/warlock_spells.dart';
import '../content/warlock_invocations.dart';
import '../content/pact_weapon.dart';
import '../models/pact_weapon_bond.dart';
import '../widgets/book_of_shadows_picker.dart';
import '../content/wizard_signature_spells.dart';
import '../content/ranger_training.dart';
import '../content/rogue_language.dart';
import '../content/druidic_warrior.dart';
import '../content/ranger_fighting_style.dart';
import '../widgets/ranger_archery_dialog.dart';
import '../widgets/warrior_cantrips_dialog.dart';
import '../widgets/hunter_superior_prey_dialog.dart';
import '../widgets/ranger_training_dialog.dart';
import '../content/origin_spell_metadata.dart';
import '../models/origin_dice_roller.dart';
import '../content/wild_shape_forms.dart';
import '../models/form_profile.dart';
import '../models/form_card_stats.dart';
import '../models/srd_familiar.dart';
import '../models/otherworldly_steed.dart';
import '../widgets/otherworldly_steed_dialog.dart';
import '../widgets/otherworldly_steeds_section.dart';
import '../widgets/srd_familiars_section.dart';
import '../widgets/form_card_stats_dialog.dart';
import '../widgets/form_profile_dialog.dart';
import '../modes/combat_mode.dart';
import '../modes/exploration_mode.dart';
import '../modes/profile_mode.dart';
import '../modes/spellbook_mode.dart';
import '../models/ability.dart';
import '../models/epic_boon.dart';
import '../models/built_in_class.dart';
import '../widgets/stat_edit_dialog.dart';
import '../models/authored_class.dart';
import '../models/character.dart';
import '../models/character_biography.dart';
import '../models/character_origin.dart';
import '../models/character_action.dart';
import '../models/check_roll.dart';
import '../models/cunning_strike.dart';
import '../widgets/sneak_attack_dialog.dart';
import '../models/content_pack.dart';
import '../models/character_resource.dart';
import '../models/character_session.dart';
import '../models/beast_swallow_state.dart';
import '../models/character_mode.dart';
import '../models/character_state.dart';
import '../models/feature.dart';
import '../models/inventory_item.dart';
import '../models/currency_purse.dart';
import '../models/journal_entry.dart';
import '../models/library_content_copy.dart';
import '../models/metamagic.dart';
import '../models/rest.dart';
import '../models/roll_notice.dart';
import '../models/skill.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import '../models/weapon.dart';
import '../models/session_event.dart';
import '../services/session_event_recorder.dart';
import '../services/roll_feedback.dart';

import '../widgets/dialogue_action_button.dart';
import '../widgets/empowered_spell_dialog.dart';
import '../widgets/ability_score_editor_dialog.dart';
import '../widgets/action_details_dialog.dart';
import '../widgets/feature_editor_dialog.dart';
import '../widgets/journal_entry_details_dialog.dart';
import '../widgets/journal_entry_editor_dialog.dart';
import '../widgets/library_content_picker.dart';
import '../widgets/resource_adjust_dialog.dart';
import '../widgets/rest_confirmation_dialog.dart';
import '../widgets/musician_performance_dialog.dart';
import '../widgets/grapple_escape_dialog.dart';
import '../widgets/wild_shape_known_forms_dialog.dart';
import '../widgets/wild_shape_reference_card.dart';
import '../widgets/form_hp_maximum_dialog.dart';
import '../models/form_hit_points.dart';
import '../models/form_condition_state.dart';
import '../widgets/conditions_dialog.dart';
import '../widgets/roll_notice_stack.dart';
import '../widgets/spell_editor_dialog.dart';
import 'character_advancement.dart';
import 'session_timeline.dart';

part 'character_overview_inventory.dart';

class CharacterOverview extends StatefulWidget {
  final Character character;
  final CharacterSession initialSession;
  final ValueChanged<CharacterSession> onSessionChanged;
  final ValueChanged<Character> onCharacterChanged;
  final DiceRoller? diceRoller;
  final List<ContentPack> contentPacks;
  final bool rollSoundsEnabled;
  final bool rollHapticsEnabled;

  const CharacterOverview({
    super.key,
    required this.character,
    required this.initialSession,
    required this.onSessionChanged,
    required this.onCharacterChanged,
    this.diceRoller,
    this.contentPacks = const [],
    this.rollSoundsEnabled = true,
    this.rollHapticsEnabled = true,
  });

  @override
  State<CharacterOverview> createState() => _CharacterOverviewState();
}

class _CharacterOverviewState extends State<CharacterOverview>
    with _InventoryActions {
  late CharacterMode currentMode;
  late int combatRound;
  int? combatInitiative;
  String? readiedAction;
  String? readiedEffect;
  TurnMovement turnMovement = const TurnMovement();
  int movementEpoch = 0;

  String get movementActorKey =>
      activeWildShape == null ? 'owner' : 'form:${activeWildShape!.name}';
  String get movementActorLabel => activeWildShape == null
      ? 'Character'
      : 'Wild Shape: ${activeWildShape!.name}';
  bool get usesRovingSpeeds => activeWildShape == null && character.hasRoving;
  bool get hasGiftOfTheDepths => knownWarlockInvocations(
    character,
  ).contains(WarlockInvocation.giftOfTheDepths);
  Set<String> get movementActorConditions => activeWildShape == null
      ? characterState.activeConditions
      : formConditionsState?.conditions ?? const <String>{};

  String? get speedBlockingCondition {
    if (characterState.hasTimedCondition(hasteLethargyCondition)) {
      return hasteLethargyCondition;
    }
    return movementActorConditions
        .where(
          const {
            'Grappled',
            'Restrained',
            'Paralyzed',
            'Petrified',
            'Unconscious',
          }.contains,
        )
        .firstOrNull;
  }

  bool get selfGaseous => characterState.hasSelfGaseousFormFor(character);

  int get gaseousFlySpeed => movementBlocked
      ? 0
      : math.max(0, 10 - characterState.exhaustionSpeedReduction);

  bool get movementBlocked =>
      characterState.exhaustionLevel >= 6 || speedBlockingCondition != null;

  int get movementSpeedAdjustment {
    final originBonus = characterState.wildShapeForm == null
        ? originWalkingSpeedBonusFor(character, characterState)
        : 0;
    final rovingBonus = usesRovingSpeeds ? character.rovingSpeedBonus : 0;
    final fastMovementBonus = activeWildShape == null
        ? character.fastMovementSpeedBonus
        : 0;
    final longstriderBonus =
        characterState.hasTimedCondition(longstriderCondition) ? 10 : 0;
    final monkBonus =
        activeWildShape == null &&
            character.monkUnarmoredConfirmed &&
            !character.heavyArmourConfirmed
        ? character.monkUnarmoredMovement
        : 0;
    return originBonus +
        rovingBonus +
        fastMovementBonus +
        longstriderBonus +
        monkBonus -
        characterState.exhaustionSpeedReduction;
  }

  FormCardStats? get movementFormStats {
    final form = activeWildShape;
    if (form == null) return null;
    final reference = FormCardStats.fromReference(form);
    return formCardStats?.withReferenceMovement(reference) ?? reference;
  }

  int adjustedMovementSpeed(int base) => movementBlocked
      ? 0
      : ((base + movementSpeedAdjustment) *
                (characterState.hasSelfHasteFor(character) ? 2 : 1))
            .clamp(0, FormCardStats.limit);

  int get movementReferenceSpeed => adjustedMovementSpeed(
    movementFormStats?.walkingSpeed ?? character.baseWalkingSpeed,
  );

  int get recordedWalkingSpeed => movementBlocked || selfGaseous
      ? 0
      : turnMovement.walkingSpeeds[movementActorKey] ?? movementReferenceSpeed;

  Map<String, int> get alternateMovementSpeeds {
    if (selfGaseous) return {'Flying': gaseousFlySpeed};
    final form = movementFormStats;
    final walking = recordedWalkingSpeed;
    final spell = activeConcentrationSpell;
    final selfConcentration =
        characterState.concentrationTarget == 'Self' &&
        characterState.canConcentrate &&
        spell != null;
    final spellFlight = selfConcentration && isFlySpell(spell);
    final spellClimb = selfConcentration && spell.isSpiderClimb;
    final swimmingMatchesWalking = characterState.hasTimedCondition(
      freedomOfMovementCondition,
    );
    if (form != null) {
      final fly = form.flyingSpeed;
      final swim = form.swimmingSpeed;
      final climb = activeWildShape?.climbingSpeed;
      return {
        if (spellFlight || fly != null)
          'Flying': math.max(
            spellFlight ? adjustedMovementSpeed(60) : 0,
            fly == null ? 0 : adjustedMovementSpeed(fly),
          ),
        if (spellClimb || climb != null)
          'Climbing': math.max(
            spellClimb ? walking : 0,
            climb == null ? 0 : adjustedMovementSpeed(climb),
          ),
        if (swimmingMatchesWalking || swim != null)
          'Swimming': math.max(
            swimmingMatchesWalking ? walking : 0,
            swim == null ? 0 : adjustedMovementSpeed(swim),
          ),
      };
    }
    final originFlight = characterState.hasTimedCondition(
      draconicFlightCondition,
    );
    final wingsSpeed = dragonWingsActive || spellFlight
        ? adjustedMovementSpeed(60)
        : null;
    return {
      if (originFlight || wingsSpeed != null)
        'Flying': math.max(originFlight ? walking : 0, wingsSpeed ?? 0),
      if (usesRovingSpeeds || spellClimb) 'Climbing': walking,
      if (usesRovingSpeeds || hasGiftOfTheDepths || swimmingMatchesWalking)
        'Swimming': walking,
    };
  }

  Future<void> editBaseWalkingSpeed() async {
    final reference = character.origin?.speed ?? 30;
    final result = await showDialog<(bool, int)>(
      context: context,
      builder: (_) => TurnWalkingSpeedDialog(
        initial: character.baseWalkingSpeed,
        reference: reference,
        actor: character.origin?.speciesName ?? 'Default',
        title: 'Base walking Speed',
        guidance:
            'Set the character’s permanent walking Speed before class bonuses, conditions or combat movement adjustments.',
        resetLabel: character.origin == null
            ? 'Use default Speed'
            : 'Use origin Speed',
        saveLabel: 'Save Speed',
        inputLabel: 'Base walking Speed (ft.)',
      ),
    );
    if (!mounted || result == null) return;
    final (reset, speed) = result;
    final override = reset ? null : speed;
    if (character.walkingSpeedOverride == override) return;
    final updated = character.copyWith(
      walkingSpeedOverride: override,
      clearWalkingSpeedOverride: reset,
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.combat,
      'Base walking Speed updated',
      detail: '${updated.baseWalkingSpeed} ft.',
    );
  }

  void resetTurnMovement() {
    turnMovement = const TurnMovement();
    movementEpoch++;
  }

  Map<MovementMode, MovementAllowance> get movementSegmentAllowances {
    if (movementBlocked) return {};
    final alternate = alternateMovementSpeeds;
    MovementAllowance allowanceFor(int? matchingSpeed) {
      final hasMatchingSpeed = matchingSpeed != null && matchingSpeed > 0;
      return (
        remaining: turnMovement.remainingFor(
          hasMatchingSpeed ? matchingSpeed : recordedWalkingSpeed,
        ),
        hasMatchingSpeed: hasMatchingSpeed,
      );
    }

    final prone = !selfGaseous && movementActorConditions.contains('Prone');
    return {
      for (final mode in MovementMode.values)
        if ((!selfGaseous || mode == MovementMode.flying) &&
            (!prone || mode == MovementMode.crawling) &&
            (mode != MovementMode.flying || (alternate[mode.label] ?? 0) > 0))
          mode: allowanceFor(alternate[mode.label]),
    };
  }

  int get standUpMovementCost => recordedWalkingSpeed ~/ 2;

  bool get canStandUp =>
      currentMode == CharacterMode.combat &&
      recordedWalkingSpeed > 0 &&
      movementActorConditions.contains('Prone') &&
      turnMovement.remainingFor(recordedWalkingSpeed) >= standUpMovementCost;

  void standUp() {
    if (!canStandUp) return;
    final cost = standUpMovementCost;
    final activeForm = activeWildShape;
    final remainingConditions = {...movementActorConditions}..remove('Prone');
    setState(() {
      turnMovement = turnMovement.withSpentFeet(turnMovement.spentFeet + cost);
      if (activeForm != null) {
        formConditionsState = remainingConditions.isEmpty
            ? null
            : FormConditionState(
                formName: activeForm.name,
                conditions: remainingConditions,
              );
      }
    });
    if (activeForm == null) {
      updateCharacterState(
        characterState.copyWith(activeConditions: remainingConditions),
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Stood up',
      detail:
          '$cost ft. of movement spent · Prone ended for $movementActorLabel.',
    );
  }

  int movementJumpLimit(MovementMode mode, bool running) {
    final form = activeWildShape;
    if (form?.standingLeap case final leap?) {
      return mode == MovementMode.longJump ? leap.long : leap.high;
    }
    final runningLeap = form?.runningLongJump;
    if (mode == MovementMode.longJump && running && runningLeap != null) {
      return runningLeap;
    }
    final strength = form?.strength ?? character.scoreFor(Ability.strength);
    return mode.jumpLimit(
      strength: strength,
      modifier: form == null
          ? character.abilityModifierFor(Ability.strength)
          : strength ~/ 2 - 5,
      running: running,
    );
  }

  Future<void> recordMovementSegment() async {
    if (currentMode != CharacterMode.combat || movementBlocked) return;
    final modes = movementSegmentAllowances;
    if (modes.values.every((allowance) => allowance.remaining == 0)) return;
    final epoch = movementEpoch;
    final before = turnMovement;
    final actor = movementActorKey;
    final selection = await showDialog<(MovementMode, int, bool, bool)>(
      context: context,
      builder: (_) => RecordTurnMovementDialog(
        modes: modes,
        jumpLimitFor: movementJumpLimit,
        beastForm: activeWildShape != null,
        ignoresDifficultTerrain: characterState.hasTimedCondition(
          freedomOfMovementCondition,
        ),
      ),
    );
    if (!mounted ||
        selection == null ||
        currentMode != CharacterMode.combat ||
        movementEpoch != epoch ||
        actor != movementActorKey ||
        turnMovement != before) {
      return;
    }
    final (mode, feet, difficult, running) = selection;
    if (mode.isJump && feet > movementJumpLimit(mode, running)) {
      return;
    }
    final allowance = movementSegmentAllowances[mode];
    if (allowance == null) return;
    final terrainCost =
        difficult &&
        !characterState.hasTimedCondition(freedomOfMovementCondition);
    final cost =
        mode.costPerFoot(
          hasMatchingSpeed: allowance.hasMatchingSpeed,
          difficult: terrainCost,
        ) *
        feet;
    if (cost > allowance.remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The remaining movement changed. Review your current allowance.',
          ),
        ),
      );
      return;
    }
    setState(
      () => turnMovement = before.withSpentFeet(before.spentFeet + cost),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${mode.label} · $feet ft.',
      detail:
          '$cost ft. of movement spent${terrainCost ? ' through Difficult Terrain' : ''}.',
    );
  }

  Future<void> editMovementSpent() async {
    final epoch = movementEpoch;
    final before = turnMovement;
    final feet = await showDialog<int>(
      context: context,
      builder: (_) => StatEditDialog(
        title: 'Total feet of movement spent this turn',
        initialValue: before.spentFeet,
        allowZero: true,
      ),
    );
    if (!mounted ||
        feet == null ||
        currentMode != CharacterMode.combat ||
        movementEpoch != epoch ||
        turnMovement != before ||
        feet == before.spentFeet ||
        feet > TurnMovement.maximumSpentFeet) {
      return;
    }
    setState(() => turnMovement = before.withSpentFeet(feet));
    publishSession();
  }

  int get maximumRemainingMovement => [
    recordedWalkingSpeed,
    ...alternateMovementSpeeds.values,
  ].map(turnMovement.remainingFor).reduce(math.max);

  bool get canUseSpellJump =>
      currentMode == CharacterMode.combat &&
      !selfGaseous &&
      characterState.hasTimedCondition(jumpSpellCondition) &&
      !turnMovement.spellJumpUsed &&
      maximumRemainingMovement >= 10;

  void useSpellJump() {
    if (!canUseSpellJump) return;
    setState(() => turnMovement = turnMovement.useSpellJump());
    recordSessionEvent(
      SessionEventType.combat,
      'Jump · Up to 30 ft.',
      detail:
          'Spent 10 ft. of movement. Confirm distance and landing at the table.',
    );
  }

  bool get treeStrideActive =>
      activeConcentrationSpell?.isTreeStride == true &&
      characterState.canConcentrate;

  bool get canUseTreeStride =>
      currentMode == CharacterMode.combat &&
      treeStrideActive &&
      !turnMovement.treeStrideUsed &&
      maximumRemainingMovement >= 5;

  Future<void> useTreeStride() async {
    if (!canUseTreeStride) return;
    final before = turnMovement;
    final spellId = characterState.concentrationSpellId;
    final canExit = maximumRemainingMovement >= 10;
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Tree Stride · Choose an exit'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm living trees of the same kind, at least your size and within 500 ft. An exit is within 5 ft. of the chosen tree. Resolve exact positions at the table.',
            ),
          ),
          if (canExit)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Travel to the destination tree · Spend 10 ft.',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              canExit
                  ? 'Step back out of the entry tree · Spend 10 ft.'
                  : 'Emerge by the entry tree · Spend 5 ft.',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !canUseTreeStride ||
        turnMovement != before ||
        characterState.concentrationSpellId != spellId) {
      return;
    }
    setState(() => turnMovement = before.useTreeStride(spendToExit: canExit));
    recordSessionEvent(
      SessionEventType.combat,
      'Tree Stride · ${choice ? 'Destination tree' : 'Entry tree'}',
      detail:
          'Spent ${canExit ? 10 : 5} ft. of movement. Confirm your position outside the tree at the table.',
    );
  }

  bool get canCrossWaterWalkSurface =>
      currentMode == CharacterMode.combat &&
      characterState.hasTimedCondition(waterWalkCondition) &&
      characterState.canConcentrate &&
      !movementBlocked &&
      !usedCombatActions.contains(CombatActionCost.bonusAction);

  Future<void> crossWaterWalkSurface() async {
    if (!canCrossWaterWalkSurface) return;
    final round = combatRound;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Water Walk · Cross the surface'),
        children: [
          for (final direction in ['Enter the liquid', 'Rise to the surface'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, direction),
              child: Text(direction),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        combatRound != round ||
        !canCrossWaterWalkSurface) {
      return;
    }
    setState(() => usedCombatActions.add(CombatActionCost.bonusAction));
    recordSessionEvent(
      SessionEventType.combat,
      'Water Walk · $choice',
      detail:
          'Bonus Action spent. Resolve the movement and any local hazards at the table.',
    );
  }

  Future<void> editTurnWalkingSpeed() async {
    if (currentMode != CharacterMode.combat || speedBlockingCondition != null) {
      return;
    }
    final actor = movementActorKey;
    final epoch = movementEpoch;
    final before = turnMovement;
    final reference = movementReferenceSpeed;
    final result = await showDialog<(bool, int)>(
      context: context,
      builder: (_) => TurnWalkingSpeedDialog(
        initial: recordedWalkingSpeed,
        reference: reference,
        actor: movementActorLabel,
      ),
    );
    if (!mounted ||
        result == null ||
        currentMode != CharacterMode.combat ||
        movementEpoch != epoch ||
        movementActorKey != actor ||
        turnMovement != before ||
        speedBlockingCondition != null ||
        movementReferenceSpeed != reference) {
      return;
    }
    final value = result.$1 || result.$2 == reference ? null : result.$2;
    if (before.walkingSpeeds[actor] == value) return;
    setState(() => turnMovement = before.withSpeed(actor, value));
    recordSessionEvent(
      SessionEventType.combat,
      'Turn walking Speed updated',
      detail:
          '$movementActorLabel · ${value ?? reference} ft. · Current turn only.',
    );
  }

  late Set<CombatActionCost> usedCombatActions;
  bool hasteActionSpent = false;
  ActionSurgeState? actionSurge;
  final elementalAffinityUsedSpellIds = <String>{};
  bool wildResurgenceUsedThisTurn = false;
  bool primalStrikeUsedThisTurn = false;
  bool eldritchSmiteUsedThisTurn = false;
  bool lifedrinkerUsedThisTurn = false;
  bool divineStrikeUsedThisTurn = false;
  String? pendingClericVitalitySpellId;
  String? interveningSpellId;
  bool cleaveUsedThisTurn = false;
  bool nickUsedThisTurn = false;
  String? lightAttackWeaponId;
  bool sneakAttackUsedThisTurn = false;
  bool savageAttackerUsedThisTurn = false;
  bool tavernBrawlerPushUsedThisTurn = false;
  bool steadyAimAttackPending = false;
  bool selfRestorationUsedThisTurn = false;
  bool stunningStrikeUsedThisTurn = false;
  bool fleetStepUsedThisTurn = false;
  bool stepOfWindUsedThisTurn = false;
  bool attackRollMadeThisTurn = false;
  bool recklessAttackArmed = false;
  BrutalStrikeState brutalStrike = BrutalStrikeState.available;
  bool frenzyUsedThisTurn = false;
  bool colossusSlayerUsedThisTurn = false;
  bool superiorHunterPreyUsedThisTurn = false;
  bool hordeBreakerUsedThisTurn = false;
  bool hurlThroughHellUsedThisTurn = false;
  bool pactFamiliarAttackUsedThisTurn = false;
  bool levelledSpellCastThisTurn = false;
  bool concentrationStartedThisTurn = false;
  bool callLightningStorm = false;
  bool quickenedSpellUsedThisTurn = false;
  bool apotheosisUsedThisTurn = false;
  bool apotheosisArmed = false;
  String? quickeningSpellId;
  String? previewPairSpellId;
  Metamagic? previewPairOption;
  String? modifyingSpellId;
  Metamagic? castingMetamagic;
  String? transmutingDamageType;
  SpellSaveEffect? pendingSaveEffect;
  int flurryAttacksRemaining = 0;
  int attackActionAttacksRemaining = 0;
  int pactWeaponAttacksRemaining = 0;
  Map<String, int> beastMultiattackRemaining = {};
  bool beastMultiattackSaveUsed = false;
  Set<String> expendedBeastAttacks = {};
  Set<String> usedBeastDailyAbilities = {};
  BeastSwallowState? beastSwallowState;
  FormHitPoints? formHitPoints;
  FormConditionState? formConditionsState;
  FormProfile? formProfile;
  FormCardStats? formCardStats;
  late List<SrdFamiliar> srdFamiliars;
  late List<OtherworldlySteed> otherworldlySteeds;
  int formInstanceGeneration = 0;
  CheckRoll? tacticalMindCheck;
  CheckRoll? peerlessSkillRoll;
  CheckRoll? strokeOfLuckRoll;
  String? strokeOfLuckAttackKey;
  CheckRoll? darkLuckRoll;
  late final DiceRoller diceRoller;
  String? pendingCriticalActionKey;
  (String, int)? pendingAttackSlot;
  D20Mode nextRollMode = D20Mode.normal;
  bool luckyAdvantageArmed = false;
  String? pendingPreciseHunterTarget;
  final Map<String, int> vexTargets = {};
  final Map<String, int> studiedAttackTargets = {};
  String? armedStudiedAttackTarget;
  CheckRoll? pendingStudiedAttack;
  final Map<String, Set<WeaponMastery>> targetMasteryEffects = {};
  ProneTargetAttack? proneTargetAttack;
  String? armedLitTarget;
  String? armedVexTarget;
  late Character character;
  late CharacterState characterState;
  @override
  late List<InventoryItem> inventory;
  @override
  late List<InventoryItem> archivedInventory;
  late List<SessionEvent> timeline;
  final sessionEventRecorder = SessionEventRecorder();
  bool allowExit = false;
  bool exitPromptVisible = false;
  final List<RollNotice> rollNotices = [];
  final Map<int, List<Timer>> rollNoticeTimers = {};
  int nextRollNoticeId = 0;

  @override
  void initState() {
    super.initState();
    final originCharacter = withOriginGrants(widget.character);
    character = withWarlockInvocationResources(
      withWizardSignatureResources(withPaladinSpellGrants(originCharacter)),
    );
    if (widget.character.origin != null ||
        originCharacter.resources.length != widget.character.resources.length ||
        character.resources.length != originCharacter.resources.length ||
        character.spells.length != originCharacter.spells.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onCharacterChanged(character);
      });
    }
    elementalAffinityUsedSpellIds.addAll(
      widget.initialSession.elementalAffinityUsedSpellIds,
    );
    final missingMonkResources =
        [
              ...BuiltInClass.sorcerer
                  .classResources(
                    character.levelInClass('Sorcerer'),
                    subclass: character.subclasses['Sorcerer'],
                    charismaModifier: character.abilityModifierFor(
                      Ability.charisma,
                    ),
                  )
                  .where(
                    (resource) =>
                        resource.id == sorceryPointsResourceId ||
                        resource.id == sorcerousRestorationResourceId ||
                        resource.id == innateSorceryResourceId ||
                        resource.id == dragonWingsResourceId ||
                        resource.id == dragonCompanionResourceId,
                  ),
              ...BuiltInClass.warlock.classResources(
                character.levelInClass('Warlock'),
                charismaModifier: character.abilityModifierFor(
                  Ability.charisma,
                ),
                subclass: character.subclasses['Warlock'],
              ),
              ...BuiltInClass.barbarian
                  .classResources(
                    character.levelInClass('Barbarian'),
                    charismaModifier: 0,
                    subclass: character.subclasses['Barbarian'],
                  )
                  .where(
                    (resource) => resource.id == intimidatingPresenceResourceId,
                  ),
              ...BuiltInClass.wizard.classResources(
                character.levelInClass('Wizard'),
                charismaModifier: 0,
              ),
              ...BuiltInClass.rogue.classResources(
                character.levelInClass('Rogue'),
                charismaModifier: 0,
              ),
              ...BuiltInClass.bard.classResources(
                character.levelInClass('Bard'),
                charismaModifier: character.abilityModifierFor(
                  Ability.charisma,
                ),
              ),
              ...BuiltInClass.monk.classResources(
                character.levelInClass('Monk'),
                charismaModifier: 0,
                wisdomModifier: character.abilityModifierFor(Ability.wisdom),
                subclass: character.subclasses['Monk'],
              ),
            ]
            .where(
              (resource) =>
                  !character.resources.any((old) => old.id == resource.id),
            )
            .toList();
    if (missingMonkResources.isNotEmpty) {
      character = character.copyWith(
        resources: [...character.resources, ...missingMonkResources],
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onCharacterChanged(character);
      });
    }
    diceRoller = OriginDiceRoller(
      widget.diceRoller ?? RandomDiceRoller(),
      () => character.origin?.speciesId == 'halfling',
    );
    characterState = widget.initialSession.characterState
        .normalizeDragonCompanion(character)
        .normalizeSpellDamageTypes(character)
        .normalizeWildShape(character);
    if (character.heavyArmourConfirmed) {
      characterState = characterState.endRage();
    }
    characterState = normalizePactWeapon(characterState);
    characterState = normalizeGiftOfTheProtectors(characterState);
    characterState = normalizeOriginTimedTraits(character, characterState);
    characterState = normalizeRangerEffects(character, characterState);
    characterState = normalizeSacredWeapon(characterState);
    characterState = normalizeHolyNimbus(characterState);
    if (!widget.initialSession.isInCombat) {
      characterState = clearSmiteOfProtection(
        characterState.endSuperiorHunterDefense(),
      );
    }
    luckyAdvantageArmed =
        widget.initialSession.luckyAdvantageArmed && canUseLucky;
    if (!character.hasDragonWings) {
      characterState = characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(dragonWingsCondition),
      );
    }
    if (character.levelInClass('Sorcerer') < 1) {
      characterState = characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(innateSorceryCondition),
      );
    }
    combatRound = widget.initialSession.isInCombat
        ? widget.initialSession.combatRound
        : 1;
    callLightningStorm =
        activeConcentrationSpell?.isCallLightning == true &&
        widget.initialSession.callLightningStorm;
    if (widget.initialSession.isInCombat) {
      vexTargets.addAll(widget.initialSession.vexTargets);
      proneTargetAttack = widget.initialSession.proneTargetAttack;
      armedLitTarget = widget.initialSession.armedLitTarget;
      targetMasteryEffects.addAll({
        for (final entry in widget.initialSession.targetMasteryEffects.entries)
          entry.key: {...entry.value},
      });
      armedVexTarget = widget.initialSession.armedVexTarget;
      if (character.levelInClass('Fighter') >= 13) {
        studiedAttackTargets.addAll(widget.initialSession.studiedAttackTargets);
        armedStudiedAttackTarget =
            widget.initialSession.armedStudiedAttackTarget;
      }
      apotheosisUsedThisTurn = widget.initialSession.apotheosisUsedThisTurn;
      apotheosisArmed =
          widget.initialSession.apotheosisArmed &&
          !apotheosisUsedThisTurn &&
          character.levelInClass('Sorcerer') >= 20 &&
          characterState.activeConditions.contains(innateSorceryCondition);
      levelledSpellCastThisTurn =
          widget.initialSession.levelledSpellCastThisTurn;
      concentrationStartedThisTurn =
          widget.initialSession.concentrationStartedThisTurn;
      quickenedSpellUsedThisTurn =
          widget.initialSession.quickenedSpellUsedThisTurn;
      frenzyUsedThisTurn = widget.initialSession.frenzyUsedThisTurn;
      if (character.levelInClass('Barbarian') >= 9) {
        brutalStrike = widget.initialSession.brutalStrike;
      }
      colossusSlayerUsedThisTurn =
          widget.initialSession.colossusSlayerUsedThisTurn;
      superiorHunterPreyUsedThisTurn =
          widget.initialSession.superiorHunterPreyUsedThisTurn;
      hordeBreakerUsedThisTurn = widget.initialSession.hordeBreakerUsedThisTurn;
      hurlThroughHellUsedThisTurn =
          widget.initialSession.hurlThroughHellUsedThisTurn;
      pactFamiliarAttackUsedThisTurn =
          widget.initialSession.pactFamiliarAttackUsedThisTurn;
      attackRollMadeThisTurn =
          widget.initialSession.attackRollMadeThisTurn ||
          widget.initialSession.attackActionAttacksRemaining > 0;
      recklessAttackArmed =
          widget.initialSession.recklessAttackArmed &&
          !attackRollMadeThisTurn &&
          character.levelInClass('Barbarian') >= 2;
      fleetStepUsedThisTurn = widget.initialSession.fleetStepUsedThisTurn;
      stepOfWindUsedThisTurn = widget.initialSession.stepOfWindUsedThisTurn;
      combatInitiative = widget.initialSession.combatInitiative;
      readiedAction = widget.initialSession.readiedAction;
      readiedEffect = widget.initialSession.readiedEffect;
      turnMovement =
          widget.initialSession.turnMovement ??
          TurnMovement(
            dashes: characterState.activeConditions.contains(dashingCondition)
                ? 1
                : 0,
          );
      actionSurge = widget.initialSession.actionSurge;
      wildResurgenceUsedThisTurn =
          widget.initialSession.wildResurgenceUsedThisTurn;
      primalStrikeUsedThisTurn = widget.initialSession.primalStrikeUsedThisTurn;
      eldritchSmiteUsedThisTurn =
          widget.initialSession.eldritchSmiteUsedThisTurn;
      lifedrinkerUsedThisTurn = widget.initialSession.lifedrinkerUsedThisTurn;
      divineStrikeUsedThisTurn = widget.initialSession.divineStrikeUsedThisTurn;
      final pendingVitality =
          widget.initialSession.pendingClericVitalitySpellId;
      if (characterState.canConcentrate &&
          character.spells.any(
            (spell) =>
                spell.id == pendingVitality &&
                character.clericCantripVitalityFor(spell) > 0,
          )) {
        pendingClericVitalitySpellId = pendingVitality;
      }
      cleaveUsedThisTurn = widget.initialSession.cleaveUsedThisTurn;
      nickUsedThisTurn = widget.initialSession.nickUsedThisTurn;
      lightAttackWeaponId = widget.initialSession.lightAttackWeaponId;
      sneakAttackUsedThisTurn = widget.initialSession.sneakAttackUsedThisTurn;
      savageAttackerUsedThisTurn =
          widget.initialSession.savageAttackerUsedThisTurn;
      tavernBrawlerPushUsedThisTurn =
          widget.initialSession.tavernBrawlerPushUsedThisTurn;
      stunningStrikeUsedThisTurn =
          widget.initialSession.stunningStrikeUsedThisTurn;
      selfRestorationUsedThisTurn =
          widget.initialSession.selfRestorationUsedThisTurn;
      flurryAttacksRemaining = widget.initialSession.flurryAttacksRemaining
          .clamp(
            0,
            character.levelInClass('Monk') >= 10
                ? 3
                : character.levelInClass('Monk') >= 2
                ? 2
                : 0,
          );
      steadyAimAttackPending =
          widget.initialSession.steadyAimAttackPending &&
          characterState.activeConditions.contains(steadyAimCondition);
      attackActionAttacksRemaining = widget
          .initialSession
          .attackActionAttacksRemaining
          .clamp(0, character.attacksPerAction - 1);
      if (characterState.pactWeaponBond != null &&
          activeWildShape == null &&
          (widget.initialSession.usedCombatActions.contains(
                CombatActionCost.action,
              ) ||
              widget.initialSession.actionSurge == ActionSurgeState.spent)) {
        pactWeaponAttacksRemaining = widget
            .initialSession
            .pactWeaponAttacksRemaining
            .clamp(0, additionalPactWeaponAttacks);
      }
    }
    usedCombatActions = widget.initialSession.isInCombat
        ? {...widget.initialSession.usedCombatActions}
        : {};
    hasteActionSpent =
        widget.initialSession.isInCombat &&
        widget.initialSession.hasteActionSpent;
    inventory = [...widget.initialSession.inventory];
    archivedInventory = [...widget.initialSession.archivedInventory];
    timeline = [...widget.initialSession.timeline];
    currentMode = widget.initialSession.isInCombat
        ? CharacterMode.combat
        : CharacterMode.exploration;
    beastMultiattackRemaining = widget.initialSession.beastMultiattackRemaining;
    beastMultiattackRemaining = pendingBeastMultiattack;
    beastMultiattackSaveUsed = widget.initialSession
        .validBeastMultiattackSaveUsedFor(character);
    expendedBeastAttacks = widget.initialSession.validExpendedBeastAttacksFor(
      character,
    );
    usedBeastDailyAbilities = widget.initialSession
        .validUsedBeastDailyAbilitiesFor(character);
    beastSwallowState = widget.initialSession.validBeastSwallowFor(character);
    formHitPoints = widget.initialSession.validFormHitPointsFor(character);
    formProfile = widget.initialSession.validFormProfileFor(character);
    formCardStats = widget.initialSession.validFormCardStatsFor(character);
    srdFamiliars = [
      for (final familiar in widget.initialSession.srdFamiliars)
        if (!hasPactInvestment && familiar.pactMovement != null)
          familiar.withPactMovement(null)
        else
          familiar,
    ];
    otherworldlySteeds = [...widget.initialSession.otherworldlySteeds];
    formConditionsState = widget.initialSession.validFormConditionsFor(
      character,
    );
    final circleSpells = withClassSpells(character, characterState.druidLand);
    if (circleSpells.length != character.spells.length ||
        circleSpells.any(
          (spell) => !character.spells.any(
            (old) =>
                old.id == spell.id &&
                old.prepared == spell.prepared &&
                (!spell.isClassGrant ||
                    (old.summary == spell.summary &&
                        old.name == spell.name &&
                        old.level == spell.level &&
                        old.damageFormula == spell.damageFormula &&
                        old.damageType == spell.damageType &&
                        old.rollModifier == spell.rollModifier &&
                        old.deriveAttackModifier ==
                            spell.deriveAttackModifier &&
                        old.savingThrowAbility == spell.savingThrowAbility &&
                        old.rollEffectOnCast == spell.rollEffectOnCast &&
                        old.ritual == spell.ritual &&
                        old.repeatableEffect == spell.repeatableEffect &&
                        old.scaleCantripDamage == spell.scaleCantripDamage &&
                        old.additionalDicePerSlotLevel ==
                            spell.additionalDicePerSlotLevel &&
                        old.addCastingModifierToDamage ==
                            spell.addCastingModifierToDamage &&
                        old.halfDamageOnSave == spell.halfDamageOnSave &&
                        old.castingAbility == spell.castingAbility &&
                        old.concentration == spell.concentration &&
                        old.castingTime == spell.castingTime &&
                        old.range == spell.range &&
                        old.components == spell.components &&
                        old.duration == spell.duration)),
          ),
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          saveSpellChanges(circleSpells, characterState.pinnedActionKeys);
        }
      });
    }
    if (formCardStats != widget.initialSession.formCardStats ||
        formProfile != widget.initialSession.formProfile ||
        formConditionsState != widget.initialSession.formConditions ||
        formHitPoints != widget.initialSession.formHitPoints ||
        beastSwallowState != widget.initialSession.beastSwallow ||
        usedBeastDailyAbilities.length !=
            widget.initialSession.usedBeastDailyAbilities.length ||
        expendedBeastAttacks.length !=
            widget.initialSession.expendedBeastAttacks.length ||
        beastMultiattackRemaining.length !=
            widget.initialSession.beastMultiattackRemaining.length ||
        beastMultiattackSaveUsed !=
            widget.initialSession.beastMultiattackSaveUsed ||
        characterState.wildShapeForm !=
            widget.initialSession.characterState.wildShapeForm ||
        luckyAdvantageArmed != widget.initialSession.luckyAdvantageArmed ||
        characterState.activeConditions.length !=
            widget.initialSession.characterState.activeConditions.length ||
        !characterState.canConcentrate ||
        apotheosisArmed != widget.initialSession.apotheosisArmed ||
        characterState.spellSaveEffects.length !=
            widget.initialSession.characterState.spellSaveEffects.length ||
        characterState.spellDamageTypes.length !=
            widget.initialSession.characterState.spellDamageTypes.length ||
        characterState.dragonCompanionSpellId !=
            widget.initialSession.characterState.dragonCompanionSpellId ||
        characterState.fiendishResistance != null ||
        characterState.fiendishResilienceAvailable ||
        characterState.activeConditions.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) updateCharacterState(characterState);
      });
    }
  }

  @override
  void dispose() {
    for (final timers in rollNoticeTimers.values) {
      for (final timer in timers) {
        timer.cancel();
      }
    }
    super.dispose();
  }

  void publishSession() {
    if (formCardStats != null &&
        (!characterState.canConcentrate ||
            activeWildShape?.name != formCardStats!.formName)) {
      formCardStats = null;
    }
    if (formProfile != null &&
        (!characterState.canConcentrate ||
            activeWildShape?.name != formProfile!.formName)) {
      formProfile = null;
    }
    if (formConditionsState != null &&
        (!characterState.canConcentrate ||
            activeWildShape?.name != formConditionsState!.formName)) {
      formConditionsState = null;
    }
    if (formHitPoints != null &&
        (!characterState.canConcentrate ||
            activeWildShape?.name != formHitPoints!.formName)) {
      formHitPoints = null;
    }
    if (activeWildShape?.swallow == null || !characterState.canConcentrate) {
      beastSwallowState = null;
    } else if (beastSwallowState != null &&
        beastSwallowState!.formName != activeWildShape!.name) {
      beastSwallowState = BeastSwallowState(formName: activeWildShape!.name);
    }
    usedBeastDailyAbilities = characterState.canConcentrate
        ? usedBeastDailyAbilities.intersection(
            activeWildShape?.dailyAbilityKeys ?? {},
          )
        : {};
    expendedBeastAttacks = characterState.canConcentrate
        ? expendedBeastAttacks.intersection(
            activeWildShape?.rechargeAbilities.keys.toSet() ?? {},
          )
        : {};
    beastMultiattackRemaining = pendingBeastMultiattack;
    if (beastMultiattackRemaining.isEmpty ||
        activeWildShape?.saveAction?.replacesMultiattackAttackId == null) {
      beastMultiattackSaveUsed = false;
    }
    widget.onSessionChanged(
      CharacterSession(
        elementalAffinityUsedSpellIds: {...elementalAffinityUsedSpellIds},
        characterState: characterState,
        inventory: [...inventory],
        archivedInventory: [...archivedInventory],
        isInCombat: currentMode == CharacterMode.combat,
        luckyAdvantageArmed: luckyAdvantageArmed,
        combatRound: combatRound,
        vexTargets: Map.unmodifiable(vexTargets),
        proneTargetAttack: proneTargetAttack,
        armedLitTarget: armedLitTarget,
        targetMasteryEffects: {
          for (final entry in targetMasteryEffects.entries)
            entry.key: {...entry.value},
        },
        armedVexTarget: armedVexTarget,
        studiedAttackTargets: Map.unmodifiable(studiedAttackTargets),
        armedStudiedAttackTarget: armedStudiedAttackTarget,
        combatInitiative: combatInitiative,
        readiedAction: readiedAction,
        readiedEffect: readiedEffect,
        turnMovement: turnMovement,
        usedCombatActions: {...usedCombatActions},
        hasteActionSpent: hasteActionSpent,
        actionSurge: actionSurge,
        wildResurgenceUsedThisTurn: wildResurgenceUsedThisTurn,
        primalStrikeUsedThisTurn: primalStrikeUsedThisTurn,
        eldritchSmiteUsedThisTurn: eldritchSmiteUsedThisTurn,
        lifedrinkerUsedThisTurn: lifedrinkerUsedThisTurn,
        divineStrikeUsedThisTurn: divineStrikeUsedThisTurn,
        pendingClericVitalitySpellId: pendingClericVitalitySpellId,
        cleaveUsedThisTurn: cleaveUsedThisTurn,
        nickUsedThisTurn: nickUsedThisTurn,
        lightAttackWeaponId: lightAttackWeaponId,
        sneakAttackUsedThisTurn: sneakAttackUsedThisTurn,
        savageAttackerUsedThisTurn: savageAttackerUsedThisTurn,
        tavernBrawlerPushUsedThisTurn: tavernBrawlerPushUsedThisTurn,
        steadyAimAttackPending: steadyAimAttackPending,
        selfRestorationUsedThisTurn: selfRestorationUsedThisTurn,
        stunningStrikeUsedThisTurn: stunningStrikeUsedThisTurn,
        fleetStepUsedThisTurn: fleetStepUsedThisTurn,
        stepOfWindUsedThisTurn: stepOfWindUsedThisTurn,
        attackRollMadeThisTurn: attackRollMadeThisTurn,
        recklessAttackArmed: recklessAttackArmed,
        brutalStrike: brutalStrike,
        frenzyUsedThisTurn: frenzyUsedThisTurn,
        colossusSlayerUsedThisTurn: colossusSlayerUsedThisTurn,
        superiorHunterPreyUsedThisTurn: superiorHunterPreyUsedThisTurn,
        hordeBreakerUsedThisTurn: hordeBreakerUsedThisTurn,
        hurlThroughHellUsedThisTurn: hurlThroughHellUsedThisTurn,
        pactFamiliarAttackUsedThisTurn: pactFamiliarAttackUsedThisTurn,
        levelledSpellCastThisTurn: levelledSpellCastThisTurn,
        concentrationStartedThisTurn: concentrationStartedThisTurn,
        callLightningStorm:
            activeConcentrationSpell?.isCallLightning == true &&
            callLightningStorm,
        quickenedSpellUsedThisTurn: quickenedSpellUsedThisTurn,
        apotheosisUsedThisTurn: apotheosisUsedThisTurn,
        apotheosisArmed: apotheosisArmed,
        flurryAttacksRemaining: flurryAttacksRemaining,
        attackActionAttacksRemaining: attackActionAttacksRemaining,
        pactWeaponAttacksRemaining: pactWeaponAttacksRemaining,
        beastMultiattackRemaining: {...beastMultiattackRemaining},
        beastMultiattackSaveUsed: beastMultiattackSaveUsed,
        expendedBeastAttacks: {...expendedBeastAttacks},
        usedBeastDailyAbilities: {...usedBeastDailyAbilities},
        beastSwallow: beastSwallowState,
        formHitPoints: formHitPoints,
        formConditions: formConditionsState,
        formProfile: formProfile,
        formCardStats: formCardStats,
        srdFamiliars: srdFamiliars,
        otherworldlySteeds: otherworldlySteeds,
        timeline: [...timeline],
      ),
    );
  }

  @override
  void updateInventory(VoidCallback update) {
    setState(update);
    publishSession();
  }

  void clearBeastFormInstance() {
    formInstanceGeneration++;
    formCardStats = null;
    formProfile = null;
    formConditionsState = null;
    formHitPoints = null;
    beastSwallowState = null;
    beastMultiattackRemaining = {};
    beastMultiattackSaveUsed = false;
    expendedBeastAttacks = {};
    usedBeastDailyAbilities = {};
    if (pendingCriticalActionKey?.startsWith('weapon:wild-shape-') == true) {
      pendingCriticalActionKey = null;
    }
  }

  void updateCharacterState(
    CharacterState updatedState, {
    bool completedRest = false,
    bool advancingTurn = false,
  }) {
    if (!completedRest &&
        currentMode == CharacterMode.combat &&
        characterState.hasSelfHasteFor(character) &&
        (!updatedState.hasSelfHasteFor(character) ||
            updatedState.concentrationSpellId !=
                characterState.concentrationSpellId)) {
      updatedState = updatedState.copyWith(
        activeConditions: {
          ...updatedState.activeConditions,
          hasteLethargyCondition,
        },
        conditionTurns: {
          ...updatedState.conditionTurns,
          hasteLethargyCondition: advancingTurn ? 1 : 2,
        },
      );
    }
    final preventedConditions = updatedState
        .conditionProtectionsFor(character)
        .keys
        .where(
          (condition) =>
              updatedState.activeConditions.contains(condition) &&
              !characterState.activeConditions.contains(condition),
        );
    if (preventedConditions.isNotEmpty) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..removeAll(preventedConditions),
      );
    }
    updatedState = updatedState.normalizeWildShape(character);
    if (updatedState.wildShapeForm != characterState.wildShapeForm ||
        !updatedState.canConcentrate ||
        updatedState.wildShapeTurnsRemaining == 0) {
      clearBeastFormInstance();
    }
    if (!hasGazeOfTwoMinds ||
        (updatedState.currentHp == 0 && updatedState.deathSaveFailures >= 3)) {
      updatedState = updatedState.endGazeOfTwoMinds();
    }
    updatedState = normalizePactWeapon(updatedState);
    pactWeaponAttacksRemaining =
        updatedState.pactWeaponBond == null ||
            updatedState.wildShapeForm != null
        ? 0
        : pactWeaponAttacksRemaining.clamp(0, additionalPactWeaponAttacks);
    updatedState = normalizeGiftOfTheProtectors(updatedState);
    updatedState = normalizeOriginTimedTraits(character, updatedState);
    updatedState = normalizeRangerEffects(character, updatedState);
    if (!updatedState.canConcentrate) pendingClericVitalitySpellId = null;
    if (character.levelInClass('Sorcerer') < 20 ||
        !updatedState.activeConditions.contains(innateSorceryCondition)) {
      apotheosisArmed = false;
    }
    updatedState = updatedState.normalizeSpellDamageTypes(character);
    updatedState = updatedState.normalizeDragonCompanion(character);
    if (!character.hasDragonWings &&
        updatedState.activeConditions.contains(dragonWingsCondition)) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove(dragonWingsCondition),
      );
    }
    if (character.levelInClass('Sorcerer') < 1 &&
        updatedState.activeConditions.contains(innateSorceryCondition)) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove(innateSorceryCondition),
      );
    }
    if (!character.hasFiendishResilience &&
        (updatedState.fiendishResistance != null ||
            updatedState.fiendishResilienceAvailable)) {
      updatedState = updatedState.copyWith(
        clearFiendishResistance: true,
        fiendishResilienceAvailable: false,
      );
    }
    if (!updatedState.canConcentrate &&
        updatedState.activeConditions.contains(superiorDefenseCondition)) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove(superiorDefenseCondition),
      );
    }
    if (!updatedState.canConcentrate) flurryAttacksRemaining = 0;
    if (!updatedState.activeConditions.contains(steadyAimCondition)) {
      steadyAimAttackPending = false;
    }
    if (!updatedState.canConcentrate &&
        updatedState.activeConditions.contains(divineSenseCondition)) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove(divineSenseCondition),
      );
    }
    updatedState = normalizeSacredWeapon(updatedState);
    updatedState = normalizeHolyNimbus(updatedState);
    if (updatedState.hasSelfGaseousFormFor(character) &&
        updatedState.activeConditions.contains('Prone')) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}..remove('Prone'),
      );
    }
    if (!updatedState.canConcentrate &&
        updatedState.activeConditions.contains(naturesSanctuaryCondition)) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove(naturesSanctuaryCondition),
      );
    }
    if (landDruidLevel >= 10 &&
        updatedState.activeConditions.contains('Poisoned')) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove('Poisoned'),
      );
    }
    if (updatedState.isRaging &&
        character.subclasses['Barbarian'] == 'Path of the Berserker' &&
        character.levelInClass('Barbarian') >= 6 &&
        updatedState.activeConditions.any(
          const {'Charmed', 'Frightened'}.contains,
        )) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..removeAll(const {'Charmed', 'Frightened'}),
      );
    }
    if ((!updatedState.canConcentrate ||
            updatedState.activeConditions.contains('Grappled') ||
            updatedState.activeConditions.contains('Restrained')) &&
        updatedState.activeConditions.contains(dodgingCondition)) {
      updatedState = updatedState.copyWith(
        activeConditions: {...updatedState.activeConditions}
          ..remove(dodgingCondition),
      );
    }
    final rageEnds =
        character.heavyArmourConfirmed ||
        (hasPersistentRage
            ? updatedState.currentHp <= 0 ||
                  updatedState.activeConditions.contains('Unconscious')
            : !updatedState.canConcentrate);
    if (rageEnds) {
      updatedState = updatedState.endRage();
    }
    if (updatedState.isRaging) {
      updatedState = updatedState.copyWith(clearConcentration: true);
    }
    if (updatedState.concentrationSpellId != null &&
        !updatedState.canConcentrate) {
      updatedState = updatedState.copyWith(clearConcentration: true);
    }
    if (!updatedState.canConcentrate ||
        characterState.concentrationSpellId !=
            updatedState.concentrationSpellId ||
        characterState.concentrationTarget !=
            updatedState.concentrationTarget ||
        characterState.concentrationTurnsRemaining !=
            updatedState.concentrationTurnsRemaining) {
      pendingPreciseHunterTarget = null;
    }
    final events = sessionEventRecorder.stateChanges(
      previous: characterState,
      updated: updatedState,
      resources: character.resources,
    );
    setState(() {
      characterState = updatedState;
      timeline.insertAll(0, events);
      trimTimeline();
    });
    if (updatedState.currentHp == 0 &&
        updatedState.deathSaveFailures >= 3 &&
        character.spells.any((spell) => spell.isPactTomeSpell)) {
      saveSpellChanges([
        for (final spell in character.spells)
          if (!spell.isPactTomeSpell) spell,
      ], updatedState.pinnedActionKeys);
      return;
    }
    publishSession();
  }

  @override
  void recordSessionEvent(
    SessionEventType type,
    String title, {
    String? detail,
  }) {
    setState(() {
      timeline.insert(
        0,
        sessionEventRecorder.create(type, title, detail: detail),
      );
      trimTimeline();
    });
    publishSession();
  }

  void trimTimeline() {
    const maximumEvents = 200;
    if (timeline.length > maximumEvents) {
      timeline.removeRange(maximumEvents, timeline.length);
    }
  }

  bool canUsePrimalKnowledge(SkillCheck check) =>
      character.levelInClass('Barbarian') >= 3 &&
      characterState.isRaging &&
      const {
        'acrobatics',
        'intimidation',
        'perception',
        'stealth',
        'survival',
      }.contains(check.skill.id);

  Future<bool?> choosePrimalKnowledge(SkillCheck check) async {
    if (!canUsePrimalKnowledge(check)) return false;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Primal Knowledge · ${check.skill.name}'),
        content: const Text(
          'While raging, you can use Strength for this skill check. Keep your skill proficiency or Expertise; Rage grants Advantage to the Strength check. No additional action or Rage use is spent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Use ${check.skill.ability.label}'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use Strength'),
          ),
        ],
      ),
    );
    if (!mounted || !canUsePrimalKnowledge(check)) return null;
    return result;
  }

  Future<(String?,)?> chooseHuntersMarkSearch(
    SkillCheck check, {
    required bool primal,
  }) async {
    final target = activeHuntersMarkTarget(character, characterState);
    if (primal ||
        check.skill.ability != Ability.wisdom ||
        !{'perception', 'survival'}.contains(check.skill.id) ||
        target == null) {
      return (null,);
    }
    final selection = await showDialog<(String?,)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hunter’s Mark · Finding your target'),
        scrollable: true,
        content: Text(
          'Is this Wisdom (${check.skill.name}) check being made to find $target, the creature currently marked by your Hunter’s Mark? Only that purpose gains this source of Advantage. Other purposes use the ordinary roll rules. Confirm what the check can find and its DC at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel check'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, (null,)),
            child: const Text('Other purpose'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, (target,)),
            child: const Text('Find marked creature'),
          ),
        ],
      ),
    );
    if (!mounted ||
        activeHuntersMarkTarget(character, characterState) != target) {
      return null;
    }
    return selection;
  }

  Future<void> handleSkillTap(SkillCheck check) async {
    final primal = await choosePrimalKnowledge(check);
    if (!mounted || primal == null) return;
    final search = await chooseHuntersMarkSearch(check, primal: primal);
    if (!mounted || search == null) return;
    tacticalMindCheck = rollSkillCheck(
      check,
      usePrimalKnowledge: primal,
      hasAdvantage: search.$1 != null,
      describe: search.$1 == null
          ? null
          : (_) => 'Hunter’s Mark · Finding ${search.$1}',
    );
  }

  CheckRoll rollSkillCheck(
    SkillCheck check, {
    String? label,
    String Function(CheckRoll)? describe,
    bool usePrimalKnowledge = false,
    bool hasAdvantage = false,
  }) {
    final primal = usePrimalKnowledge && canUsePrimalKnowledge(check);
    final effectiveSkill = primal
        ? Skill(
            id: check.skill.id,
            name: check.skill.name,
            ability: Ability.strength,
          )
        : check.skill;
    final enhanced =
        characterState.enhancedAbilityFor(character) == effectiveSkill.ability;
    final concealingAura =
        effectiveSkill.id == 'stealth' &&
        effectiveSkill.ability == Ability.dexterity &&
        characterState.canConcentrate &&
        activeConcentrationSpell?.isPassWithoutTrace == true;
    final modifier =
        (primal
            ? characterForPhysicalChecks.modifierFor(effectiveSkill)
            : check.modifier) +
        (concealingAura ? 10 : 0);
    final reliable =
        character.levelInClass('Rogue') >= 7 &&
        (check.proficiency != SkillProficiency.none ||
            characterForPhysicalChecks.skillModifierMinimums.containsKey(
              check.skill.id,
            ));
    final jackBonus = characterForPhysicalChecks.jackOfAllTradesBonusFor(
      check.skill,
    );
    return rollCheck(
      label ?? check.skill.name,
      modifier,
      peerlessEligible: true,
      checkAbility: effectiveSkill.ability,
      darkLuckEligible: true,
      minimumRoll: reliable ? 10 : null,
      minimumRollReason: reliable ? 'Reliable Talent' : null,
      describe: jackBonus > 0 || primal || enhanced || concealingAura
          ? (roll) => [
              if (describe != null) describe(roll),
              if (primal) 'Primal Knowledge · Strength',
              if (enhanced) 'Enhance Ability · ${effectiveSkill.ability.label}',
              if (concealingAura) 'Pass without Trace +10',
              if (jackBonus > 0) 'Jack of All Trades +$jackBonus',
            ].join(' · ')
          : describe,
      hasAdvantage:
          hasAdvantage ||
          enhanced ||
          ((characterState.isRaging ||
                  characterState.activeConditions.contains(
                    largeFormCondition,
                  )) &&
              effectiveSkill.ability == Ability.strength) ||
          (character.championLevel >= 3 && check.skill.id == 'athletics'),
    );
  }

  Future<void> handleAbilityLongPress(Ability ability) async {
    HapticFeedback.mediumImpact();
    final score = await showDialog<int>(
      context: context,
      builder: (context) => AbilityScoreEditorDialog(
        ability: ability,
        currentScore: character.scoreFor(ability),
      ),
    );
    if (!mounted || score == null) return;

    final abilityScores = {...character.abilityScores, ability: score};
    final initiativeModifier = ability == Ability.dexterity
        ? ((score - 10) / 2).floor()
        : characterState.initiativeModifier;
    final updatedCharacter = character.copyWith(
      abilityScores: abilityScores,
      initiativeModifier: initiativeModifier,
    );
    setState(() {
      character = updatedCharacter;
      if (ability == Ability.dexterity) {
        characterState = characterState.copyWith(
          initiativeModifier: initiativeModifier,
        );
      }
    });
    widget.onCharacterChanged(updatedCharacter);
    publishSession();
  }

  Future<void> advanceCharacter() async {
    final editableCharacter = character.copyWith(
      currentHp: characterState.currentHp,
      maxHp: characterState.maxHp,
      armourClass: characterState.armourClass,
      initiativeModifier: characterState.initiativeModifier,
      initiallyPinnedActionKeys: characterState.pinnedActionKeys,
      initialInventory: inventory,
    );
    final authored = AuthoredClass.fromCharacter(editableCharacter);
    if (authored != null && editableCharacter.level != 1) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${authored.name} progression'),
          content: SingleChildScrollView(
            child: Text(_authoredProgressionPreview(authored).join('\n')),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    final result = authored == null
        ? await Navigator.push<Character>(
            context,
            MaterialPageRoute(
              builder: (context) => CharacterAdvancement(
                character: editableCharacter,
                contentPacks: widget.contentPacks,
              ),
            ),
          )
        : await confirmAuthoredAdvancement(editableCharacter, authored);
    if (!mounted || result == null) return;
    final circleSpells = withClassSpells(result, characterState.druidLand);
    final removedCircleKeys = {
      for (final spell in result.spells)
        if (spell.isClassGrant &&
            !circleSpells.any((entry) => entry.id == spell.id))
          spell.actionKey,
    };
    final updated = result.copyWith(
      spells: circleSpells,
      warlockInvocationThroughLevel:
          editableCharacter.warlockInvocationThroughLevel ??
          (result.levelInClass('Warlock') >
                      editableCharacter.levelInClass('Warlock') &&
                  knownWarlockInvocations(editableCharacter).isNotEmpty
              ? editableCharacter.levelInClass('Warlock')
              : null),
      initiallyPinnedActionKeys: result.initiallyPinnedActionKeys.difference(
        removedCircleKeys,
      ),
    );

    final classResourceIds =
        authored?.resourcesAt(2).map((resource) => resource.id).toSet() ??
        const <String>{};
    final previousResources = {
      for (final resource in editableCharacter.resources) resource.id: resource,
    };
    final resourceValues = <String, int>{};
    if (updated.levelInClass('Sorcerer') >= 2) {
      for (var level = 1; level <= 5; level++) {
        final count = characterState.resourceValues[fontOfMagicSlotId(level)];
        if (count != null) resourceValues[fontOfMagicSlotId(level)] = count;
      }
    }
    final bonusSlot = characterState.resourceValues[wildResurgenceSlot.id];
    if (bonusSlot != null && updated.levelInClass('Druid') >= 5) {
      resourceValues[wildResurgenceSlot.id] = bonusSlot;
    }
    if (updated.levelInClass('Druid') >= 20) {
      for (final slot in natureMagicianSlots) {
        if (characterState.resourceValues[slot.id] case final remaining?) {
          resourceValues[slot.id] = remaining;
        }
      }
    }
    for (final resource in updated.resources) {
      final previousId = previousOriginFreeCastId(
        editableCharacter,
        updated,
        resource.id,
      );
      final previous = previousResources[previousId];
      final remaining = characterState.resourceValues[previousId];
      if (spellSlotLevel(resource) != null) {
        resourceValues[resource.id] = remainingSpellSlots(
          resource,
          previousResources.values,
          characterState.resourceValues,
        );
      } else if (classResourceIds.contains(resource.id) ||
          (authored == null &&
              progressingClassResourceIds.contains(resource.id)) ||
          resource.id.startsWith(originGrantPrefix) ||
          resource.id.startsWith('whetstone:free-cast:$originGrantPrefix')) {
        final spent = previous == null
            ? resource.maximum - resource.initialValue
            : previous.maximum - (remaining ?? previous.initialValue);
        resourceValues[resource.id] = (resource.maximum - spent)
            .clamp(0, resource.maximum)
            .toInt();
      } else {
        resourceValues[resource.id] = (remaining ?? resource.maximum)
            .clamp(0, resource.maximum)
            .toInt();
      }
    }
    final currentHp = characterState.currentHp > updated.maxHp
        ? updated.maxHp
        : characterState.currentHp;
    final updatedState = characterState.copyWith(
      currentHp: currentHp,
      druidicWarriorReplacementsRemaining: hasDruidicWarrior(updated)
          ? characterState.druidicWarriorReplacementsRemaining +
                earnedDruidicWarriorReplacements(editableCharacter, updated)
          : 0,
      clearConcentration:
          characterState.activeConcentrationSpellFor(updated) == null,
      spellSummons: {
        for (final spell in updated.spells)
          spell.id: ?characterState.spellSummons[spell.id],
      },
      maxHp: updated.maxHp,
      clearWildShape: updated.levelInClass('Druid') < 2,
      clearWildCompanion: updated.levelInClass('Druid') < 2,
      initiativeModifier: updated.initiativeModifier,
      pinnedActionKeys: updated.initiallyPinnedActionKeys,
      resourceValues: resourceValues,
    );
    setState(() {
      character = updated;
      pendingClericVitalitySpellId = null;
      characterState = updatedState;
      inventory = [...updated.initialInventory];
    });
    widget.onCharacterChanged(updated);
    publishSession();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${updated.name} updated')));
  }

  Iterable<String> _authoredProgressionPreview(AuthoredClass authored) sync* {
    yield 'Levels 3–20 are preview only.';
    var previousMaxima = <String, int>{};
    for (var level = 2; level <= 20; level++) {
      try {
        final resources = authored.resourcesAt(level);
        final names = authored.featureNamesAt(level);
        final changes = [
          ...names,
          for (final resource in resources)
            if (resource.maximum != previousMaxima[resource.id])
              '${resource.name}: maximum ${resource.maximum}',
        ];
        previousMaxima = {
          for (final resource in resources) resource.id: resource.maximum,
        };
        if (level > 2 && changes.isNotEmpty) {
          yield 'Level $level: ${changes.join(', ')}';
        }
      } catch (_) {
        yield 'Level $level: some authored data could not be read.';
      }
    }
  }

  Future<Character?> confirmAuthoredAdvancement(
    Character current,
    AuthoredClass authored,
  ) async {
    final grants = authored.grants(2);
    final classResources = {
      for (final resource in authored.resourcesAt(2)) resource.id: resource,
    };
    final constitution = ((current.scoreFor(Ability.constitution) - 10) / 2)
        .floor();
    final increase = (authored.hitDie ~/ 2 + 1 + constitution)
        .clamp(1, 999)
        .toInt();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Advance to level 2'),
        content: SingleChildScrollView(
          child: Text(
            [
              'Maximum HP increases by $increase.',
              ...grants.map((feature) => feature.name),
              ...classResources.values.map(
                (resource) => '${resource.name}: maximum ${resource.maximum}',
              ),
              '',
              ..._authoredProgressionPreview(authored),
            ].join('\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Advance'),
          ),
        ],
      ),
    );
    if (confirmed != true) return null;
    final existingIds = current.features.map((feature) => feature.id).toSet();
    return current.copyWith(
      level: 2,
      maxHp: current.maxHp + increase,
      resources: [
        for (final resource in current.resources)
          if (!classResources.containsKey(resource.id)) resource,
        ...classResources.values,
      ],
      features: [
        ...current.features,
        for (final feature in grants)
          if (existingIds.add(feature.id)) feature,
      ],
    );
  }

  Future<void> addFeature() async {
    HapticFeedback.mediumImpact();
    final result = await showDialog<FeatureEditorResult>(
      context: context,
      builder: (context) => const FeatureEditorDialog(),
    );
    if (!mounted || result == null) return;

    final pinnedActionKeys = {...characterState.pinnedActionKeys};
    if (result.pinned) pinnedActionKeys.add(result.feature.actionKey);
    final updatedCharacter = character.copyWith(
      features: [...character.features, result.feature],
      initiallyPinnedActionKeys: pinnedActionKeys,
    );
    setState(() {
      character = updatedCharacter;
      characterState = characterState.copyWith(
        pinnedActionKeys: pinnedActionKeys,
      );
    });
    widget.onCharacterChanged(updatedCharacter);
    publishSession();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${result.feature.name} added')));
  }

  Future<LibraryContentSelection?> chooseFromLibrary(LibraryContentType type) {
    return Navigator.push<LibraryContentSelection>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            LibraryContentPicker(type: type, packs: widget.contentPacks),
      ),
    );
  }

  Future<void> addInventoryItemFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.item);
    if (!mounted || selection == null) return;
    final item = LibraryContentCopy.item(selection.content as InventoryItem);
    updateInventory(() => inventory.add(item));
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} added',
      detail: 'Added from the Content Library',
    );
  }

  Future<void> managePurse() async {
    final purse = CurrencyPurse.fromInventory(inventory);
    final consolidated = purse.consolidate();
    final selection = await showDialog<Object>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Purse'),
        children: [
          for (final coin in CoinDenomination.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, coin),
              child: Text(
                '${coin.label} · ${purse.count(coin)} ${coin.abbreviation}',
              ),
            ),
          if (!purse.matches(consolidated))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'consolidate'),
              child: const Text('Consolidate coins'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted || selection == null) return;
    if (selection is CoinDenomination) {
      final previous = int.tryParse(purse.count(selection).toString());
      if (previous == null) return;
      final quantity = await showDialog<int>(
        context: context,
        builder: (context) => StatEditDialog(
          title: selection.label,
          initialValue: previous,
          allowZero: true,
        ),
      );
      if (mounted && quantity != null && quantity != previous) {
        savePurse(
          CurrencyPurse.fromInventory(inventory).withCount(selection, quantity),
          '${selection.label}: $previous → $quantity',
        );
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Consolidate coins'),
        content: Text(
          'Exchange coins for the largest denominations while keeping the same ${purse.goldValue} value.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Consolidate'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final current = CurrencyPurse.fromInventory(inventory);
    final next = current.consolidate();
    if (!current.matches(next)) {
      savePurse(next, 'Coins consolidated · ${next.goldValue}');
    }
  }

  void savePurse(CurrencyPurse purse, String detail) {
    final updated = purse.replaceCoins(inventory);
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This balance exceeds the supported quantity for a coin stack.',
          ),
        ),
      );
      return;
    }
    setState(() => inventory = updated);
    recordSessionEvent(
      SessionEventType.inventory,
      'Purse updated',
      detail: detail,
    );
  }

  Future<void> addSpellFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.spell);
    if (!mounted || selection == null) return;
    final spell = LibraryContentCopy.spell(
      selection.content as Spell,
      character.spells,
    );
    if (landDruidLevel >= 3 && characterState.druidLand != null) {
      saveSpellChanges([
        ...character.spells,
        spell,
      ], characterState.pinnedActionKeys);
      return;
    }
    final updatedCharacter = character.copyWith(
      spells: [...character.spells, spell],
    );
    setState(() => character = updatedCharacter);
    widget.onCharacterChanged(updatedCharacter);
  }

  Future<void> createCustomSpell() async {
    final result = await showDialog<SpellEditorResult>(
      context: context,
      builder: (context) => const SpellEditorDialog(),
    );
    if (!mounted || result == null) return;

    final pinnedActionKeys = {...characterState.pinnedActionKeys};
    if (result.pinned) pinnedActionKeys.add(result.spell.actionKey);
    if (landDruidLevel >= 3 && characterState.druidLand != null) {
      saveSpellChanges([...character.spells, result.spell], pinnedActionKeys);
      return;
    }
    final updatedCharacter = character.copyWith(
      spells: [...character.spells, result.spell],
      initiallyPinnedActionKeys: pinnedActionKeys,
    );
    setState(() {
      character = updatedCharacter;
      characterState = characterState.copyWith(
        pinnedActionKeys: pinnedActionKeys,
      );
    });
    widget.onCharacterChanged(updatedCharacter);
    publishSession();
  }

  Spell? get activeConcentrationSpell =>
      characterState.activeConcentrationSpellFor(character);

  void endSelfInvisibility(String reason) {
    if (!characterState.hasSelfInvisibilityFor(character)) return;
    final extraTargets =
        characterState.concentrationTarget == 'Self and others';
    updateCharacterState(
      characterState.copyWith(
        clearConcentration: !extraTargets,
        concentrationTarget: extraTargets ? 'Other targets · Self ended' : null,
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Your Invisibility ended',
      detail: extraTargets
          ? '$reason Confirm any remaining targets at the table.'
          : reason,
    );
  }

  Future<void> showConcentration(Spell spell) async {
    final detection = spell.isNearDetection
        ? Spell.normalizedName(spell.name)
        : null;
    final detectionNotes = switch (detection) {
      'detect magic' =>
        'Sense magic within 30 ft. Use a Magic action to inspect the aura of a visible creature or object in that range.',
      'detect evil and good' =>
        'Sense Aberrations, Celestials, Elementals, Fey, Fiends, and Undead within 30 ft., plus areas affected by Hallow.',
      'detect poison and disease' =>
        'Sense and identify poisons, poisonous or venomous creatures, and magical contagions within 30 ft.',
      _ => null,
    };
    final trackingSelf =
        characterState.concentrationTarget == 'Self' ||
        (spell.isInvisibility &&
            characterState.concentrationTarget == 'Self and others');
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Concentration'),
        scrollable: true,
        content: Text(
          [
            spell.name,
            if (characterState.concentrationTarget case final target?)
              'Target: $target',
            if (characterState.concentrationSlotLevel case final level?)
              'Slot level $level',
            if (characterState.concentrationTurnsRemaining case final turns?)
              'Turns remaining: $turns',
            ?detectionNotes,
            if (spell.isShiningSmite)
              'The target sheds bright light within 5 ft., grants Advantage to attacks against it, and cannot benefit from Invisibility.',
            if (spell.isGaseousForm)
              'A gaseous creature hovers, resists Bludgeoning, Piercing and Slashing damage, and cannot attack or cast. Resolve narrow passages, liquids, and use of carried objects at the table.',
            if (spell.isLevitate)
              'Move vertically without a surface. Crossing horizontally requires a fixed surface within reach. The target descends gently when the spell ends.',
            if (spell.isSleep) ...[
              if (characterState.concentrationAffectedTargets.difference(
                    characterState.sleepingTargets,
                  )
                  case final pending when pending.isNotEmpty)
                'Incapacitated: ${pending.join(', ')}',
              if (characterState.sleepingTargets.isNotEmpty)
                'Unconscious: ${characterState.sleepingTargets.join(', ')}',
            ] else if (spell.tracksConcentrationTargets &&
                characterState.concentrationAffectedTargets.isNotEmpty)
              '${spell.isFaerieFire
                      ? 'Outlined'
                      : spell.isHoldSpell
                      ? 'Paralyzed'
                      : 'Charmed and Incapacitated'}: '
                  '${characterState.concentrationAffectedTargets.join(', ')}',
            if (spell.isFaerieFire)
              'Outlined creatures and objects shed Dim Light and gain no benefit from being Invisible. Attacks have Advantage when the attacker can see the target.',
            if (spell.isEnsnaringStrike &&
                characterState.concentrationAffectedTargets.isNotEmpty)
              'Restrained: ${characterState.concentrationAffectedTargets.join(', ')}',
            if (spell.isBanishment)
              'On an early end, affected creatures return to their original spaces or the nearest unoccupied space. After a full minute, Aberrations, Celestials, Elementals, Fey and Fiends instead go to a plane chosen by the GM.',
            if (spell.isPassWithoutTrace)
              'Your Dexterity (Stealth) checks gain +10. Confirm other chosen creatures within 30 ft. and any tracks at the table.',
            if (spell.isSpikeGrowth)
              'The 20-ft. radius is Difficult Terrain. Confirm the path through the spikes and any Search check at the table.',
            if (spell.isFogCloud)
              'The fog heavily obscures a ${20 * (characterState.concentrationSlotLevel ?? spell.level)}-ft.-radius Sphere. End concentration if strong wind disperses it.',
            if (spell.isDarkness)
              'Magical Darkness fills a 15-ft.-radius Sphere. Normal Darkvision and nonmagical light do not penetrate it. An opaque covering blocks Darkness cast on an object.',
            if (spell.isSilence)
              'Sound cannot pass into or out of the 20-ft.-radius Sphere. Creatures entirely inside are Deafened and immune to Thunder damage. Verbal spell components cannot be used there.',
            if (spell.isSleetStorm)
              'The 20-ft.-radius, 40-ft.-high Cylinder is Heavily Obscured. The ground is Difficult Terrain and exposed flames go out.',
            if (spell.isWeb)
              'The webs create Difficult Terrain and lightly obscure the area. A Restrained creature can take an action to escape with a Strength (Athletics) check against the cast DC.',
            if (spell.isStinkingCloud)
              'The cloud heavily obscures a 20-ft.-radius Sphere. End concentration if strong wind disperses it.',
            if (spell.isGustOfWind)
              'The wind fills a 60-ft. by 10-ft. Line. Moving toward you in the Line costs twice the distance. Resolve dispersed vapors and extinguished flames at the table.',
            if (spell.isWallOfFire)
              'Confirm the wall’s shape and damaging side at the table. Later damage uses no saving throw.',
            if (spell.isInsectPlague)
              'The swarm’s 20-ft.-radius Sphere is Lightly Obscured and Difficult Terrain. Confirm one save per affected creature each turn.',
            if (spell.isMoonbeam)
              'The beam is a 5-ft.-radius, 40-ft.-high Cylinder. Each affected creature can make the save once per turn.',
            if (spell.isCallLightning)
              '${callLightningStorm ? 'Existing storm · +1d10. ' : ''}Confirm a visible point beneath the cloud and creatures within 5 ft. of it.',
            if (spell.isConjureAnimals)
              'Confirm the pack’s space at the table. When you move on your turn, you may move the pack up to 30 ft. You have Advantage on Strength saves within 5 ft. of the pack.',
            if (spell.isFlamingSphere)
              'The 5-ft.-diameter sphere sheds bright light for 20 ft. and dim light for 20 ft. more. Confirm objects it ignites and obstacles at the table.',
            if (spell.isSpiritGuardians)
              'Speed is halved for affected creatures in your 15-ft. Emanation. Confirm which creatures are unaffected at the table.'
                  '${characterState.concentrationDamageType == null ? '' : ' It deals ${characterState.concentrationDamageType!.label} damage.'}',
            if (spell.isSunbeam)
              'The mote sheds sunlight: bright within 30 ft., then dim for another 30 ft.',
            if (detectionNotes != null)
              'Stone, dirt, or wood 1 ft. thick, metal 1 in. thick, or a thin sheet of lead blocks detection.',
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'end'),
            child: const Text('End Concentration'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'duration'),
            child: const Text('Set Turn Limit'),
          ),
          if (detection == 'detect magic')
            TextButton(
              onPressed: canInspectMagicAura(spell)
                  ? () => Navigator.pop(context, 'magic-aura')
                  : null,
              child: const Text('Inspect visible aura'),
            ),
          if (isFlySpell(spell))
            TextButton(
              onPressed: () => Navigator.pop(context, 'self-flight'),
              child: Text(
                trackingSelf
                    ? 'Remove your Fly Speed'
                    : 'Track Fly on yourself',
              ),
            ),
          if (spell.isInvisibility &&
              characterState.concentrationTarget !=
                  'Other targets · Self ended')
            TextButton(
              onPressed: () => Navigator.pop(context, 'self-invisible'),
              child: Text(
                trackingSelf
                    ? 'Stop tracking self Invisibility'
                    : 'Track Invisibility on yourself',
              ),
            ),
          if (spell.isInvisibility &&
              !trackingSelf &&
              characterState.concentrationTarget !=
                  'Other targets · Self ended' &&
              (characterState.concentrationSlotLevel ?? 2) > 2)
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, 'self-and-others-invisible'),
              child: const Text('Track yourself and other targets'),
            ),
          if (characterState.concentrationTarget == null ||
              spell.canMoveConcentrationTarget)
            TextButton(
              onPressed: () => Navigator.pop(context, 'target'),
              child: Text(
                characterState.concentrationTarget == null
                    ? 'Set Target'
                    : 'Move Target',
              ),
            ),
          if (spell.repeatableEffect && spell.damageFormula != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'repeat'),
              child: const Text('Roll Repeat Effect'),
            ),
          if (spell.isSpikeGrowth)
            TextButton(
              onPressed: () => Navigator.pop(context, 'spike-growth'),
              child: const Text('Roll Spike Growth damage'),
            ),
          if (spell.hasTriggeredAreaSave)
            TextButton(
              onPressed: () => Navigator.pop(context, 'area-save'),
              child: Text('Record ${spell.name} save'),
            ),
          if (spell.isGustOfWind)
            TextButton(
              onPressed: canRedirectGust(spell)
                  ? () => Navigator.pop(context, 'redirect-gust')
                  : null,
              child: const Text('Redirect gust'),
            ),
          if (spell.isWeb)
            TextButton(
              onPressed: () => Navigator.pop(context, 'web-fire'),
              child: const Text('Roll burning web damage'),
            ),
          if (spell.isMoonbeam) ...[
            TextButton(
              onPressed: () => Navigator.pop(context, 'moonbeam-damage'),
              child: const Text('Roll Moonbeam damage'),
            ),
            TextButton(
              onPressed: canMoveMoonbeam(spell)
                  ? () => Navigator.pop(context, 'moonbeam-move')
                  : null,
              child: const Text('Move Moonbeam'),
            ),
          ],
          if (spell.isCallLightning)
            TextButton(
              onPressed: canRepeatConcentratedAttack(spell)
                  ? () => Navigator.pop(context, 'repeat-magic')
                  : null,
              child: const Text('Call another bolt'),
            ),
          if (spell.isConjureAnimals)
            TextButton(
              onPressed: () => Navigator.pop(context, 'pack-damage'),
              child: const Text('Record pack save'),
            ),
          if (spell.isSpiritGuardians)
            TextButton(
              onPressed: () => Navigator.pop(context, 'guardians-damage'),
              child: const Text('Record Spirit Guardians save'),
            ),
          if (spell.isLevitate) ...[
            if (characterState.concentrationTarget == 'Unwilling creature')
              TextButton(
                onPressed: () => Navigator.pop(context, 'levitate-save'),
                child: const Text('Resolve Levitate save'),
              )
            else
              TextButton(
                onPressed: levitateMovementAvailable(spell) > 0
                    ? () => Navigator.pop(context, 'levitate-move')
                    : null,
                child: const Text('Change altitude'),
              ),
          ],
          if (spell.isShiningSmite &&
              currentMode == CharacterMode.combat &&
              shiningSmiteTarget != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'aim-shining-smite'),
              child: Text(
                armedLitTarget == shiningSmiteTarget
                    ? 'Clear aim at lit target'
                    : 'Aim at lit target',
              ),
            ),
          if (spell.isFaerieFire &&
              currentMode == CharacterMode.combat &&
              characterState.concentrationAffectedTargets.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, 'aim-faerie-fire'),
              child: const Text('Aim at outlined target'),
            ),
          if (spell.isFlameBlade)
            if (characterState.flameBladeReleased)
              TextButton(
                onPressed: canReevokeFlameBlade
                    ? () => Navigator.pop(context, 'flame-blade-evoke')
                    : null,
                child: const Text('Evoke the blade again'),
              )
            else ...[
              TextButton(
                onPressed: canRepeatConcentratedAttack(spell)
                    ? () => Navigator.pop(context, 'flame-blade-attack')
                    : null,
                child: const Text('Attack with Flame Blade'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'flame-blade-release'),
                child: const Text('Let go of the blade'),
              ),
            ],
          if (spell.isSpiritualWeapon)
            TextButton(
              onPressed: canRepeatConcentrationBonusAction(spell)
                  ? () => Navigator.pop(context, 'spiritual-weapon')
                  : null,
              child: const Text('Use Spiritual Weapon'),
            ),
          if (spell.tracksConcentrationTargets &&
              (!spell.isFaerieFire ||
                  characterState.concentrationAffectedTargets.isEmpty) &&
              (!spell.isSleep ||
                  characterState.concentrationAffectedTargets.isEmpty ||
                  characterState.concentrationAffectedTargets
                      .difference(characterState.sleepingTargets)
                      .isNotEmpty))
            TextButton(
              onPressed: () => Navigator.pop(
                context,
                characterState.concentrationAffectedTargets.isEmpty
                    ? 'control-initial'
                    : spell.isHypnoticPattern
                    ? 'control-release'
                    : 'control-repeat-save',
              ),
              child: Text(
                characterState.concentrationAffectedTargets.isEmpty
                    ? 'Record affected targets'
                    : spell.isHypnoticPattern
                    ? 'End effect on a target'
                    : 'Record end-of-turn save',
              ),
            ),
          if (spell.isSleep &&
              characterState.concentrationAffectedTargets.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, 'control-release'),
              child: const Text('End effect on a target'),
            ),
          if (spell.isGaseousForm &&
              selfGaseous &&
              (characterState.concentrationSlotLevel ?? spell.level) >
                  spell.level)
            TextButton(
              onPressed:
                  currentMode != CharacterMode.combat ||
                      !usedCombatActions.contains(CombatActionCost.action)
                  ? () => Navigator.pop(context, 'end-self-gaseous')
                  : null,
              child: const Text('End form on yourself'),
            ),
          if (spell.isEnsnaringStrike)
            if (characterState.concentrationAffectedTargets.isEmpty)
              TextButton(
                onPressed: () => Navigator.pop(context, 'ensnaring-save'),
                child: const Text('Resolve Ensnaring Strike save'),
              )
            else ...[
              TextButton(
                onPressed: () => Navigator.pop(context, 'ensnaring-damage'),
                child: const Text('Roll start-of-turn vine damage'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'ensnaring-escape'),
                child: const Text('Record escape attempt'),
              ),
            ],
          if (spell.isHeatMetal)
            TextButton(
              onPressed: canRepeatConcentrationBonusAction(spell)
                  ? () => Navigator.pop(context, 'heat-metal-damage')
                  : null,
              child: const Text('Heat the metal again'),
            ),
          if (spell.isFlamingSphere) ...[
            TextButton(
              onPressed: () => Navigator.pop(context, 'sphere-damage'),
              child: const Text('Record Flaming Sphere save'),
            ),
            TextButton(
              onPressed: canMoveFlamingSphere(spell)
                  ? () => Navigator.pop(context, 'sphere-move')
                  : null,
              child: const Text('Move Flaming Sphere'),
            ),
          ],
          if (spell.isSunbeam)
            TextButton(
              onPressed: canRepeatConcentratedAttack(spell)
                  ? () => Navigator.pop(context, 'repeat-magic')
                  : null,
              child: const Text('Create another line'),
            ),
          if (isHuntersMark(spell))
            TextButton(
              onPressed: () => Navigator.pop(context, 'mark-damage'),
              child: const Text('Roll marked-target damage'),
            ),
          if (canUseSuperiorHunterPrey(spell))
            TextButton(
              onPressed: () => Navigator.pop(context, 'superior-prey'),
              child: const Text('Superior Hunter’s Prey · Second creature'),
            ),
          if (spell.isClassGrant &&
              !spell.tracksConcentrationTargets &&
              !spell.hasTriggeredAreaSave &&
              spell.savingThrowAbility != null &&
              spell.damageFormula == null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'target-save'),
              child: const Text('Resolve Target Save'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('Set Save DC'),
          ),
        ],
      ),
    );
    if (!mounted ||
        action == null ||
        characterState.concentrationSpellId != spell.id) {
      return;
    }
    if (action == 'target') {
      await setConcentrationTarget(spell);
      return;
    }
    if (action == 'magic-aura') {
      await inspectMagicAura(spell);
      return;
    }
    if (action == 'self-and-others-invisible') {
      updateCharacterState(
        characterState.copyWith(concentrationTarget: 'Self and others'),
      );
      return;
    }
    if (action == 'self-flight' || action == 'self-invisible') {
      updateCharacterState(
        characterState.copyWith(
          concentrationTarget: trackingSelf ? '' : 'Self',
        ),
      );
      return;
    }
    if (action == 'mark-damage') {
      await rollHuntersMarkDamage(spell);
      return;
    }
    if (action == 'superior-prey') {
      await rollSuperiorHunterPrey(spell);
      return;
    }
    if (action == 'target-save') {
      await resolveCircleControlSave(
        spell,
        characterForPhysicalChecks.spellSaveDc(spell),
      );
      return;
    }
    if (action == 'duration') {
      final turns = await showDialog<int>(
        context: context,
        builder: (context) => StatEditDialog(
          title: 'Turns remaining (0 for no limit)',
          initialValue: characterState.concentrationTurnsRemaining ?? 0,
          allowZero: true,
        ),
      );
      if (mounted &&
          turns != null &&
          characterState.concentrationSpellId == spell.id) {
        updateCharacterState(
          characterState.copyWith(concentrationTurnsRemaining: turns),
        );
      }
      return;
    }
    if (action == 'repeat') {
      await rollDamage(spell, repeatingEffect: true);
      return;
    }
    if (action == 'spike-growth') {
      await rollSpikeGrowthDamage(spell);
      return;
    }
    if (action == 'area-save') {
      if (characterState.canConcentrate) {
        await resolveCircleControlSave(spell, null);
      }
      return;
    }
    if (action == 'web-fire') {
      await rollBurningWebDamage(spell);
      return;
    }
    if (action == 'redirect-gust') {
      await redirectGust(spell);
      return;
    }
    if (action == 'moonbeam-damage' ||
        action == 'pack-damage' ||
        action == 'sphere-damage' ||
        action == 'guardians-damage') {
      await rollConcentratedAreaDamage(spell);
      return;
    }
    if (action == 'moonbeam-move') {
      await moveMoonbeam(spell);
      return;
    }
    if (action == 'levitate-save') {
      await resolveLevitateSave(spell);
      return;
    }
    if (action == 'levitate-move') {
      await moveLevitatingTarget(spell);
      return;
    }
    if (action == 'control-initial') {
      await resolveInitialControlSaves(spell);
      return;
    }
    if (action == 'control-release') {
      await releaseAfterWaking(spell);
      return;
    }
    if (action == 'control-repeat-save') {
      await resolveRepeatControlSave(spell);
      return;
    }
    if (action == 'end-self-gaseous') {
      if (!selfGaseous ||
          (currentMode == CharacterMode.combat &&
              usedCombatActions.contains(CombatActionCost.action))) {
        return;
      }
      if (currentMode == CharacterMode.combat) {
        setCombatActionUsed(CombatActionCost.action, true);
      }
      updateCharacterState(
        characterState.copyWith(concentrationTarget: 'Other creatures'),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Gaseous Form ended on you',
        detail:
            'Magic action used. Maintain concentration for other affected creatures.',
      );
      return;
    }
    if (action == 'ensnaring-save' || action == 'ensnaring-escape') {
      await resolveEnsnaringStrikeCheck(
        spell,
        escape: action == 'ensnaring-escape',
      );
      return;
    }
    if (action == 'ensnaring-damage') {
      await rollEnsnaringStrikeDamage(spell);
      return;
    }
    if (action == 'heat-metal-damage') {
      await rollHeatMetal(spell, repeating: true);
      return;
    }
    if (action == 'aim-faerie-fire') {
      await aimAtFaerieFireTarget(spell);
      return;
    }
    if (action == 'aim-shining-smite') {
      final target = shiningSmiteTarget;
      if (currentMode != CharacterMode.combat || target == null) return;
      setState(() => armedLitTarget = armedLitTarget == target ? null : target);
      publishSession();
      return;
    }
    if (action == 'flame-blade-release') {
      updateCharacterState(characterState.copyWith(flameBladeReleased: true));
      return;
    }
    if (action == 'flame-blade-evoke' || action == 'flame-blade-attack') {
      await useFlameBlade(spell, evoke: action == 'flame-blade-evoke');
      return;
    }
    if (action == 'spiritual-weapon') {
      await useSpiritualWeapon(spell, initialAttack: false);
      return;
    }
    if (action == 'sphere-move') {
      await moveFlamingSphere(spell);
      return;
    }
    if (action == 'repeat-magic') {
      await rollConcentratedAreaDamage(spell, repeatMagic: true);
      return;
    }
    if (action == 'end') {
      updateCharacterState(characterState.copyWith(clearConcentration: true));
      return;
    }
    final dc = await showDialog<int>(
      context: context,
      builder: (context) => const StatEditDialog(initialValue: 10),
    );
    if (!mounted ||
        dc == null ||
        characterState.concentrationSpellId != spell.id) {
      return;
    }
    resolveConcentrationSave(dc);
  }

  bool canInspectMagicAura(Spell spell) =>
      characterState.concentrationSpellId == spell.id &&
      characterState.canConcentrate &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.action));

  bool canRedirectGust(Spell spell) =>
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      characterState.concentrationSpellId == spell.id &&
      !concentrationStartedThisTurn &&
      !usedCombatActions.contains(CombatActionCost.bonusAction);

  Future<void> redirectGust(Spell spell) async {
    if (!canRedirectGust(spell)) return;
    final round = combatRound;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Redirect Gust of Wind'),
        content: const Text(
          'Confirm the new direction at the table. Changing direction costs '
          'one Bonus Action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend Bonus Action'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        combatRound != round ||
        !canRedirectGust(spell)) {
      return;
    }
    setCombatActionUsed(CombatActionCost.bonusAction, true);
    recordSessionEvent(
      SessionEventType.combat,
      'Gust of Wind redirected',
      detail: 'Bonus Action spent. Use the new direction for later saves.',
    );
  }

  Future<void> rollBurningWebDamage(Spell spell) async {
    if (!characterState.canConcentrate) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Burning webs'),
        content: const Text(
          'Confirm a creature just started its turn in a burning 5-ft. Cube '
          'of webs. The burning cube is gone after one round.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll 2d4 Fire'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        characterState.concentrationSpellId != spell.id ||
        !characterState.canConcentrate) {
      return;
    }
    final roll = const DiceExpression(
      diceCount: 2,
      dieSides: 4,
    ).roll('Burning webs', diceRoller);
    addRollNotice(
      title: 'Burning webs Damage',
      calculation: '2d4: ${roll.dice.join(' + ')} = ${roll.total}',
      total: roll.total,
      detail: 'Fire damage',
      tone: RollNoticeTone.damage,
    );
  }

  bool canMoveMoonbeam(Spell spell) =>
      currentMode == CharacterMode.combat &&
      !concentrationStartedThisTurn &&
      canRepeatConcentratedAttack(spell);

  Future<void> moveMoonbeam(Spell spell) async {
    if (!canMoveMoonbeam(spell)) return;
    final round = combatRound;
    final distance = await showDialog<int>(
      context: context,
      builder: (_) => const StatEditDialog(
        title: 'Move Moonbeam · Feet (1–60)',
        initialValue: 60,
      ),
    );
    if (!mounted ||
        distance == null ||
        combatRound != round ||
        !canMoveMoonbeam(spell)) {
      return;
    }
    if (distance > 60) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Moonbeam can move up to 60 ft.')),
      );
      return;
    }
    setCombatActionUsed(CombatActionCost.action, true);
    recordSessionEvent(
      SessionEventType.combat,
      'Moonbeam moved · $distance ft.',
      detail:
          'Magic action spent. Apply the beam to eligible creatures at the table.',
    );
    await rollConcentratedAreaDamage(spell);
  }

  bool canRepeatConcentratedAttack(Spell spell) =>
      characterState.canConcentrate &&
      characterState.concentrationSpellId == spell.id &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.action));

  bool canMoveFlamingSphere(Spell spell) =>
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      characterState.concentrationSpellId == spell.id &&
      !usedCombatActions.contains(CombatActionCost.bonusAction);

  Future<void> moveFlamingSphere(Spell spell) async {
    if (!canMoveFlamingSphere(spell)) return;
    final round = combatRound;
    final feet = await showDialog<int>(
      context: context,
      builder: (context) => const StatEditDialog(
        title: 'Move Flaming Sphere · Feet (1–30)',
        initialValue: 30,
      ),
    );
    if (!mounted ||
        feet == null ||
        combatRound != round ||
        !canMoveFlamingSphere(spell)) {
      return;
    }
    if (feet < 1 || feet > 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Flaming Sphere can move 1–30 ft.')),
      );
      return;
    }
    setCombatActionUsed(CombatActionCost.bonusAction, true);
    recordSessionEvent(
      SessionEventType.combat,
      'Flaming Sphere moved · $feet ft.',
      detail:
          'Bonus Action spent. Resolve movement and obstacles at the table.',
    );
    await rollConcentratedAreaDamage(spell, sphereRam: true);
  }

  int levitateMovementAvailable(Spell spell) {
    final target = characterState.concentrationTarget;
    if (!spell.isLevitate ||
        currentMode != CharacterMode.combat ||
        !characterState.canConcentrate ||
        characterState.concentrationSpellId != spell.id ||
        target == null ||
        target == 'Unwilling creature') {
      return 0;
    }
    if (target == 'Self') {
      return math.min(
        turnMovement.remainingFor(recordedWalkingSpeed),
        20 - turnMovement.levitateFeet,
      );
    }
    return canRepeatConcentratedAttack(spell) ? 20 : 0;
  }

  Future<void> moveLevitatingTarget(Spell spell) async {
    final available = levitateMovementAvailable(spell);
    if (available == 0) return;
    final self = characterState.concentrationTarget == 'Self';
    final state = characterState;
    final movement = turnMovement;
    final epoch = movementEpoch;
    final feet = await showDialog<int>(
      context: context,
      builder: (_) => StatEditDialog(
        title: self
            ? 'Levitate · Change altitude by up to $available ft.'
            : 'Levitate · Move up to 20 ft. within range (Magic action)',
        initialValue: available,
        allowNegative: true,
      ),
    );
    if (!mounted ||
        feet == null ||
        !identical(state, characterState) ||
        !identical(movement, turnMovement) ||
        movementEpoch != epoch) {
      return;
    }
    final distance = feet.abs();
    if (distance > levitateMovementAvailable(spell)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Choose a distance of up to $available ft.')),
      );
      return;
    }
    if (self) {
      setState(() => turnMovement = movement.spendLevitateMovement(distance));
    } else {
      setCombatActionUsed(CombatActionCost.action, true);
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Levitate · ${feet < 0 ? 'Lowered' : 'Raised'} $distance ft.',
      detail: self
          ? '$distance ft. of movement spent.'
          : 'Magic action spent. Confirm the target stayed within range.',
    );
  }

  Future<void> resolveLevitateSave(Spell spell) async {
    final state = characterState;
    final dc = state.concentrationFromScroll || spell.isInventoryScrollReference
        ? spell.scrollSaveDc
        : characterForPhysicalChecks.spellSaveDc(spell);
    final succeeded = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Levitate · Constitution save'),
        content: Text(
          '${dc == null ? 'Confirm the' : 'DC $dc'} Constitution save. A creature that succeeds stays on the ground.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save failed'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save succeeded'),
          ),
        ],
      ),
    );
    if (!mounted || succeeded == null || !identical(state, characterState)) {
      return;
    }
    updateCharacterState(
      succeeded
          ? state.copyWith(clearConcentration: true)
          : state.copyWith(concentrationTarget: 'Affected creature'),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Levitate target save',
      detail: succeeded
          ? 'Successful save. The target is unaffected.'
          : 'Failed save. The target rises up to 20 ft.',
    );
  }

  bool canRepeatConcentrationBonusAction(Spell spell) =>
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      characterState.concentrationSpellId == spell.id &&
      !concentrationStartedThisTurn &&
      !usedCombatActions.contains(CombatActionCost.bonusAction);

  Future<void> rollHeatMetal(Spell spell, {required bool repeating}) async {
    final state = characterState;
    if (state.concentrationSpellId != spell.id ||
        !state.canConcentrate ||
        (repeating && !canRepeatConcentrationBonusAction(spell))) {
      return;
    }
    final target = state.concentrationTarget ?? 'the metal object';
    final round = combatRound;
    final dc = state.concentrationFromScroll || spell.isInventoryScrollReference
        ? spell.scrollSaveDc
        : characterForPhysicalChecks.spellSaveDc(spell);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Heat Metal · Contact damage'),
        content: Text(
          '${repeating ? 'Confirm $target is still within range. ' : ''}'
          'Creatures in contact take Fire damage. A creature holding or wearing it makes a '
          '${dc == null ? 'Constitution save' : 'DC $dc Constitution save'} to avoid dropping it if able. '
          'A creature that keeps holding or wearing it has Disadvantage on attacks and ability checks until your next turn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(repeating ? 'Cancel' : 'No creature in contact'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll contact damage'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !identical(state, characterState) ||
        combatRound != round ||
        (repeating && !canRepeatConcentrationBonusAction(spell))) {
      return;
    }
    if (repeating) setCombatActionUsed(CombatActionCost.bonusAction, true);
    final expression = DiceExpression(
      diceCount: (state.concentrationSlotLevel ?? spell.level).clamp(2, 9),
      dieSides: 8,
    );
    final damage = expression.roll(spell.name, diceRoller);
    addRollNotice(
      title: 'Heat Metal Damage',
      calculation: '${expression.notation} · ${damage.dice.join(' + ')}',
      total: damage.total,
      detail:
          'Fire damage · $target. The save only affects whether the object is dropped.',
      tone: RollNoticeTone.damage,
    );
  }

  bool get canReevokeFlameBlade =>
      characterState.canConcentrate &&
      characterState.flameBladeReleased &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.bonusAction));

  Future<void> useFlameBlade(Spell spell, {required bool evoke}) async {
    bool eligible() =>
        characterState.concentrationSpellId == spell.id &&
        (evoke
            ? canReevokeFlameBlade
            : !characterState.flameBladeReleased &&
                  canRepeatConcentratedAttack(spell));
    if (!eligible()) return;
    final state = characterState;
    final round = combatRound;
    final mode = currentMode;
    final confirmed = await confirmFlameBlade(evoke: evoke);
    if (!mounted ||
        !confirmed ||
        !identical(state, characterState) ||
        currentMode != mode ||
        combatRound != round ||
        !eligible()) {
      return;
    }
    if (evoke) {
      if (mode == CharacterMode.combat) {
        setCombatActionUsed(CombatActionCost.bonusAction, true);
      }
      updateCharacterState(state.copyWith(flameBladeReleased: false));
      recordSessionEvent(SessionEventType.combat, 'Flame Blade evoked again');
      return;
    }
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
    }
    await rollPersistentSpellAttack(spell, state);
  }

  Future<bool> confirmFlameBlade({required bool evoke}) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            evoke ? 'Evoking Flame Blade' : 'Flame Blade · Magic action',
          ),
          content: Text(
            evoke
                ? 'Confirm you have a free hand. The blade sheds bright light within 10 ft. and dim light for another 10 ft.'
                : 'Confirm a creature is within reach before making the melee spell attack.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(evoke ? 'Confirm free hand' : 'Roll spell attack'),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> useSpiritualWeapon(
    Spell spell, {
    required bool initialAttack,
  }) async {
    final state = characterState;
    if (state.concentrationSpellId != spell.id ||
        !state.canConcentrate ||
        (!initialAttack && !canRepeatConcentrationBonusAction(spell))) {
      return;
    }
    final round = combatRound;
    final mode = currentMode;
    final attack = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Spiritual Weapon'),
        content: Text(
          initialAttack
              ? 'Place the weapon within 60 ft. You can attack one creature within 5 ft. of it.'
              : 'You can move the weapon up to 20 ft. and attack one creature within 5 ft. of it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(initialAttack ? 'Skip attack' : 'Cancel'),
          ),
          if (!initialAttack)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Move only'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll spell attack'),
          ),
        ],
      ),
    );
    if (!mounted ||
        attack == null ||
        !identical(characterState, state) ||
        combatRound != round ||
        currentMode != mode ||
        (!initialAttack && !canRepeatConcentrationBonusAction(spell))) {
      return;
    }
    if (!initialAttack) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
      recordSessionEvent(
        SessionEventType.combat,
        'Spiritual Weapon used',
        detail: 'Bonus Action spent. Confirm movement at the table.',
      );
    }
    if (attack) await rollPersistentSpellAttack(spell, state);
  }

  Spell? get activeProducedFlame {
    final id = characterState.producedFlameSpellId;
    if (id == null ||
        !characterState.hasTimedCondition(produceFlameCondition)) {
      return null;
    }
    final spell =
        character.spells.where((spell) => spell.id == id).firstOrNull ??
        scrollReferenceSpellById(character, id);
    return spell?.isProduceFlame == true ? spell : null;
  }

  bool get canHurlFlame =>
      characterState.canConcentrate &&
      !selfGaseous &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.action));

  Future<void> hurlProducedFlame() async {
    final spell = activeProducedFlame;
    if (spell == null || !canHurlFlame) return;
    final round = combatRound;
    final mode = currentMode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Produce Flame · Magic action'),
        content: const Text('Confirm a creature or object within 60 ft.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll spell attack'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        combatRound != round ||
        currentMode != mode ||
        activeProducedFlame?.id != spell.id ||
        !canHurlFlame) {
      return;
    }
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
    }
    await rollPersistentSpellAttack(spell, characterState, producedFlame: true);
  }

  Future<void> rollPersistentSpellAttack(
    Spell spell,
    CharacterState state, {
    bool producedFlame = false,
  }) async {
    final mode = currentMode;
    final round = combatRound;
    final flameBlade = spell.isFlameBlade;
    final caster = characterForPhysicalChecks;
    final modifier = caster.abilityModifierFor(
      spell.castingAbility ??
          (flameBlade &&
                  character.levelInClass('Druid') == 0 &&
                  character.levelInClass('Sorcerer') > 0
              ? Ability.charisma
              : Ability.wisdom),
    );
    final fromScroll =
        (!producedFlame && state.concentrationFromScroll) ||
        spell.isInventoryScrollReference;
    final roll = rollCheck(
      '${spell.name} Attack',
      fromScroll ? spell.scrollAttackBonus : caster.proficiencyBonus + modifier,
      attackRoll: true,
    );
    if (roll.isNaturalOne) return;
    final hit =
        roll.isNaturalTwenty ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('${spell.name} · Attack ${roll.total}'),
                content: const Text(
                  'Compare the attack total to the target’s AC.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Miss'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Hit · Roll damage'),
                  ),
                ],
              ),
            ) ==
            true;
    if (!mounted ||
        !hit ||
        currentMode != mode ||
        combatRound != round ||
        (producedFlame
            ? activeProducedFlame?.id != spell.id
            : characterState.concentrationSpellId != spell.id)) {
      return;
    }
    final cantripDice = switch (character.level) {
      >= 17 => 4,
      >= 11 => 3,
      >= 5 => 2,
      _ => 1,
    };
    final damageModifier = !producedFlame
        ? modifier
        : !fromScroll && character.benefitsFromPotentSpellcasting(spell)
        ? character.abilityModifierFor(Ability.wisdom)
        : 0;
    var dice = DiceExpression(
      diceCount: producedFlame
          ? (fromScroll ? 1 : cantripDice)
          : (state.concentrationSlotLevel ?? spell.level).clamp(2, 9) +
                (flameBlade ? 1 : -1),
      dieSides: flameBlade ? 6 : 8,
      modifier: damageModifier,
    );
    if (roll.isNaturalTwenty) dice = dice.withCriticalHitDice();
    final damage = dice.roll(spell.name, diceRoller);
    final total = math.max(0, damage.total);
    addRollNotice(
      title: '${spell.name} Damage',
      calculation:
          '${dice.notation} · ${damage.dice.join(' + ')}'
          '${damageModifier == 0
              ? ''
              : damageModifier > 0
              ? ' + $damageModifier'
              : ' - ${damageModifier.abs()}'} = $total',
      total: total,
      detail: flameBlade || producedFlame ? 'Fire damage' : 'Force damage',
      tone: RollNoticeTone.damage,
    );
  }

  Future<void> rollConcentratedAreaDamage(
    Spell spell, {
    int? dc,
    bool repeatMagic = false,
    bool sphereRam = false,
  }) async {
    var state = characterState;
    if (!state.canConcentrate || state.concentrationSpellId != spell.id) return;
    if (repeatMagic && !canRepeatConcentratedAttack(spell)) return;
    final round = combatRound;
    final mode = currentMode;
    final moonbeam = spell.isMoonbeam;
    final sunbeam = spell.isSunbeam;
    final lightning = spell.isCallLightning;
    final pack = spell.isConjureAnimals;
    final sphere = spell.isFlamingSphere;
    final guardians = spell.isSpiritGuardians;
    if (guardians && state.concentrationDamageType == null) {
      final chosen = await chooseSpiritGuardiansDamage();
      if (!mounted || chosen == null || !identical(state, characterState)) {
        return;
      }
      updateCharacterState(state.copyWith(concentrationDamageType: chosen));
      state = characterState;
    }
    dc ??= state.concentrationFromScroll || spell.isInventoryScrollReference
        ? spell.scrollSaveDc
        : characterForPhysicalChecks.spellSaveDc(spell);
    final saveAbility = switch (spell) {
      Spell(isSpiritGuardians: true) => 'Wisdom',
      Spell(isCallLightning: true) ||
      Spell(isConjureAnimals: true) ||
      Spell(isFlamingSphere: true) => 'Dexterity',
      _ => 'Constitution',
    };
    final targetPrompt = guardians
        ? 'Confirm an affected creature. The Emanation entered its space, or it entered or ended its turn in the area. Each creature can save once per turn.'
        : sphere
        ? (sphereRam
              ? 'Record a save only if the sphere moved into a creature’s space. It stops moving for this turn.'
              : 'Confirm the creature ended its turn within 5 ft. of the sphere.')
        : pack
        ? 'Confirm a visible creature is within 10 ft. of the moving pack, just entered that area, or ended its turn there. Each creature can save once per turn.'
        : moonbeam
        ? 'Confirm the beam affects this creature and it has yet to make this save this turn.'
        : sunbeam
        ? 'Confirm the creature is in the 5-ft.-wide, 60-ft.-long line.'
        : 'Confirm a visible point beneath the cloud and a creature within 5 ft. of it.';
    final failed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${spell.name} · $saveAbility save'),
        scrollable: true,
        content: Text(
          '${dc == null ? 'Use the save DC from this casting.' : 'Save DC $dc.'} '
          '$targetPrompt${pack || sphere ? '' : ' Apply the same roll to other creatures using their own saves.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(repeatMagic ? 'Cancel' : 'Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save succeeded'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save failed'),
          ),
        ],
      ),
    );
    if (!mounted ||
        failed == null ||
        !identical(state, characterState) ||
        currentMode != mode ||
        combatRound != round ||
        (repeatMagic && !canRepeatConcentratedAttack(spell))) {
      return;
    }
    if (repeatMagic && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
    }
    if (pack && !failed) {
      recordSessionEvent(
        SessionEventType.combat,
        'Conjure Animals target save',
        detail: 'Successful Dexterity save. No damage.',
      );
      return;
    }
    final expression = DiceExpression(
      diceCount: sunbeam
          ? 6
          : (state.concentrationSlotLevel ?? spell.level).clamp(
                  spell.level,
                  9,
                ) +
                (lightning && callLightningStorm ? 1 : 0),
      dieSides: sphere ? 6 : (sunbeam || guardians ? 8 : 10),
    );
    final damage = expression.roll(spell.name, diceRoller);
    final applied = failed ? damage.total : damage.total ~/ 2;
    final damageType = switch (spell) {
      Spell(isSpiritGuardians: true) => state.concentrationDamageType!.label,
      Spell(isFlamingSphere: true) => 'Fire',
      Spell(isConjureAnimals: true) => 'Slashing',
      Spell(isCallLightning: true) => 'Lightning',
      _ => 'Radiant',
    };
    addRollNotice(
      title: '${spell.name} Damage',
      calculation:
          '${expression.notation} · ${damage.dice.join(' + ')} = ${damage.total}',
      total: applied,
      tone: RollNoticeTone.damage,
      detail:
          '$damageType · '
          '${failed ? 'Failed save.' : 'Successful save, half damage.'}'
          '${failed && moonbeam ? ' A shape-shifted creature reverts and can’t shape-shift in the beam.' : ''}'
          '${failed && sunbeam ? ' The creature is Blinded until the start of your next turn.' : ''}',
    );
  }

  Future<IncomingDamageType?> chooseSpiritGuardiansDamage() =>
      showDialog<IncomingDamageType>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Spirit Guardians · Damage type'),
          children: [
            for (final type in const [
              IncomingDamageType.radiant,
              IncomingDamageType.necrotic,
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, type),
                child: Text(type.label),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

  Future<void> rollSpikeGrowthDamage(Spell spell) async {
    final state = characterState;
    if (!state.canConcentrate || state.concentrationSpellId != spell.id) return;
    final distance = await showDialog<int>(
      context: context,
      builder: (context) => const StatEditDialog(
        title: 'Feet the creature traveled through spikes',
        initialValue: 5,
      ),
    );
    if (!mounted || distance == null || !identical(state, characterState)) {
      return;
    }
    final segments = distance ~/ 5;
    if (segments == 0 || distance > TurnMovement.limit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter at least 5 ft. through the spikes. Use separate entries for very long paths.',
          ),
        ),
      );
      return;
    }
    final expression = DiceExpression(diceCount: segments * 2, dieSides: 4);
    final damage = expression.roll('Spike Growth', diceRoller);
    addRollNotice(
      title: 'Spike Growth Damage',
      calculation: '${expression.notation} = ${damage.total}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail:
          'Piercing · $distance ft. traveled · $segments complete 5-ft. segments.',
    );
  }

  Future<void> inspectMagicAura(Spell spell) async {
    if (!canInspectMagicAura(spell)) return;
    final round = combatRound;
    final mode = currentMode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detect Magic · Inspect aura'),
        content: const Text(
          'Confirm that you sense magic on a visible creature or object within 30 ft. Identify an originating spell’s school at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm Magic action'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        combatRound != round ||
        currentMode != mode ||
        !canInspectMagicAura(spell)) {
      return;
    }
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Detect Magic · Aura inspected',
      detail: 'Resolve the aura and any spell school at the table.',
    );
  }

  Future<void> setConcentrationTarget(Spell spell) async {
    final previousTarget = characterState.concentrationTarget;
    final moving = previousTarget != null;
    if (moving && !spell.canMoveConcentrationTarget) return;
    final costsBonusAction = moving && currentMode == CharacterMode.combat;
    if (costsBonusAction &&
        usedCombatActions.contains(CombatActionCost.bonusAction)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bonus Action already used this turn.')),
      );
      return;
    }
    var target = previousTarget ?? '';
    if (moving && isHuntersMark(spell)) {
      final eligible = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Move Hunter’s Mark · Confirm trigger'),
          content: Text(
            'Confirm $previousTarget has dropped to 0 HP and the new creature is visible within 90 feet. Moving the existing mark uses a Bonus Action without another spell slot or Favored Enemy use. Its remaining duration stays the same.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Previous target at 0 HP'),
            ),
          ],
        ),
      );
      if (!mounted ||
          eligible != true ||
          characterState.concentrationSpellId != spell.id) {
        return;
      }
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          moving ? 'Move concentration target' : 'Concentration target',
        ),
        contentTextStyle: Theme.of(context).textTheme.bodyMedium,
        content: TextFormField(
          initialValue: target,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Target name'),
          onChanged: (value) => target = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (target.trim().isNotEmpty) {
                Navigator.pop(context, target.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (mounted &&
        selected != null &&
        selected != previousTarget &&
        characterState.concentrationSpellId == spell.id &&
        characterState.concentrationTarget == previousTarget &&
        (!costsBonusAction ||
            !usedCombatActions.contains(CombatActionCost.bonusAction))) {
      if (costsBonusAction) usedCombatActions.add(CombatActionCost.bonusAction);
      updateCharacterState(
        characterState.copyWith(concentrationTarget: selected),
      );
    }
  }

  bool get hasEvasion =>
      characterState.canConcentrate &&
      (character.levelInClass('Rogue') >= 7 ||
          character.levelInClass('Monk') >= 7);

  bool get canUseUncannyDodge =>
      characterState.canConcentrate &&
      character.levelInClass('Rogue') >= 5 &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.reaction));

  bool get canUseMonkReaction =>
      characterState.canConcentrate &&
      character.levelInClass('Monk') >= 3 &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.reaction));

  Future<void> recordFall() async {
    if (selfGaseous) return;
    final mode = currentMode;
    if (mode != CharacterMode.combat && mode != CharacterMode.exploration) {
      return;
    }
    final round = combatRound;
    final form = activeWildShape;
    final generation = formInstanceGeneration;
    final feet = await showDialog<int>(
      context: context,
      builder: (context) => const StatEditDialog(
        title: 'Feet fallen before landing',
        initialValue: 10,
      ),
    );
    if (!mounted ||
        feet == null ||
        combatRound != round ||
        currentMode != mode ||
        formInstanceGeneration != generation) {
      return;
    }
    if (characterState.hasTimedCondition(featherFallCondition)) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..remove(featherFallCondition),
          conditionTurns: {...characterState.conditionTurns}
            ..remove(featherFallCondition),
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Fall · $feet ft.',
        detail: 'Feather Fall prevented the damage and ended on landing.',
      );
      return;
    }
    final dice = math.min(20, feet ~/ 10);
    if (dice == 0) {
      recordSessionEvent(
        SessionEventType.combat,
        'Fall · $feet ft.',
        detail: 'No falling damage.',
      );
      return;
    }
    final expression = DiceExpression(diceCount: dice, dieSides: 6);
    final damage = expression.roll('Falling', diceRoller);
    final adjusted = await adjustIncomingDamage(damage.total, falling: true);
    if (!mounted ||
        adjusted == null ||
        currentMode != mode ||
        combatRound != round ||
        formInstanceGeneration != generation) {
      return;
    }
    final applied = characterState.damageAfterResistance(
      adjusted,
      IncomingDamageType.bludgeoning,
      additionalResistances: characterState.classResistancesFor(character),
    );
    if (applied > 0) {
      final damaged = characterState.takeDamage(applied);
      final resolved = await resolveDamageSurvival(damaged, applied);
      if (!mounted ||
          currentMode != mode ||
          combatRound != round ||
          formInstanceGeneration != generation) {
        return;
      }
      if (form != null &&
          resolved.normalizeWildShape(character).wildShapeForm != null) {
        formConditionsState = FormConditionState(
          formName: form.name,
          conditions: {...movementActorConditions, 'Prone'},
        );
        updateCharacterState(resolved);
      } else {
        updateCharacterState(
          resolved.copyWith(
            activeConditions: {...resolved.activeConditions, 'Prone'},
          ),
        );
      }
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Fall · $feet ft.',
      detail:
          '${expression.notation} rolled ${damage.total} · $applied Bludgeoning damage'
          '${applied > 0 ? ' · Landed Prone' : ' · Avoided falling damage'}',
    );
    if (applied > 0) await promptConcentrationAfterDamage(applied);
  }

  Future<bool?> resolveMirrorImageHit() async {
    final state = characterState;
    final count = state.activeMirrorImageDuplicates;
    final check = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mirror Image · Incoming hit'),
        content: Text(
          '$count duplicates remain. Roll only for a hit from an attack roll by a '
          'creature that is not Blinded and lacks Blindsight and Truesight.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Bypass Mirror Image'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll duplicate dice'),
          ),
        ],
      ),
    );
    if (!mounted || check == null || !identical(state, characterState)) {
      return null;
    }
    if (!check) return false;
    final dice = DiceExpression(
      diceCount: count,
      dieSides: 6,
    ).roll('Mirror Image', diceRoller).dice;
    final redirected = dice.any((value) => value >= 3);
    if (redirected) {
      final active = {...state.activeConditions};
      final turns = {...state.conditionTurns};
      if (count == 1) {
        active.remove(mirrorImageCondition);
        turns.remove(mirrorImageCondition);
      }
      updateCharacterState(
        state.copyWith(
          mirrorImageDuplicates: count - 1,
          activeConditions: active,
          conditionTurns: turns,
        ),
      );
    }
    recordSessionEvent(
      SessionEventType.roll,
      'Mirror Image · ${redirected ? 'Duplicate hit' : 'You were hit'}',
      detail:
          '${dice.join(', ')} · ${state.activeMirrorImageDuplicates - (redirected ? 1 : 0)} duplicates remain.',
    );
    return redirected;
  }

  Future<int?> adjustIncomingDamage(int damage, {bool falling = false}) async {
    if (!falling &&
        damage > 0 &&
        characterState.activeMirrorImageDuplicates > 0) {
      final redirected = await resolveMirrorImageHit();
      if (!mounted || redirected == null) return null;
      if (redirected) return 0;
    }
    final offerEvasion = !falling && hasEvasion;
    final offerDodge = !falling && canUseUncannyDodge;
    final offerMonk =
        canUseMonkReaction && (!falling || character.levelInClass('Monk') >= 4);
    if (!offerEvasion && !offerDodge && !offerMonk && !canUseStoneEndurance) {
      return damage;
    }
    var save = 'none';
    var dodge = false;
    var monkReduction = 0;
    var stone = false;
    final selection = await showDialog<(String, bool, int, bool)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Damage reduction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Incoming damage: $damage. Use the amount before class reductions; '
                  'resistance is applied afterward. Choose no reduction if these features were already applied.',
                ),
                if (offerEvasion)
                  DropdownButtonFormField<String>(
                    key: ValueKey('evasion-$save'),
                    initialValue: save,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Evasion · Dexterity save',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'none',
                        child: Text(
                          'No Evasion / already applied',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'success',
                        child: Text(
                          'Success · half-damage save',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'failure',
                        child: Text(
                          'Failure · half-damage save',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: (value) => update(() {
                      save = value ?? 'none';
                      if (save != 'none') monkReduction = 0;
                      if (save == 'success') {
                        dodge = false;
                        stone = false;
                      }
                    }),
                  ),
                if (offerDodge)
                  CheckboxListTile(
                    title: const Text('Uncanny Dodge'),
                    subtitle: const Text(
                      'An attacker you can see hit you with an attack. Use your Reaction to halve its damage.',
                    ),
                    value: dodge,
                    onChanged: save == 'success'
                        ? null
                        : (value) => update(() {
                            dodge = value ?? false;
                            if (dodge) {
                              monkReduction = 0;
                              stone = false;
                            }
                          }),
                  ),
                if (offerMonk)
                  DropdownButtonFormField<int>(
                    key: ValueKey('monk-reduction-$monkReduction'),
                    initialValue: monkReduction,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Monk · Reaction reduction',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text(
                          'No Monk reduction / already applied',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!falling)
                        DropdownMenuItem(
                          value: 1,
                          child: Text(
                            character.levelInClass('Monk') >= 13
                                ? 'Deflect Energy · attack hit'
                                : 'Deflect Attacks · hit includes physical damage',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (character.levelInClass('Monk') >= 4)
                        const DropdownMenuItem(
                          value: 2,
                          child: Text(
                            'Slow Fall · falling damage',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => update(() {
                      monkReduction = value ?? 0;
                      if (monkReduction != 0) {
                        stone = false;
                        save = 'none';
                        dodge = false;
                      }
                    }),
                  ),
                if (canUseStoneEndurance)
                  CheckboxListTile(
                    key: const ValueKey('stone-endurance-reduction'),
                    title: const Text('Stone’s Endurance'),
                    subtitle: const Text(
                      'Spend one use and a Reaction · Reduce damage by 1d12 + Constitution, then apply resistance.',
                    ),
                    value: stone,
                    onChanged: save == 'success'
                        ? null
                        : (value) => update(() {
                            stone = value ?? false;
                            if (stone) {
                              monkReduction = 0;
                              dodge = false;
                            }
                          }),
                  ),
                if (offerMonk && !falling)
                  Text(
                    character.levelInClass('Monk') >= 13
                        ? 'Deflect Energy requires an attack hit of any damage type. Slow Fall requires falling damage. Confirm the trigger at the table; each uses one Reaction.'
                        : 'Deflect Attacks requires an attack hit whose damage includes Bludgeoning, Piercing or Slashing. Confirm the trigger at the table; each Monk reduction uses one Reaction.',
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (save, dodge, monkReduction, stone)),
              child: const Text('Apply damage'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selection == null) return null;
    final (saveResult, useDodge, monkChoice, useStone) = selection;
    if ((useStone && (!canUseStoneEndurance || useDodge || monkChoice != 0)) ||
        (saveResult != 'none' && !hasEvasion) ||
        (useDodge && !canUseUncannyDodge) ||
        (monkChoice != 0 &&
            (!canUseMonkReaction ||
                (monkChoice == 2 && character.levelInClass('Monk') < 4)))) {
      return null;
    }
    var amount = damage;
    if (monkChoice != 0) {
      final level = character.levelInClass('Monk');
      final roll = monkChoice == 1 ? diceRoller.rollDie(10) : null;
      final dexterity = character.abilityModifierFor(Ability.dexterity);
      final reduction = roll == null ? 5 * level : roll + dexterity + level;
      amount = (damage - reduction).clamp(0, damage);
      if (currentMode == CharacterMode.combat) {
        usedCombatActions.add(CombatActionCost.reaction);
      }
      recordSessionEvent(
        SessionEventType.combat,
        monkChoice == 2
            ? 'Slow Fall'
            : level >= 13
            ? 'Deflect Energy'
            : 'Deflect Attacks',
        detail:
            '$damage → $amount damage · ${roll == null ? '5 × $level = $reduction' : '1d10 ($roll) + $dexterity Dexterity + $level Monk = $reduction'} reduction · Reaction used.',
      );
      if (monkChoice == 1 && amount == 0) await redirectDeflectedAttack();
    }
    if (saveResult != 'none') {
      amount = saveResult == 'success' ? 0 : amount ~/ 2;
      recordSessionEvent(
        SessionEventType.combat,
        'Evasion',
        detail:
            '$damage → $amount damage · Dexterity save ${saveResult == 'success' ? 'succeeded' : 'failed'} against a half-damage effect.',
      );
    }
    if (useStone && amount > 0) {
      final pool = resourceWithId('${originGrantPrefix}giant-ancestry')!;
      final die = diceRoller.rollDie(12);
      final constitution = characterForPhysicalChecks.abilityModifierFor(
        Ability.constitution,
      );
      final reduction = (die + constitution).clamp(0, 999999);
      final before = amount;
      amount = (amount - reduction).clamp(0, amount);
      if (currentMode == CharacterMode.combat) {
        usedCombatActions.add(CombatActionCost.reaction);
      }
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            pool.id: remainingUses(pool) - 1,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Stone’s Endurance',
        detail:
            '$before → $amount damage before resistance · 1d12 ($die) + $constitution Constitution = $reduction reduction · One use and Reaction spent.',
      );
    }
    if (useDodge && amount > 0) {
      final before = amount;
      amount ~/= 2;
      if (currentMode == CharacterMode.combat) {
        usedCombatActions.add(CombatActionCost.reaction);
      }
      recordSessionEvent(
        SessionEventType.combat,
        'Uncanny Dodge',
        detail: '$before → $amount attack damage · Reaction used.',
      );
    }
    return amount;
  }

  Future<void> redirectDeflectedAttack() async {
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    if (focus == null || remainingUses(focus) < 1) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Redirect deflected attack'),
        content: const Text(
          'Spend 1 Focus Point to redirect the fully deflected attack. For a melee hit, choose a creature you can see within 5 feet. For a ranged hit, choose one you can see within 60 feet without Total Cover. Confirm eligibility and the original damage type at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Focus'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend 1 Focus · Redirect'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !characterState.canConcentrate ||
        remainingUses(focus) < 1) {
      return;
    }
    final roll = DiceExpression(
      diceCount: 2,
      dieSides: character.martialArtsDieSides,
      modifier: character.abilityModifierFor(Ability.dexterity),
    ).roll('Deflected attack', diceRoller);
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          focus.id: remainingUses(focus) - 1,
        },
      ),
    );
    final dc =
        8 +
        character.proficiencyBonus +
        character.abilityModifierFor(Ability.wisdom);
    recordSessionEvent(
      SessionEventType.combat,
      'Deflected attack redirected',
      detail:
          'Target makes a DC $dc Dexterity save. On failure: ${roll.total.clamp(0, 999999)} damage (${roll.dice.join(' + ')} + ${roll.expression.modifier} Dexterity), of the original attack’s damage type. On success: no damage. Resolve the target save, immunity and damage at the table.',
    );
  }

  bool canUseSuperiorHunterPrey(Spell spell) =>
      currentMode == CharacterMode.combat &&
      character.hasHunterSubclass &&
      character.levelInClass('Ranger') >= 11 &&
      isHuntersMark(spell) &&
      characterState.concentrationSpellId == spell.id &&
      characterState.canConcentrate &&
      !superiorHunterPreyUsedThisTurn;

  Future<void> rollSuperiorHunterPrey(Spell spell) async {
    if (!canUseSuperiorHunterPrey(spell)) return;
    final originalTarget = characterState.concentrationTarget;
    final second = await showDialog<String>(
      context: context,
      builder: (_) => HunterSuperiorPreyDialog(markedTarget: originalTarget),
    );
    if (!mounted ||
        second == null ||
        !canUseSuperiorHunterPrey(spell) ||
        characterState.concentrationTarget != originalTarget) {
      return;
    }
    superiorHunterPreyUsedThisTurn = true;
    publishSession();
    final roll = DiceExpression(
      diceCount: 1,
      dieSides: character.levelInClass('Ranger') >= 20 ? 10 : 6,
    ).roll('Superior Hunter’s Prey', diceRoller);
    addRollNotice(
      title: 'Superior Hunter’s Prey damage',
      calculation: '${roll.expression.notation} (${roll.dice.join(' + ')})',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          'Force damage to $second · Confirmed damage to '
          '${originalTarget ?? 'the marked creature'} and a different visible '
          'creature within 30 feet of it. Once this turn; no extra action or '
          'resource spent. Resolve target HP and resistance at the table.',
    );
  }

  Future<void> rollHuntersMarkDamage(Spell spell) async {
    bool eligible() =>
        mounted &&
        isHuntersMark(spell) &&
        characterState.concentrationSpellId == spell.id &&
        characterState.canConcentrate;
    if (!eligible()) return;
    final sides = character.levelInClass('Ranger') >= 20 ? 10 : 6;
    final critical = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hunter’s Mark · Confirm damaging hit'),
        scrollable: true,
        content: Text(
          'Confirm an attack roll hit ${characterState.concentrationTarget ?? 'the currently marked creature'}. Roll the mark’s extra Force damage once for that hit. This adds no Action, Reaction, spell slot or free-cast cost. Choose Critical only when that attack was a critical hit; its extra damage dice are doubled. Resolve actual target damage and resistance at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Normal hit · Roll mark damage'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Critical hit · Roll mark damage'),
          ),
        ],
      ),
    );
    if (!mounted || critical == null || !eligible()) return;
    final roll = DiceExpression(
      diceCount: critical ? 2 : 1,
      dieSides: sides,
    ).roll('Hunter’s Mark', diceRoller);
    addRollNotice(
      title: 'Hunter’s Mark damage',
      calculation: '${roll.expression.notation} (${roll.dice.join(' + ')})',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          'Force · Confirmed hit against ${characterState.concentrationTarget ?? 'the marked target'}. No additional action or casting resource spent.',
    );
  }

  Future<void> promptConcentrationAfterDamage(int damage) async {
    final spell = activeConcentrationSpell;
    if (spell == null) return;
    if (isHuntersMark(spell) && character.levelInClass('Ranger') >= 13) {
      recordSessionEvent(
        SessionEventType.condition,
        'Relentless Hunter',
        detail:
            'Hunter’s Mark concentration retained after $damage damage. Other concentration endings still apply.',
      );
      return;
    }
    final dc = (damage ~/ 2).clamp(10, 30);
    final roll = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Concentration Save'),
        content: Text('${spell.name} · DC $dc after $damage damage'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll Save'),
          ),
        ],
      ),
    );
    if (mounted &&
        roll == true &&
        characterState.concentrationSpellId == spell.id) {
      resolveConcentrationSave(dc);
    }
  }

  Future<void> resolveConcentrationSave(int dc) async {
    final spellId = characterState.concentrationSpellId;
    final save = characterForPhysicalChecks.savingThrowFor(
      Ability.constitution,
    );
    final hasAdvantage =
        selfGaseous ||
        characterState.extendedConcentration ||
        knownWarlockInvocations(
          character,
        ).contains(WarlockInvocation.eldritchMind);
    final mode = prospectiveD20Mode(hasAdvantage: hasAdvantage);
    var roll = rollCheck(
      'Concentration Save',
      save.modifier,
      hasAdvantage: hasAdvantage,
      describe: (roll) => roll.total >= dc
          ? 'DC $dc · Concentration maintained'
          : character.levelInClass('Monk') >= 14 || hasDarkOnesOwnLuck
          ? 'DC $dc · Failed concentration save'
          : 'DC $dc · Concentration ended',
    );
    if (roll.total < dc) {
      roll = await rerollWithDisciplinedSurvivor(
        roll,
        mode,
        knownFailure: true,
      );
    }
    if (!mounted || characterState.concentrationSpellId != spellId) return;
    roll = await boostFailedSaveWithDarkLuck(roll, dc: dc);
    if (!mounted || characterState.concentrationSpellId != spellId) return;
    if (roll.total < dc) {
      updateCharacterState(characterState.copyWith(clearConcentration: true));
    }
  }

  Future<void> manageSpell(Spell spell) async {
    HapticFeedback.mediumImpact();
    final isPinned = characterState.pinnedActionKeys.contains(spell.actionKey);
    final canPin = spell.isAvailableInCombat || isPinned;
    final isConcentrating = characterState.concentrationSpellId == spell.id;
    final freeCast = freeCastResource(spell);
    final atWill = canCastAtWill(spell);
    final scrolls = inventory
        .where(
          (item) => !item.isDepleted && scrollMatchesSpell(item.name, spell),
        )
        .toList();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!spell.isClassGrant)
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit Spell'),
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
              ListTile(
                leading: Icon(
                  isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                ),
                title: Text(isPinned ? 'Unpin from Combat' : 'Pin to Combat'),
                subtitle: canPin
                    ? null
                    : const Text('Prepare this spell before pinning it'),
                onTap: canPin ? () => Navigator.pop(context, 'pin') : null,
              ),
              ListTile(
                leading: const Icon(Icons.center_focus_strong),
                title: Text(
                  isConcentrating ? 'End Concentration' : 'Track Concentration',
                ),
                onTap: isConcentrating || characterState.canConcentrate
                    ? () => Navigator.pop(context, 'concentration')
                    : null,
              ),
              if (!spell.isCantrip && freeCast == null && !atWill)
                ListTile(
                  leading: const Icon(Icons.add_circle_outline),
                  title: const Text('Track One Free Cast per Long Rest'),
                  onTap: () => Navigator.pop(context, 'add-free-cast'),
                ),
              if (atWill || freeCast != null)
                ListTile(
                  leading: const Icon(Icons.auto_awesome),
                  title: Text(
                    atWill
                        ? (spell.isInvocationSpell
                              ? 'Invocation · Cast at Will'
                              : 'Spell Mastery · Cast at Will')
                        : spell.isPatronContact
                        ? 'Contact Patron · Free Cast'
                        : spell.isMysticArcanum
                        ? 'Use Mystic Arcanum'
                        : character.isWizardSignatureSpell(spell)
                        ? 'Signature Spell · Free Cast'
                        : freeCast?.id == dragonCompanionResourceId
                        ? 'Dragon Companion · Free cast'
                        : 'Use Free Cast',
                  ),
                  subtitle: Text(
                    atWill
                        ? 'Level ${spell.level} · No spell slot'
                        : '${remainingUses(freeCast!)} remaining',
                  ),
                  onTap:
                      (atWill || remainingUses(freeCast!) > 0) &&
                          characterState.canConcentrate
                      ? () => Navigator.pop(context, 'free-cast')
                      : null,
                ),
              if (character.knowsMetamagic(Metamagic.quickened) &&
                  hasActionCastingTime(spell)) ...[
                ListTile(
                  title: const Text('Quickened Spell'),
                  subtitle: const Text(
                    '2 Sorcery Points · Cast as a Bonus Action',
                  ),
                  onTap: quickenedSpellAvailable(spell)
                      ? () => Navigator.pop(context, 'quickened')
                      : null,
                ),
                if (freeCast != null)
                  ListTile(
                    title: const Text('Quickened Spell · Free cast'),
                    subtitle: Text(
                      '2 Sorcery Points · ${remainingUses(freeCast)} free casts remaining',
                    ),
                    onTap:
                        quickenedSpellAvailable(spell) &&
                            remainingUses(freeCast) > 0
                        ? () => Navigator.pop(context, 'quickened-free')
                        : null,
                  ),
              ],
              for (final option in [
                Metamagic.subtle,
                Metamagic.distant,
                Metamagic.extended,
                Metamagic.transmuted,
                Metamagic.twinned,
                Metamagic.careful,
                Metamagic.heightened,
              ])
                if (character.knowsMetamagic(option))
                  ListTile(
                    title: Text(option.label),
                    subtitle: const Text(
                      '1 Sorcery Point · Preview this casting',
                    ),
                    onTap: simpleMetamagicAvailable(spell, option)
                        ? () => Navigator.pop(context, option.name)
                        : null,
                  ),
              if (scrolls.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Cast from Scroll'),
                  subtitle: Text(
                    scrolls.length == 1
                        ? scrolls.single.name
                        : 'Choose a scroll from inventory',
                  ),
                  onTap: () => Navigator.pop(context, 'scroll'),
                ),
              if (spell.isShillelagh && activeShillelaghWeapon != null)
                ListTile(
                  title: const Text('Let go of the imbued weapon'),
                  onTap: () => Navigator.pop(context, 'release-shillelagh'),
                ),
              if (characterState.spellSummons[spell.id] case final summon?)
                ListTile(
                  title: const Text('Dismiss Summon'),
                  subtitle: Text(summon),
                  onTap: () => Navigator.pop(context, 'dismiss-summon'),
                )
              else if (!spell.concentration || isConcentrating)
                ListTile(
                  title: const Text('Track Summon'),
                  onTap: () => Navigator.pop(context, 'track-summon'),
                ),
              if (spell.isCantrip &&
                  !spell.isClassGrant &&
                  character.levelInClass('Druid') > 0)
                ListTile(
                  title: Text(
                    character.druidCantripIds.contains(spell.id)
                        ? 'Unmark as Druid Cantrip'
                        : 'Mark as Druid Cantrip',
                  ),
                  onTap: () => Navigator.pop(context, 'druid-cantrip'),
                ),
              if (spell.isCantrip &&
                  !spell.isClassGrant &&
                  character.levelInClass('Cleric') > 0)
                ListTile(
                  title: Text(
                    character.clericCantripIds.contains(spell.id)
                        ? 'Unmark as Cleric Cantrip'
                        : 'Mark as Cleric Cantrip',
                  ),
                  subtitle: const Text(
                    'Confirm this is one of your Cleric cantrips.',
                  ),
                  onTap: () => Navigator.pop(context, 'cleric-cantrip'),
                ),
              if (!spell.isClassGrant)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Remove Spell'),
                  onTap: () => Navigator.pop(context, 'remove'),
                ),
              if (!spell.isClassGrant &&
                  character.levelInClass('Sorcerer') >= 1 &&
                  !character.isDraconicClassSpell(spell))
                ListTile(
                  title: Text(
                    character.sorcererSpellIds.contains(spell.id)
                        ? 'Unmark as Sorcerer Spell'
                        : 'Mark as Sorcerer Spell',
                  ),
                  onTap: () => Navigator.pop(context, 'sorcerer-spell'),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.close),
                title: const Text('Cancel'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;

    switch (action) {
      case 'cleric-cantrip':
        final ids = {...character.clericCantripIds};
        if (!ids.remove(spell.id)) ids.add(spell.id);
        final updated = character.copyWith(clericCantripIds: ids);
        setState(() => character = updated);
        widget.onCharacterChanged(updated);
      case 'edit':
        await editSpell(spell);
      case 'pin':
        togglePinnedAction(spell);
      case 'add-free-cast':
        addFreeCast(spell);
      case 'free-cast':
        await castSpell(spell, useFreeCast: true);
      case 'druid-cantrip':
        final ids = {...character.druidCantripIds};
        if (!ids.remove(spell.id)) ids.add(spell.id);
        final updated = character.copyWith(druidCantripIds: ids);
        setState(() => character = updated);
        widget.onCharacterChanged(updated);
      case 'sorcerer-spell':
        final ids = {...character.sorcererSpellIds};
        if (!ids.remove(spell.id)) ids.add(spell.id);
        final updated = character.copyWith(sorcererSpellIds: ids);
        setState(() => character = updated);
        widget.onCharacterChanged(updated);
      case 'release-shillelagh':
        releaseShillelagh();
      case 'scroll':
        final scrollName = scrolls.length == 1
            ? scrolls.single.name
            : await showDialog<String>(
                context: context,
                builder: (context) => SimpleDialog(
                  title: const Text('Choose a Spell Scroll'),
                  children: [
                    for (final item in scrolls)
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, item.name),
                        child: Text(item.name),
                      ),
                  ],
                ),
              );
        if (mounted && scrollName != null) {
          await castFromScroll(spell, scrollName);
        }
      case 'track-summon':
        await trackSpellSummon(spell);
      case 'dismiss-summon':
        final summons = {...characterState.spellSummons}..remove(spell.id);
        updateCharacterState(
          characterState.dragonCompanionSpellId == spell.id
              ? characterState.endDragonCompanion()
              : characterState.copyWith(spellSummons: summons),
        );
        recordSessionEvent(
          SessionEventType.combat,
          '${spell.name} summon dismissed',
        );
      case 'quickened':
        await castQuickenedSpell(spell);
      case 'quickened-free':
        await castQuickenedSpell(spell, useFreeCast: true);
      case 'subtle':
        await castSimpleMetamagic(spell, Metamagic.subtle);
      case 'distant':
        await castSimpleMetamagic(spell, Metamagic.distant);
      case 'extended':
        await castSimpleMetamagic(spell, Metamagic.extended);
      case 'transmuted':
        await castSimpleMetamagic(spell, Metamagic.transmuted);
      case 'twinned':
        await castSimpleMetamagic(spell, Metamagic.twinned);
      case 'careful':
        await castSimpleMetamagic(spell, Metamagic.careful);
      case 'heightened':
        await castSimpleMetamagic(spell, Metamagic.heightened);
      case 'concentration':
        updateCharacterState(
          characterState.copyWith(
            concentrationSpellId: spell.id,
            clearConcentration: isConcentrating,
          ),
        );
      case 'remove':
        await removeSpell(spell);
    }
  }

  bool scrollMatchesSpell(String itemName, Spell spell) {
    final name = itemName.trim().toLowerCase();
    final spellName = spell.name.trim().toLowerCase();
    return name == 'spell scroll: $spellName' ||
        name == 'spell scroll ($spellName)' ||
        name == '$spellName spell scroll' ||
        name == 'spell scroll (${spell.levelLabel.toLowerCase()})';
  }

  Future<void> useInventoryConsumable(int index) async {
    final item = inventory[index];
    final name = item.name.trim().toLowerCase();
    final scroll =
        name.startsWith('spell scroll:') ||
        (name.startsWith('spell scroll (') && name.endsWith(')')) ||
        name.endsWith(' spell scroll');
    if (!scroll) {
      consumeItem(index);
      return;
    }
    final spells = character.spells
        .where((spell) => scrollMatchesSpell(item.name, spell))
        .toList();
    if (spells.isEmpty) {
      final reference = spellFromNamedScroll(character, item.name);
      if (reference != null) spells.add(reference);
    }
    final tier = genericScrollTier(item.name);
    final extraNames = tier == null
        ? const <String>{}
        : scrollReferenceNamesForTier(
            character,
            tier,
          ).difference(spells.map((spell) => spell.name).toSet());
    if (spells.isEmpty && extraNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add the spell on this scroll to the Spellbook first.'),
        ),
      );
      return;
    }
    final choice = spells.isEmpty
        ? 'reference'
        : spells.length == 1 && extraNames.isEmpty
        ? spells.single
        : await showDialog<Object>(
            context: context,
            builder: (context) => SimpleDialog(
              title: const Text('Choose the spell written on the scroll'),
              children: [
                for (final spell in spells)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, spell),
                    child: Text(spell.name),
                  ),
                if (extraNames.isNotEmpty)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, 'reference'),
                    child: const Text('Browse eligible class spells'),
                  ),
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          );
    if (!mounted || choice == null || !inventory.contains(item)) return;
    if (choice is Spell) {
      await castFromScroll(choice, item.name);
      return;
    }
    final reference = await Navigator.push<Spell>(
      context,
      MaterialPageRoute(
        builder: (_) => Beta5SpellReferencePicker(scrollSpellNames: extraNames),
      ),
    );
    if (!mounted || reference == null || !inventory.contains(item)) return;
    final spell = referenceSpellOnScroll(character, reference.name);
    if (spell != null) await castFromScroll(spell, item.name);
  }

  Future<void> castFromScroll(Spell spell, String scrollName) async {
    final canCastNow = canSpendSpellAction(spell, fromScroll: true);
    final copyName = wizardScrollCopyName(spell);
    if (!canCastNow && copyName == null) return;
    final candidates = scrollCastingClasses(character, spell);
    final withinTier = candidates
        .where((entry) => !entry.requiresCheck)
        .firstOrNull;
    final requiresCheck = candidates.isEmpty ? null : withinTier == null;
    final castingClass =
        withinTier?.type ??
        (candidates.length == 1 ? candidates.single.type : null);
    final scrollAbility = castingClass != null
        ? quickCastingAbility(castingClass)
        : candidates.isEmpty
        ? spell.castingAbility
        : null;
    final checkDc = 10 + spell.level;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          canCastNow
              ? 'Cast ${spell.name} from a scroll?'
              : 'Use ${spell.name} scroll?',
        ),
        content: Text(
          'Confirm this scroll contains ${spell.name}. '
          '${requiresCheck == true
              ? castingClass == null
                    ? 'Make a DC $checkDc check using one of your eligible classes.'
                    : '${spell.name} is on the ${castingClass.label} list. Make a DC $checkDc ${scrollAbility!.label} check.'
              : requiresCheck == false
              ? '${spell.name} is on the ${castingClass!.label} list and within your casting level.'
              : 'Confirm the spell is on your spell list. If it is above the level you can normally cast, make a DC $checkDc spellcasting ability check.'} '
          'Scroll save DC ${spell.scrollSaveDc}, attack bonus +${spell.scrollAttackBonus}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (canCastNow && requiresCheck != false && !spell.isCantrip)
            TextButton(
              onPressed: () => Navigator.pop(context, 'failed'),
              child: const Text('Failed check'),
            ),
          if (canCastNow && requiresCheck != false && !spell.isCantrip)
            TextButton(
              onPressed: () => Navigator.pop(context, 'roll'),
              child: const Text('Roll Ability Check'),
            ),
          if (copyName != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'copy'),
              child: const Text('Copy into Spellbook'),
            ),
          if (canCastNow)
            FilledButton(
              onPressed: () => Navigator.pop(context, 'cast'),
              child: Text(
                requiresCheck == true
                    ? 'Check already passed'
                    : 'Cast from Scroll',
              ),
            ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    if (result == 'copy') {
      await copyWizardScroll(spell, scrollName);
      return;
    }
    if (!canSpendSpellAction(spell, fromScroll: true)) {
      return;
    }
    var canCast = result == 'cast';
    var resolvedScrollAbility = scrollAbility;
    if (result == 'roll') {
      final ability =
          scrollAbility ??
          await showDialog<Ability>(
            context: context,
            builder: (context) => SimpleDialog(
              title: const Text('Spellcasting ability'),
              children: [
                for (final candidate in candidates)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(
                      context,
                      quickCastingAbility(candidate.type),
                    ),
                    child: Text(
                      '${candidate.type.label} · ${quickCastingAbility(candidate.type).label}',
                    ),
                  ),
                if (candidates.isEmpty)
                  for (final ability in [
                    Ability.intelligence,
                    Ability.wisdom,
                    Ability.charisma,
                  ])
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, ability),
                      child: Text(ability.label),
                    ),
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          );
      if (!mounted ||
          ability == null ||
          !canSpendSpellAction(spell, fromScroll: true)) {
        return;
      }
      resolvedScrollAbility = ability;
      canCast =
          rollCheck(
            '${spell.name} Scroll Check',
            character.abilityModifierFor(ability),
            describe: (roll) =>
                'DC $checkDc · ${roll.total >= checkDc ? 'Success' : 'Failure'}',
          ).total >=
          checkDc;
    }
    if (canCast) {
      await castSpell(
        spell,
        scrollName: scrollName,
        scrollCastingAbility: resolvedScrollAbility,
      );
    } else if (spendInventoryItem(scrollName)) {
      trackSpellAction(spell, newCast: false);
      recordSessionEvent(
        SessionEventType.combat,
        'Spell scroll failed',
        detail: spell.name,
      );
    }
  }

  String? wizardScrollCopyName(Spell spell) {
    if (currentMode == CharacterMode.combat ||
        !characterState.canConcentrate ||
        spell.isCantrip ||
        character.spells.any(
          (entry) =>
              Spell.normalizedName(entry.name) ==
              Spell.normalizedName(spell.name),
        )) {
      return null;
    }
    final wizardLevel = character.levelInClass('Wizard');
    final highest =
        spellSlotsForClass(
          'Wizard',
          wizardLevel,
        ).map(spellSlotLevel).nonNulls.lastOrNull ??
        0;
    if (spell.level > highest) return null;
    final reference = beta5SpellReferenceData.entries
        .where(
          (entry) =>
              Spell.normalizedName(entry.key) ==
              Spell.normalizedName(spell.name),
        )
        .firstOrNull;
    if (reference == null ||
        reference.value['level'] != spell.level ||
        !(reference.value['classes'] as List).contains('Wizard')) {
      return null;
    }
    return reference.key;
  }

  Future<void> copyWizardScroll(Spell spell, String scrollName) async {
    final name = wizardScrollCopyName(spell);
    if (name == null) return;
    final cost = 50 * spell.level;
    final dc = 10 + spell.level;
    final purse = CurrencyPurse.fromInventory(inventory);
    final payment = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Copy $name into Spellbook'),
        scrollable: true,
        content: Text(
          'Confirm you have ${2 * spell.level} hours and $cost GP of transcription materials. '
          'Make a DC $dc Intelligence (Arcana) check. The scroll is destroyed either way. '
          'A successful copy adds the spell unprepared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'table'),
            child: const Text('Materials paid at table · Roll Arcana'),
          ),
          if (purse.copperValue >= BigInt.from(cost * 100))
            FilledButton(
              onPressed: () => Navigator.pop(context, 'purse'),
              child: Text('Pay $cost GP · Roll Arcana'),
            ),
        ],
      ),
    );
    if (!mounted ||
        payment == null ||
        wizardScrollCopyName(spell) != name ||
        !inventory.any(
          (item) => matchesAmmunition(item, scrollName) && item.quantity > 0,
        )) {
      return;
    }
    if (payment == 'purse') {
      final balance = CurrencyPurse.fromInventory(inventory);
      final adjusted = balance.spendCopper(cost * 100)?.replaceCoins(inventory);
      if (adjusted == null) return;
      setState(() => inventory = adjusted);
    }
    if (!spendInventoryItem(scrollName)) return;
    final arcana = standardSkills.firstWhere((skill) => skill.id == 'arcana');
    final roll = rollSkillCheck(
      characterForPhysicalChecks.checkFor(arcana),
      label: '$name · Scroll transcription',
      describe: (roll) =>
          'Arcana DC $dc · ${roll.total >= dc ? 'Copied' : 'Failed'}',
    );
    final succeeded = roll.total >= dc;
    if (succeeded) {
      saveSpellChanges([
        ...character.spells,
        beta5ReferenceSpell(name, castingAbility: Ability.intelligence),
      ], characterState.pinnedActionKeys);
    }
    recordSessionEvent(
      SessionEventType.inventory,
      succeeded
          ? '$name copied into Spellbook'
          : '$name scroll transcription failed',
      detail:
          'Arcana ${roll.total} vs. DC $dc. Scroll destroyed. '
          '${payment == 'purse' ? '$cost GP paid from Purse.' : 'Materials confirmed at the table.'}',
    );
  }

  Future<void> trackSpellSummon(Spell spell) async {
    var name = '';
    final summon = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Track summon for ${spell.name}'),
        content: TextField(
          decoration: const InputDecoration(
            labelText: 'Creature or group name',
          ),
          maxLength: 80,
          onChanged: (value) => name = value.trim(),
          onSubmitted: (_) {
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.isNotEmpty) Navigator.pop(context, name);
            },
            child: const Text('Track'),
          ),
        ],
      ),
    );
    if (!mounted ||
        summon == null ||
        (spell.concentration &&
            characterState.concentrationSpellId != spell.id)) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        spellSummons: {...characterState.spellSummons, spell.id: summon},
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} summon tracked',
      detail: summon,
    );
  }

  Future<void> editSpell(Spell spell) async {
    final result = await showDialog<SpellEditorResult>(
      context: context,
      builder: (context) => SpellEditorDialog(
        spell: spell,
        initiallyPinned: characterState.pinnedActionKeys.contains(
          spell.actionKey,
        ),
      ),
    );
    if (!mounted || result == null) return;

    final pinnedActionKeys = {...characterState.pinnedActionKeys};
    if (result.pinned) {
      pinnedActionKeys.add(result.spell.actionKey);
    } else {
      pinnedActionKeys.remove(spell.actionKey);
    }
    final updatedSpells = [
      for (final current in character.spells)
        if (current.id == spell.id) result.spell else current,
    ];
    saveSpellChanges(updatedSpells, pinnedActionKeys);
  }

  Future<void> removeSpell(Spell spell) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Spell?'),
        content: Text('Remove ${spell.name} from this character?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-remove-spellbook-spell'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final pinnedActionKeys = {...characterState.pinnedActionKeys}
      ..remove(spell.actionKey);
    saveSpellChanges(
      character.spells.where((current) => current.id != spell.id).toList(),
      pinnedActionKeys,
    );
  }

  void saveSpellChanges(
    List<Spell> requested,
    Set<String> requestedPins, {
    DruidLand? land,
    Set<String>? giftOfTheProtectorsNames,
  }) {
    pendingClericVitalitySpellId = null;
    final spells = withClassSpells(
      character.copyWith(spells: requested),
      land ?? characterState.druidLand,
    );
    final removedKeys = {
      for (final spell in character.spells)
        if (!spells.any((entry) => entry.id == spell.id)) spell.actionKey,
    };
    final pinnedActionKeys = requestedPins.difference(removedKeys);
    final removedFreeCastIds = {
      for (final spell in character.spells)
        if (!spells.any((remaining) => remaining.id == spell.id))
          spell.freeCastResourceId,
    };
    final updatedCharacter = withWarlockInvocationResources(
      withWizardSignatureResources(
        character.copyWith(
          resources: [
            for (final resource in character.resources)
              if (!removedFreeCastIds.contains(resource.id)) resource,
          ],
          spells: spells,
          sorcererSpellIds: {
            for (final spell in spells)
              if (character.sorcererSpellIds.contains(spell.id)) spell.id,
          },
          druidCantripIds: {
            for (final spell in spells)
              if (spell.isCantrip &&
                  character.druidCantripIds.contains(spell.id))
                spell.id,
          },
          wizardMasteredSpellIds: {
            for (final spell in spells)
              if (character.isWizardMasteredSpell(spell)) spell.id,
          },
          wizardSignatureSpellIds: {
            for (final spell in spells)
              if (character.isWizardSignatureSpell(spell)) spell.id,
          },
          clericCantripIds: {
            for (final spell in spells)
              if (spell.isCantrip &&
                  character.clericCantripIds.contains(spell.id))
                spell.id,
          },
          initiallyPinnedActionKeys: pinnedActionKeys,
        ),
      ),
    );
    final updatedState = characterState.copyWith(
      spellDamageTypes: {
        for (final spell in spells)
          if (character.spells.any(
            (old) => old.id == spell.id && old.damageType == spell.damageType,
          ))
            spell.id: ?characterState.spellDamageTypes[spell.id],
      },
      druidLand: land,
      giftOfTheProtectorsNames: giftOfTheProtectorsNames,
      clearConcentration:
          characterState.activeConcentrationSpellFor(updatedCharacter) == null,
      spellSummons: {
        for (final spell in spells)
          spell.id: ?characterState.spellSummons[spell.id],
      },
      resourceValues: {
        for (final entry in characterState.resourceValues.entries)
          if (!removedFreeCastIds.contains(entry.key)) entry.key: entry.value,
      },
      pinnedActionKeys: pinnedActionKeys,
    );
    if (pendingCriticalActionKey?.startsWith('spell:') == true &&
        !spells.any((spell) => spell.actionKey == pendingCriticalActionKey)) {
      pendingCriticalActionKey = null;
    }
    character = updatedCharacter;
    if (!hasPactInvestment) {
      srdFamiliars = [
        for (final familiar in srdFamiliars)
          if (familiar.pactMovement != null)
            familiar.withPactMovement(null)
          else
            familiar,
      ];
    }
    widget.onCharacterChanged(updatedCharacter);
    updateCharacterState(updatedState);
  }

  Future<void> manageFeature(Feature feature) async {
    if (feature.id.startsWith(originGrantPrefix)) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(feature.name),
          content: SingleChildScrollView(child: Text(feature.summary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final isPinned = characterState.pinnedActionKeys.contains(
      feature.actionKey,
    );
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Feature'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: Icon(
                isPinned ? Icons.push_pin_outlined : Icons.push_pin,
              ),
              title: Text(isPinned ? 'Unpin from Combat' : 'Pin to Combat'),
              onTap: () => Navigator.pop(context, 'pin'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove Feature'),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    switch (action) {
      case 'edit':
        await editFeature(feature);
      case 'pin':
        togglePinnedAction(feature);
      case 'remove':
        await removeFeature(feature);
    }
  }

  Future<void> editFeature(Feature feature) async {
    final result = await showDialog<FeatureEditorResult>(
      context: context,
      builder: (context) => FeatureEditorDialog(
        feature: feature,
        initiallyPinned: characterState.pinnedActionKeys.contains(
          feature.actionKey,
        ),
      ),
    );
    if (!mounted || result == null) return;

    final pinnedActionKeys = {...characterState.pinnedActionKeys};
    if (result.pinned) {
      pinnedActionKeys.add(result.feature.actionKey);
    } else {
      pinnedActionKeys.remove(result.feature.actionKey);
    }
    final updatedFeatures = [
      for (final current in character.features)
        if (current.id == feature.id) result.feature else current,
    ];
    saveFeatureChanges(updatedFeatures, pinnedActionKeys);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${result.feature.name} updated')));
  }

  Future<void> removeFeature(Feature feature) async {
    final known = knownWarlockInvocations(character);
    if (known.any(
      (invocation) => invocation.prerequisite?.featureId == feature.id,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Replace the invocation that requires this feature first.',
          ),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Feature?'),
        content: Text('Remove ${feature.name} from this character?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-remove-profile-feature'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final pinnedActionKeys = {...characterState.pinnedActionKeys}
      ..remove(feature.actionKey);
    final remaining = character.features
        .where((current) => current.id != feature.id)
        .toList();
    if (known.any((invocation) => invocation.featureId == feature.id)) {
      character = character.copyWith(features: remaining);
      saveSpellChanges(character.spells, pinnedActionKeys);
    } else {
      saveFeatureChanges(remaining, pinnedActionKeys);
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${feature.name} removed')));
  }

  void saveFeatureChanges(
    List<Feature> features,
    Set<String> pinnedActionKeys,
  ) {
    final updatedCharacter = character.copyWith(
      features: features,
      initiallyPinnedActionKeys: pinnedActionKeys,
    );
    setState(() {
      character = updatedCharacter;
      characterState = characterState.copyWith(
        pinnedActionKeys: pinnedActionKeys,
      );
    });
    widget.onCharacterChanged(updatedCharacter);
    publishSession();
  }

  Future<void> addJournalEntry() async {
    HapticFeedback.mediumImpact();
    final entry = await showDialog<JournalEntry>(
      context: context,
      builder: (context) => const JournalEntryEditorDialog(),
    );
    if (!mounted || entry == null) return;

    saveJournalEntries([...character.journalEntries, entry]);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${entry.title} added')));
  }

  void showJournalEntry(JournalEntry entry) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      builder: (context) => JournalEntryDetailsDialog(entry: entry),
    );
  }

  Future<void> manageJournalEntry(JournalEntry entry) async {
    HapticFeedback.mediumImpact();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Quest'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: Icon(
                entry.isCompleted
                    ? Icons.flag_outlined
                    : Icons.check_circle_outline,
              ),
              title: Text(
                entry.isCompleted ? 'Mark as Active' : 'Mark as Complete',
              ),
              onTap: () => Navigator.pop(context, 'toggle'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove Quest'),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    switch (action) {
      case 'edit':
        await editJournalEntry(entry);
      case 'toggle':
        toggleJournalEntry(entry);
      case 'remove':
        await removeJournalEntry(entry);
    }
  }

  Future<void> editJournalEntry(JournalEntry entry) async {
    final updated = await showDialog<JournalEntry>(
      context: context,
      builder: (context) => JournalEntryEditorDialog(entry: entry),
    );
    if (!mounted || updated == null) return;

    saveJournalEntries([
      for (final current in character.journalEntries)
        if (current.id == entry.id) updated else current,
    ]);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${updated.title} updated')));
  }

  void toggleJournalEntry(JournalEntry entry) {
    final updated = entry.copyWith(isCompleted: !entry.isCompleted);
    saveJournalEntries([
      for (final current in character.journalEntries)
        if (current.id == entry.id) updated else current,
    ]);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated.isCompleted
              ? '${updated.title} completed'
              : '${updated.title} returned to active quests',
        ),
      ),
    );
  }

  Future<void> removeJournalEntry(JournalEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Quest?'),
        content: Text('Remove ${entry.title} from the journal?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-remove-journal-entry'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    saveJournalEntries(
      character.journalEntries
          .where((current) => current.id != entry.id)
          .toList(),
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${entry.title} removed')));
  }

  void saveJournalEntries(List<JournalEntry> entries) {
    final updatedCharacter = character.copyWith(journalEntries: entries);
    setState(() => character = updatedCharacter);
    widget.onCharacterChanged(updatedCharacter);
  }

  Future<void> handleSavingThrowTap(SavingThrowCheck check) async {
    var useHolyWard = false;
    if (holyNimbusBenefitsActive) {
      final ward = await showDialog<bool>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Holy Ward'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Does a Fiend or an Undead force this saving throw?'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save against a Fiend or Undead'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Ordinary save source'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || ward == null) return;
      useHolyWard = ward && holyNimbusBenefitsActive;
    }
    var useCreatureWard = false;
    if (hasProtectionFromEvilAndGood) {
      final ward = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Protection from Evil and Good · Save'),
          content: const Text(
            'Is this a new save against existing possession, Charmed, or '
            'Frightened caused by an Aberration, Celestial, Elemental, Fey, '
            'Fiend, or Undead?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Ordinary save source'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save against an existing effect'),
            ),
          ],
        ),
      );
      if (!mounted || ward == null) return;
      useCreatureWard = ward && hasProtectionFromEvilAndGood;
    }
    final speciesBenefit = speciesSaveBenefit(character.origin?.speciesId);
    final conditionBenefits = <String, List<String>>{
      if (speciesBenefit != null) speciesBenefit.$2: [speciesBenefit.$1],
    };
    if (characterState.hasPoisonProtection) {
      (conditionBenefits['Poisoned'] ??= []).add(poisonProtectionCondition);
    }
    String? chosenBenefit;
    if (conditionBenefits.isNotEmpty) {
      final title = conditionBenefits.values
          .expand((sources) => sources)
          .join(' and ');
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('$title · ${check.ability.label} save'),
          scrollable: true,
          content: const Text(
            'Choose the condition this save avoids or ends. Advantage applies only to the chosen trigger and cancels Disadvantage normally.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, ''),
              child: const Text('Ordinary save'),
            ),
            for (final condition in conditionBenefits.keys)
              FilledButton(
                onPressed: () => Navigator.pop(context, condition),
                child: Text('Avoid/end $condition'),
              ),
          ],
        ),
      );
      if (!mounted || choice == null) return;
      chosenBenefit = choice.isEmpty ? null : choice;
    }
    final conditionSources = conditionBenefits[chosenBenefit];
    var nearConjuredPack = false;
    if (check.ability == Ability.strength &&
        characterState.canConcentrate &&
        activeConcentrationSpell?.isConjureAnimals == true) {
      final spellId = characterState.concentrationSpellId;
      final nearby = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Conjure Animals · Strength save'),
          content: const Text('Are you within 5 ft. of the spectral pack?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Ordinary save'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Within 5 ft.'),
            ),
          ],
        ),
      );
      if (!mounted || nearby == null) return;
      nearConjuredPack =
          nearby && characterState.concentrationSpellId == spellId;
    }
    final hasDangerSense =
        check.ability == Ability.dexterity &&
        character.levelInClass('Barbarian') >= 2 &&
        characterState.canConcentrate;
    final label = '${check.ability.label} Save';
    useHolyWard = useHolyWard && holyNimbusBenefitsActive;
    final hasAdvantage =
        useHolyWard ||
        useCreatureWard ||
        nearConjuredPack ||
        conditionSources != null ||
        hasDangerSense ||
        (selfGaseous &&
            {
              Ability.strength,
              Ability.dexterity,
              Ability.constitution,
            }.contains(check.ability)) ||
        (character.origin?.speciesId == 'gnome' &&
            {
              Ability.intelligence,
              Ability.wisdom,
              Ability.charisma,
            }.contains(check.ability)) ||
        (check.ability == Ability.dexterity &&
            (characterState.activeConditions.contains(dodgingCondition) ||
                characterState.hasSelfHasteFor(character))) ||
        (characterState.isRaging && check.ability == Ability.strength);
    final originalMode = prospectiveD20Mode(hasAdvantage: hasAdvantage);
    final roll = rollCheck(
      label,
      check.modifier,
      hasAdvantage: hasAdvantage,
      checkAbility: check.ability,
      darkLuckEligible: true,
      describe:
          useHolyWard ||
              useCreatureWard ||
              nearConjuredPack ||
              conditionSources != null
          ? (_) => [
              if (useHolyWard) 'Holy Ward · Fiend or Undead',
              if (useCreatureWard)
                'Protection from Evil and Good · Existing effect',
              if (nearConjuredPack)
                'Conjure Animals · Within 5 ft. of the pack',
              if (conditionSources != null)
                '${conditionSources.join(' and ')} · Avoid/end $chosenBenefit',
            ].join(' · ')
          : null,
    );
    if (character.levelInClass('Monk') >= 14) {
      await rerollWithDisciplinedSurvivor(
        roll,
        originalMode,
        tableResolvedSave: true,
      );
      return;
    }
    final fighterLevel = character.levelInClass('Fighter');
    final resource = character.resources
        .where((resource) => resource.id == indomitableResourceId)
        .firstOrNull;
    if (fighterLevel < 9 || resource == null || remainingUses(resource) <= 0) {
      return;
    }
    final reroll = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Indomitable'),
        content: Text(
          '$label total ${roll.total}. If the save failed, you can spend one '
          'use to reroll with a +$fighterLevel bonus and take the new result.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Result'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reroll Failed Save'),
          ),
        ],
      ),
    );
    if (!mounted || reroll != true || !spendCastResource(resource.id)) return;
    rollCheck(
      '$label · Indomitable',
      check.modifier + fighterLevel,
      darkLuckEligible: true,
      checkAbility: check.ability,
      modeOverride: originalMode,
      allowLucky: false,
    );
  }

  CharacterState normalizePactWeapon(CharacterState state) {
    final bond = state.pactWeaponBond;
    if (bond == null) return state;
    if ((state.currentHp == 0 && state.deathSaveFailures >= 3) ||
        resolvePactWeapon(character, bond) == null) {
      return state.copyWith(clearPactWeaponBond: true);
    }
    return state;
  }

  bool get canConjurePactWeapon =>
      hasPactOfTheBlade(character) &&
      activeWildShape == null &&
      characterState.canConcentrate &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.bonusAction));

  Future<void> managePactBlade() async {
    final original = characterState.pactWeaponBond;
    final weapon = original == null
        ? null
        : resolvePactWeapon(character, original);
    final round = combatRound;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pact of the Blade'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              weapon == null
                  ? WarlockInvocation.pactOfTheBlade.guidance
                  : '${weapon.name} · ${weapon.summary}\nSpellcasting Focus',
            ),
          ),
          if (canConjurePactWeapon)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'conjure'),
              child: const Text('Conjure a melee weapon'),
            ),
          if (canConjurePactWeapon && character.weapons.isNotEmpty)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'owned'),
              child: const Text('Bond with a magic weapon'),
            ),
          if (weapon != null) ...[
            if (canUseEldritchSmite)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, 'smite'),
                child: const Text('Eldritch Smite · Confirm a hit'),
              ),
            if (canUseLifedrinker)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, 'lifedrinker'),
                child: const Text('Lifedrinker · Confirm a hit'),
              ),
            if (currentMode == CharacterMode.combat &&
                (eldritchSmiteUsedThisTurn || lifedrinkerUsedThisTurn))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, 'off-turn'),
                child: const Text('Another creature’s turn'),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'settings'),
              child: const Text('Choose attack ability and damage type'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'end'),
              child: const Text('Record bond ended'),
            ),
          ],
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !hasPactOfTheBlade(character) ||
        characterState.pactWeaponBond != original) {
      return;
    }
    if (choice == 'smite' && weapon != null) {
      await useEldritchSmite(weapon);
      return;
    }
    if (choice == 'lifedrinker' && weapon != null) {
      await useLifedrinker(weapon);
      return;
    }
    if (choice == 'off-turn') {
      await confirmNewSneakAttackTurn();
      return;
    }
    if (choice == 'settings' && original != null) {
      final next = await choosePactWeaponRollChoices(original);
      if (!mounted ||
          next == null ||
          characterState.pactWeaponBond != original) {
        return;
      }
      updateCharacterState(characterState.copyWith(pactWeaponBond: next));
      return;
    }
    if (choice == 'end') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Record ended bond'),
          content: const Text(
            'Confirm the bond ended at the table, such as after the weapon was more than 5 feet away for a minute. A conjured weapon disappears.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Clear bond'),
            ),
          ],
        ),
      );
      if (!mounted ||
          confirmed != true ||
          characterState.pactWeaponBond != original) {
        return;
      }
      updateCharacterState(characterState.copyWith(clearPactWeaponBond: true));
      return;
    }
    final next = choice == 'conjure'
        ? await chooseConjuredPactWeapon()
        : await chooseOwnedPactWeapon();
    if (!mounted ||
        next == null ||
        round != combatRound ||
        !canConjurePactWeapon ||
        characterState.pactWeaponBond != original ||
        resolvePactWeapon(character, next) == null) {
      return;
    }
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    pactWeaponAttacksRemaining = 0;
    updateCharacterState(characterState.copyWith(pactWeaponBond: next));
    recordSessionEvent(
      SessionEventType.combat,
      'Pact weapon bonded',
      detail:
          '${next.weaponName} · ${next.ownedWeaponId == null ? 'Conjured' : 'Magic weapon confirmed'} · Bonus Action.',
    );
  }

  bool get canUseLifedrinker =>
      currentMode == CharacterMode.combat &&
      activeWildShape == null &&
      characterState.canConcentrate &&
      !lifedrinkerUsedThisTurn &&
      knownWarlockInvocations(
        character,
      ).contains(WarlockInvocation.lifedrinker);

  Future<void> useLifedrinker(Weapon weapon) async {
    if (!canUseLifedrinker) return;
    final round = combatRound;
    final bond = characterState.pactWeaponBond;
    var critical = false;
    final type = await showDialog<PactWeaponDamage>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => SimpleDialog(
          title: const Text('Lifedrinker'),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Confirm ${weapon.name} hit this turn. Choose the extra damage type. You can spend a Hit Die to heal after rolling damage.',
              ),
            ),
            CheckboxListTile(
              title: const Text('Critical hit'),
              value: critical,
              onChanged: (value) =>
                  setDialogState(() => critical = value ?? false),
            ),
            for (final type in PactWeaponDamage.values)
              if (type != PactWeaponDamage.normal)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, type),
                  child: Text(type.label),
                ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        type == null ||
        round != combatRound ||
        characterState.pactWeaponBond != bond ||
        !canUseLifedrinker) {
      return;
    }
    final expression = DiceExpression(diceCount: critical ? 2 : 1, dieSides: 6);
    final roll = expression.roll('Lifedrinker', diceRoller);
    lifedrinkerUsedThisTurn = true;
    recordSessionEvent(
      SessionEventType.combat,
      'Lifedrinker damage',
      detail: '${expression.notation} = ${roll.total} ${type.label} damage.',
    );
    addRollNotice(
      title: 'Lifedrinker',
      calculation: '${expression.notation} · ${roll.dice.join(' + ')}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: type.label,
    );
    final available = RestPlan.availableHitDiceBySize(
      character,
      characterState,
    );
    if (characterState.currentHp >= characterState.maxHp ||
        available.values.every((count) => count <= 0)) {
      return;
    }
    final sides = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Lifedrinker healing'),
        children: [
          for (final entry in available.entries)
            if (entry.value > 0)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, entry.key),
                child: Text(
                  'Spend d${entry.key} Hit Die (${entry.value} available)',
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip healing'),
          ),
        ],
      ),
    );
    if (!mounted ||
        sides == null ||
        round != combatRound ||
        characterState.pactWeaponBond != bond ||
        currentMode != CharacterMode.combat ||
        !lifedrinkerUsedThisTurn ||
        !characterState.canConcentrate ||
        characterState.currentHp >= characterState.maxHp ||
        (RestPlan.availableHitDiceBySize(character, characterState)[sides] ??
                0) <=
            0) {
      return;
    }
    final die = diceRoller.rollDie(sides);
    final constitution = character.abilityModifierFor(Ability.constitution);
    final healing = (die + constitution).clamp(
      1,
      characterState.maxHp - characterState.currentHp,
    );
    updateCharacterState(
      characterState.copyWith(
        currentHp: characterState.currentHp + healing,
        hitDiceSpentBySize: {
          ...characterState.hitDiceSpentBySize,
          sides: (characterState.hitDiceSpentBySize[sides] ?? 0) + 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.health,
      'Lifedrinker healing',
      detail:
          '$healing HP restored · d$sides rolled $die with Constitution modifier $constitution.',
    );
  }

  bool get canUseEldritchSmite {
    final pool = magicalCunningPactPool;
    return currentMode == CharacterMode.combat &&
        activeWildShape == null &&
        characterState.canConcentrate &&
        !eldritchSmiteUsedThisTurn &&
        knownWarlockInvocations(
          character,
        ).contains(WarlockInvocation.eldritchSmite) &&
        pool != null &&
        remainingUses(pool) > 0;
  }

  Future<void> useEldritchSmite(Weapon weapon) async {
    final pool = magicalCunningPactPool;
    final slot = pool == null ? null : spellSlotLevel(pool);
    if (!canUseEldritchSmite || pool == null || slot == null) return;
    final round = combatRound;
    final bond = characterState.pactWeaponBond;
    final critical = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eldritch Smite'),
        content: Text(
          'Confirm ${weapon.name} hit a creature on the current turn. Spend one level $slot Pact Magic slot for ${slot + 1}d8 Force damage. '
          'Double the dice on a critical hit. You can knock a Huge or smaller target Prone. No action or Reaction is spent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Confirm hit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm critical hit'),
          ),
        ],
      ),
    );
    if (!mounted ||
        critical == null ||
        round != combatRound ||
        characterState.pactWeaponBond != bond ||
        !canUseEldritchSmite ||
        magicalCunningPactPool?.id != pool.id) {
      return;
    }
    final expression = DiceExpression(
      diceCount: (slot + 1) * (critical ? 2 : 1),
      dieSides: 8,
    );
    final roll = expression.roll('Eldritch Smite', diceRoller);
    eldritchSmiteUsedThisTurn = true;
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          pool.id: remainingUses(pool) - 1,
        },
      ),
    );
    final detail =
        '${expression.notation} = ${roll.total} Force damage. '
        'A level $slot Pact Magic slot was spent. Resolve optional Prone for a Huge or smaller target.';
    recordSessionEvent(
      SessionEventType.combat,
      'Eldritch Smite',
      detail: detail,
    );
    addRollNotice(
      title: 'Eldritch Smite',
      calculation: '${expression.notation} · ${roll.dice.join(' + ')}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: 'Force · Confirm target size and Prone at the table',
    );
  }

  Future<PactWeaponBond?> chooseConjuredPactWeapon() =>
      showDialog<PactWeaponBond>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Conjure a melee weapon'),
          children: [
            for (final name in pactConjurableWeaponNames)
              SimpleDialogOption(
                onPressed: () =>
                    Navigator.pop(context, PactWeaponBond(weaponName: name)),
                child: Text(name),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

  Future<PactWeaponBond?> chooseOwnedPactWeapon() async {
    final weapon = await showDialog<Weapon>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose the magic weapon you touch'),
        children: [
          for (final weapon in character.weapons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon),
              child: Text(weapon.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || weapon == null || !character.weapons.contains(weapon)) {
      return null;
    }
    final addProficiency = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Bond with ${weapon.name}'),
        scrollable: true,
        content: Text(
          'Confirm this weapon is magical and is neither attuned to someone else nor bonded to another Warlock. '
          'The saved attack and damage use ${weapon.usesStrength ? 'Strength' : 'Dexterity'}. '
          'Does its saved attack already include your Proficiency Bonus?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Already proficient · Bond'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add proficiency · Bond'),
          ),
        ],
      ),
    );
    return addProficiency == null
        ? null
        : PactWeaponBond(
            weaponName: weapon.name,
            ownedWeaponId: weapon.id,
            addProficiency: addProficiency,
          );
  }

  Future<PactWeaponBond?> choosePactWeaponRollChoices(PactWeaponBond bond) {
    var charisma = bond.useCharisma;
    var type = bond.damageType;
    return showDialog<PactWeaponBond>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pact weapon rolls'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckboxListTile(
                value: charisma,
                contentPadding: EdgeInsets.zero,
                title: const Text('Use Charisma for attack and damage'),
                onChanged: (value) =>
                    setDialogState(() => charisma = value ?? false),
              ),
              DropdownButtonFormField<PactWeaponDamage>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Damage type'),
                items: [
                  for (final option in PactWeaponDamage.values)
                    DropdownMenuItem(value: option, child: Text(option.label)),
                ],
                onChanged: (value) => type = value ?? PactWeaponDamage.normal,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, bond.withRollChoices(charisma, type)),
              child: const Text('Apply roll choices'),
            ),
          ],
        ),
      ),
    );
  }

  bool get giftPageAvailable =>
      hasGiftOfTheProtectors(character) && hasBookOfShadows(character);

  CharacterState normalizeGiftOfTheProtectors(CharacterState state) {
    if (state.giftOfTheProtectorsNames.isEmpty) return state;
    if (!giftPageAvailable ||
        (state.currentHp == 0 && state.deathSaveFailures >= 3)) {
      return state.copyWith(giftOfTheProtectorsNames: const {});
    }
    final capacity = giftOfTheProtectorsCapacity(character);
    if (state.giftOfTheProtectorsNames.length <= capacity) return state;
    return state.copyWith(
      giftOfTheProtectorsNames: state.giftOfTheProtectorsNames
          .take(capacity)
          .toSet(),
    );
  }

  String giftName(String entry) =>
      entry == giftOfTheProtectorsSelf ? '${character.name} (you)' : entry;

  bool canChangeGiftPage({required bool magicAction}) =>
      giftPageAvailable &&
      characterState.canConcentrate &&
      (currentMode != CharacterMode.combat ||
          (magicAction
              ? !usedCombatActions.contains(CombatActionCost.action)
              : canUseNonMagicAction));

  void spendGiftPageAction({required bool magicAction}) {
    if (currentMode != CharacterMode.combat) return;
    if (!magicAction && usedCombatActions.contains(CombatActionCost.action)) {
      actionSurge = ActionSurgeState.spent;
    } else {
      usedCombatActions.add(CombatActionCost.action);
    }
  }

  Future<void> manageGiftOfTheProtectors() async {
    final pool = resourceWithId(giftOfTheProtectorsId);
    if (!giftPageAvailable || pool == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Conjure a Book of Shadows after a rest to use this gift.',
          ),
        ),
      );
      return;
    }
    final names = characterState.giftOfTheProtectorsNames;
    final capacity = giftOfTheProtectorsCapacity(character);
    final canAdd = names.length < capacity && characterState.canConcentrate;
    final decision = await showDialog<(String, String?)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Gift of the Protectors'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              '${names.length} of $capacity names signed · '
              '${remainingUses(pool) > 0 ? 'Protection ready' : 'Recovers on a Long Rest'}'
              '${names.isEmpty ? '' : '\nSigned: ${names.map(giftName).join(', ')}'}',
            ),
          ),
          if (canAdd &&
              !names.contains(giftOfTheProtectorsSelf) &&
              canChangeGiftPage(magicAction: false))
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, ('sign', giftOfTheProtectorsSelf)),
              child: const Text('Sign my name'),
            ),
          if (canAdd)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, ('ally', null)),
              child: const Text('Record another creature’s signature'),
            ),
          for (final name in names) ...[
            if (canChangeGiftPage(magicAction: true))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, ('erase', name)),
                child: Text('Erase ${giftName(name)}'),
              ),
            if (name != giftOfTheProtectorsSelf && remainingUses(pool) > 0)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, ('protect', name)),
                child: Text('Record protection for ${giftName(name)}'),
              ),
          ],
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted || decision == null || !giftPageAvailable) return;
    final (action, entry) = decision;
    if (action == 'protect') {
      if (entry != null &&
          characterState.giftOfTheProtectorsNames.contains(entry)) {
        await confirmGiftProtectionForAlly(entry, pool);
      }
      return;
    }
    if (action == 'erase') {
      if (!canChangeGiftPage(magicAction: true) ||
          !characterState.giftOfTheProtectorsNames.contains(entry)) {
        return;
      }
      spendGiftPageAction(magicAction: true);
      updateCharacterState(
        characterState.copyWith(
          giftOfTheProtectorsNames: {...characterState.giftOfTheProtectorsNames}
            ..remove(entry),
        ),
      );
      return;
    }
    final signature = action == 'ally' ? await enterGiftSignature() : entry;
    if (!mounted ||
        !giftPageAvailable ||
        !characterState.canConcentrate ||
        signature == null ||
        signature.isEmpty ||
        signature.contains(RegExp(r'[\r\n]')) ||
        (action == 'ally' &&
            signature.toLowerCase() == giftOfTheProtectorsSelf.toLowerCase())) {
      return;
    }
    final current = characterState.giftOfTheProtectorsNames;
    if (current.length >= giftOfTheProtectorsCapacity(character) ||
        current.any((name) => name.toLowerCase() == signature.toLowerCase())) {
      return;
    }
    if (action == 'sign') {
      if (!canChangeGiftPage(magicAction: false)) return;
      spendGiftPageAction(magicAction: false);
    }
    updateCharacterState(
      characterState.copyWith(
        giftOfTheProtectorsNames: {...current, signature},
      ),
    );
  }

  Future<String?> enterGiftSignature() {
    var name = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record a signature'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Confirm this willing creature used its own action to sign the book.',
            ),
            TextField(
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Creature name'),
              onChanged: (value) => name = value.trim(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name),
            child: const Text('Confirm signature'),
          ),
        ],
      ),
    );
  }

  Future<void> confirmGiftProtectionForAlly(
    String name,
    CharacterResource pool,
  ) async {
    final confirmed = await confirmGiftProtection(name);
    if (!mounted ||
        !confirmed ||
        !giftPageAvailable ||
        remainingUses(pool) < 1 ||
        !characterState.giftOfTheProtectorsNames.contains(name)) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {...characterState.resourceValues, pool.id: 0},
      ),
    );
    recordGiftProtection(name);
  }

  Future<bool> confirmGiftProtection(String name) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Gift of the Protectors'),
          content: Text(
            'Confirm ${giftName(name)} would drop to 0 HP without being killed outright. '
            'The signer drops to 1 HP instead. This uses the shared protection until your next Long Rest.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm protection · 1 HP'),
            ),
          ],
        ),
      ) ==
      true;

  void recordGiftProtection(String name) {
    recordSessionEvent(
      SessionEventType.health,
      'Gift of the Protectors',
      detail:
          '${giftName(name)} dropped to 1 HP instead of 0. Long Rest restores the protection.',
    );
  }

  Future<CharacterState> resolveGiftOfTheProtectors(
    CharacterState before,
    CharacterState damaged,
    int damage,
  ) async {
    final pool = resourceWithId(giftOfTheProtectorsId);
    if (!mounted ||
        !giftPageAvailable ||
        pool == null ||
        remainingUses(pool) < 1 ||
        !before.giftOfTheProtectorsNames.contains(giftOfTheProtectorsSelf) ||
        before.currentHp <= 0 ||
        before.exhaustionLevel >= 6 ||
        damaged.currentHp != 0 ||
        damage >= before.temporaryHp + before.currentHp + before.maxHp) {
      return damaged;
    }
    final confirmed = await confirmGiftProtection(giftOfTheProtectorsSelf);
    if (!mounted ||
        !confirmed ||
        !giftPageAvailable ||
        remainingUses(pool) < 1) {
      return damaged;
    }
    recordGiftProtection(giftOfTheProtectorsSelf);
    return before.copyWith(
      currentHp: 1,
      temporaryHp: damaged.temporaryHp,
      relentlessRageAttempts: damaged.relentlessRageAttempts,
      resourceValues: {...damaged.resourceValues, pool.id: 0},
    );
  }

  bool get hasGazeOfTwoMinds => knownWarlockInvocations(
    character,
  ).contains(WarlockInvocation.gazeOfTwoMinds);

  Future<void> useGazeOfTwoMinds() async {
    bool canUse() =>
        hasGazeOfTwoMinds &&
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));

    final connection = characterState.gazeOfTwoMindsConnection;
    final target = connection?.substring(gazeOfTwoMindsConditionPrefix.length);
    final round = combatRound;
    final available = canUse();
    var entered = '';
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gaze of Two Minds'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                target == null
                    ? WarlockInvocation.gazeOfTwoMinds.guidance
                    : 'Connected to $target. Confirm you share a plane to maintain '
                          'this connection. You can use either space for casting '
                          'while within 60 feet. Resolve senses and position at the table.',
              ),
              if (available && target == null)
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Willing creature',
                  ),
                  maxLength: 60,
                  onChanged: (value) => entered = value.trim(),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (target != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'end'),
              child: const Text('End Connection'),
            ),
          if (available)
            FilledButton(
              onPressed: () => Navigator.pop(context, 'use'),
              child: Text(target == null ? 'Confirm Touch' : 'Maintain Gaze'),
            ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        characterState.gazeOfTwoMindsConnection != connection) {
      return;
    }
    final cleared = characterState.endGazeOfTwoMinds();
    if (choice == 'end') {
      updateCharacterState(cleared);
      return;
    }
    final selected = target ?? entered;
    if (!canUse() ||
        combatRound != round ||
        selected.isEmpty ||
        selected.contains(RegExp(r'[\r\n]'))) {
      return;
    }
    final active = '$gazeOfTwoMindsConditionPrefix$selected';
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      cleared.copyWith(
        activeConditions: {...cleared.activeConditions, active},
        conditionTurns: {...cleared.conditionTurns, active: 2},
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Gaze of Two Minds',
      detail:
          '${target == null ? 'Connected to' : 'Maintained connection to'} $selected.',
    );
  }

  void handleActionTap(CharacterAction action) {
    if (action.id == WarlockInvocation.pactOfTheBlade.featureId &&
        hasPactOfTheBlade(character)) {
      managePactBlade();
      return;
    }
    if (action.id == WarlockInvocation.giftOfTheProtectors.featureId &&
        hasGiftOfTheProtectors(character)) {
      manageGiftOfTheProtectors();
      return;
    }
    if (action.id == WarlockInvocation.gazeOfTwoMinds.featureId &&
        hasGazeOfTwoMinds) {
      useGazeOfTwoMinds();
      return;
    }
    HapticFeedback.selectionClick();
    final modifier = character.attackModifierFor(action);
    if (modifier == null ||
        (action is Spell &&
            (!action.isAvailableInCombat || action.isProduceFlame))) {
      showActionDetails(action);
      return;
    }
    rollAttack(action);
  }

  void showActionDetails(CharacterAction action) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      builder: (context) => ActionDetailsDialog(
        action: action,
        onHealerKitUses:
            action is Feature &&
                action.id.startsWith(originGrantPrefix) &&
                action.name == 'Healer' &&
                character.origin?.hasFeat('healer') == true
            ? () {
                Navigator.pop(context);
                editHealerKitUses();
              }
            : null,
        onBattleMedic:
            action is Feature &&
                action.id.startsWith(originGrantPrefix) &&
                action.name == 'Healer' &&
                character.origin?.hasFeat('healer') == true
            ? () {
                Navigator.pop(context);
                useHealersKit();
              }
            : null,
        onSubtlePair:
            action is Spell &&
                Metamagic.values.any(
                  (option) =>
                      previewPairAvailable(action, option, Metamagic.subtle),
                )
            ? () {
                Navigator.pop(context);
                choosePreviewPair(action, Metamagic.subtle);
              }
            : null,
        onDistantPair:
            action is Spell &&
                Metamagic.values.any(
                  (option) =>
                      previewPairAvailable(action, option, Metamagic.distant),
                )
            ? () {
                Navigator.pop(context);
                choosePreviewPair(action, Metamagic.distant);
              }
            : null,
        onExtendedPair:
            action is Spell &&
                Metamagic.values.any(
                  (option) =>
                      previewPairAvailable(action, option, Metamagic.extended),
                )
            ? () {
                Navigator.pop(context);
                choosePreviewPair(action, Metamagic.extended);
              }
            : null,
        onEffectPair:
            action is Spell &&
                [
                  Metamagic.transmuted,
                  Metamagic.twinned,
                  Metamagic.careful,
                ].any(
                  (primary) => Metamagic.values.any(
                    (option) => previewPairAvailable(action, option, primary),
                  ),
                )
            ? () {
                Navigator.pop(context);
                chooseEffectPair(action);
              }
            : null,
        onQuickenedPair:
            action is Spell &&
                Metamagic.values.any(
                  (option) => quickenedPairAvailable(action, option),
                )
            ? () {
                Navigator.pop(context);
                chooseQuickenedPair(action);
              }
            : null,
        freeMetamagic:
            action is Spell && apotheosisArmed && apotheosisAvailable,
        onArcaneApotheosis: action is Spell && apotheosisAvailable
            ? () {
                setState(() => apotheosisArmed = !apotheosisArmed);
                publishSession();
                Navigator.pop(context);
                showActionDetails(action);
              }
            : null,
        onCastCareful:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.careful)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.careful);
              }
            : null,
        onCastHeightened:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.heightened)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.heightened);
              }
            : null,
        onCastTwinned:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.twinned)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.twinned);
              }
            : null,
        onCastTransmuted:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.transmuted)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.transmuted);
              }
            : null,
        onCastExtended:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.extended)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.extended);
              }
            : null,
        onCastSubtle:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.subtle)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.subtle);
              }
            : null,
        onCastDistant:
            action is Spell &&
                simpleMetamagicAvailable(action, Metamagic.distant)
            ? () {
                Navigator.pop(context);
                castSimpleMetamagic(action, Metamagic.distant);
              }
            : null,
        freeCastLabel: action is Spell && canCastAtWill(action)
            ? 'Cast at Will'
            : action is Spell && action.isPatronContact
            ? 'Contact Patron · Free Cast'
            : action is Spell && action.isMysticArcanum
            ? 'Use Mystic Arcanum'
            : action is Spell && character.isWizardSignatureSpell(action)
            ? 'Signature Spell · Free Cast'
            : 'Use Free Cast',
        onCastFree:
            action is Spell &&
                action.isAvailableInCombat &&
                characterState.currentHp > 0 &&
                hasAvailableFreeCast(action)
            ? () {
                Navigator.pop(context);
                castSpell(action, useFreeCast: true);
              }
            : null,
        onCastQuickenedFree:
            action is Spell &&
                quickenedSpellAvailable(action) &&
                hasAvailableFreeCast(action)
            ? () {
                Navigator.pop(context);
                castQuickenedSpell(action, useFreeCast: true);
              }
            : null,
        onCastQuickened: action is Spell && quickenedSpellAvailable(action)
            ? () {
                Navigator.pop(context);
                castQuickenedSpell(action);
              }
            : null,
        spellComponents:
            action is Spell && character.benefitsFromDragonCompanion(action)
            ? 'V, S · Dragon Companion waives the Material component'
            : null,
        spellSaveDc: action is Spell
            ? characterForPhysicalChecks.spellSaveDc(action)
            : null,
        spellRange: action is Spell ? character.rangeForSpell(action) : null,
        spellDamageFormula: action is Spell
            ? character.damageFormulaFor(action)
            : null,
        onReleaseShillelagh:
            action is Spell &&
                action.isShillelagh &&
                activeShillelaghWeapon != null
            ? () {
                Navigator.pop(context);
                releaseShillelagh();
              }
            : null,
        onHurlFlame:
            action is Spell &&
                action.isProduceFlame &&
                activeProducedFlame != null &&
                canHurlFlame
            ? () {
                Navigator.pop(context);
                hurlProducedFlame();
              }
            : null,
        onRollDamage:
            action is Spell &&
                !action.isProduceFlame &&
                action.isAvailableInCombat &&
                DiceExpression.tryParse(
                      character.damageFormulaFor(action) ?? '',
                    ) !=
                    null
            ? () {
                Navigator.pop(context);
                rollDamage(action);
              }
            : null,
        onCastRitual:
            action is Spell &&
                action.ritual &&
                currentMode != CharacterMode.combat &&
                characterState.canConcentrate
            ? () {
                Navigator.pop(context);
                castSpell(action, asRitual: true);
              }
            : null,
        onCast:
            action is Spell &&
                !action.isMysticArcanum &&
                !action.isInvocationSpell &&
                action.isAvailableInCombat &&
                characterState.currentHp > 0
            ? () {
                Navigator.pop(context);
                castSpell(action);
              }
            : null,
      ),
    );
  }

  String? effectiveSpellDamageType(Spell spell) =>
      characterState.spellDamageTypes[spell.id] ?? spell.damageType;

  bool get apotheosisAvailable =>
      currentMode == CharacterMode.combat &&
      character.levelInClass('Sorcerer') >= 20 &&
      innateSorceryActive &&
      characterState.canConcentrate &&
      !apotheosisUsedThisTurn;

  int metamagicPointCost(Metamagic option) =>
      apotheosisArmed && apotheosisAvailable ? 0 : option.pointCost;

  bool canPayMetamagic(Metamagic option) {
    final points = resourceWithId(sorceryPointsResourceId);
    return metamagicPointCost(option) == 0 ||
        (points != null && remainingUses(points) >= option.pointCost);
  }

  bool spendMetamagic(Metamagic option) {
    if (!canPayMetamagic(option)) return false;
    if (metamagicPointCost(option) == 0) {
      apotheosisUsedThisTurn = true;
      apotheosisArmed = false;
      recordSessionEvent(
        SessionEventType.resource,
        'Arcane Apotheosis · ${option.label}',
        detail:
            'Own turn confirmed. One free Metamagic option used; no Sorcery Points spent.',
      );
      return true;
    }
    final points = resourceWithId(sorceryPointsResourceId)!;
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          points.id: remainingUses(points) - option.pointCost,
        },
      ),
    );
    return true;
  }

  int quickenedPairCost(Metamagic option) =>
      metamagicPointCost(Metamagic.quickened) + option.pointCost;

  // Apply any armed free use to the secondary option, which may cost more.
  int previewPairCost(Metamagic option, Metamagic primary) =>
      primary.pointCost + metamagicPointCost(option);

  bool previewPairAvailable(Spell spell, Metamagic option, Metamagic primary) {
    final points = resourceWithId(sorceryPointsResourceId);
    const order = [
      Metamagic.subtle,
      Metamagic.distant,
      Metamagic.extended,
      Metamagic.transmuted,
      Metamagic.twinned,
      Metamagic.careful,
      Metamagic.heightened,
    ];
    return order.contains(primary) &&
        order.indexOf(primary) <= order.indexOf(Metamagic.careful) &&
        order.indexOf(option) > order.indexOf(primary) &&
        // None of the current Twinned catalog has structured elemental damage.
        !(primary == Metamagic.transmuted && option == Metamagic.twinned) &&
        character.levelInClass('Sorcerer') >= 7 &&
        innateSorceryActive &&
        simpleMetamagicAvailable(spell, primary) &&
        simpleMetamagicAvailable(spell, option) &&
        points != null &&
        remainingUses(points) >= previewPairCost(option, primary);
  }

  Future<void> chooseEffectPair(Spell spell) async {
    final primary = await showDialog<Metamagic>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sorcery Incarnate · First option'),
        children: [
          for (final primary in [
            Metamagic.transmuted,
            Metamagic.twinned,
            Metamagic.careful,
          ])
            if (Metamagic.values.any(
              (option) => previewPairAvailable(spell, option, primary),
            ))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, primary),
                child: Text(primary.label),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (mounted && primary != null) await choosePreviewPair(spell, primary);
  }

  Future<void> choosePreviewPair(Spell spell, Metamagic primary) async {
    final option = await showDialog<Metamagic>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sorcery Incarnate · Second option'),
        children: [
          for (final option in Metamagic.values)
            if (previewPairAvailable(spell, option, primary))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, option),
                child: Text(
                  '${option.label} · ${previewPairCost(option, primary)} total Sorcery Points',
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        option == null ||
        !previewPairAvailable(spell, option, primary)) {
      return;
    }
    await castSimpleMetamagic(spell, option, previewCompanion: primary);
  }

  bool quickenedPairAvailable(Spell spell, Metamagic option) {
    final points = resourceWithId(sorceryPointsResourceId);
    return character.levelInClass('Sorcerer') >= 7 &&
        innateSorceryActive &&
        quickenedSpellAvailable(spell) &&
        simpleMetamagicAvailable(spell, option, asQuickened: true) &&
        points != null &&
        remainingUses(points) >= quickenedPairCost(option);
  }

  Future<void> chooseQuickenedPair(Spell spell) async {
    final option = await showDialog<Metamagic>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sorcery Incarnate · Second option'),
        children: [
          for (final option in Metamagic.values)
            if (quickenedPairAvailable(spell, option))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, option),
                child: Text(
                  '${option.label} · ${quickenedPairCost(option)} total Sorcery Points',
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || option == null || !quickenedPairAvailable(spell, option)) {
      return;
    }
    await castSimpleMetamagic(spell, option, asQuickened: true);
  }

  bool simpleMetamagicAvailable(
    Spell spell,
    Metamagic option, {
    bool asQuickened = false,
  }) {
    final points = resourceWithId(sorceryPointsResourceId);
    final cost = asQuickened && currentMode == CharacterMode.combat
        ? CombatActionCost.bonusAction
        : spellActionCost(spell);
    return {
          Metamagic.subtle,
          Metamagic.distant,
          Metamagic.extended,
          Metamagic.transmuted,
          Metamagic.twinned,
          Metamagic.careful,
          Metamagic.heightened,
        }.contains(option) &&
        character.knowsMetamagic(option) &&
        spell.isAvailableInCombat &&
        points != null &&
        canPayMetamagic(option) &&
        characterState.canConcentrate &&
        !characterState.isRaging &&
        (option != Metamagic.distant ||
            Metamagic.distantRange(character.rangeForSpell(spell)) != null) &&
        (option != Metamagic.extended ||
            Metamagic.extendedTurns(spell.duration) != null) &&
        (option != Metamagic.transmuted ||
            (Metamagic.transmutedType(spell.damageType) != null &&
                !spell.isIceStorm)) &&
        (option != Metamagic.twinned || Metamagic.supportsTwinned(spell)) &&
        (!{Metamagic.careful, Metamagic.heightened}.contains(option) ||
            spell.savingThrowAbility != null) &&
        (currentMode != CharacterMode.combat ||
            ((spell.isCantrip || !quickenedSpellUsedThisTurn) &&
                (cost == null || !usedCombatActions.contains(cost))));
  }

  SpellSaveEffect? saveEffectFor(Spell spell, {bool newCast = false}) => newCast
      ? modifyingSpellId == spell.id
            ? pendingSaveEffect
            : null
      : characterState.spellSaveEffects[spell.id];

  Future<SpellSaveEffect?> chooseSpellSaveTargets(Metamagic option) async {
    var text = '';
    final maximum = option == Metamagic.heightened
        ? 1
        : character.abilityModifierFor(Ability.charisma).clamp(1, 10);
    List<String> names() => text
        .split(',')
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList();
    return showDialog<SpellSaveEffect>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('${option.label} targets'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Name ${option == Metamagic.heightened ? 'one target' : 'up to $maximum protected creatures'}. Separate names with commas. Confirm creature eligibility at the table.',
              ),
              TextField(
                key: const ValueKey('metamagic-save-targets'),
                maxLength: 800,
                decoration: const InputDecoration(labelText: 'Target names'),
                onChanged: (value) => update(() => text = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  names().isNotEmpty &&
                      names().length <= maximum &&
                      names().every((n) => n.length <= 80)
                  ? () => Navigator.pop(
                      context,
                      SpellSaveEffect(option, List.unmodifiable(names())),
                    )
                  : null,
              child: const Text('Confirm Targets'),
            ),
          ],
        ),
      ),
    );
  }

  bool applyingMetamagic(Spell spell, Metamagic option) =>
      (modifyingSpellId == spell.id && castingMetamagic == option) ||
      (previewPairSpellId == spell.id && previewPairOption == option);

  bool extendingSpell(Spell spell) =>
      applyingMetamagic(spell, Metamagic.extended);

  String metamagicPreview(
    Spell spell,
    Metamagic option, {
    String? damageType,
    SpellSaveEffect? saveEffect,
  }) => {Metamagic.careful, Metamagic.heightened}.contains(option)
      ? (saveEffect ?? pendingSaveEffect)!.guidance
      : option == Metamagic.twinned
      ? 'Increase this supported spell’s effective casting level by 1 for an additional target. '
            'Spend the selected slot normally; ninth-level slots are unavailable for this option. '
            'Resolve creature eligibility, target selection, range and saves at the table.'
      : option == Metamagic.transmuted
      ? 'Damage type for this casting: ${damageType ?? transmutingDamageType}. '
            'Track the latest casting of this spell here; resolve overlapping castings at the table.'
      : option == Metamagic.extended
      ? 'Duration for this casting: ${Metamagic.extendedTurns(spell.duration)! ~/ 10} minutes (maximum 24 hours). '
            '${spell.concentration ? 'Concentration saves have Advantage while maintaining this spell.' : 'Track elapsed time at the table.'} '
            '${spell.canMoveConcentrationTarget ? 'Upcast duration is recalculated after slot selection.' : ''}'
            '${character.benefitsFromDragonCompanion(spell) ? ' No-concentration Dragon Companion mode instead lasts 2 minutes.' : ''}'
      : option == Metamagic.distant
      ? 'Range for this casting: ${Metamagic.distantRange(character.rangeForSpell(spell))}. Resolve distance and targets at the table.'
      : 'Verbal and Somatic components waived. Components for this casting: '
            '${character.benefitsFromDragonCompanion(spell) ? 'None (Dragon Companion waives Material)' : Metamagic.subtleComponents(spell)}. '
            'Resolve component use at the table.';

  Future<void> castSimpleMetamagic(
    Spell spell,
    Metamagic option, {
    bool asQuickened = false,
    Metamagic? previewCompanion,
  }) async {
    bool available() => asQuickened
        ? quickenedPairAvailable(spell, option)
        : previewCompanion != null
        ? previewPairAvailable(spell, option, previewCompanion)
        : simpleMetamagicAvailable(spell, option);
    if (quickeningSpellId != null || modifyingSpellId != null || !available()) {
      return;
    }
    String? damageType;
    SpellSaveEffect? saveEffect;
    if (previewCompanion == Metamagic.careful &&
        option == Metamagic.heightened) {
      final protected = await chooseSpellSaveTargets(Metamagic.careful);
      if (!mounted || protected == null || !available()) return;
      final heightened = await chooseSpellSaveTargets(Metamagic.heightened);
      if (!mounted || heightened == null || !available()) return;
      saveEffect = SpellSaveEffect(
        Metamagic.careful,
        protected.targets,
        heightenedTarget: heightened.targets.single,
      );
    } else if ({Metamagic.careful, Metamagic.heightened}.contains(option)) {
      saveEffect = await chooseSpellSaveTargets(option);
      if (!mounted || saveEffect == null || !available()) {
        return;
      }
    }
    if (option == Metamagic.transmuted ||
        previewCompanion == Metamagic.transmuted) {
      damageType = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Transmuted Spell damage type'),
          children: [
            for (final type in Metamagic.transmutedTypes)
              if (type != Metamagic.transmutedType(spell.damageType))
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, type),
                  child: Text(type),
                ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || damageType == null || !available()) {
        return;
      }
    }
    final freeCast = freeCastResource(spell);
    final source = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${option.label} · ${spell.name}'),
        content: Text(
          '${asQuickened
              ? quickenedPairCost(option)
              : previewCompanion != null
              ? previewPairCost(option, previewCompanion)
              : metamagicPointCost(option)} Sorcery Points. '
          '${asQuickened ? 'Quickened Spell plus ${option.label}. Bonus Action in combat; any armed Apotheosis use covers Quickened only. ' : ''}'
          '${previewCompanion != null ? '${previewCompanion.label} plus ${option.label}. Any armed Apotheosis use covers ${option.label} only. ${metamagicPreview(spell, previewCompanion, damageType: damageType, saveEffect: saveEffect)}\n\n' : ''}'
          '${metamagicPreview(spell, option, damageType: damageType, saveEffect: saveEffect)}\n\n'
          '${asQuickened ? 'Quickened turn restrictions apply.' : 'The normal casting time still applies.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (freeCast != null && remainingUses(freeCast) > 0)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Use Free Cast'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cast with Metamagic'),
          ),
        ],
      ),
    );
    if (!mounted || source == null || !available()) {
      return;
    }
    modifyingSpellId = spell.id;
    if (asQuickened) quickeningSpellId = spell.id;
    if (previewCompanion != null) {
      previewPairSpellId = spell.id;
      previewPairOption = previewCompanion;
    }
    castingMetamagic = option;
    transmutingDamageType = damageType;
    pendingSaveEffect = saveEffect;
    try {
      await castSpell(spell, useFreeCast: source);
    } finally {
      modifyingSpellId = null;
      if (asQuickened) quickeningSpellId = null;
      previewPairSpellId = null;
      previewPairOption = null;
      castingMetamagic = null;
      transmutingDamageType = null;
      pendingSaveEffect = null;
    }
  }

  bool hasActionCastingTime(Spell spell) =>
      {'action', '1 action'}.contains(spell.castingTime?.trim().toLowerCase());

  bool quickenedSpellAvailable(Spell spell) {
    final points = resourceWithId(sorceryPointsResourceId);
    return character.knowsMetamagic(Metamagic.quickened) &&
        hasActionCastingTime(spell) &&
        spell.isAvailableInCombat &&
        points != null &&
        canPayMetamagic(Metamagic.quickened) &&
        characterState.canConcentrate &&
        !characterState.isRaging &&
        (currentMode != CharacterMode.combat ||
            (!levelledSpellCastThisTurn &&
                !quickenedSpellUsedThisTurn &&
                !usedCombatActions.contains(CombatActionCost.bonusAction)));
  }

  Future<void> castQuickenedSpell(
    Spell spell, {
    bool useFreeCast = false,
  }) async {
    if (quickeningSpellId != null ||
        modifyingSpellId != null ||
        !quickenedSpellAvailable(spell)) {
      return;
    }
    quickeningSpellId = spell.id;
    try {
      await castSpell(spell, useFreeCast: useFreeCast);
    } finally {
      quickeningSpellId = null;
    }
  }

  CombatActionCost? spellActionCost(Spell spell) {
    if (currentMode != CharacterMode.combat) return null;
    if (interveningSpellId == spell.id) return CombatActionCost.action;
    if (quickeningSpellId == spell.id) return CombatActionCost.bonusAction;
    if (spell.isCounterspell) return CombatActionCost.reaction;
    if (spell.isDispelMagic) return CombatActionCost.action;
    return switch (spell.castingTime?.trim().toLowerCase()) {
      'action' || '1 action' => CombatActionCost.action,
      'bonus action' || '1 bonus action' => CombatActionCost.bonusAction,
      'reaction' || '1 reaction' => CombatActionCost.reaction,
      _ => null,
    };
  }

  bool canSpendSpellAction(Spell spell, {bool fromScroll = false}) {
    if (selfGaseous) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot cast spells in gaseous form.'),
        ),
      );
      return false;
    }
    if ((spell.isOriginGrant ||
            spell.isPaladinGrant ||
            spell.isFiendGrant ||
            spell.isPatronContact ||
            spell.isMysticArcanum ||
            spell.isPactTomeSpell ||
            spell.isInventoryScrollReference) &&
        currentMode == CharacterMode.combat &&
        !{
          'action',
          '1 action',
          'bonus action',
          '1 bonus action',
          'reaction',
          '1 reaction',
        }.contains(spell.castingTime?.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            spell.isOriginGrant
                ? 'Complete this origin spell’s longer casting outside combat.'
                : 'Complete this spell’s longer casting outside combat.',
          ),
        ),
      );
      return false;
    }
    if (interveningSpellId == spell.id &&
        (!canUseDivineIntervention ||
            !supportsDivineInterventionSpell(spell))) {
      return false;
    }
    if (previewPairSpellId == spell.id &&
        castingMetamagic != null &&
        !previewPairAvailable(spell, castingMetamagic!, previewPairOption!)) {
      return false;
    }
    if (quickeningSpellId == spell.id &&
        modifyingSpellId == spell.id &&
        castingMetamagic != null &&
        !quickenedPairAvailable(spell, castingMetamagic!)) {
      return false;
    }
    if (modifyingSpellId == spell.id &&
        !simpleMetamagicAvailable(spell, castingMetamagic!)) {
      return false;
    }
    if (currentMode == CharacterMode.combat &&
        ((!spell.isCantrip && quickenedSpellUsedThisTurn) ||
            (quickeningSpellId == spell.id && levelledSpellCastThisTurn))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Quickened Spell prevents another level 1+ spell on this turn.',
          ),
        ),
      );
      return false;
    }
    if (quickeningSpellId == spell.id && !quickenedSpellAvailable(spell)) {
      return false;
    }
    final transformed = characterState.wildShapeForm != null;
    final canCastInForm = character.levelInClass('Druid') >= 18;
    if (transformed &&
        (!canCastInForm ||
            (!fromScroll &&
                interveningSpellId != spell.id &&
                spell.hasCostlyOrConsumedMaterial))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            canCastInForm
                ? 'Beast Spells cannot use costly or consumed material components.'
                : 'You cannot cast spells while in Wild Shape.',
          ),
        ),
      );
      return false;
    }
    if (characterState.isRaging) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot cast spells while raging.')),
      );
      return false;
    }
    if (!characterState.canConcentrate) return false;
    final cost = spellActionCost(spell);
    if (cost == null || !usedCombatActions.contains(cost)) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${cost.label} already used this turn.')),
    );
    return false;
  }

  void trackSpellAction(Spell spell, {bool newCast = true}) {
    if (newCast && characterState.concentrationSpellId != spell.id) {
      endSelfInvisibility('You cast ${spell.name}.');
    }
    if (newCast) pendingClericVitalitySpellId = null;
    if (newCast) elementalAffinityUsedSpellIds.remove(spell.id);
    final cost = spellActionCost(spell);
    final options = <Metamagic>[
      if (quickeningSpellId == spell.id) Metamagic.quickened,
      if (modifyingSpellId == spell.id && castingMetamagic != null)
        castingMetamagic!,
      if (previewPairSpellId == spell.id && previewPairOption != null)
        previewPairOption!,
    ];
    if (newCast &&
        (characterState.spellSaveEffects.containsKey(spell.id) ||
            pendingSaveEffect != null)) {
      final effects = {...characterState.spellSaveEffects}..remove(spell.id);
      if (modifyingSpellId == spell.id && pendingSaveEffect != null) {
        effects[spell.id] = pendingSaveEffect!;
      }
      updateCharacterState(characterState.copyWith(spellSaveEffects: effects));
    }
    if (newCast &&
        (characterState.spellDamageTypes.containsKey(spell.id) ||
            options.contains(Metamagic.transmuted))) {
      final types = {...characterState.spellDamageTypes}..remove(spell.id);
      if (options.contains(Metamagic.transmuted) &&
          transmutingDamageType != null) {
        types[spell.id] = transmutingDamageType!;
      }
      updateCharacterState(characterState.copyWith(spellDamageTypes: types));
    }
    for (final appliedOption in newCast ? options : const <Metamagic>[]) {
      final cost = metamagicPointCost(appliedOption);
      if (!spendMetamagic(appliedOption)) return;
      if (appliedOption == Metamagic.quickened) {
        quickenedSpellUsedThisTurn = currentMode == CharacterMode.combat;
      }
      recordSessionEvent(
        SessionEventType.combat,
        '${appliedOption.label} · ${spell.name}',
        detail: appliedOption == Metamagic.quickened
            ? '$cost Sorcery Points spent. Cast as a Bonus Action; no further level 1+ spells this turn.'
            : '$cost Sorcery Points spent. ${metamagicPreview(spell, appliedOption)}',
      );
    }
    if (newCast && !spell.isCantrip && currentMode == CharacterMode.combat) {
      levelledSpellCastThisTurn = true;
    }
    if (cost != null) setCombatActionUsed(cost, true);
    if (cost == null) publishSession();
  }

  static const circleFreeCast = CharacterResource(
    id: 'whetstone:class:natural-recovery-cast',
    name: 'Natural Recovery',
    maximum: 1,
    initialValue: 1,
    rechargePeriod: RechargePeriod.longRest,
  );

  CharacterResource? freeCastResource(Spell spell) {
    if (interveningSpellId == spell.id) {
      return resourceWithId(divineInterventionResourceId);
    }
    if (character.isWizardSignatureSpell(spell)) {
      return resourceWithId(signatureSpellResourceId(spell));
    }
    if (spell.isPatronContact && character.levelInClass('Warlock') >= 9) {
      return resourceWithId(contactPatronResourceId);
    }
    if (spell.isMysticArcanum && character.isAlwaysPreparedSpell(spell)) {
      return resourceWithId(mysticArcanumResourceId(spell.level));
    }
    if (spell.isRangerGrant &&
        isHuntersMark(spell) &&
        character.levelInClass('Ranger') >= 1) {
      return resourceWithId(favoredEnemyResourceId);
    }
    final companion = character.benefitsFromDragonCompanion(spell)
        ? resourceWithId(dragonCompanionResourceId)
        : null;
    if (companion != null && remainingUses(companion) > 0) return companion;
    CharacterResource? personal;
    for (final resource in character.resources) {
      if (resource.id != spell.freeCastResourceId) continue;
      if (remainingUses(resource) > 0) return resource;
      personal = resource;
    }
    final eligible =
        landDruidLevel >= 6 &&
        !spell.isCantrip &&
        spell.prepared &&
        (characterState.druidLand
                ?.spellsAt(landDruidLevel)
                .any(
                  (name) =>
                      name.toLowerCase() == spell.name.trim().toLowerCase(),
                ) ??
            false);
    return eligible ? circleFreeCast : personal ?? companion;
  }

  void addFreeCast(Spell spell) {
    if (freeCastResource(spell) != null) return;
    final updated = character.copyWith(
      resources: [
        ...character.resources,
        CharacterResource(
          id: spell.freeCastResourceId,
          name: '${spell.name} Free Cast',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      ],
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    publishSession();
  }

  bool spendFreeCast(Spell spell) {
    if (interveningSpellId != spell.id && canCastAtWill(spell)) {
      return true;
    }
    final resource = freeCastResource(spell);
    if (resource == null || remainingUses(resource) <= 0) return false;
    if (resource.id == circleFreeCast.id) {
      updateCharacterState(
        characterState.copyWith(naturalRecoveryCastUsed: true),
      );
      return true;
    }
    return spendCastResource(resource.id);
  }

  bool canCastAtWill(Spell spell) =>
      character.isWizardMasteredSpell(spell) ||
      (spell.isInvocationSpell &&
          knownWarlockInvocations(character).any(
            (invocation) =>
                invocation.spellId == spell.id && !invocation.limitedSpell,
          ));

  bool hasAvailableFreeCast(Spell spell) {
    if (canCastAtWill(spell)) return true;
    final free = freeCastResource(spell);
    return free != null && remainingUses(free) > 0;
  }

  bool tracksSlotsFor(Spell spell) =>
      !spell.isCantrip &&
      spell.prepared &&
      castingResources.any((resource) => spellSlotLevel(resource) != null);

  Iterable<CharacterResource> get castingResources sync* {
    yield* character.resources;
    if (character.levelInClass('Sorcerer') >= 2) {
      yield* fontOfMagicSlots(characterState.resourceValues);
    }
    if (character.levelInClass('Druid') >= 5 &&
        characterState.resourceValues.containsKey(wildResurgenceSlot.id)) {
      yield wildResurgenceSlot;
    }
    if (character.levelInClass('Druid') >= 20) {
      yield* natureMagicianSlots.where(
        (slot) => characterState.resourceValues.containsKey(slot.id),
      );
    }
  }

  int remainingUses(CharacterResource resource) {
    if (resource.id == divineInterventionResourceId &&
        characterState.divineInterventionRestsRemaining > 0) {
      return 0;
    }
    return resource.id == circleFreeCast.id
        ? (characterState.naturalRecoveryCastUsed ? 0 : 1)
        : characterState.resourceValues[resource.id] ?? resource.initialValue;
  }

  Future<(int, String)?> chooseTrackedSlot(Spell spell) => chooseAvailableSlot(
    spell.level,
    '${spell.name} slot level',
    maximumLevel: applyingMetamagic(spell, Metamagic.twinned) ? 8 : 9,
  );

  Future<(int, String)?> chooseAvailableSlot(
    int minimumLevel,
    String title, {
    int maximumLevel = 9,
  }) {
    final slots = [
      for (final resource in castingResources)
        if (spellSlotLevel(resource) case final level?
            when level >= minimumLevel &&
                level <= maximumLevel &&
                remainingUses(resource) > 0)
          (level, resource),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    if (slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No eligible spell slots remain.')),
      );
      return Future.value();
    }
    return showDialog<(int, String)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final (level, resource) in slots)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (level, resource.id)),
              child: Text(
                'Level $level${resource.id == wildResurgenceSlot.id
                    ? ' Wild Resurgence'
                    : natureMagicianSlots.contains(resource)
                    ? ' Nature Magician'
                    : resource.id.startsWith(fontOfMagicSlotPrefix)
                    ? ' Font of Magic'
                    : resource.rechargePeriod == RechargePeriod.shortRest
                    ? ' Pact Magic'
                    : ''}'
                ' · ${remainingUses(resource)} remaining',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  bool spendCastResource(String id) {
    for (final resource in castingResources) {
      if (resource.id != id) continue;
      final remaining = remainingUses(resource);
      if (remaining <= 0) return false;
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            resource.id: remaining - 1,
          },
        ),
      );
      return true;
    }
    return false;
  }

  bool spendSpellSlot(String id) {
    final resource = castingResources
        .where((resource) => resource.id == id)
        .firstOrNull;
    if (resource == null || remainingUses(resource) <= 0) return false;
    final tier = spellSlotLevel(resource);
    if (tier != null &&
        tier <= 4 &&
        character.level >= 19 &&
        character.epicBoon == EpicBoon.spellRecall &&
        character.qualifiesForSpellRecall) {
      final roll = const DiceExpression(
        diceCount: 1,
        dieSides: 4,
      ).roll('Boon of Spell Recall', diceRoller);
      final recalled = roll.total == tier;
      recordSessionEvent(
        SessionEventType.combat,
        'Boon of Spell Recall',
        detail:
            'Rolled ${roll.total} on 1d4 · Level $tier slot ${recalled ? 'retained' : 'spent'}.',
      );
      if (recalled) return true;
    }
    return spendCastResource(id);
  }

  Ability? healingCastingAbility(Spell spell) {
    if (spell.concentration ||
        spell.damageFormula != null ||
        character.attackModifierFor(spell) != null) {
      return null;
    }
    if (spell.isLifeDomainGrant &&
        character.subclasses['Cleric'] == 'Life Domain' &&
        character.levelInClass('Cleric') >= 3 &&
        {
          'Cure Wounds',
          'Mass Healing Word',
          'Mass Cure Wounds',
        }.contains(spell.name)) {
      return Ability.wisdom;
    }
    final expectedLevel = switch (spell.name) {
      'Cure Wounds' || 'Healing Word' => 1,
      'Mass Healing Word' => 3,
      'Mass Cure Wounds' => 5,
      _ => null,
    };
    if (spell.level != expectedLevel) return null;
    if (spell.castingAbility case final ability?) return ability;
    if (character.additionalClassLevels.isNotEmpty) return null;
    return switch (character.characterClass) {
      'Bard' => Ability.charisma,
      'Cleric' => Ability.wisdom,
      'Druid' when spell.name != 'Mass Healing Word' => Ability.wisdom,
      'Paladin' when spell.name == 'Cure Wounds' => Ability.charisma,
      'Ranger' when spell.name == 'Cure Wounds' => Ability.wisdom,
      _ => null,
    };
  }

  Future<(bool, int)?> chooseHealingTargets(Spell spell) async {
    final mass = spell.name.startsWith('Mass ');
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${spell.name} · Healing targets'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm this casting’s range, area, target eligibility and ability to regain HP. '
              'Other injured targets and their actual HP changes are confirmed at the table. '
              'Healing resolves once when this casting completes.',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'self'),
            child: const Text('Heal yourself'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'others'),
            child: const Text('Heal other injured targets'),
          ),
          if (mass)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'both'),
              child: const Text('Heal yourself and other injured targets'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return null;
    if (choice == 'self') return (true, 0);
    var count = 1;
    if (mass) {
      final maximum = choice == 'both' ? 5 : 6;
      final requested = await showDialog<int>(
        context: context,
        builder: (context) => StatEditDialog(
          title: 'Other injured targets · 1 to $maximum',
          initialValue: 1,
        ),
      );
      if (!mounted || requested == null) return null;
      if (requested < 1 || requested > maximum) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Choose 1 to $maximum other targets.')),
        );
        return null;
      }
      count = requested;
    }
    return (choice == 'both', count);
  }

  int rollHealerHealingDie(int sides) {
    final first = diceRoller.rollDie(sides);
    return first == 1 && character.origin?.hasFeat('healer') == true
        ? diceRoller.rollDie(sides)
        : first;
  }

  Future<void> editHealerKitUses() async {
    final value = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        title: 'Uses left in the current Healer’s Kit · 1 to 10',
        initialValue: characterState.healerKitUsesRemaining,
      ),
    );
    if (!mounted || value == null) return;
    if (value < 1 || value > 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Choose 1 to 10 kit uses. Remove an empty kit in Inventory.',
          ),
        ),
      );
      return;
    }
    final previous = characterState.healerKitUsesRemaining;
    updateCharacterState(
      characterState.copyWith(healerKitUsesRemaining: value),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Healer’s Kit uses adjusted',
      detail:
          '$previous → $value uses in the current kit. Kit inventory, HP, Hit Dice and action costs unchanged.',
    );
  }

  bool isHealersKit(String name) =>
      name.toLowerCase().replaceAll(RegExp('[^a-z]'), '') == 'healerskit';

  Future<void> useHealersKit({
    String? kitName,
    bool stabilize = false,
    bool? asBonusAction,
    bool asHasteAction = false,
  }) async {
    bool eligible() =>
        mounted &&
        characterState.canConcentrate &&
        (stabilize || character.origin?.hasFeat('healer') == true);
    void explain(String message) => ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    if (!eligible()) {
      explain('You cannot use this kit now.');
      return;
    }
    final kits = {
      for (final item in inventory)
        if (item.quantity > 0 && isHealersKit(item.name)) item.name,
    };
    if (kits.isEmpty) {
      explain('Add a Healer’s Kit to inventory first.');
      return;
    }
    final selectedKit =
        kitName ??
        (kits.length == 1
            ? kits.first
            : await showDialog<String>(
                context: context,
                builder: (context) => SimpleDialog(
                  title: const Text('Choose a Healer’s Kit'),
                  children: [
                    for (final name in kits)
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, name),
                        child: Text(name),
                      ),
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ));
    if (!mounted ||
        !eligible() ||
        selectedKit == null ||
        !kits.contains(selectedKit)) {
      return;
    }
    var self = false;
    var sides = 0;
    if (!stabilize) {
      final available = RestPlan.availableHitDiceBySize(
        character,
        characterState,
      );
      final target = await showDialog<(bool, int)>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Battle Medic · Target and Hit Die'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Confirm the creature is within 5 feet and can spend one Hit Die. Your Proficiency Bonus is added, without Constitution. Other creatures’ Hit Dice and HP are resolved at the table.',
              ),
            ),
            if (characterState.currentHp < characterState.maxHp)
              for (final entry in available.entries)
                if (entry.value > 0)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, (true, entry.key)),
                    child: Text(
                      'Yourself · d${entry.key} · ${entry.value} available',
                    ),
                  ),
            for (final die in [4, 6, 8, 10, 12])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, (false, die)),
                child: Text('Other creature · d$die'),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!eligible() || target == null) return;
      (self, sides) = target;
    }
    final mode = currentMode;
    final combat = mode == CharacterMode.combat;
    bool canPay(CombatActionCost cost) => asHasteAction
        ? canUseHasteAction
        : !combat ||
              (cost == CombatActionCost.bonusAction
                  ? hasFastHands && !usedCombatActions.contains(cost)
                  : canUseNonMagicAction);
    final normal = asBonusAction != true && canPay(CombatActionCost.action);
    final fast =
        combat &&
        !asHasteAction &&
        asBonusAction != false &&
        canPay(CombatActionCost.bonusAction);
    if (!normal && !fast) {
      explain('No eligible Utilize action is available.');
      return;
    }
    if (!mounted) return;
    final cost = await showDialog<CombatActionCost>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          stabilize ? 'Healer’s Kit · Stabilize' : 'Battle Medic · Confirm',
        ),
        content: Text(
          '$selectedKit · ${characterState.healerKitUsesRemaining}/10 uses remain in the current kit. Spend one use. Confirm you can manipulate the kit. '
          '${stabilize ? 'Confirm an unconscious creature in reach has 0 HP. Stabilization leaves it at 0 HP; resolve its condition at the table.' : '${self ? 'You' : 'The target'} will also spend one d$sides Hit Die. Roll healing with your Proficiency Bonus; a 1 is rerolled once.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (normal)
            FilledButton(
              onPressed: () => Navigator.pop(context, CombatActionCost.action),
              child: Text(
                asHasteAction
                    ? 'Use kit · Haste action'
                    : combat
                    ? 'Use kit · Action'
                    : 'Use kit',
              ),
            ),
          if (fast)
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, CombatActionCost.bonusAction),
              child: const Text('Use kit · Fast Hands'),
            ),
        ],
      ),
    );
    if (!eligible() || cost == null || currentMode != mode || !canPay(cost)) {
      return;
    }
    final index = inventory.indexWhere(
      (item) => item.name == selectedKit && item.quantity > 0,
    );
    if (index < 0) return;
    if (self &&
        ((RestPlan.availableHitDiceBySize(character, characterState)[sides] ??
                    0) <
                1 ||
            characterState.currentHp >= characterState.maxHp)) {
      return;
    }
    final die = stabilize ? 0 : rollHealerHealingDie(sides);
    final healing = stabilize ? 0 : die + character.proficiencyBonus;
    final gain = self
        ? healing.clamp(0, characterState.maxHp - characterState.currentHp)
        : 0;
    final remaining = characterState.healerKitUsesRemaining;
    setState(() {
      if (remaining == 1) {
        final item = inventory[index];
        if (item.quantity == 1) {
          inventory.removeAt(index);
        } else {
          inventory[index] = item.copyWith(quantity: item.quantity - 1);
        }
      }
      if (combat) {
        if (asHasteAction) {
          hasteActionSpent = true;
        } else if (cost == CombatActionCost.bonusAction) {
          usedCombatActions.add(cost);
        } else if (actionSurge == ActionSurgeState.available) {
          actionSurge = ActionSurgeState.spent;
        } else {
          usedCombatActions.add(CombatActionCost.action);
        }
      }
    });
    updateCharacterState(
      characterState.copyWith(
        currentHp: characterState.currentHp + gain,
        healerKitUsesRemaining: remaining == 1 ? 10 : remaining - 1,
        hitDiceSpentBySize: self
            ? {
                ...characterState.hitDiceSpentBySize,
                sides: (characterState.hitDiceSpentBySize[sides] ?? 0) + 1,
              }
            : characterState.hitDiceSpentBySize,
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      stabilize
          ? 'Healer’s Kit · Stabilized target'
          : 'Battle Medic healing: $healing',
      detail:
          '${stabilize ? 'Target stable at 0 HP; no healing or Hit Die spent.' : '1d$sides ($die) + Proficiency Bonus ${character.proficiencyBonus}. ${self ? '$gain HP restored to you; one of your Hit Dice spent.' : 'Target spends one Hit Die and receives $healing HP at the table; your HP and Hit Dice are unchanged.'}'} '
          '${remaining == 1 ? 'Last kit use spent; one kit removed from inventory.' : '${remaining - 1}/10 uses remain in the current kit; inventory quantity retained.'} '
          '${combat
              ? cost == CombatActionCost.bonusAction
                    ? 'Fast Hands Bonus Action spent.'
                    : 'Utilize action spent.'
              : 'Outside combat.'}',
    );
  }

  void applySpellHealing(
    Spell spell,
    (bool, int) targets,
    Ability? ability,
    int? slotLevel,
  ) {
    final level = slotLevel ?? spell.level;
    final clericLevel = character.subclasses['Cleric'] == 'Life Domain'
        ? character.levelInClass('Cleric')
        : 0;
    final life = clericLevel >= 3;
    final supreme = clericLevel >= 17;
    final (count, sides) = switch (spell.name) {
      'Cure Wounds' => (2 + 2 * (level - 1), 8),
      'Healing Word' => (2 + 2 * (level - 1), 4),
      'Mass Healing Word' => (2 + level - 3, 4),
      'Mass Cure Wounds' => (5 + level - 5, 8),
      _ => (0, 0),
    };
    final rolls = [
      for (var i = 0; i < count; i++)
        supreme ? sides : rollHealerHealingDie(sides),
    ];
    final modifier = ability == null
        ? 0
        : character.abilityModifierFor(ability);
    final fixedHealing = spell.name == 'Heal';
    final baseHealing = fixedHealing
        ? 70 + 10 * (level - 6)
        : (rolls.fold(0, (sum, die) => sum + die) + modifier).clamp(0, 999999);
    final calculation = fixedHealing
        ? '$baseHealing base healing'
        : '${count}d$sides (${rolls.join(' + ')}) + ${ability!.label} $modifier';
    final disciple = life && slotLevel != null && baseHealing > 0
        ? 2 + slotLevel
        : 0;
    final healing = baseHealing + disciple;
    final (self, others) = targets;
    final selfGain = self
        ? healing.clamp(0, characterState.maxHp - characterState.currentHp)
        : 0;
    final blessed =
        slotLevel != null && clericLevel >= 6 && others > 0 && healing > 0
        ? 2 + slotLevel
        : 0;
    final blessedGain = blessed.clamp(
      0,
      characterState.maxHp - characterState.currentHp - selfGain,
    );
    const healConditions = {'Blinded', 'Deafened', 'Poisoned'};
    final cleared = fixedHealing && self
        ? characterState.activeConditions.intersection(healConditions)
        : const <String>{};
    updateCharacterState(
      characterState.copyWith(
        currentHp: characterState.currentHp + selfGain + blessedGain,
        activeConditions: characterState.activeConditions.difference(cleared),
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} healing: $healing',
      detail:
          '$calculation'
          '${disciple > 0 ? ' + Disciple of Life $disciple' : ''} = $healing healing per target. '
          '${supreme && count > 0 ? 'Supreme Healing maximized the dice. ' : ''}'
          '$selfGain HP restored to you by the spell. '
          '${cleared.isNotEmpty ? 'Ended on you: ${cleared.join(', ')}. ' : ''}'
          '${others > 0 ? 'Apply $healing HP to each of $others confirmed other targets at the table. ' : ''}'
          '${others > 0 && fixedHealing ? 'End Blinded, Deafened, and Poisoned on that target and confirm any other effects Heal ends at the table. ' : ''}'
          '${blessed > 0 ? 'Blessed Healer restored $blessedGain HP to you (up to $blessed). ' : ''}'
          '${slotLevel != null
              ? 'One level-$slotLevel slot spent.'
              : life
              ? 'No tracked slot spent; slot-based Life Domain bonuses were not applied.'
              : 'No tracked slot spent.'}',
    );
  }

  Future<(bool, String)?> chooseRestorationTarget(
    Spell spell, {
    required bool greater,
    required bool fromScroll,
  }) async {
    final conditions = greater
        ? ['Charmed', 'Petrified']
        : ['Blinded', 'Deafened', 'Paralyzed', 'Poisoned'];
    const manualEffects = [
      '1 Exhaustion level',
      'One curse',
      'One ability score reduction',
      'One maximum HP reduction',
    ];
    final selfConditions = conditions
        .where(characterState.activeConditions.contains)
        .toList();
    final self = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${spell.name} · Target'),
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm the target is eligible, within this casting’s range and has the ${greater ? 'effect' : 'condition'} you choose. '
              'End exactly one ${greater ? 'effect' : 'condition'}. Other creatures apply removal at the table.',
            ),
          ),
          if (selfConditions.isNotEmpty || greater)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Treat yourself'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Treat another creature'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || self == null) return null;
    final eligible = [
      ...(self ? selfConditions : conditions),
      if (greater)
        for (final effect in manualEffects)
          if (!self ||
              effect != '1 Exhaustion level' ||
              characterState.exhaustionLevel > 0)
            effect,
    ];
    final condition = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${spell.name} · ${greater ? 'Effect' : 'Condition'}'),
        children: [
          for (final condition in eligible)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, condition),
              child: Text(
                self && condition == '1 Exhaustion level'
                    ? 'Remove 1 Exhaustion level'
                    : manualEffects.contains(condition)
                    ? '$condition · At the table'
                    : 'End $condition',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || condition == null) return null;
    if (self &&
        !manualEffects.contains(condition) &&
        !characterState.activeConditions.contains(condition)) {
      return null;
    }
    if (greater && !fromScroll && interveningSpellId != spell.id) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Greater Restoration · Components'),
          content: Text(
            'Confirm you have diamond dust worth at least 100 GP. '
            'Consume it at the table when you complete this casting; inventory and coins are not changed automatically. '
            'A free cast or Subtle Spell does not waive this component. '
            '${self && condition == '1 Exhaustion level'
                ? 'Your tracked Exhaustion decreases by one; HP and other conditions are unchanged.'
                : manualEffects.contains(condition)
                ? 'Resolve $condition on the chosen target at the table; tracked scores and HP will stay unchanged.'
                : 'End only the chosen condition on the chosen target.'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm components'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return null;
    }
    return (self, condition);
  }

  Future<void> castSpell(
    Spell spell, {
    bool asRitual = false,
    bool useFreeCast = false,
    String? scrollName,
    Ability? scrollCastingAbility,
  }) async {
    if ((spell.isMysticArcanum || spell.isInvocationSpell) &&
        scrollName == null) {
      if (asRitual) return;
      useFreeCast = true;
    }
    if (spell.isDraconicGrant &&
        spell.name == 'Legend Lore' &&
        currentMode == CharacterMode.combat) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete this 10-minute casting outside combat.'),
        ),
      );
      return;
    }
    if (asRitual && (!spell.ritual || currentMode == CharacterMode.combat)) {
      return;
    }
    if (!canSpendSpellAction(spell, fromScroll: scrollName != null)) return;
    if (spell.id == WarlockInvocation.pactOfTheChain.spellId &&
        scrollName == null) {
      await summonPactFamiliar(spell);
      return;
    }
    bool? twoCreationTargets;
    if (spell.isBardCreationWord && scrollName == null) {
      twoCreationTargets = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${spell.name} · Words of Creation'),
          content: const Text(
            'Confirm either one eligible target or two eligible targets within 10 feet of each other. Resolve the spell at the table.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('One target'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Two eligible targets'),
            ),
          ],
        ),
      );
      if (!mounted ||
          twoCreationTargets == null ||
          !canSpendSpellAction(spell)) {
        return;
      }
    }
    if (spell.isInvocationSpell && useFreeCast) {
      final invocation = knownWarlockInvocations(
        character,
      ).where((option) => option.spellId == spell.id).firstOrNull;
      if (invocation == null) return;
      if (invocation.selfOnly &&
          invocation != WarlockInvocation.armorOfShadows) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(invocation.label),
            content: Text(invocation.guidance),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  invocation.selfCastConfirmation ?? 'Cast on yourself',
                ),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true || !canSpendSpellAction(spell)) {
          return;
        }
      }
    }
    if (spell.isPatronContact && useFreeCast && scrollName == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Contact Patron'),
          content: const Text(
            'Complete the one-minute casting to contact your patron. '
            'You automatically succeed on the Intelligence saving throw. '
            'Ask your questions and resolve the answers at the table.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Contact your patron'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || !canSpendSpellAction(spell)) return;
    }
    if (spell.isShiningSmite || spell.isSearingSmite) {
      await castTimedSmite(
        spell,
        useFreeCast: useFreeCast,
        scrollName: scrollName,
      );
      return;
    }
    if (spell.id == divineSmiteSpellId && scrollName == null) {
      await castDivineSmite(spell, useFreeCast: useFreeCast);
      return;
    }
    if (spell.id == faithfulSteedSpellId && scrollName == null) {
      await castFaithfulSteed(spell, useFreeCast: useFreeCast);
      return;
    }
    String? markTarget;
    if (spell.isRangerGrant && isHuntersMark(spell)) {
      var target = '';
      markTarget = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hunter’s Mark · Choose target'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Confirm one creature you can see within 90 feet. Casting uses a Bonus Action and starts Concentration, replacing any previous concentration spell only when this casting completes.',
              ),
              TextField(
                key: const ValueKey('hunters-mark-cast-target'),
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Marked creature'),
                onChanged: (v) => target = v,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (target.trim().isNotEmpty) {
                  Navigator.pop(context, target.trim());
                }
              },
              child: const Text('Mark visible creature'),
            ),
          ],
        ),
      );
      if (!mounted ||
          markTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    final healingAbility = healingCastingAbility(spell);
    final fixedHealing =
        spell.name == 'Heal' &&
        spell.level == 6 &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null;
    (bool, int)? healingTargets;
    if (fixedHealing || (scrollName == null && healingAbility != null)) {
      healingTargets = await chooseHealingTargets(spell);
      if (!mounted ||
          healingTargets == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    final lesserRestoration =
        Spell.normalizedName(spell.name) == 'lesser restoration' &&
        spell.level == 2 &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null;
    final greaterRestoration =
        Spell.normalizedName(spell.name) == 'greater restoration' &&
        spell.level == 5 &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null;
    (bool, String)? restorationTarget;
    if (lesserRestoration || greaterRestoration) {
      restorationTarget = await chooseRestorationTarget(
        spell,
        greater: greaterRestoration,
        fromScroll: scrollName != null,
      );
      if (!mounted ||
          restorationTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    final companionCast =
        scrollName == null &&
        !asRitual &&
        character.benefitsFromDragonCompanion(spell);
    var companionWithoutConcentration = false;
    if (companionCast) {
      final extended = extendingSpell(spell);
      final sameConcentration = characterState.concentrationSpellId == spell.id;
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Summon Dragon · Concentration'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Dragon Companion waives the Material component. '
                'Track the latest spirit here; resolve its statistics and attacks at the table.',
              ),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                extended ? 'Concentrate · 2 hours' : 'Concentrate · 1 hour',
              ),
            ),
            SimpleDialogOption(
              onPressed: sameConcentration
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(
                sameConcentration
                    ? 'End concentration on the earlier dragon first'
                    : extended
                    ? 'Dragon Companion · No concentration · 2 minutes'
                    : 'Dragon Companion · No concentration · 1 minute',
              ),
            ),
          ],
        ),
      );
      if (!mounted || choice == null || !canSpendSpellAction(spell)) return;
      companionWithoutConcentration = choice;
    }
    bool? deathWardTarget;
    if (spell.isLifeDomainGrant && spell.name == 'Death Ward') {
      deathWardTarget = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Death Ward · Target'),
          content: const Text(
            'Confirm the target is within this casting’s range. Your ward tracks damage prevention here; other targets and instant-death effects are resolved at the table. End the tracked ward manually if it negates an instant-death effect.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Another creature'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yourself'),
            ),
          ],
        ),
      );
      if (!mounted ||
          deathWardTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    bool? freedomTarget;
    final freedomTurns = extendingSpell(spell) ? 1200 : 600;
    if (Spell.normalizedName(spell.name) == 'freedom of movement' &&
        spell.level == 4 &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null) {
      freedomTarget = await chooseSpellSelfTarget(
        'Freedom of Movement target',
        'Confirm whether you are one of the willing creatures touched. '
            'The protection lasts one hour. Resolve other targets at the table, '
            'including one additional creature per slot level above four.',
      );
      if (!mounted ||
          freedomTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    if (spell.isFlameBlade) {
      final confirmed = await confirmFlameBlade(evoke: true);
      if (!mounted ||
          !confirmed ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    String? magicWeaponTarget;
    if (spell.isMagicWeapon) {
      magicWeaponTarget = await chooseMagicWeaponTarget();
      if (!mounted ||
          magicWeaponTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    String? hitSpellTarget;
    if (spell.isEnsnaringStrike || spell.isHeatMetal) {
      final heatMetal = spell.isHeatMetal;
      var targetName = '';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            heatMetal
                ? 'Heat Metal · Choose an object'
                : 'Ensnaring Strike · Confirm weapon hit',
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                heatMetal
                    ? 'Confirm you can see a manufactured metal object within range.'
                    : 'Confirm you just hit this creature with a weapon.',
              ),
              TextField(
                decoration: InputDecoration(
                  labelText: heatMetal
                      ? 'Object name (optional)'
                      : 'Target name (optional)',
                ),
                maxLength: 60,
                onChanged: (name) => targetName = name.trim(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                heatMetal ? 'Confirm metal object' : 'Confirm weapon hit',
              ),
            ),
          ],
        ),
      );
      if (!mounted ||
          confirmed != true ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      hitSpellTarget = targetName.isEmpty
          ? (heatMetal ? 'Metal object' : 'Hit creature')
          : targetName;
    }
    String? gaseousTarget;
    if (spell.isGaseousForm) {
      final self = await chooseSpellSelfTarget(
        'Gaseous Form · Target',
        'Confirm a willing creature you touch. Slots above level 3 allow additional willing targets.',
      );
      if (!mounted ||
          self == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      gaseousTarget = self ? 'Self' : 'Other creature';
    }
    String? levitateTarget;
    if (spell.isLevitate && character.attackModifierFor(spell) == null) {
      levitateTarget = spell.id == WarlockInvocation.ascendantStep.spellId
          ? 'Self'
          : await showDialog<String>(
              context: context,
              builder: (context) => SimpleDialog(
                title: const Text('Levitate · Target within range'),
                children: [
                  for (final target in [
                    'Self',
                    'Willing creature',
                    'Unwilling creature',
                    'Loose object up to 500 lb.',
                  ])
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, target),
                      child: Text(target),
                    ),
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            );
      if (!mounted ||
          levitateTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    String? climbTarget;
    if (spell.isSpiderClimb && character.attackModifierFor(spell) == null) {
      final self = await chooseSpellSelfTarget(
        'Spider Climb · Target',
        'Confirm a willing creature you touch. It can climb walls and ceilings hands-free. Higher-level slots add one target per level above 2.',
      );
      if (!mounted ||
          self == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      climbTarget = self ? 'Self' : 'Other creature';
    }
    String? enhancementTarget;
    if (spell.isEnhanceAbility && character.attackModifierFor(spell) == null) {
      final self = await chooseSpellSelfTarget(
        'Enhance Ability · Target',
        'Confirm the creatures you touch. Choose one ability per target. Higher-level slots add one target per level above 2.',
      );
      if (!mounted ||
          self == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      enhancementTarget = 'Other creatures';
      if (self) {
        final ability = await showDialog<Ability>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Enhance Ability · Your ability'),
            children: [
              for (final ability in CharacterState.enhanceableAbilities)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, ability),
                  child: Text(ability.label),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
        if (!mounted ||
            ability == null ||
            !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
          return;
        }
        enhancementTarget = 'Self · ${ability.label}';
      }
    }
    IncomingDamageType? guardiansDamage;
    if (spell.isSpiritGuardians) {
      guardiansDamage = await chooseSpiritGuardiansDamage();
      if (!mounted ||
          guardiansDamage == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    var existingStorm = false;
    if (spell.isCallLightning && character.attackModifierFor(spell) == null) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Call Lightning · Storm cloud'),
          content: const Text(
            'Confirm a point you can see above yourself within range. If you are outdoors in an existing storm, you control it and your bolts deal an additional 1d10.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Create a cloud'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Control existing storm'),
            ),
          ],
        ),
      );
      if (!mounted ||
          choice == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      existingStorm = choice;
    }
    var unanchoredWeb = false;
    if (spell.isWeb) {
      final anchored = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Web · Support'),
          content: const Text(
            'Confirm the webs are anchored between solid objects or layered '
            'over a floor, wall, or ceiling. Unsupported webs collapse at '
            'the start of your next turn.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Unsupported webs'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Supported webs'),
            ),
          ],
        ),
      );
      if (!mounted ||
          anchored == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      unanchoredWeb = !anchored;
    }
    bool? heroismTarget;
    if (spell.isHeroism && character.attackModifierFor(spell) == null) {
      heroismTarget = await chooseSpellSelfTarget(
        'Heroism · Target',
        'Confirm a willing creature you touch. It is immune to Frightened and gains '
            'temporary HP at the start of its turns. Higher slots can include other '
            'targets. Confirm those targets at the table.',
      );
      if (!mounted ||
          heroismTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    bool? hasteTarget;
    if (spell.isHaste && character.attackModifierFor(spell) == null) {
      hasteTarget = await chooseSpellSelfTarget(
        'Haste · Target',
        'Confirm one willing creature within 30 ft. The target doubles Speed, '
            'gains +2 AC and Advantage on Dexterity saves while you concentrate. '
            'Track your extra action in combat. Resolve other creatures at the table.',
      );
      if (!mounted ||
          hasteTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    bool? shieldOfFaithTarget;
    String? protectionTarget;
    if ((spell.isProtectionFromEnergy ||
            spell.isStoneskin ||
            spell.isProtectionFromEvilAndGood) &&
        character.attackModifierFor(spell) == null) {
      final usesComponents =
          scrollName == null && interveningSpellId != spell.id;
      final components = usesComponents
          ? switch (Spell.normalizedName(spell.name)) {
              'stoneskin' =>
                ' Confirm consumption of diamond dust worth at least 100 GP at the table.',
              'protection from evil and good' =>
                ' Confirm consumption of Holy Water worth at least 25 GP at the table.',
              _ => '',
            }
          : '';
      final self = await chooseSpellSelfTarget(
        '${spell.name} · Target',
        'Confirm a willing creature you touch.$components',
      );
      if (!mounted ||
          self == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
      final target = self ? 'Self' : 'Other creature';
      protectionTarget = target;
      if (spell.isProtectionFromEnergy) {
        final type = await showDialog<IncomingDamageType>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Protection from Energy · Damage type'),
            children: [
              for (final type in CharacterState.protectedEnergyTypes)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, type),
                  child: Text(type.label),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
        if (!mounted ||
            type == null ||
            !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
          return;
        }
        protectionTarget = '$target · ${type.label}';
      }
    }
    if (Spell.normalizedName(spell.name) == 'shield of faith' &&
        spell.level == 1 &&
        spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null) {
      shieldOfFaithTarget = await chooseSpellSelfTarget(
        'Shield of Faith · Target',
        'Confirm a creature within range. It gains +2 AC while you concentrate.',
      );
      if (!mounted ||
          shieldOfFaithTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    final timedSpellEffects = switch ((
      Spell.normalizedName(spell.name),
      spell.level,
    )) {
      ('darkvision', 2) => (
        condition: darkvisionSpellCondition,
        baseTurns: 4800,
        prompt:
            'Confirm one willing creature you touch. It gains Darkvision out to 150 ft. for 8 hours.',
        self: 'Yourself',
        others: 'Another creature',
        ownEffect:
            'Your Darkvision reaches 150 ft. while this spell is active.',
        otherEffect: 'Track 150 ft. of Darkvision for the target at the table.',
      ),
      ('feather fall', 1) => (
        condition: featherFallCondition,
        baseTurns: 10,
        prompt:
            'Confirm that you or a visible creature within 60 ft. is falling. Choose up to five falling creatures within range.',
        self: 'Include yourself',
        others: 'Other falling creatures only',
        ownEffect:
            'Your descent slows to 60 ft. per round. Use Record a fall when you land to finish your effect without taking falling damage.',
        otherEffect:
            'Track the other creatures’ descent and safe landing at the table.',
      ),
      ('see invisibility', 2) => (
        condition: seeInvisibilityCondition,
        baseTurns: 600,
        prompt:
            'See invisible creatures and objects, and into the Ethereal Plane.',
        self: 'Yourself',
        others: null,
        ownEffect:
            'For the duration, invisible creatures and objects are visible to you, and you can see into the Ethereal Plane.',
        otherEffect: null,
      ),
      ('longstrider', 1) => (
        condition: longstriderCondition,
        baseTurns: 600,
        prompt:
            'Confirm the targets you touch. Track your own +10 ft. Speed here. Resolve other targets at the table, including one additional creature for each slot level above 1.',
        self: 'Include yourself',
        others: 'Other targets only',
        ownEffect:
            'Your Speed increases by 10 ft. Resolve any other targets at the table.',
        otherEffect: 'Apply the Speed bonus to the other targets at the table.',
      ),
      ('jump', 1) => (
        condition: jumpSpellCondition,
        baseTurns: 10,
        prompt:
            'Confirm the willing creatures you touch. Each can jump up to 30 ft. once each turn for 10 ft. of movement. Higher-level slots add one target per level above 1.',
        self: 'Include yourself',
        others: 'Other targets only',
        ownEffect:
            'Use Jump from the Movement card. Resolve the distance, landing and any other targets at the table.',
        otherEffect: 'Apply Jump to the confirmed other targets at the table.',
      ),
      ('protection from poison', 2) => (
        condition: poisonProtectionCondition,
        baseTurns: 600,
        prompt:
            'Confirm one creature you touch. End Poisoned and grant Poison resistance for one hour. Select Avoid/end Poisoned when rolling an eligible saving throw. Resolve other creatures at the table.',
        self: 'Yourself',
        others: 'Another creature',
        ownEffect:
            'Poisoned removed if present. Poison damage resistance begins. Select Avoid/end Poisoned for eligible saving throws.',
        otherEffect:
            'Resolve removal, Poison resistance and Poisoned saves for the other creature at the table.',
      ),
      ('water breathing', 3) => (
        condition: waterBreathingCondition,
        baseTurns: 14400,
        prompt:
            'Choose up to ten willing creatures within range. They can breathe underwater for 24 hours and retain their normal breathing.',
        self: 'Include yourself',
        others: 'Other targets only',
        ownEffect:
            'You can breathe underwater for 24 hours. Track other targets at the table.',
        otherEffect: 'Apply Water Breathing to confirmed targets at the table.',
      ),
      ('water walk', 3) => (
        condition: waterWalkCondition,
        baseTurns: 600,
        prompt:
            'Choose up to ten willing creatures within range. They can walk on liquid surfaces for one hour. Heat and other hazards still apply.',
        self: 'Include yourself',
        others: 'Other targets only',
        ownEffect:
            'You can walk on liquid surfaces. Use Water Walk from the Movement card to cross the surface as a Bonus Action.',
        otherEffect: 'Apply Water Walk to confirmed targets at the table.',
      ),
      ('barkskin', 2) => (
        condition: barkskinCondition,
        baseTurns: 600,
        prompt:
            'Confirm a willing creature you touch. Its Armor Class is at least 17 for one hour. Resolve other creatures at the table.',
        self: 'Yourself',
        others: 'Another creature',
        ownEffect: 'Your Armor Class is at least 17 while Barkskin is active.',
        otherEffect: 'Apply Barkskin to the confirmed creature at the table.',
      ),
      _ => null,
    };
    bool? timedSpellSelf;
    final timedSpellTurns =
        ((timedSpellEffects?.baseTurns ?? 0) * (extendingSpell(spell) ? 2 : 1))
            .clamp(0, 14400);
    if (timedSpellEffects != null &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null) {
      timedSpellSelf =
          timedSpellEffects.others == null ||
              (spell.id == WarlockInvocation.otherworldlyLeap.spellId &&
                  useFreeCast &&
                  scrollName == null)
          ? true
          : await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('${timedSpellEffects.condition} · Targets'),
                content: Text(timedSpellEffects.prompt),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  if (timedSpellEffects.others case final others?)
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(others),
                    ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(timedSpellEffects.self),
                  ),
                ],
              ),
            );
      if (!mounted ||
          timedSpellSelf == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    final mageArmor =
        Spell.normalizedName(spell.name) == 'mage armor' &&
        spell.level == 1 &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null;
    final mageArmorTurns = extendingSpell(spell) ? 9600 : 4800;
    (bool, bool)? mageArmorTarget;
    if (mageArmor) {
      final shadows =
          useFreeCast && spell.id == WarlockInvocation.armorOfShadows.spellId;
      mageArmorTarget = await chooseMageArmorTarget(selfOnly: shadows);
      if (!mounted ||
          mageArmorTarget == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    String? shieldTrigger;
    if (currentMode == CharacterMode.combat &&
        Spell.normalizedName(spell.name) == 'shield' &&
        spell.level == 1 &&
        spellActionCost(spell) == CombatActionCost.reaction &&
        !spell.concentration &&
        spell.damageFormula == null &&
        character.attackModifierFor(spell) == null) {
      shieldTrigger = await chooseShieldTrigger();
      if (!mounted ||
          shieldTrigger == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    final counterspell =
        spell.isCounterspell && character.attackModifierFor(spell) == null;
    if (counterspell) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Counterspell · Confirm casting'),
          scrollable: true,
          content: const Text(
            'Confirm that you can see a creature within 60 ft. casting a '
            'spell with Verbal, Somatic, or Material components.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm casting'),
            ),
          ],
        ),
      );
      if (!mounted ||
          confirmed != true ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    List<int>? dispelLevels;
    if (spell.isDispelMagic && character.attackModifierFor(spell) == null) {
      dispelLevels = await chooseDispelLevels();
      if (!mounted ||
          dispelLevels == null ||
          !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
        return;
      }
    }
    if (spell.isShillelagh) {
      await castShillelagh(
        spell,
        scrollName: scrollName,
        useFreeCast: useFreeCast,
      );
      return;
    }
    if (spell.isProduceFlame) {
      if (scrollName != null && !spendInventoryItem(scrollName)) return;
      if (useFreeCast && !spendFreeCast(spell)) return;
      trackSpellAction(spell);
      updateCharacterState(
        characterState.copyWith(
          producedFlameSpellId: scrollName == null
              ? spell.id
              : '${Spell.inventoryScrollReferencePrefix}Produce Flame',
          activeConditions: {
            ...characterState.activeConditions,
            produceFlameCondition,
          },
          conditionTurns: {
            ...characterState.conditionTurns,
            produceFlameCondition: extendingSpell(spell) ? 200 : 100,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Produce Flame cast',
        detail:
            'Bright light within 20 ft., dim light for another 20 ft. Use a Magic action to hurl fire.',
      );
      return;
    }
    if (character.attackModifierFor(spell) != null ||
        ((spell.isEldritchBlast || spell.isScorchingRay) &&
            scrollName != null)) {
      await rollAttack(
        spell,
        asRitual: asRitual,
        useFreeCast: useFreeCast,
        scrollName: scrollName,
      );
    } else if (spell.rollEffectOnCast && spell.damageFormula != null) {
      await rollDamage(
        spell,
        castingSpell: true,
        asRitual: asRitual,
        useFreeCast: useFreeCast,
        scrollName: scrollName,
      );
    } else {
      int? slotLevel;
      if (scrollName != null && !spendInventoryItem(scrollName)) return;
      if (useFreeCast && !spendFreeCast(spell)) return;
      if (scrollName == null &&
          !useFreeCast &&
          !asRitual &&
          tracksSlotsFor(spell)) {
        final slot = await chooseTrackedSlot(spell);
        slotLevel = slot?.$1;
        if (!mounted ||
            slot == null ||
            !canSpendSpellAction(spell, fromScroll: scrollName != null) ||
            !spendSpellSlot(slot.$2)) {
          return;
        }
      }
      if (companionCast) {
        updateCharacterState(characterState.endDragonCompanion());
      }
      if (companionWithoutConcentration) {
        updateCharacterState(
          characterState.copyWith(
            dragonCompanionSpellId: spell.id,
            activeConditions: {
              ...characterState.activeConditions,
              dragonCompanionCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              dragonCompanionCondition: extendingSpell(spell) ? 20 : 10,
            },
            spellSummons: {
              ...characterState.spellSummons,
              spell.id: 'Draconic Spirit · Dragon Companion (no concentration)',
            },
          ),
        );
      } else if (spell.concentration) {
        startSpellConcentration(
          spell,
          slotLevel: slotLevel,
          existingStorm: existingStorm,
          unanchoredWeb: unanchoredWeb,
          damageType: guardiansDamage,
          fromScroll: scrollName != null,
        );
        final selfShadowCast =
            spell.id == WarlockInvocation.oneWithShadows.spellId &&
            useFreeCast &&
            scrollName == null;
        final concentrationTarget =
            shieldOfFaithTarget == true ||
                hasteTarget == true ||
                heroismTarget == true ||
                selfShadowCast
            ? 'Self'
            : hitSpellTarget ??
                  gaseousTarget ??
                  levitateTarget ??
                  climbTarget ??
                  enhancementTarget ??
                  protectionTarget ??
                  markTarget;
        if (concentrationTarget != null &&
            characterState.concentrationSpellId == spell.id) {
          updateCharacterState(
            characterState.copyWith(concentrationTarget: concentrationTarget),
          );
        }
      }
      trackSpellAction(spell);
      if (counterspell) {
        await resolveCounterspell(spell, fromScroll: scrollName != null);
        return;
      }
      if (dispelLevels != null) {
        await resolveDispelMagic(
          spell,
          slotLevel ?? spell.level,
          dispelLevels,
          scrollCastingAbility: scrollCastingAbility,
        );
        return;
      }
      if (spell.hasTriggeredAreaSave) {
        final dc = scrollName == null
            ? characterForPhysicalChecks.spellSaveDc(spell)
            : spell.scrollSaveDc;
        final trigger = switch (spell) {
          Spell(isGustOfWind: true) =>
            'for creatures in the Line when cast or that end their turn there.',
          Spell(isStinkingCloud: true) =>
            'when a creature starts its turn inside the cloud.',
          _ =>
            'on first entry on a turn or when a creature starts its turn in the area.',
        };
        recordSessionEvent(
          SessionEventType.combat,
          '${spell.name} cast',
          detail:
              '${spell.areaControlSave!.label} save${dc == null ? '' : ' DC $dc'} '
              '$trigger${unanchoredWeb ? ' Unsupported webs collapse at the start of your next turn.' : ''}',
        );
        if (spell.isGustOfWind) await resolveCircleControlSave(spell, dc);
        return;
      }
      if (gaseousTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Gaseous Form cast',
          detail: gaseousTarget == 'Self'
              ? 'You become a cloud with a 10-ft. Fly Speed and hover.'
              : 'Apply the transformation to the confirmed creature at the table.',
        );
        return;
      }
      if (spell.isEnsnaringStrike) {
        await resolveEnsnaringStrikeCheck(spell, escape: false);
        return;
      }
      if (spell.isHeatMetal && hitSpellTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Heat Metal cast',
          detail: '$hitSpellTarget becomes hot.',
        );
        await rollHeatMetal(spell, repeating: false);
        return;
      }
      if (magicWeaponTarget != null) {
        applyMagicWeaponCast(
          spell,
          magicWeaponTarget,
          slotLevel ?? spell.level,
        );
        return;
      }
      if (spell.isMirrorImage) {
        updateCharacterState(
          characterState.copyWith(
            mirrorImageDuplicates: 3,
            activeConditions: {
              ...characterState.activeConditions,
              mirrorImageCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              mirrorImageCondition: extendingSpell(spell) ? 20 : 10,
            },
          ),
        );
        recordSessionEvent(
          SessionEventType.combat,
          'Mirror Image cast',
          detail:
              'Three duplicates appear for up to ${extendingSpell(spell) ? 'two minutes' : 'one minute'}.',
        );
        return;
      }
      if (spell.isMagicMissile) {
        final darts = (slotLevel ?? spell.level).clamp(1, 9) + 2;
        final expression = DiceExpression(
          diceCount: darts,
          dieSides: 4,
          modifier: darts,
        );
        final roll = expression.roll(spell.name, diceRoller);
        addRollNotice(
          title: 'Magic Missile Damage',
          calculation:
              '${expression.notation} · ${roll.dice.join(' + ')} + $darts',
          total: roll.total,
          detail:
              'Force damage by dart: ${roll.dice.map((die) => die + 1).join(', ')}. '
              'Apply each dart to its chosen target. Shield can block this damage.',
          tone: RollNoticeTone.damage,
        );
        return;
      }
      if (levitateTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Levitate cast',
          detail: levitateTarget == 'Unwilling creature'
              ? 'Resolve the target’s Constitution save.'
              : '$levitateTarget rises up to 20 ft.',
        );
        if (levitateTarget == 'Unwilling creature') {
          await resolveLevitateSave(spell);
        }
        return;
      }
      if (spell.isBanishment) {
        await resolveBanishment(spell);
        return;
      }
      if (spell.isFlameBlade) {
        recordSessionEvent(
          SessionEventType.combat,
          'Flame Blade cast',
          detail:
              'Blade evoked in a free hand. A Magic action is required to attack.',
        );
        return;
      }
      if (spell.isSpiritualWeapon) {
        recordSessionEvent(
          SessionEventType.combat,
          'Spiritual Weapon cast',
          detail: 'Place the spectral weapon within 60 ft.',
        );
        await useSpiritualWeapon(spell, initialAttack: true);
        return;
      }
      if (spell.isSpiritGuardians) {
        final dc = scrollName == null
            ? characterForPhysicalChecks.spellSaveDc(spell)
            : spell.scrollSaveDc;
        recordSessionEvent(
          SessionEventType.combat,
          'Spirit Guardians cast',
          detail:
              '${guardiansDamage!.label}. Designate unaffected creatures at the table. Wisdom save${dc == null ? '' : ' DC $dc'}.',
        );
        return;
      }
      if (spell.isConjureAnimals || spell.isFlamingSphere) {
        final dc = scrollName == null
            ? characterForPhysicalChecks.spellSaveDc(spell)
            : spell.scrollSaveDc;
        recordSessionEvent(
          SessionEventType.combat,
          '${spell.name} cast',
          detail:
              '${spell.isConjureAnimals ? 'Choose the pack’s animal form and a visible, unoccupied space within 60 ft.' : 'Place the sphere on unoccupied ground within 60 ft.'} '
              'Dexterity save${dc == null ? '' : ' DC $dc'} for later triggers.',
        );
        return;
      }
      if (spell.isMoonbeam || spell.isCallLightning || spell.isSunbeam) {
        final dc = scrollName == null
            ? characterForPhysicalChecks.spellSaveDc(spell)
            : spell.scrollSaveDc;
        recordSessionEvent(
          SessionEventType.combat,
          '${spell.name} cast',
          detail:
              '${spell.isCallLightning ? 'Dexterity' : 'Constitution'} save${dc == null ? '' : ' DC $dc'}. Confirm the area’s position at the table.',
        );
        await rollConcentratedAreaDamage(spell, dc: dc);
        return;
      }
      if (heroismTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Heroism cast',
          detail: heroismTarget
              ? 'Your Frightened immunity lasts while you concentrate. When the casting ability is known, Heroism refreshes your temporary HP at the start of your turns. Resolve scroll temporary HP and other creatures at the table.'
              : 'Resolve the selected targets’ Frightened immunity and temporary HP at the table.',
        );
      }
      if (hasteTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Haste cast',
          detail: hasteTarget
              ? 'Track your doubled Speed, +2 AC, Dexterity save Advantage and combat lethargy here. Use Haste action for one attack, Dash, Disengage, Hide, or Utilize.'
              : 'Track the target’s Speed, AC, saves, extra action and lethargy at the table.',
        );
      }
      if (climbTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Spider Climb cast',
          detail: climbTarget == 'Self'
              ? 'Your Climb Speed equals your Speed while you concentrate. Confirm walls, ceilings, and any other targets at the table.'
              : 'Apply hands-free climbing and a matching Climb Speed to the confirmed targets at the table.',
        );
      }
      if (enhancementTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Enhance Ability cast',
          detail:
              '$enhancementTarget · Advantage applies to ability checks until concentration ends. Confirm each other creature’s chosen ability at the table.',
        );
      }
      if (protectionTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          '${spell.name} cast',
          detail: spell.isProtectionFromEvilAndGood
              ? '$protectionTarget · For eligible creatures, resolve attack Disadvantage and prevention of new effects at the table.'
              : '$protectionTarget · Resistance lasts while you concentrate.',
        );
      }
      if (isExpeditiousRetreat(spell)) {
        if (currentMode == CharacterMode.combat) {
          setState(() => turnMovement = turnMovement.addDash());
        }
        recordSessionEvent(
          SessionEventType.combat,
          'Expeditious Retreat cast',
          detail:
              'Dash once when you cast. While concentrating, spend a Bonus Action for later Dashes.',
        );
        return;
      }
      if (shieldOfFaithTarget != null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Shield of Faith cast',
          detail: shieldOfFaithTarget
              ? '+2 AC for you while concentrating.'
              : 'Apply +2 AC to the other creature while concentrating.',
        );
        return;
      }
      if (shieldTrigger != null) {
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {
              ...characterState.activeConditions,
              shieldSpellCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              shieldSpellCondition: 1,
            },
          ),
        );
        recordSessionEvent(
          SessionEventType.combat,
          'Shield cast',
          detail:
              '$shieldTrigger · +5 AC until your next turn. '
              'Recheck the triggering hit against the increased AC. '
              'Ignore Magic Missile damage at the table for the duration.',
        );
        return;
      }
      if (mageArmorTarget case (final self, final shield)) {
        if (self) {
          final previous =
              characterState.conditionTurns[mageArmorCondition] ?? 0;
          updateCharacterState(
            characterState.copyWith(
              mageArmorShieldWielded: shield,
              activeConditions: {
                ...characterState.activeConditions,
                mageArmorCondition,
              },
              conditionTurns: {
                ...characterState.conditionTurns,
                mageArmorCondition: previous > mageArmorTurns
                    ? previous
                    : mageArmorTurns,
              },
            ),
          );
        }
        recordSessionEvent(
          SessionEventType.combat,
          'Mage Armor cast',
          detail: self
              ? 'Mage Armor AC ${characterState.mageArmorClassFor(characterForPhysicalChecks)}. Hold AC to update your Shield or end the spell if you don armor.'
              : 'Use Mage Armor for the confirmed target at the table.',
        );
        return;
      }
      if (timedSpellEffects != null && timedSpellSelf != null) {
        final timedEffect = timedSpellEffects.condition;
        final protectsFromPoison = timedEffect == poisonProtectionCondition;
        if (timedSpellSelf) {
          final previous = characterState.conditionTurns[timedEffect] ?? 0;
          updateCharacterState(
            characterState.copyWith(
              activeConditions: {
                for (final condition in characterState.activeConditions)
                  if (!protectsFromPoison || condition != 'Poisoned') condition,
                timedEffect,
              },
              conditionTurns: {
                ...characterState.conditionTurns,
                timedEffect: previous > timedSpellTurns
                    ? previous
                    : timedSpellTurns,
              },
            ),
          );
        }
        recordSessionEvent(
          SessionEventType.combat,
          '$timedEffect cast',
          detail: timedSpellSelf
              ? timedSpellEffects.ownEffect
              : timedSpellEffects.otherEffect,
        );
        return;
      }
      if (Spell.normalizedName(spell.name) == 'false life' &&
          spell.level == 1 &&
          !spell.concentration &&
          spell.damageFormula == null) {
        applyFalseLife(
          slotLevel: slotLevel ?? spell.level,
          maximized:
              useFreeCast &&
              spell.id == WarlockInvocation.fiendishVigor.spellId,
        );
        return;
      }
      if (deathWardTarget != null) {
        if (deathWardTarget) {
          updateCharacterState(
            characterState.copyWith(
              activeConditions: {
                ...characterState.activeConditions,
                deathWardCondition,
              },
              conditionTurns: {
                ...characterState.conditionTurns,
                deathWardCondition: extendingSpell(spell) ? 9600 : 4800,
              },
            ),
          );
        }
        recordSessionEvent(
          SessionEventType.combat,
          'Death Ward cast',
          detail: deathWardTarget
              ? 'Damage that would drop you to 0 HP leaves you at 1 HP and consumes the ward. Instant-death effects remain table-confirmed.'
              : 'Apply Death Ward to the other target at the table. Your conditions are unchanged.',
        );
        return;
      }
      if (restorationTarget != null) {
        final (self, condition) = restorationTarget;
        final exhaustionRemoved = self && condition == '1 Exhaustion level';
        if (exhaustionRemoved) {
          updateCharacterState(
            characterState.copyWith(
              exhaustionLevel: characterState.exhaustionLevel - 1,
            ),
          );
        }
        final trackedCondition = const {
          'Blinded',
          'Deafened',
          'Paralyzed',
          'Poisoned',
          'Charmed',
          'Petrified',
        }.contains(condition);
        if (self && trackedCondition) {
          updateCharacterState(
            characterState.copyWith(
              activeConditions: {...characterState.activeConditions}
                ..remove(condition),
              conditionTurns: {...characterState.conditionTurns}
                ..remove(condition),
            ),
          );
        }
        recordSessionEvent(
          SessionEventType.combat,
          self && trackedCondition
              ? '${spell.name} · $condition ended'
              : '${spell.name} · ${self ? 'Yourself' : 'Other target'}',
          detail:
              (exhaustionRemoved
                  ? 'Removed one Exhaustion level from you; now ${characterState.exhaustionLevel}. HP and other conditions are unchanged.'
                  : self && trackedCondition
                  ? 'Removed $condition from you; other conditions, HP and concentration are unchanged.'
                  : 'End $condition on the confirmed ${self ? 'self' : 'other'} target at the table. Your tracked conditions, scores and HP are unchanged.') +
              (greaterRestoration
                  ? scrollName != null
                        ? ' The spell scroll supplies this casting without separate components.'
                        : interveningSpellId == spell.id
                        ? ' Divine Intervention waives Material components for this casting.'
                        : ' Consume the confirmed diamond dust worth at least 100 GP at the table.'
                  : ''),
        );
        return;
      }
      if (healingTargets != null) {
        applySpellHealing(spell, healingTargets, healingAbility, slotLevel);
        return;
      }
      if (applyingMetamagic(spell, Metamagic.twinned)) {
        final actualLevel = slotLevel ?? spell.level;
        final effectiveLevel = Metamagic.twinnedEffectiveLevel(
          spell,
          actualLevel,
        )!;
        recordSessionEvent(
          SessionEventType.combat,
          'Twinned Spell targets · ${spell.name}',
          detail:
              '${useFreeCast ? 'Free cast' : 'Level $actualLevel slot spent'} · '
              'Effective level $effectiveLevel · ${Metamagic.twinnedTargetCount(spell, actualLevel)} targets. Resolve targets at the table.',
        );
      }
      if (spell.tracksConcentrationTargets) {
        await resolveInitialControlSaves(spell);
        return;
      }
      if (companionCast) {
        recordSessionEvent(
          SessionEventType.combat,
          'Dragon Companion cast',
          detail:
              '${useFreeCast ? 'Free cast' : 'Spell slot'} · Material waived · '
              '${companionWithoutConcentration ? 'No concentration · ${extendingSpell(spell) ? '2 minutes' : '1 minute'}' : 'Concentration · ${extendingSpell(spell) ? '2 hours' : '1 hour'}'}. Earlier spirits remain table-managed.',
        );
      }
      if (freedomTarget != null) {
        if (freedomTarget) {
          final previous =
              characterState.conditionTurns[freedomOfMovementCondition] ?? 0;
          updateCharacterState(
            characterState.copyWith(
              activeConditions: {
                ...characterState.activeConditions,
                freedomOfMovementCondition,
              },
              conditionTurns: {
                ...characterState.conditionTurns,
                freedomOfMovementCondition: previous > freedomTurns
                    ? previous
                    : freedomTurns,
              },
            ),
          );
        }
        recordSessionEvent(
          SessionEventType.combat,
          'Freedom of Movement cast',
          detail: freedomTarget
              ? 'Your Swim Speed equals your Speed. Confirm difficult terrain and magical movement effects at the table.'
              : 'Apply the protection to the confirmed targets at the table.',
        );
        return;
      }
      if ((spell.isCircleGrant ||
              spell.areaControlSave != null ||
              saveEffectFor(spell) != null ||
              (spell.isDraconicGrant &&
                  {'Command', 'Fear', 'Charm Monster'}.contains(spell.name))) &&
          (spell.savingThrowAbility != null || spell.areaControlSave != null)) {
        await resolveCircleControlSave(
          spell,
          scrollName == null
              ? characterForPhysicalChecks.spellSaveDc(spell)
              : spell.scrollSaveDc,
        );
      } else if ((spell.isClassGrant || spell.isInventoryScrollReference) &&
          protectionTarget == null &&
          enhancementTarget == null &&
          climbTarget == null) {
        recordSessionEvent(
          SessionEventType.combat,
          '${spell.name} cast',
          detail: twoCreationTargets != null
              ? 'Words of Creation · ${twoCreationTargets ? 'Two eligible targets confirmed within 10 feet of each other' : 'One eligible target confirmed'}. Resolve the spell’s effects at the table.'
              : spell.isPatronContact && useFreeCast
              ? 'Contact Patron use spent. Intelligence save succeeded automatically. Ask up to five questions at the table.'
              : '${spell.summary}${interveningSpellId == spell.id ? ' Divine Intervention waives all Material components for this casting.' : ''}',
        );
      }
    }
  }

  Future<bool?> chooseSpellSelfTarget(String title, String prompt) =>
      showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(prompt),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Another creature'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yourself'),
            ),
          ],
        ),
      );

  Future<String?> chooseShieldTrigger() => showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Shield · Confirm trigger'),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Spend your Reaction for +5 AC until your next turn, including '
            'against the triggering attack. Ignore damage from Magic Missile '
            'at the table while Shield is active.',
          ),
        ),
        for (final trigger in ['Hit by an attack', 'Targeted by Magic Missile'])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, trigger),
            child: Text(trigger),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  Future<(bool, bool)?> chooseMageArmorTarget({required bool selfOnly}) {
    var shield = characterState.mageArmorShieldWielded;
    return showDialog<(bool, bool)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(selfOnly ? 'Armor of Shadows' : 'Mage Armor · Target'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Confirm a willing target wearing no armor. Your Mage Armor '
                'base is 13 + Dexterity for eight hours. Hold AC to update '
                'your Shield or end the spell if you don armor. Apply any other AC formulas '
                'or bonuses at the table.',
              ),
              CheckboxListTile(
                title: const Text('Wielding a Shield · +2 AC'),
                value: shield,
                onChanged: (value) =>
                    setDialogState(() => shield = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (!selfOnly)
              TextButton(
                onPressed: () => Navigator.pop(context, (false, false)),
                child: const Text('Another creature'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context, (true, shield)),
              child: const Text('Cast on yourself'),
            ),
          ],
        ),
      ),
    );
  }

  void applyFalseLife({required int slotLevel, required bool maximized}) {
    final modifier = 4 + (slotLevel - 1) * 5;
    final first = maximized ? 4 : diceRoller.rollDie(4);
    final second = maximized ? 4 : diceRoller.rollDie(4);
    final grant = first + second + modifier;
    final previous = characterState.temporaryHp;
    if (previous < grant) {
      updateCharacterState(characterState.copyWith(temporaryHp: grant));
    }
    final title = maximized ? 'Fiendish Vigor' : 'False Life';
    final calculation = maximized
        ? 'Maximum 2d4 + $modifier'
        : '2d4 ($first + $second) + $modifier';
    final result = 'Temporary HP $previous → ${characterState.temporaryHp}.';
    recordSessionEvent(
      SessionEventType.health,
      title,
      detail: '$calculation = $grant. $result',
    );
    addRollNotice(
      title: '$title · Temporary HP',
      calculation: calculation,
      total: grant,
      tone: RollNoticeTone.normal,
      detail: result,
    );
  }

  String? get shiningSmiteTarget =>
      activeConcentrationSpell?.isShiningSmite == true &&
          characterState.canConcentrate
      ? characterState.concentrationTarget
      : null;

  Future<void> aimAtFaerieFireTarget(Spell spell) async {
    final state = characterState;
    if (currentMode != CharacterMode.combat ||
        state.concentrationSpellId != spell.id ||
        !state.canConcentrate) {
      return;
    }
    final target = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Faerie Fire · Visible target'),
        children: [
          for (final target in state.concentrationAffectedTargets)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, target),
              child: Text('I can see $target'),
            ),
          if (armedLitTarget != null)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, ''),
              child: const Text('Clear aim at outlined target'),
            ),
        ],
      ),
    );
    if (!mounted || target == null || !identical(state, characterState)) {
      return;
    }
    setState(() => armedLitTarget = target.isEmpty ? null : target);
    publishSession();
  }

  Future<(String, bool)?> confirmSmiteHit(Spell spell) async {
    var name = '';
    final critical = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${spell.name} · Confirm melee hit'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Confirm you just hit this creature with a melee weapon or Unarmed Strike.',
            ),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Target name (optional)',
              ),
              maxLength: 60,
              onChanged: (value) => name = value.trim(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Critical hit'),
          ),
        ],
      ),
    );
    return critical == null
        ? null
        : (name.isEmpty ? 'Hit creature' : name, critical);
  }

  Future<void> castTimedSmite(
    Spell spell, {
    required bool useFreeCast,
    required String? scrollName,
  }) async {
    final hit = await confirmSmiteHit(spell);
    final fromScroll = scrollName != null;
    if (!mounted ||
        hit == null ||
        !canSpendSpellAction(spell, fromScroll: fromScroll)) {
      return;
    }
    var level = spell.level;
    if (scrollName != null) {
      if (!spendInventoryItem(scrollName)) return;
    } else if (useFreeCast) {
      if (!spendFreeCast(spell)) return;
    } else if (tracksSlotsFor(spell)) {
      final slot = await chooseTrackedSlot(spell);
      if (!mounted ||
          slot == null ||
          !canSpendSpellAction(spell) ||
          !spendSpellSlot(slot.$2)) {
        return;
      }
      level = slot.$1;
    }
    final (target, critical) = hit;
    if (spell.isShiningSmite) {
      startSpellConcentration(spell, slotLevel: level, fromScroll: fromScroll);
      armedLitTarget = null;
      updateCharacterState(
        characterState.copyWith(concentrationTarget: target),
      );
    } else {
      final effect = (
        target: target,
        dice: level,
        dc: fromScroll
            ? spell.scrollSaveDc
            : characterForPhysicalChecks.spellSaveDc(spell),
        turns: extendingSpell(spell) ? 20 : 10,
        pendingSave: false,
      );
      updateCharacterState(
        characterState.copyWith(
          searingSmites: [
            ...characterState.searingSmites.where(
              (existing) => existing != effect,
            ),
            effect,
          ],
        ),
      );
    }
    trackSpellAction(spell);
    final expression = DiceExpression(
      diceCount: level * (critical ? 2 : 1),
      dieSides: 6,
    );
    final roll = expression.roll(spell.name, diceRoller);
    addRollNotice(
      title: '${spell.name} Damage',
      calculation: '${expression.notation} · ${roll.dice.join(' + ')}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: spell.isShiningSmite
          ? 'Radiant damage · $target is lit and grants Advantage to attacks against it.'
          : 'Fire damage · Record damage and a Constitution save at the start of $target’s turn.',
    );
  }

  Future<void> resolveSearingSmiteTurn() async {
    final strongest = <String, SearingSmiteEffect>{};
    for (final effect in characterState.searingSmites) {
      final name = effect.target.toLowerCase();
      final existing = strongest[name];
      if (existing == null ||
          (!existing.pendingSave &&
              (effect.pendingSave || effect.dice >= existing.dice))) {
        strongest[name] = effect;
      }
    }
    final choice = await showDialog<SearingSmiteEffect>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Searing Smite · Target turn'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
            child: Text(
              'Confirm the start of the target’s turn before rolling damage.',
            ),
          ),
          for (final effect in strongest.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, effect),
              child: Text(
                effect.pendingSave
                    ? 'Resume ${effect.target} save'
                    : '${effect.target} · Start of turn',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !characterState.searingSmites.contains(choice)) {
      return;
    }
    var effect = choice;
    if (!effect.pendingSave) {
      final damage = DiceExpression(
        diceCount: effect.dice,
        dieSides: 6,
      ).roll('Searing Smite', diceRoller);
      final pending = (
        target: effect.target,
        dice: effect.dice,
        dc: effect.dc,
        turns: effect.turns,
        pendingSave: true,
      );
      updateCharacterState(
        characterState.copyWith(
          searingSmites: [
            for (final previous in characterState.searingSmites)
              if (previous == effect) pending else previous,
          ],
        ),
      );
      effect = pending;
      addRollNotice(
        title: 'Searing Smite · Ongoing Damage',
        calculation:
            '${damage.expression.notation} · ${damage.dice.join(' + ')}',
        total: damage.total,
        tone: RollNoticeTone.damage,
        detail: 'Fire damage · ${effect.target}',
      );
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Searing Smite · Constitution save'),
        content: Text(
          'After taking the damage, ${effect.target} attempts a '
          '${effect.dc == null ? '' : 'DC ${effect.dc} '}Constitution save.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save failed'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save succeeded'),
          ),
        ],
      ),
    );
    if (!mounted ||
        saved == null ||
        !characterState.searingSmites.contains(effect)) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        searingSmites: [
          for (final previous in characterState.searingSmites)
            if (previous != effect)
              previous
            else if (!saved)
              (
                target: effect.target,
                dice: effect.dice,
                dc: effect.dc,
                turns: effect.turns,
                pendingSave: false,
              ),
        ],
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Searing Smite · Constitution save',
      detail: saved
          ? '${effect.target} succeeded. This casting ends.'
          : '${effect.target} failed. The effect continues.',
    );
  }

  Future<void> castDivineSmite(Spell spell, {required bool useFreeCast}) async {
    final hit = await showDialog<(bool, bool)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Divine Smite · Confirm melee hit'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              'Cast immediately after you hit with a melee weapon or an '
              'Unarmed Strike. Confirm the hit and target type at the table.',
            ),
          ),
          for (final (label, critical, fiendOrUndead) in const [
            ('Hit', false, false),
            ('Hit · Fiend or Undead', false, true),
            ('Critical hit', true, false),
            ('Critical hit · Fiend or Undead', true, true),
          ])
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, (critical, fiendOrUndead)),
              child: Text(label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || hit == null || !canSpendSpellAction(spell)) return;
    var slotLevel = spell.level;
    if (useFreeCast) {
      if (!spendFreeCast(spell)) return;
    } else {
      final slot = await chooseTrackedSlot(spell);
      if (!mounted ||
          slot == null ||
          !canSpendSpellAction(spell) ||
          !spendSpellSlot(slot.$2)) {
        return;
      }
      slotLevel = slot.$1;
    }
    final (critical, fiendOrUndead) = hit;
    final roll = DiceExpression(
      diceCount: (slotLevel + 1 + (fiendOrUndead ? 1 : 0)) * (critical ? 2 : 1),
      dieSides: 8,
    ).roll(spell.name, diceRoller);
    trackSpellAction(spell);
    if (hasSmiteOfProtection) {
      if (currentMode == CharacterMode.combat) {
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {
              ...characterState.activeConditions,
              smiteOfProtectionCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              smiteOfProtectionCondition: 1,
            },
          ),
        );
      }
      final range = character.levelInClass('Paladin') >= 18 ? 30 : 10;
      recordSessionEvent(
        SessionEventType.combat,
        'Smite of Protection',
        detail:
            'Half Cover for you and allies within your $range-foot Aura of Protection until your next turn. Confirm eligible allies at the table.',
      );
    }
    addRollNotice(
      title: 'Divine Smite damage',
      calculation: '${roll.expression.notation} (${roll.dice.join(' + ')})',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          'Radiant · ${useFreeCast ? 'Free cast' : 'Level $slotLevel slot'}',
    );
  }

  Future<void> castFaithfulSteed(
    Spell spell, {
    required bool useFreeCast,
  }) async {
    const summonedSteedId = 'faithful-steed';
    final slot = useFreeCast ? null : await chooseTrackedSlot(spell);
    if (!mounted || (!useFreeCast && slot == null)) return;
    final slotLevel = slot?.$1 ?? spell.level;
    final choice = await showDialog<SteedChoice>(
      context: context,
      builder: (_) => OtherworldlySteedDialog(castingSlotLevel: slotLevel),
    );
    if (!mounted || choice == null || !canSpendSpellAction(spell)) return;
    final steed = OtherworldlySteed.create(
      summonedSteedId,
      slotLevel,
      choice.creatureType,
    );
    if (otherworldlySteeds.length >= OtherworldlySteed.maximumCards &&
        !otherworldlySteeds.any((old) => old.id == summonedSteedId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your steed cards are full.')),
      );
      return;
    }
    if (!(slot == null ? spendFreeCast(spell) : spendSpellSlot(slot.$2))) {
      return;
    }
    setState(() {
      otherworldlySteeds = [
        for (final old in otherworldlySteeds)
          if (old.id != summonedSteedId) old,
        steed,
      ];
    });
    trackSpellAction(spell);
    recordSessionEvent(
      SessionEventType.combat,
      'Find Steed · ${steed.creatureType.label} summoned',
      detail:
          'Level $slotLevel · ${useFreeCast ? 'Free cast' : 'Spell slot spent'}',
    );
  }

  Future<void> resolveCounterspell(
    Spell spell, {
    required bool fromScroll,
  }) async {
    final dc = fromScroll
        ? spell.scrollSaveDc
        : characterForPhysicalChecks.spellSaveDc(spell);
    final outcome = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Counterspell · Constitution save'),
        content: Text(
          'Record the casting creature’s ${dc == null ? '' : 'DC $dc '}Constitution saving throw.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve at table'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Failed save'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Successful save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    recordSessionEvent(
      SessionEventType.combat,
      'Counterspell',
      detail: switch (outcome) {
        false =>
          'Failed save. The spell fails and its casting action is spent. The interrupted creature keeps its spell slot.',
        true => 'Successful save. The spell continues.',
        null => 'Resolve the target’s save at the table.',
      },
    );
  }

  Future<List<int>?> chooseDispelLevels() {
    var input = '';
    return showDialog<List<int>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) {
          final entered = input
              .split(',')
              .map((level) => int.tryParse(level.trim()))
              .toList();
          final valid = entered.every(
            (level) => level != null && level >= 0 && level <= 9,
          );
          return AlertDialog(
            title: const Text('Dispel Magic · Ongoing spells'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirm one creature, object, or magical effect within '
                  '120 ft. Enter one level per active spell on that target. '
                  'Use 0 for a cantrip.',
                ),
                TextField(
                  decoration: InputDecoration(
                    labelText: 'Spell levels separated by commas',
                    hintText: '3, 5',
                    errorText: input.isEmpty || valid
                        ? null
                        : 'Enter spell levels from 0 to 9',
                  ),
                  maxLength: 100,
                  onChanged: (value) => refresh(() => input = value),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, const <int>[]),
                child: const Text('Resolve at table'),
              ),
              FilledButton(
                onPressed: valid
                    ? () => Navigator.pop(context, entered.nonNulls.toList())
                    : null,
                child: const Text('Confirm spell levels'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> resolveDispelMagic(
    Spell spell,
    int slotLevel,
    List<int> levels, {
    Ability? scrollCastingAbility,
  }) async {
    if (levels.isEmpty) {
      recordSessionEvent(
        SessionEventType.combat,
        'Dispel Magic cast',
        detail:
            'Level $slotLevel. Resolve the target’s ongoing spells at the table.',
      );
      return;
    }
    var ability = scrollCastingAbility ?? spell.castingAbility;
    if (ability == null && levels.any((level) => level > slotLevel)) {
      final choices = scrollCastingClasses(
        character,
        spell,
      ).map((entry) => quickCastingAbility(entry.type)).nonNulls.toSet();
      if (choices.length == 1) {
        ability = choices.single;
      } else if (choices.length > 1) {
        ability = await showDialog<Ability>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Dispel Magic · Casting ability'),
            children: [
              for (final choice in choices)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, choice),
                  child: Text(choice.label),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context),
                child: const Text('Resolve checks at table'),
              ),
            ],
          ),
        );
      }
    }
    if (!mounted) return;
    for (final level in levels) {
      if (level <= slotLevel || ability == null) {
        recordSessionEvent(
          SessionEventType.combat,
          'Dispel Magic · Level $level',
          detail: level <= slotLevel
              ? 'The spell ends automatically.'
              : 'Resolve a DC ${10 + level} spellcasting ability check at the table.',
        );
        continue;
      }
      final dc = 10 + level;
      rollCheck(
        'Dispel Magic · Level $level',
        characterForPhysicalChecks.abilityModifierFor(ability),
        checkAbility: ability,
        describe: (roll) => roll.total >= dc
            ? 'DC $dc · Spell ends'
            : 'DC $dc · Spell continues',
      );
    }
  }

  Future<void> resolveEnsnaringStrikeCheck(
    Spell spell, {
    required bool escape,
  }) async {
    final state = characterState;
    if (!state.canConcentrate || state.concentrationSpellId != spell.id) return;
    final target = state.concentrationTarget ?? 'The creature';
    final dc = controlSaveDc(spell, state);
    final succeeded = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          escape
              ? 'Ensnaring Strike · Escape check'
              : 'Ensnaring Strike · Strength save',
        ),
        content: Text(
          escape
              ? 'Confirm the target or another creature within reach spent an action to attempt a '
                    '${dc == null ? '' : 'DC $dc '}Strength (Athletics) check.'
              : '$target makes a ${dc == null ? '' : 'DC $dc '}Strength save. '
                    'Large or larger creatures have Advantage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(escape ? 'Check failed' : 'Save failed'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(escape ? 'Escaped' : 'Save succeeded'),
          ),
        ],
      ),
    );
    if (!mounted || succeeded == null || !identical(state, characterState)) {
      return;
    }
    if (succeeded) {
      updateCharacterState(state.copyWith(clearConcentration: true));
    } else if (!escape) {
      updateCharacterState(
        state.copyWith(concentrationAffectedTargets: {target}),
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Ensnaring Strike · ${escape ? 'Escape' : 'Strength save'}',
      detail: succeeded
          ? 'The vines release $target.'
          : '$target is Restrained while concentration lasts.',
    );
  }

  Future<void> rollEnsnaringStrikeDamage(Spell spell) async {
    final state = characterState;
    if (!state.canConcentrate ||
        state.concentrationSpellId != spell.id ||
        state.concentrationAffectedTargets.isEmpty) {
      return;
    }
    final target = state.concentrationAffectedTargets.first;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ensnaring Strike · Vine damage'),
        content: Text(
          'Confirm $target started its turn while Restrained by the vines.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Roll Piercing damage'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !identical(state, characterState)) {
      return;
    }
    final expression = DiceExpression(
      diceCount: (state.concentrationSlotLevel ?? spell.level).clamp(1, 9),
      dieSides: 6,
    );
    final damage = expression.roll(spell.name, diceRoller);
    addRollNotice(
      title: 'Ensnaring Strike Damage',
      calculation: '${expression.notation} · ${damage.dice.join(' + ')}',
      total: damage.total,
      detail: 'Piercing damage · $target',
      tone: RollNoticeTone.damage,
    );
  }

  int? controlSaveDc(Spell spell, CharacterState state) =>
      state.concentrationFromScroll || spell.isInventoryScrollReference
      ? spell.scrollSaveDc
      : characterForPhysicalChecks.spellSaveDc(spell);

  Future<void> resolveInitialControlSaves(Spell spell) async {
    final state = characterState;
    if (state.concentrationSpellId != spell.id || !state.canConcentrate) return;
    final save = spell.isFaerieFire ? 'Dexterity' : 'Wisdom';
    final capacity = spell.isHoldSpell
        ? ((state.concentrationSlotLevel ?? spell.level) - spell.level + 1)
              .clamp(1, 8)
        : null;
    final dc = controlSaveDc(spell, state);
    final effect = saveEffectFor(spell);
    final targets = <String>{};
    final affected = <String>{};
    for (var index = 1; capacity == null || index <= capacity; index++) {
      var name = '';
      final failed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(
            '${spell.name} · Target $index${capacity == null ? '' : ' of $capacity'}',
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${dc == null ? 'Confirm the' : 'DC $dc'} $save saving throw. '
                '${spell.isHypnoticPattern
                    ? 'Include a creature in the 30-ft. cube that saw the pattern. Confirm immunity to Charmed at the table.'
                    : spell.isSleep
                    ? 'Choose a creature in the 5-ft.-radius Sphere. Creatures that cannot sleep or are immune to Exhaustion succeed automatically.'
                    : spell.isFaerieFire
                    ? 'Choose a creature in the 20-ft. Cube. Objects in the Cube are outlined automatically.'
                    : 'Choose a visible ${spell.level == 2 ? 'Humanoid' : 'creature'} within range.'}',
              ),
              if (effect != null) Text(effect.guidance),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Target name (optional)',
                ),
                maxLength: 60,
                onChanged: (value) => name = value.trim(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(index == 1 ? 'Resolve at table' : 'Done'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Successful save'),
            ),
            if (effect?.option == Metamagic.careful)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Protected target · Automatic save'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Failed save'),
            ),
          ],
        ),
      );
      if (!mounted || !identical(state, characterState)) return;
      if (failed == null) {
        if (index == 1) {
          recordSessionEvent(
            SessionEventType.combat,
            '${spell.name} cast',
            detail: capacity == null
                ? 'Resolve $save saves at the table for affected creatures.'
                : 'Resolve up to $capacity $save saves at the table.',
          );
          return;
        }
        break;
      }
      var label = name.isEmpty ? 'Target $index' : name;
      var suffix = 1;
      while (targets.any(
        (other) => other.toLowerCase() == label.toLowerCase(),
      )) {
        label = 'Target $index (${suffix++})';
      }
      targets.add(label);
      if (failed) affected.add(label);
    }
    updateCharacterState(
      affected.isEmpty && !spell.isFaerieFire
          ? state.copyWith(clearConcentration: true)
          : state.copyWith(
              concentrationAffectedTargets: Set.unmodifiable(affected),
            ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} target save',
      detail: affected.isEmpty
          ? 'Successful save for every target.'
          : spell.isFaerieFire
          ? 'Failed save${dc == null ? '' : ' · DC $dc'} · ${affected.join(', ')}. Outlined targets gain no benefit from being Invisible.'
          : 'Failed save: ${affected.join(', ')}. '
                '${spell.isHoldSpell
                    ? 'Each is paralyzed and repeats the save at the end of its turn.'
                    : spell.isSleep
                    ? 'Each is incapacitated and repeats the save at the end of its next turn.'
                    : 'Each is Charmed and Incapacitated with Speed 0.'}',
    );
  }

  Future<void> resolveRepeatControlSave(Spell spell) async {
    final state = characterState;
    if (!state.canConcentrate || state.concentrationSpellId != spell.id) return;
    final targets = state.concentrationAffectedTargets.difference(
      state.sleepingTargets,
    );
    if (targets.isEmpty) return;
    final dc = controlSaveDc(spell, state);
    final result = await showDialog<(String, bool)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${spell.name} · End-of-turn save'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
            child: Text(
              'Record the ${dc == null ? '' : 'DC $dc '}Wisdom save for a creature ending its turn.',
            ),
          ),
          for (final target in targets) ...[
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (target, true)),
              child: Text('$target · Save succeeded'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (target, false)),
              child: Text('$target · Save failed'),
            ),
          ],
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || result == null || !identical(state, characterState)) {
      return;
    }
    final (target, succeeded) = result;
    if (succeeded) {
      releaseConcentrationTarget(state, target);
    } else if (spell.isSleep) {
      updateCharacterState(
        state.copyWith(sleepingTargets: {...state.sleepingTargets, target}),
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} repeat save',
      detail: succeeded
          ? 'Successful save. The effect ends on $target.'
          : spell.isSleep
          ? 'Failed save. $target is now Unconscious.'
          : 'Failed save. $target remains paralyzed.',
    );
  }

  void releaseConcentrationTarget(CharacterState state, String target) {
    final remaining = {...state.concentrationAffectedTargets}..remove(target);
    updateCharacterState(
      remaining.isEmpty
          ? state.copyWith(clearConcentration: true)
          : state.copyWith(
              concentrationAffectedTargets: Set.unmodifiable(remaining),
            ),
    );
  }

  Future<void> releaseAfterWaking(Spell spell) async {
    final state = characterState;
    if (!state.canConcentrate || state.concentrationSpellId != spell.id) return;
    final result = await showDialog<(String, bool)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${spell.name} · End effect'),
        children: [
          for (final name in state.concentrationAffectedTargets) ...[
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (name, true)),
              child: Text('$name · Took damage'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (name, false)),
              child: Text('$name · Shaken awake with an action'),
            ),
          ],
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || result == null || !identical(state, characterState)) return;
    final (target, damage) = result;
    releaseConcentrationTarget(state, target);
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} ended · $target',
      detail: damage
          ? 'Target took damage.'
          : spell.isSleep
          ? 'Someone within 5 ft. used an action to wake the target.'
          : 'Someone else used an action to shake the target awake.',
    );
  }

  Future<void> resolveBanishment(Spell spell) async {
    final state = characterState;
    final targets =
        (state.concentrationSlotLevel ?? spell.level).clamp(4, 9) - 3;
    final dc = state.concentrationFromScroll || spell.isInventoryScrollReference
        ? spell.scrollSaveDc
        : characterForPhysicalChecks.spellSaveDc(spell);
    final saveEffect = saveEffectFor(spell);
    final banished = <String>[];
    var successfulSaves = 0;
    var resolvedAtTable = false;
    for (var index = 1; index <= targets; index++) {
      var target = '';
      final failed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Banishment · Target $index of $targets'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${dc == null ? 'Confirm the' : 'DC $dc'} Charisma save. Choose a creature you can see within 30 ft.',
              ),
              if (saveEffect != null) Text(saveEffect.guidance),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Target name (optional)',
                ),
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                onChanged: (value) => target = value.trim(),
              ),
            ],
          ),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(index == 1 ? 'Resolve at table' : 'Done'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Save succeeded'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save failed'),
            ),
          ],
        ),
      );
      if (!mounted || !identical(state, characterState)) return;
      if (failed == null) {
        resolvedAtTable = index == 1;
        break;
      }
      if (failed) {
        banished.add(target.isEmpty ? 'Target $index' : target);
      } else {
        successfulSaves++;
      }
    }
    final names = banished.join(', ');
    if (banished.isNotEmpty) {
      updateCharacterState(state.copyWith(concentrationTarget: names));
    } else if (!resolvedAtTable) {
      updateCharacterState(state.copyWith(clearConcentration: true));
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Banishment cast',
      detail: resolvedAtTable
          ? 'Resolve up to $targets Charisma saves at the table.'
          : '${banished.isEmpty ? 'No creatures banished.' : '$names incapacitated and banished until the spell ends.'} '
                '$successfulSaves successful ${successfulSaves == 1 ? 'save' : 'saves'}.',
    );
  }

  Future<void> resolveCircleControlSave(Spell spell, int? dc) async {
    final triggered = spell.hasTriggeredAreaSave;
    final ability = spell.savingThrowAbility ?? spell.areaControlSave;
    if (ability == null) return;
    final failure = switch (spell) {
      Spell(isSleetStorm: true) =>
        'The creature falls Prone and loses concentration.',
      Spell(isWeb: true) =>
        'The creature is Restrained while in the webs or until it breaks free.',
      Spell(isStinkingCloud: true) =>
        'The creature is Poisoned until the end of this turn and cannot take an action or Bonus Action while Poisoned this way.',
      Spell(isGustOfWind: true) =>
        'Push the creature 15 ft. directly away from you along the Line.',
      _ => '',
    };
    final trigger = switch (spell) {
      Spell(isGustOfWind: true) =>
        'Confirm the creature is in the Line at casting or ended its turn there.',
      Spell(isStinkingCloud: true) =>
        'Confirm the creature started its turn inside the cloud.',
      _ =>
        'Confirm the creature entered the area for the first time this turn or started its turn there.',
    };
    final guidance = triggered
        ? '$trigger Use the save DC from the cast entry if listed. On failure: $failure'
        : spell.summary;
    final outcome = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${spell.name} target save'),
        scrollable: true,
        content: Text(
          '${dc == null ? '' : 'DC $dc '}${ability.label} saving throw.\n\n'
          '$guidance\n${saveEffectFor(spell)?.guidance ?? ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve at Table'),
          ),
          if (saveEffectFor(spell)?.option == Metamagic.careful)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Protected target · Automatic save'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Failed save'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Successful save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (triggered &&
        (outcome == null ||
            characterState.concentrationSpellId != spell.id ||
            !characterState.canConcentrate)) {
      return;
    }
    final effect = triggered
        ? (outcome == false ? failure : 'The creature avoids the effect.')
        : spell.summary;
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} target save',
      detail:
          '${outcome == null
              ? 'Resolve at table'
              : outcome
              ? 'Successful save'
              : 'Failed save'}'
          '${dc == null ? '' : ' · DC $dc'} ${ability.label}. '
          '$effect '
          '${saveEffectFor(spell)?.guidance ?? ''}',
    );
  }

  bool isExpeditiousRetreat(Spell spell) =>
      spell.level == 1 &&
      spell.concentration &&
      spell.damageFormula == null &&
      Spell.normalizedName(spell.name) == 'expeditious retreat';

  bool isFlySpell(Spell spell) =>
      spell.level == 3 &&
      spell.concentration &&
      Spell.normalizedName(spell.name) == 'fly';

  bool get hasProtectionFromEvilAndGood =>
      characterState.canConcentrate &&
      characterState.concentrationTarget == 'Self' &&
      (activeConcentrationSpell?.isProtectionFromEvilAndGood ?? false);

  bool get hasExpeditiousRetreat {
    final spell = activeConcentrationSpell;
    return spell != null && isExpeditiousRetreat(spell);
  }

  void startSpellConcentration(
    Spell spell, {
    int? slotLevel,
    bool existingStorm = false,
    bool unanchoredWeb = false,
    IncomingDamageType? damageType,
    bool fromScroll = false,
  }) {
    if (!characterState.canConcentrate || characterState.isRaging) return;
    concentrationStartedThisTurn =
        (spell.isMoonbeam ||
            spell.isGustOfWind ||
            spell.isSpiritualWeapon ||
            spell.isHeatMetal) &&
        currentMode == CharacterMode.combat;
    callLightningStorm = spell.isCallLightning && existingStorm;
    final turns = isHuntersMark(spell)
        ? huntersMarkTurns(slotLevel)
        : spell.isProtectionFromEnergy ||
              spell.isStoneskin ||
              spell.isEnhanceAbility ||
              spell.isSpiderClimb ||
              spell.isGaseousForm ||
              spell.isWeb ||
              spell.isFogCloud ||
              spell.isInvisibility ||
              spell.isPassWithoutTrace
        ? 600
        : spell.isHaste ||
              spell.isHeroism ||
              spell.isMoonbeam ||
              spell.isSunbeam ||
              spell.isWallOfFire ||
              spell.isFlamingSphere ||
              spell.isSpiritualWeapon ||
              spell.isShiningSmite ||
              spell.isHeatMetal ||
              spell.tracksConcentrationTargets ||
              spell.isEnsnaringStrike ||
              spell.isBanishment ||
              spell.isTreeStride ||
              spell.areaControlSave != null
        ? 10
        : spell.isProtectionFromEvilAndGood ||
              spell.isFlameBlade ||
              spell.isNearDetection ||
              spell.isSpikeGrowth ||
              spell.isCallLightning ||
              spell.isConjureAnimals ||
              spell.isSpiritGuardians ||
              spell.isInsectPlague ||
              spell.isDarkness ||
              spell.isSilence ||
              isFlySpell(spell) ||
              spell.isLevitate ||
              isExpeditiousRetreat(spell) ||
              (spell.level == 1 &&
                  Spell.normalizedName(spell.name) == 'shield of faith')
        ? 100
        : spell.id.startsWith(druidicWarriorSpellPrefix)
        ? originSpellConcentrationTurns(spell)
        : spell.isOriginGrant
        ? originSpellConcentrationTurns(spell)
        : spell.isLifeDomainGrant
        ? switch (spell.name) {
            'Bless' => 10,
            'Aura of Life' => 100,
            _ => null,
          }
        : spell.isDraconicGrant
        ? switch (spell.name) {
            'Alter Self' || 'Arcane Eye' || 'Summon Dragon' => 600,
            "Dragon's Breath" || 'Fear' => 10,
            _ => null,
          }
        : spell.isPaladinGrant
        ? switch (spell.name) {
            'Beacon of Hope' => 10,
            _ => null,
          }
        : spell.isFiendGrant
        ? switch (spell.name) {
            'Stinking Cloud' || 'Wall of Fire' => 10,
            'Insect Plague' => 100,
            'Suggestion' => 4800,
            _ => null,
          }
        : spell.isInvocationSpell ||
              spell.isPactTomeSpell ||
              spell.isInventoryScrollReference
        ? Metamagic.durationTurns(spell.duration)
        : spell.isCircleGrant
        ? switch (spell.name) {
            'Blur' ||
            'Hold Person' ||
            'Sleep' ||
            'Sleet Storm' ||
            'Stinking Cloud' => 10,
            'Fog Cloud' || 'Web' || 'Polymorph' => 600,
            'Insect Plague' || 'Wall of Stone' => 100,
            _ => null,
          }
        : null;
    updateCharacterState(
      characterState
          .copyWith(clearConcentration: true)
          .copyWith(
            concentrationSpellId: spell.id,
            concentrationDamageType: damageType,
            concentrationFromScroll: fromScroll,
            extendedConcentration: extendingSpell(spell),
            concentrationSlotLevel: applyingMetamagic(spell, Metamagic.twinned)
                ? Metamagic.twinnedEffectiveLevel(
                    spell,
                    slotLevel ?? spell.level,
                  )
                : slotLevel == 0
                ? null
                : slotLevel,
            concentrationTurnsRemaining: unanchoredWeb
                ? 1
                : extendingSpell(spell)
                ? Metamagic.extendedSpellTurns(spell, slotLevel: slotLevel)
                : turns ??
                      (applyingMetamagic(spell, Metamagic.twinned)
                          ? Metamagic.durationTurns(spell.duration)
                          : null),
          ),
    );
  }

  bool matchesAmmunition(InventoryItem item, String name) =>
      item.name.trim().toLowerCase() == name.trim().toLowerCase();

  String? ammunitionLabel(CharacterAction action) {
    if (action is! Weapon || action.ammunitionName == null) return null;
    final name = action.ammunitionName!;
    final total = inventory
        .where((item) => matchesAmmunition(item, name))
        .fold(0, (sum, item) => sum + item.quantity);
    return '$name: $total';
  }

  bool spendInventoryItem(String name) {
    final index = inventory.indexWhere(
      (item) => matchesAmmunition(item, name) && item.quantity > 0,
    );
    if (index < 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No $name remaining.')));
      return false;
    }
    final item = inventory[index];
    setState(
      () => inventory[index] = item.copyWith(quantity: item.quantity - 1),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} used',
      detail: '${item.quantity - 1} left in stack',
    );
    return true;
  }

  String? get eligiblePreciseHunterTarget => currentMode == CharacterMode.combat
      ? preciseHunterTarget(character, characterState)
      : null;

  bool get preciseHunterArmed =>
      pendingPreciseHunterTarget != null &&
      pendingPreciseHunterTarget == eligiblePreciseHunterTarget;

  Future<void> confirmPreciseHunter() async {
    final target = eligiblePreciseHunterTarget;
    if (target == null) return;
    if (preciseHunterArmed) {
      setState(() => pendingPreciseHunterTarget = null);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Precise Hunter · Confirm target'),
        scrollable: true,
        content: Text(
          'Confirm your next attack roll targets $target, the creature currently marked by your Hunter’s Mark. Only that roll gains this source of Advantage. Other Advantage does not stack, and Disadvantage cancels it.\n\nThis confirmation spends nothing. A different D20 roll, changed concentration, turn transition, rest or closing the character clears it. Confirm each attack separately. Damage and target eligibility remain at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Next attack targets marked creature'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        eligiblePreciseHunterTarget != target) {
      return;
    }
    setState(() => pendingPreciseHunterTarget = target);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Precise Hunter · Next attack targets $target')),
    );
  }

  Future<(String?,)?> choosePreciseHunterExtraTarget(String label) async {
    final target = eligiblePreciseHunterTarget;
    if (target == null) return (null,);
    final selected = await showDialog<(String?,)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$label · Attack target'),
        scrollable: true,
        content: Text(
          'Does this extra attack target $target, the creature currently marked by your Hunter’s Mark? Confirm the extra attack’s own target, range and eligibility at the table. A marked target grants Precise Hunter Advantage for this roll; another target gains no benefit from the mark. Cancelling skips only this extra attack and preserves its unused limit and ammunition.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel extra attack'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, (null,)),
            child: const Text('Another target'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, (target,)),
            child: const Text('Attack marked creature'),
          ),
        ],
      ),
    );
    if (!mounted || eligiblePreciseHunterTarget != target) return null;
    return selected;
  }

  bool get hasBeastTargetAdvantage =>
      activeWildShape?.packTactics == true ||
      activeWildShape?.woundedTargetAdvantage == true;

  Future<bool?> chooseBeastTargetAdvantage() => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        activeWildShape?.woundedTargetAdvantage == true
            ? 'Wounded target'
            : 'Pack Tactics',
      ),
      scrollable: true,
      content: Text(
        activeWildShape?.woundedTargetAdvantage == true
            ? 'Is the creature you are attacking missing at least 1 HP from its maximum? Confirm its HP at the table before applying Bite Advantage.'
            : 'Is an ally within 5 feet of the target and able to act?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('No'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Yes'),
        ),
      ],
    ),
  );

  bool requireBeastAttackReady(Weapon weapon) {
    if (hasSwallowedTarget && activeWildShape?.hasAttack(weapon.id) == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bite is unavailable while a target is swallowed.'),
        ),
      );
      return false;
    }
    if (!expendedBeastAttacks.contains(weapon.id)) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${weapon.name} must recharge before another attack.'),
      ),
    );
    return false;
  }

  String? get activeBeastRechargeStatus {
    final form = activeWildShape;
    if (form == null || form.rechargeAbilities.isEmpty) return null;
    return form.rechargeAbilities.entries
        .map((entry) {
          final ability = entry.value;
          final range = ability.minimum == 6 ? '6' : '${ability.minimum}–6';
          return '${ability.name}: ${expendedBeastAttacks.contains(entry.key) ? 'expended' : 'ready'} · Recharge $range';
        })
        .join(' · ');
  }

  void rechargeBeastAbilities() {
    final form = activeWildShape;
    if (form == null ||
        currentMode != CharacterMode.combat ||
        !characterState.canConcentrate) {
      return;
    }
    for (final id in [...expendedBeastAttacks]) {
      final ability = form.rechargeAbilities[id];
      if (ability == null) continue;
      final threshold = ability.minimum;
      final value = diceRoller.rollDie(6);
      final ready = value >= threshold;
      if (ready) setState(() => expendedBeastAttacks.remove(id));
      final name = ability.name;
      recordSessionEvent(
        SessionEventType.combat,
        '$name recharge: $value',
        detail:
            '1d6 · Needs $threshold–6 · ${ready ? 'Ready again' : 'Still expended'} · No action spent.',
      );
    }
  }

  bool get canUseAttackAction =>
      !selfGaseous &&
      characterState.canConcentrate &&
      pendingBeastMultiattack.isEmpty &&
      (attackActionAttacksRemaining > 0 || canUseNonMagicAction);

  Map<String, int> get pendingBeastMultiattack => validBeastMultiattack(
    remaining: beastMultiattackRemaining,
    formName: characterState.wildShapeForm,
    druidLevel: character.levelInClass('Druid'),
    inCombat: currentMode == CharacterMode.combat,
    canAct: characterState.canConcentrate,
    actionPaid:
        usedCombatActions.contains(CombatActionCost.action) ||
        actionSurge == ActionSurgeState.spent,
    formTurnsRemaining: characterState.wildShapeTurnsRemaining,
  );

  Future<void> startBeastMultiattack() async {
    final form = activeWildShape;
    bool canUse() =>
        mounted &&
        form != null &&
        form.multiattack.isNotEmpty &&
        activeWildShape?.name == form.name &&
        currentMode == CharacterMode.combat &&
        characterState.canConcentrate &&
        canUseNonMagicAction &&
        pendingBeastMultiattack.isEmpty;
    if (!canUse()) return;
    final count = form!.multiattack.values.fold(0, (a, b) => a + b);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${form.name} Multiattack'),
        scrollable: true,
        content: Text(
          'Spend one Action to queue $count Beast attacks: ${form.describeAttacks(form.multiattack)}. Roll each attack and its damage separately. '
          'This is the Beast’s Multiattack action; it does not use the Attack action, multiply Extra Attack, or grant readied attacks. '
          'Finish this queued Multiattack before using any separately remaining Attack-action attacks. Unused attacks end with your turn or form.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use Multiattack'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    setState(() {
      if (actionSurge == ActionSurgeState.available) {
        actionSurge = ActionSurgeState.spent;
      } else {
        usedCombatActions.add(CombatActionCost.action);
      }
      beastMultiattackRemaining = {...form.multiattack};
      beastMultiattackSaveUsed = false;
    });
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} Multiattack prepared',
      detail:
          'Action spent · $count Beast attacks queued. Targets and actual hits remain table-confirmed.',
    );
  }

  int get additionalPactWeaponAttacks {
    final known = knownWarlockInvocations(character);
    final pactLimit = known.contains(WarlockInvocation.devouringBlade)
        ? 3
        : known.contains(WarlockInvocation.thirstingBlade)
        ? 2
        : 1;
    return math.max(0, pactLimit - character.attacksPerAction);
  }

  bool matchesPactWeapon(CharacterAction? action) {
    final bond = characterState.pactWeaponBond;
    if (action is! Weapon || bond == null || activeWildShape != null) {
      return false;
    }
    return resolvePactWeapon(character, bond)?.id == action.id;
  }

  bool hasPactWeaponAttack(CharacterAction? action) =>
      pactWeaponAttacksRemaining > 0 &&
      characterState.canConcentrate &&
      pendingBeastMultiattack.isEmpty &&
      matchesPactWeapon(action);

  void spendAttackActionAttack({Weapon? weapon}) {
    setState(() {
      if (attackActionAttacksRemaining == 0 && hasPactWeaponAttack(weapon)) {
        pactWeaponAttacksRemaining--;
        return;
      }
      if (attackActionAttacksRemaining == 0) {
        pactWeaponAttacksRemaining = matchesPactWeapon(weapon)
            ? additionalPactWeaponAttacks
            : 0;
        if (actionSurge == ActionSurgeState.available) {
          actionSurge = ActionSurgeState.spent;
        } else {
          usedCombatActions.add(CombatActionCost.action);
        }
        attackActionAttacksRemaining = character.attacksPerAction;
      }
      attackActionAttacksRemaining--;
    });
    publishSession();
  }

  bool consumeSteadyAimAdvantage() {
    final advantage =
        steadyAimAttackPending &&
        characterState.activeConditions.contains(steadyAimCondition);
    steadyAimAttackPending = false;
    return advantage;
  }

  Future<void> useStunningStrike() async {
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.levelInClass('Monk') >= 5 &&
        characterState.canConcentrate &&
        !stunningStrikeUsedThisTurn &&
        focus != null &&
        remainingUses(focus) > 0;
    if (!canUse()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Stunning Strike needs an unused turn use and 1 Focus Point.',
          ),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stunning Strike · Eligible hit'),
        content: const Text(
          'Confirm you just hit a creature with an Unarmed Strike or a Monk weapon: a Simple Melee weapon, or a Light Martial Melee weapon. Spend 1 Focus Point for Stunning Strike. This does not spend another attack or action. Target eligibility is confirmed at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eligible hit · Spend 1 Focus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    stunningStrikeUsedThisTurn = true;
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          focus!.id: remainingUses(focus) - 1,
        },
      ),
    );
    final dc =
        8 +
        character.proficiencyBonus +
        character.abilityModifierFor(Ability.wisdom);
    recordSessionEvent(
      SessionEventType.combat,
      'Stunning Strike attempt',
      detail: 'Target makes a DC $dc Constitution save · 1 Focus Point spent.',
    );
    final failed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stunning Strike · Target save'),
        content: Text(
          'DC $dc Constitution save. On failure: target Stunned until the start of your next turn. On success: target Speed halved until the start of your next turn, and the next attack against it before then has Advantage. Resolve the target roll, immunity and conditions at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save succeeded'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save failed'),
          ),
        ],
      ),
    );
    if (!mounted || failed == null) return;
    recordSessionEvent(
      SessionEventType.combat,
      'Stunning Strike · ${failed ? 'failed save' : 'successful save'}',
      detail: failed
          ? 'Target Stunned until the start of your next turn.'
          : 'Target Speed halved until the start of your next turn. Next attack against it before then has Advantage.',
    );
  }

  Future<void> useSelfRestoration() async {
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.levelInClass('Monk') >= 10 &&
        !selfRestorationUsedThisTurn;
    if (!canUse()) return;
    final eligible = characterState.activeConditions.intersection({
      'Charmed',
      'Frightened',
      'Poisoned',
    });
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Self-Restoration'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm this is the end of your own turn. Remove one listed condition without spending an action or Focus. You also avoid Exhaustion from forgoing food and drink; track those causes at the table.',
            ),
          ),
          if (eligible.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No eligible condition to remove.'),
            ),
          for (final condition in eligible)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, condition),
              child: Text('End turn · Remove $condition'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (choice == null ||
        !canUse() ||
        !characterState.activeConditions.contains(choice)) {
      return;
    }
    selfRestorationUsedThisTurn = true;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}..remove(choice),
        conditionTurns: {...characterState.conditionTurns}..remove(choice),
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Self-Restoration',
      detail:
          'Removed $choice at the confirmed end of your turn. No action or Focus spent.',
    );
  }

  Future<void> useSteadyAim() async {
    bool canUse() =>
        currentMode == CharacterMode.combat &&
        character.levelInClass('Rogue') >= 3 &&
        characterState.canConcentrate &&
        !usedCombatActions.contains(CombatActionCost.bonusAction);
    if (!canUse()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Steady Aim'),
        content: const Text(
          'Confirm you have not moved this turn. Use a Bonus Action to gain Advantage '
          'on your next attack roll this turn. Your Speed becomes 0 until this turn ends.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('No movement · Use Steady Aim'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    usedCombatActions.add(CombatActionCost.bonusAction);
    steadyAimAttackPending = true;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {
          ...characterState.activeConditions,
          steadyAimCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          steadyAimCondition: 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Steady Aim',
      detail: 'Next attack this turn has Advantage; Speed 0 until turn end.',
    );
  }

  void beginAnotherCreatureTurn() {
    pactWeaponAttacksRemaining = 0;
    beastMultiattackRemaining = {};
    pendingPreciseHunterTarget = null;
    colossusSlayerUsedThisTurn = false;
    superiorHunterPreyUsedThisTurn = false;
    apotheosisArmed = false;
    fleetStepUsedThisTurn = true;
    sneakAttackUsedThisTurn = false;
    eldritchSmiteUsedThisTurn = false;
    lifedrinkerUsedThisTurn = false;
    savageAttackerUsedThisTurn = false;
    tavernBrawlerPushUsedThisTurn =
        character.origin?.hasFeat('tavernBrawler') == true;
    stunningStrikeUsedThisTurn = false;
    flurryAttacksRemaining = 0;
    steadyAimAttackPending = false;
    final afterTurn = characterState
        .endNaturesVeilAfterOwnTurn()
        .endHunterMultiattackDefense()
        .endSuperiorHunterDefense();
    updateCharacterState(
      afterTurn.copyWith(
        activeConditions: {...afterTurn.activeConditions}
          ..remove(steadyAimCondition),
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'New creature turn confirmed',
      detail:
          'Sneak Attack, Colossus Slayer, Savage Attacker and Stunning Strike refreshed; Steady Aim ended. Action, Bonus Action and Reaction are unchanged.',
    );
  }

  bool get canUseSuperiorHunterDefense =>
      character.hasHunterSubclass &&
      character.levelInClass('Ranger') >= 15 &&
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      !usedCombatActions.contains(CombatActionCost.reaction);

  Future<void> useSuperiorHunterDefense() async {
    if (characterState.hunterSuperiorDefenseMarkers.isNotEmpty) {
      final ended = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('End Superior Hunter’s Defense?'),
          content: const Text(
            'End the resistance when the current turn actually ends. '
            'Ending it early does not refund your Reaction.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keep resistance'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Current turn ended'),
            ),
          ],
        ),
      );
      if (mounted && ended == true) {
        updateCharacterState(characterState.endSuperiorHunterDefense());
      }
      return;
    }
    if (!canUseSuperiorHunterDefense) return;
    final type = await showDialog<IncomingDamageType>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Superior Hunter’s Defense'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm you are taking damage of the chosen type. Spend your Reaction '
              'before entering that damage in HP. Resistance applies to this damage '
              'and further damage of the same type until the current turn ends. '
              'Enter the raw amount and matching type; do not halve it first. '
              'Other resistances do not stack. Resolve mixed damage types separately.',
            ),
          ),
          for (final t in IncomingDamageType.values)
            if (t != IncomingDamageType.other)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, t),
                child: Text(t.label),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        type == null ||
        type == IncomingDamageType.other ||
        !canUseSuperiorHunterDefense) {
      return;
    }
    final marker = '$hunterSuperiorDefensePrefix${type.label}';
    usedCombatActions.add(CombatActionCost.reaction);
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions, marker},
        conditionTurns: {...characterState.conditionTurns, marker: 1},
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Superior Hunter’s Defense',
      detail:
          '${type.label} Resistance until the current turn ends. Reaction spent; '
          'no resource or spell slot cost. Enter raw matching-type damage in HP.',
    );
  }

  Future<void> useSuperiorDefense() async {
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.levelInClass('Monk') >= 18 &&
        characterState.canConcentrate &&
        focus != null &&
        remainingUses(focus) >= 3 &&
        !characterState.activeConditions.contains(superiorDefenseCondition);
    if (!canUse()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Superior Defense'),
        content: const Text(
          'Confirm this is the start of your turn. Spend 3 Focus Points for Resistance to all damage except Force for 1 minute or until Incapacitated. No action is spent. Choose a specific damage type when recording damage; unspecified damage is not reduced automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start of turn · Spend 3 Focus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {
          ...characterState.activeConditions,
          superiorDefenseCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          superiorDefenseCondition: 10,
        },
        resourceValues: {
          ...characterState.resourceValues,
          focus!.id: remainingUses(focus) - 3,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Superior Defense',
      detail:
          '3 Focus Points spent · Resistance to typed damage except Force for 10 combat turns, ending on Incapacitation. Start-of-turn timing confirmed at the table.',
    );
  }

  bool get hasIntimidatingPresence =>
      character.levelInClass('Barbarian') >= 14 &&
      character.subclasses['Barbarian'] == 'Path of the Berserker';

  CharacterResource? resourceWithId(String id) =>
      character.resources.where((resource) => resource.id == id).firstOrNull;

  bool get intimidatingPresenceAvailable {
    final presence = resourceWithId(intimidatingPresenceResourceId);
    final rage = resourceWithId(rageResourceId);
    return currentMode == CharacterMode.combat &&
        hasIntimidatingPresence &&
        characterState.canConcentrate &&
        presence != null &&
        (remainingUses(presence) > 0
            ? !usedCombatActions.contains(CombatActionCost.bonusAction)
            : rage != null && remainingUses(rage) > 0);
  }

  Future<void> useIntimidatingPresence() async {
    if (!intimidatingPresenceAvailable) return;
    final presence = resourceWithId(intimidatingPresenceResourceId)!;
    final restore = remainingUses(presence) == 0;
    final round = combatRound;
    bool canExtendRage() =>
        !restore && characterState.isRaging && !hasPersistentRage;
    final dc =
        8 +
        characterForPhysicalChecks.abilityModifierFor(Ability.strength) +
        character.proficiencyBonus;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          restore
              ? 'Restore Intimidating Presence'
              : 'Intimidating Presence · Confirm targets',
        ),
        scrollable: true,
        content: Text(
          restore
              ? 'Spend one Rage use to restore Intimidating Presence. This costs no action and does not activate or end Rage. Use the feature separately after restoring it.'
              : 'Choose creatures in a 30-foot Emanation from you. Spend your Bonus Action and one Intimidating Presence use. Each chosen creature makes a DC $dc Wisdom saving throw. On failure, it is Frightened for 1 minute, repeating the save at the end of each of its turns to end the effect on success. Resolve eligibility, saves, conditions and expiry at the table.'
                    '${canExtendRage() ? ' Confirm if at least one enemy must save on this turn to extend your Rage.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              restore ? 'Spend one Rage · Restore use' : 'Unleash presence',
            ),
          ),
          if (canExtendRage())
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Unleash presence · Enemy saves'),
            ),
        ],
      ),
    );
    if (!mounted ||
        confirmed == null ||
        round != combatRound ||
        !intimidatingPresenceAvailable ||
        (remainingUses(presence) == 0) != restore) {
      return;
    }
    if (restore) {
      final rage = resourceWithId(rageResourceId);
      if (rage == null || remainingUses(rage) <= 0) return;
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            presence.id: 1,
            rage.id: remainingUses(rage) - 1,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.resource,
        'Intimidating Presence restored',
        detail: 'One Rage use spent · No action spent.',
      );
    } else {
      final extendsRage = confirmed && canExtendRage();
      usedCombatActions.add(CombatActionCost.bonusAction);
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            presence.id: remainingUses(presence) - 1,
          },
          conditionTurns: extendsRage
              ? {...characterState.conditionTurns, ragingCondition: 2}
              : null,
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Intimidating Presence',
        detail:
            'Bonus Action and one use spent · Chosen creatures within 30 feet make DC $dc Wisdom saves. Frightened for 1 minute on failure, with a repeat save at the end of each target turn. '
            '${extendsRage ? 'Rage extended by enemy save. ' : ''}Resolve target effects at the table.',
      );
    }
  }

  void recordUnarmoredConfirmation({required bool shield}) {
    final movementConfirmed =
        character.rovingWithoutHeavyArmour ||
        character.hasRoving ||
        character.hasFastMovement;
    final monkConfirmed = character.levelInClass('Monk') > 0 && !shield;
    if (!character.heavyArmourConfirmed &&
        character.rovingWithoutHeavyArmour == movementConfirmed &&
        character.monkUnarmoredConfirmed == monkConfirmed) {
      return;
    }
    final updated = character.copyWith(
      heavyArmourConfirmed: false,
      rovingWithoutHeavyArmour: movementConfirmed,
      monkUnarmoredConfirmed: monkConfirmed,
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
  }

  Future<void> useBarbarianDefense() async {
    bool eligible() =>
        character.levelInClass('Barbarian') >= 1 && activeWildShape == null;
    if (!eligible()) return;
    final dexterity = character.abilityModifierFor(Ability.dexterity);
    final constitution = character.abilityModifierFor(Ability.constitution);
    final base = 10 + dexterity + constitution;
    var shield = false;
    final armourClass = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Barbarian · Unarmored Defense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Confirm you are wearing no armor. Base AC: 10 + $dexterity Dexterity + $constitution Constitution = $base. '
                'This replaces your tracked AC and does not stack with another base AC formula. Confirm other bonuses separately. '
                '${character.hasFastMovement ? 'This also confirms your armor for Fast Movement. ' : ''}'
                'Recalculate when equipment or ability scores change.',
              ),
              CheckboxListTile(
                title: const Text('Wielding a Shield · +2 AC'),
                value: shield,
                onChanged: (value) => update(() => shield = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, base + (shield ? 2 : 0)),
              child: Text('Unarmored · Apply AC ${base + (shield ? 2 : 0)}'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || armourClass == null || !eligible()) return;
    recordUnarmoredConfirmation(shield: shield);
    updateCharacterState(characterState.copyWith(armourClass: armourClass));
    recordSessionEvent(
      SessionEventType.condition,
      'Barbarian Unarmored Defense',
      detail:
          'AC set to $armourClass after confirming no armor · ${shield ? 'Shield +2' : 'No Shield'}. '
          'Base 10 + $dexterity Dexterity + $constitution Constitution. Recalculate after equipment or ability changes.',
    );
  }

  Future<void> useDraconicDefense() async {
    bool eligible() =>
        character.hasDraconicResilience && activeWildShape == null;
    if (!eligible()) return;
    final dexterity = character.abilityModifierFor(Ability.dexterity);
    final charisma = character.abilityModifierFor(Ability.charisma);
    final base = 10 + dexterity + charisma;
    var shield = false;
    final ac = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Draconic Resilience · Unarmored AC'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Confirm you are wearing no armor. Base AC: 10 + $dexterity Dexterity + $charisma Charisma = $base. '
                'This replaces your tracked AC and does not stack with another base AC formula. Confirm other AC bonuses separately, and recalculate when equipment or ability scores change.',
              ),
              CheckboxListTile(
                title: const Text('Wielding a Shield · +2 AC'),
                value: shield,
                onChanged: (value) => update(() => shield = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, base + (shield ? 2 : 0)),
              child: Text('Unarmored · Apply AC ${base + (shield ? 2 : 0)}'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || ac == null || !eligible()) return;
    recordUnarmoredConfirmation(shield: shield);
    updateCharacterState(characterState.copyWith(armourClass: ac));
    recordSessionEvent(
      SessionEventType.condition,
      'Draconic Resilience AC',
      detail:
          'AC set to $ac after confirming no armor · Base 10 + $dexterity Dexterity + $charisma Charisma${shield ? ' +2 Shield' : ''}. HP, actions and resources unchanged.',
    );
  }

  Future<void> reviewDraconicHp() async {
    if (!character.hasDraconicResilience) return;
    final target = character.levelInClass('Sorcerer');
    final recorded = character.draconicHpBonus;
    final adjustment = target - (recorded ?? 0);
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Draconic Resilience · HP'),
        content: Text(
          recorded == target
              ? 'Your +$target Draconic Resilience HP bonus is already recorded. No extra HP will be added. Future advancement tracks changes in Sorcerer levels.'
              : 'At Sorcerer level $target, Draconic Resilience contributes +$target to maximum HP. '
                    '${recorded == null ? 'This recovered character has not yet been reviewed. Choose whether the bonus is already included in your current maximum of ${characterState.maxHp} HP.' : 'The recorded contribution is +$recorded HP. Choose whether to apply the ${adjustment >= 0 ? '+' : ''}$adjustment adjustment or record that your maximum was already adjusted.'} '
                    'Current HP is preserved unless a reduced maximum is lower. This spends no action or resource.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(recorded == target ? 'Done' : 'Cancel'),
          ),
          if (recorded != target) ...[
            TextButton(
              onPressed: () => Navigator.pop(context, 'included'),
              child: Text('HP already includes +$target'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'apply'),
              child: Text(
                'Apply ${adjustment >= 0 ? '+' : ''}$adjustment maximum HP',
              ),
            ),
          ],
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !character.hasDraconicResilience ||
        character.draconicHpBonus != recorded ||
        character.levelInClass('Sorcerer') != target) {
      return;
    }
    final maximum = characterState.maxHp + (choice == 'apply' ? adjustment : 0);
    if (maximum < 1 || maximum > 999) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Maximum HP must remain 1–999. Review your maximum HP before applying this bonus.',
          ),
        ),
      );
      return;
    }
    final hp = characterState.currentHp.clamp(0, maximum);
    final updated = character.copyWith(
      draconicHpBonus: target,
      maxHp: maximum,
      currentHp: hp,
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    updateCharacterState(
      characterState.copyWith(maxHp: maximum, currentHp: hp),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Draconic Resilience HP reviewed',
      detail:
          '+$target class HP contribution recorded. ${choice == 'apply' ? 'Maximum HP adjusted by $adjustment to $maximum.' : 'Existing maximum HP $maximum retained.'} No action or resource spent.',
    );
  }

  Future<void> useMonkDefense() async {
    final level = character.levelInClass('Monk');
    if (level < 1 || activeWildShape != null) return;
    final dexterity = character.abilityModifierFor(Ability.dexterity);
    final wisdom = character.abilityModifierFor(Ability.wisdom);
    final ac = 10 + dexterity + wisdom;
    final movement = character.monkUnarmoredMovement;
    final apply = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Monk · Unarmored defense and movement'),
        content: Text(
          'Confirm you are wearing no armor and wielding no Shield. Base AC: 10 + $dexterity Dexterity + $wisdom Wisdom = $ac. This replaces your tracked AC; confirm any other AC bonuses separately. Unarmored Movement adds $movement feet to Speed. ${level >= 9 ? 'Acrobatic Movement lets you cross liquids and vertical surfaces on your turn without falling during that movement. ' : ''}Movement is resolved at the table. Recalculate when your equipment or ability scores change.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (character.monkUnarmoredConfirmed)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Armor or Shield equipped'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Unarmored · Apply AC $ac'),
          ),
        ],
      ),
    );
    if (!mounted ||
        apply == null ||
        activeWildShape != null ||
        character.levelInClass('Monk') < 1) {
      return;
    }
    if (!apply) {
      final updated = character.copyWith(monkUnarmoredConfirmed: false);
      setState(() => character = updated);
      widget.onCharacterChanged(updated);
      recordSessionEvent(
        SessionEventType.condition,
        'Monk Unarmored Movement ended',
        detail: 'Armor or Shield equipped.',
      );
      return;
    }
    recordUnarmoredConfirmation(shield: false);
    updateCharacterState(characterState.copyWith(armourClass: ac));
    recordSessionEvent(
      SessionEventType.condition,
      'Monk Unarmored Defense',
      detail:
          'AC set to $ac after confirming no armor or Shield · Unarmored Movement +$movement feet. Recalculate after equipment or ability changes.',
    );
  }

  bool get canUseFleetStep =>
      currentMode == CharacterMode.combat &&
      character.levelInClass('Monk') >= 11 &&
      character.subclasses['Monk'] == 'Warrior of the Open Hand' &&
      characterState.canConcentrate &&
      usedCombatActions.contains(CombatActionCost.bonusAction) &&
      !fleetStepUsedThisTurn &&
      !stepOfWindUsedThisTurn;

  Future<void> useMonkMovement({bool asFleetStep = false}) async {
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.levelInClass('Monk') >= 2 &&
        characterState.canConcentrate &&
        (asFleetStep
            ? canUseFleetStep
            : !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canUse()) return;
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    final choice = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          asFleetStep
              ? 'Fleet Step · Immediate follow-up'
              : 'Monk’s Focus · Movement and defense',
        ),
        children: [
          if (asFleetStep)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Confirm you just completed a Bonus Action other than Step of the Wind on your turn. Use Step of the Wind immediately afterward, without spending another Bonus Action.',
              ),
            ),
          for (final (index, label) in [
            (0, 'Patient Defense · Disengage (free)'),
            (1, 'Patient Defense · Disengage + Dodge (1 Focus)'),
            (2, 'Step of the Wind · Dash (free)'),
            (3, 'Step of the Wind · Dash + Disengage (1 Focus)'),
          ])
            if (!asFleetStep || index >= 2)
              SimpleDialogOption(
                onPressed:
                    index.isOdd && (focus == null || remainingUses(focus) < 1)
                    ? null
                    : () => Navigator.pop(context, index),
                child: Text(label),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (choice == null || !canUse()) return;
    if (choice.isOdd && (focus == null || remainingUses(focus) < 1)) return;
    if (asFleetStep) fleetStepUsedThisTurn = true;
    if (choice >= 2) {
      stepOfWindUsedThisTurn = true;
      turnMovement = turnMovement.addDash();
    }
    final heightened = character.levelInClass('Monk') >= 10;
    final temporaryHp = choice == 1 && heightened
        ? DiceExpression(
            diceCount: 2,
            dieSides: character.martialArtsDieSides,
          ).roll('Heightened Patient Defense', diceRoller)
        : null;
    final effects = <String>{
      if (choice < 2 || choice == 3) disengagingCondition,
      if (choice == 1) dodgingCondition,
      if (choice >= 2) dashingCondition,
    };
    usedCombatActions.add(CombatActionCost.bonusAction);
    updateCharacterState(
      characterState.copyWith(
        temporaryHp:
            temporaryHp == null ||
                temporaryHp.total < characterState.temporaryHp
            ? characterState.temporaryHp
            : temporaryHp.total,
        activeConditions: {...characterState.activeConditions, ...effects},
        conditionTurns: {
          ...characterState.conditionTurns,
          for (final effect in effects) effect: 1,
        },
        resourceValues: {
          ...characterState.resourceValues,
          if (choice.isOdd) focus!.id: remainingUses(focus) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      asFleetStep
          ? 'Fleet Step'
          : choice < 2
          ? 'Patient Defense'
          : 'Step of the Wind',
      detail:
          '${effects.join(' + ')} until your next turn. ${choice == 3 ? 'Jump distance doubled for this turn. ' : ''}'
          '${choice == 1 ? 'Visible attackers have Disadvantage; Dexterity saves have Advantage while Dodge remains eligible. ' : ''}'
          '${temporaryHp == null ? '' : 'Heightened Focus rolled ${temporaryHp.dice.join(' + ')} = ${temporaryHp.total} Temporary HP; keep the larger pool. '}'
          '${choice == 3 && heightened ? 'You may move one willing Large or smaller creature within 5 feet with you this turn, without opportunity attacks against it. ' : ''}'
          '${choice.isOdd ? 'Spent 1 Focus Point.' : 'No Focus Point spent.'} Movement and jumping are resolved at the table.',
    );
  }

  Future<void> useFlurry() async {
    if (flurryAttacksRemaining > 0) {
      await useUnarmedStrike(asFlurry: true);
      return;
    }
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        activeWildShape == null &&
        character.levelInClass('Monk') >= 2 &&
        characterState.canConcentrate &&
        focus != null &&
        remainingUses(focus) > 0 &&
        !usedCombatActions.contains(CombatActionCost.bonusAction);
    if (!canUse()) return;
    final strikes = character.levelInClass('Monk') >= 10 ? 3 : 2;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Flurry of Blows'),
        content: Text(
          'Spend 1 Focus Point and your Bonus Action to make $strikes Unarmed Strikes this turn. Resolve each strike separately; your Attack action is preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend 1 Focus · Begin Flurry'),
          ),
        ],
      ),
    );
    if (confirmed != true || !canUse()) return;
    flurryAttacksRemaining = strikes;
    usedCombatActions.add(CombatActionCost.bonusAction);
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          focus!.id: remainingUses(focus) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Flurry of Blows',
      detail:
          '$strikes Unarmed Strikes available this turn · 1 Focus Point and Bonus Action spent.',
    );
  }

  Future<void> resolveOpenHandTechnique() async {
    if (character.levelInClass('Monk') < 3 ||
        character.subclasses['Monk'] != 'Warrior of the Open Hand') {
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Open Hand Technique'),
        children: [
          for (final effect in ['Addle', 'Push', 'Topple'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, effect),
              child: Text(effect),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'Addle') {
      recordSessionEvent(
        SessionEventType.combat,
        'Open Hand · Addle',
        detail:
            'Target cannot make opportunity attacks until the start of its next turn. Apply at the table.',
      );
      return;
    }
    final ability = choice == 'Push' ? 'Strength' : 'Dexterity';
    final dc =
        8 +
        character.proficiencyBonus +
        character.abilityModifierFor(Ability.wisdom);
    final effect = choice == 'Push'
        ? 'Push target up to 15 feet away.'
        : 'Target falls Prone.';
    recordSessionEvent(
      SessionEventType.combat,
      'Open Hand · $choice attempt',
      detail: 'DC $dc $ability save. On failure: $effect',
    );
    final failed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Open Hand · $choice'),
        content: Text(
          'Target makes a DC $dc $ability save. On failure: $effect Target rolls, immunity, movement and conditions are resolved at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save succeeded'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save failed'),
          ),
        ],
      ),
    );
    if (!mounted || failed == null) return;
    recordSessionEvent(
      SessionEventType.combat,
      'Open Hand · $choice ${failed ? 'failed save' : 'successful save'}',
      detail: failed ? effect : 'Target avoids the effect.',
    );
  }

  Future<void> resolveColossusSlayer({
    required bool critical,
    String? damageType,
  }) async {
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.hasHunterSubclass &&
        character.hunterPrey == HunterPrey.colossusSlayer &&
        characterState.canConcentrate &&
        !colossusSlayerUsedThisTurn;
    if (!eligible()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Colossus Slayer · Confirm weapon hit'),
        scrollable: true,
        content: const Text(
          'Confirm this weapon attack hit a creature that is missing some HP. Apply this extra damage only once per turn. Choose Skip for an unconfirmed hit, an unarmed strike, or a creature at full HP. The extra dice use the weapon’s damage type; resolve target resistance and HP at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Missing HP · Apply Colossus Slayer'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !eligible()) return;
    colossusSlayerUsedThisTurn = true;
    publishSession();
    final roll = DiceExpression(
      diceCount: critical ? 2 : 1,
      dieSides: 8,
    ).roll('Colossus Slayer', diceRoller);
    addRollNotice(
      title: critical
          ? 'Colossus Slayer Critical Damage'
          : 'Colossus Slayer Damage',
      calculation: '${roll.expression.notation} (${roll.dice.join(' + ')})',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          '${damageType ?? 'Weapon damage type'} · Confirmed weapon hit against a creature missing HP. Once this turn; no extra action or resource cost.',
    );
  }

  Future<void> resolveFrenzy({
    required bool usesStrength,
    required bool critical,
    String? damageType,
  }) async {
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.levelInClass('Barbarian') >= 3 &&
        character.subclasses['Barbarian'] == 'Path of the Berserker' &&
        characterState.canConcentrate &&
        characterState.isRaging &&
        characterState.activeConditions.contains(recklessAttackCondition) &&
        usesStrength &&
        !frenzyUsedThisTurn;
    if (!eligible()) return;
    final count = character.rageDamageBonus * (critical ? 2 : 1);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Frenzy · Confirm first Strength hit'),
        content: Text(
          'Confirm this is the first target you hit on your own turn with a Strength-based attack while raging and using Reckless Attack. Add ${count}d6 extra damage${critical ? ' (critical hit dice doubled)' : ''}, of the same type as the triggering attack. No extra action, attack or Rage use is spent. Resolve target damage at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve at table'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Apply Frenzy damage'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !eligible()) return;
    frenzyUsedThisTurn = true;
    final result = DiceExpression(
      diceCount: count,
      dieSides: 6,
    ).roll('Frenzy', diceRoller);
    addRollNotice(
      title: 'Frenzy Damage',
      calculation: '${count}d6 · ${result.dice.join(' + ')} = ${result.total}',
      total: result.total,
      tone: RollNoticeTone.damage,
      detail:
          '${damageType ?? 'Same type as the triggering attack'} · First qualifying hit this turn. No extra action or resource spent.',
    );
  }

  bool get canPrepareBrutalStrike =>
      currentMode == CharacterMode.combat &&
      character.levelInClass('Barbarian') >= 9 &&
      characterState.canConcentrate &&
      brutalStrike != BrutalStrikeState.spent &&
      (brutalStrike == BrutalStrikeState.armed ||
          recklessAttackArmed ||
          characterState.activeConditions.contains(recklessAttackCondition));

  void toggleBrutalStrike() {
    if (!canPrepareBrutalStrike) return;
    final arm = brutalStrike == BrutalStrikeState.available;
    setState(() {
      brutalStrike = arm
          ? BrutalStrikeState.armed
          : BrutalStrikeState.available;
    });
    recordSessionEvent(
      SessionEventType.combat,
      arm ? 'Brutal Strike prepared' : 'Brutal Strike preparation cancelled',
      detail: arm
          ? 'The next Strength weapon attack or damaging Unarmed Strike on your turn gives up Advantage. Set Disadvantage before rolling when it applies.'
          : null,
    );
  }

  bool spendBrutalStrike() {
    if (brutalStrike != BrutalStrikeState.armed ||
        !canPrepareBrutalStrike ||
        nextRollMode == D20Mode.disadvantage ||
        !(recklessAttackArmed ||
            characterState.activeConditions.contains(
              recklessAttackCondition,
            ))) {
      return false;
    }
    brutalStrike = BrutalStrikeState.spent;
    return true;
  }

  Future<void> resolveBrutalStrike(
    CheckRoll attack, {
    required bool critical,
    required String? damageType,
    bool hitConfirmed = false,
  }) async {
    final level = character.levelInClass('Barbarian');
    final diceCount = (level >= 17 ? 2 : 1) * (critical ? 2 : 1);
    final maximumEffects = level >= 17 ? 2 : 1;
    final round = combatRound;
    final effects = {
      'Forceful Blow':
          'Push the target 15 ft. straight away. You can follow directly up to half your Speed without provoking Opportunity Attacks.',
      'Hamstring Blow':
          'Reduce its Speed by 15 ft. until your next turn starts. Only the latest Hamstring Blow applies.',
      if (level >= 13) ...{
        'Staggering Blow':
            'Give the target Disadvantage on its next saving throw and prevent its Opportunity Attacks until your next turn starts.',
        'Sundering Blow':
            'The next attack against it by another creature gains +5 before your next turn starts. Only one Sundering bonus applies to that attack.',
      },
    };
    final selected = <String>{};
    final hit = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Brutal Strike'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${hitConfirmed ? 'Your Unarmed Strike hit.' : 'Attack total ${attack.total}. Confirm the hit at the table.'} '
                'Roll ${diceCount}d10 extra damage of the same type. Select up to $maximumEffects effects.',
              ),
              for (final effect in effects.entries)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(effect.key),
                  subtitle: Text(effect.value),
                  value: selected.contains(effect.key),
                  onChanged:
                      selected.contains(effect.key) ||
                          selected.length < maximumEffects
                      ? (enabled) => update(() {
                          if (enabled == true) {
                            selected.add(effect.key);
                          } else {
                            selected.remove(effect.key);
                          }
                        })
                      : null,
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                hitConfirmed ? 'Resolve at table' : 'Miss or resolve at table',
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apply Brutal Strike'),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        hit != true ||
        combatRound != round ||
        currentMode != CharacterMode.combat ||
        brutalStrike != BrutalStrikeState.spent) {
      return;
    }
    final roll = DiceExpression(
      diceCount: diceCount,
      dieSides: 10,
    ).roll('Brutal Strike', diceRoller);
    addRollNotice(
      title: 'Brutal Strike Damage',
      calculation: '${diceCount}d10 · ${roll.dice.join(' + ')} = ${roll.total}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: [
        damageType ?? 'Same type as the attack',
        for (final effect in selected) '$effect: ${effects[effect]}',
      ].join(' · '),
    );
  }

  bool get canDeclareRecklessAttack =>
      currentMode == CharacterMode.combat &&
      character.levelInClass('Barbarian') >= 2 &&
      characterState.canConcentrate &&
      !attackRollMadeThisTurn;

  Future<void> declareRecklessAttack() async {
    if (!canDeclareRecklessAttack) return;
    if (recklessAttackArmed) {
      setState(() => recklessAttackArmed = false);
      recordSessionEvent(
        SessionEventType.combat,
        'Reckless Attack declaration cancelled',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Prepare Reckless Attack'),
        content: const Text(
          'Confirm the next attack roll is your first on your turn. The declaration activates when that roll is made. Your attacks using Strength gain Advantage until the start of your next turn, and attack rolls against you have Advantage during that time. No action or Rage use is spent. Weapons must be marked as using Strength; Beast attacks without a tracked ability require table resolution. For older mid-turn saves, confirm no earlier attack roll was made.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Prepare first attack'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canDeclareRecklessAttack) return;
    setState(() => recklessAttackArmed = true);
    recordSessionEvent(
      SessionEventType.combat,
      'Reckless Attack prepared',
      detail:
          'Waiting for the first attack roll on your turn. Tap the declaration control again to cancel before rolling.',
    );
  }

  void recordAttackForReckless({required bool asReaction}) {
    if (currentMode != CharacterMode.combat ||
        character.levelInClass('Barbarian') < 2 ||
        asReaction) {
      return;
    }
    final first = !attackRollMadeThisTurn;
    attackRollMadeThisTurn = true;
    if (first && recklessAttackArmed) {
      recklessAttackArmed = false;
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {
            ...characterState.activeConditions,
            recklessAttackCondition,
          },
          conditionTurns: {
            ...characterState.conditionTurns,
            recklessAttackCondition: 1,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Reckless Attack activated',
        detail:
            'Strength attacks have Advantage, and attack rolls against you have Advantage, until the start of your next turn. Resolve incoming attack Advantage at the table.',
      );
    }
  }

  bool get hasRetaliation =>
      character.levelInClass('Barbarian') >= 10 &&
      character.subclasses['Barbarian'] == 'Path of the Berserker';

  bool get canRetaliate =>
      hasRetaliation &&
      !hasSwallowedTarget &&
      (activeWildShape == null ||
          activeWildShape!.combatAttacks.any((attack) => !attack.isRanged)) &&
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      !usedCombatActions.contains(CombatActionCost.reaction);

  void spendRetaliationReaction() {
    usedCombatActions.add(CombatActionCost.reaction);
    recordSessionEvent(
      SessionEventType.combat,
      'Retaliation',
      detail:
          'Reaction spent after confirming damage from a creature within 5 feet. One melee response; damage already taken and target outcomes are resolved separately.',
    );
  }

  Future<bool> confirmWeaponReactionTurn(String attackDescription) async {
    if (!characterState.activeConditions.contains(steadyAimCondition) &&
        pendingBeastMultiattack.isEmpty) {
      return true;
    }
    final sameTurn = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          characterState.activeConditions.contains(steadyAimCondition)
              ? 'Steady Aim · Reaction turn'
              : 'Multiattack · Reaction turn',
        ),
        content: Text(
          'Is this $attackDescription on your own current turn? Steady Aim and any remaining Beast Multiattack attacks expire when that turn ends.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Another creature’s turn'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Same turn'),
          ),
        ],
      ),
    );
    if (!mounted ||
        sameTurn == null ||
        !characterState.canConcentrate ||
        usedCombatActions.contains(CombatActionCost.reaction)) {
      return false;
    }
    if (!sameTurn) beginAnotherCreatureTurn();
    return true;
  }

  Future<void> useRetaliation() async {
    if (!canRetaliate) return;
    final form = activeWildShape;
    final weapons = characterInCombat.weapons
        .where(
          (weapon) =>
              weapon.isMelee ||
              (form?.hasAttack(weapon.id) == true && !weapon.isRanged),
        )
        .toList();
    final choice = await showDialog<(String, bool)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Retaliation · Confirm triggering damage'),
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm you just took damage from the creature within 5 feet that you will attack. Enter the incoming damage separately. Spend your Reaction for one melee response against that creature. No Rage use, Action or Bonus Action is spent. '
              '${form == null ? 'Choose a melee weapon or Unarmed Strike.' : 'Confirm your form is physically capable of this response. Only its current melee attack is available.'}',
            ),
          ),
          for (final weapon in weapons) ...[
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, (weapon.actionKey, false)),
              child: Text('Retaliate with ${weapon.name}'),
            ),
            if (hasTacticalMaster && weapon.mastery != null)
              SimpleDialogOption(
                onPressed: () =>
                    Navigator.pop(context, (weapon.actionKey, true)),
                child: Text('Tactical Master · ${weapon.name}'),
              ),
          ],
          if (form == null)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, ('unarmed', false)),
              child: const Text('Retaliate with Unarmed Strike'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || !canRetaliate) return;
    final (key, tactical) = choice;
    final weapon = weapons
        .where((weapon) => weapon.actionKey == key)
        .firstOrNull;
    WeaponMastery? mastery;
    if (tactical && weapon != null) {
      mastery = await chooseTacticalMastery(weapon);
      if (!mounted || mastery == null || !hasTacticalMaster || !canRetaliate) {
        return;
      }
    }
    if (!await confirmWeaponReactionTurn('Retaliation attack') ||
        !mounted ||
        !canRetaliate) {
      return;
    }
    if (key == 'unarmed') {
      await useUnarmedStrike(asReaction: true);
    } else {
      if (weapon == null || !characterInCombat.weapons.contains(weapon)) return;
      await rollAttack(
        weapon,
        asReaction: true,
        retaliation: true,
        tacticalMastery: mastery,
      );
    }
  }

  Future<void> offerTavernBrawlerPush() async {
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        activeWildShape == null &&
        characterState.canConcentrate &&
        character.origin?.hasFeat('tavernBrawler') == true &&
        !tavernBrawlerPushUsedThisTurn;
    if (!eligible()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tavern Brawler · Push'),
        content: const Text(
          'Confirm this Unarmed Strike was part of your Attack action on your own turn and actually dealt damage to a creature. You may push that creature 5 feet away once this turn. Resolve its position and the movement at the table; no extra attack or action is spent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip Push'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Own-turn hit · Push 5 feet'),
          ),
        ],
      ),
    );
    if (confirmed != true || !eligible()) return;
    tavernBrawlerPushUsedThisTurn = true;
    publishSession();
    recordSessionEvent(
      SessionEventType.combat,
      'Tavern Brawler · Push 5 feet',
      detail:
          'Own-turn Attack-action hit and actual damage confirmed. Push the target 5 feet away at the table. Once-per-turn use spent; no additional action or attack.',
    );
  }

  Future<void> useUnarmedStrike({
    bool asBonusAction = false,
    bool asFlurry = false,
    bool asReaction = false,
    bool asHasteAction = false,
  }) async {
    if (selfGaseous) return;
    final monk = character.martialArtsDieSides > 0;
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        activeWildShape == null &&
        characterState.canConcentrate &&
        (asHasteAction
            ? canUseHasteAction
            : asReaction
            ? canRetaliate
            : asFlurry
            ? flurryAttacksRemaining > 0
            : asBonusAction
            ? monk && !usedCombatActions.contains(CombatActionCost.bonusAction)
            : canUseAttackAction);
    if (!canUse()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No Attack action attacks remaining.')),
      );
      return;
    }
    var martialArts = false;
    if (monk) {
      final eligible = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Martial Arts eligibility'),
          content: const Text(
            'Confirm you are unarmed or wielding only Monk weapons, wearing no armor and wielding no Shield. '
            'Monk weapons are Simple Melee weapons and Light Martial Melee weapons. Equipment in your pack does not establish what you are wielding.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (!asBonusAction)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Basic strike'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eligible · Use Martial Arts'),
            ),
          ],
        ),
      );
      if (!mounted || eligible == null || !canUse()) return;
      martialArts = eligible;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Unarmed Strike'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose an effect against a target within 5 feet. Grapple needs a free hand. '
              'Grapple and Shove require a target no more than one size larger than you. '
              'Confirm target eligibility at the table. Martial Arts can use Dexterity for attacks, damage and the save DC.',
            ),
          ),
          for (final option in [
            'Damage',
            'Grapple',
            'Shove · Prone',
            'Shove · Push',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Text(option),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || !canUse()) return;
    if (asHasteAction) {
      spendHasteAction();
    } else if (asReaction) {
      spendRetaliationReaction();
    } else if (asFlurry) {
      setState(() => flurryAttacksRemaining--);
      publishSession();
    } else if (asBonusAction) {
      setState(() => usedCombatActions.add(CombatActionCost.bonusAction));
      publishSession();
    } else {
      spendAttackActionAttack();
    }
    if (characterState.isRaging && !asReaction) extendRage();
    final strength = character.abilityModifierFor(Ability.strength);
    final dexterity = character.abilityModifierFor(Ability.dexterity);
    final useDexterity = martialArts && dexterity > strength;
    final modifier = useDexterity ? dexterity : strength;
    final abilityLabel = useDexterity ? 'Dexterity' : 'Strength';
    if (choice == 'Damage') {
      final brutal = !useDexterity && !asReaction && spendBrutalStrike();
      final attack = rollCheck(
        'Unarmed Strike Attack',
        modifier + character.proficiencyBonus,
        modeOverride: brutal ? D20Mode.normal : null,
        allowLucky: !brutal,
        describe: brutal ? (_) => 'Brutal Strike · Advantage forgone' : null,
        strengthAttack: !useDexterity,
        reactionAttack: asReaction,
        peerlessEligible: true,
        attackRoll: true,
        criticalThreshold: character.weaponCriticalThreshold,
        hasAdvantage: consumeSteadyAimAdvantage(),
      );
      if (attack.isNaturalOne) return;
      if (attack.naturalRoll >= character.weaponCriticalThreshold) {
        offerRemarkableAthleteMovement();
      }
      final hit = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Unarmed Strike result'),
          content: Text('Attack total ${attack.total}. Did the strike hit?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Miss'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'bludgeoning'),
              child: const Text('Hit · Apply unarmed damage'),
            ),
            if (character.levelInClass('Monk') >= 6)
              FilledButton(
                onPressed: () => Navigator.pop(context, 'force'),
                child: const Text('Hit · Empowered Strike (Force)'),
              ),
          ],
        ),
      );
      if (!mounted || hit == null) return;
      final rage = characterState.isRaging && !useDexterity
          ? character.rageDamageBonus
          : 0;
      final critical = attack.naturalRoll >= character.weaponCriticalThreshold;
      final tavernBrawler = character.origin?.hasFeat('tavernBrawler') ?? false;
      final dieSides = martialArts
          ? character.martialArtsDieSides
          : tavernBrawler
          ? 4
          : 0;
      var dice = dieSides > 0
          ? DiceExpression(
              diceCount: critical ? 2 : 1,
              dieSides: dieSides,
            ).roll(martialArts ? 'Martial Arts' : 'Tavern Brawler', diceRoller)
          : null;
      final rerolls = <String>[];
      if (tavernBrawler && dice != null) {
        final values = <int>[];
        for (final original in dice.dice) {
          final value = original == 1 ? diceRoller.rollDie(dieSides) : original;
          values.add(value);
          if (original == 1) rerolls.add('1 → $value');
        }
        dice = DamageRoll(
          label: dice.label,
          expression: dice.expression,
          dice: values,
        );
      }
      final base = dice?.total ?? 1;
      final damage = (base + modifier + rage).clamp(0, 999999);
      addRollNotice(
        title: 'Unarmed Strike Damage',
        calculation:
            '${dice == null ? '1' : '${critical ? 2 : 1}d$dieSides (${dice.dice.join(' + ')})'} + $modifier $abilityLabel modifier + $rage Rage = $damage${rerolls.isEmpty ? '' : ' · Tavern Brawler rerolls: ${rerolls.join(', ')}'}',
        total: damage,
        tone: RollNoticeTone.damage,
        detail: hit,
      );
      rollRadiantStrikes(
        critical: attack.naturalRoll >= character.weaponCriticalThreshold,
      );
      if (brutal) {
        await resolveBrutalStrike(
          attack,
          critical: critical,
          damageType: hit,
          hitConfirmed: true,
        );
      }
      if (!mounted) return;
      await resolveFrenzy(
        usesStrength: !useDexterity,
        critical: critical,
        damageType: hit,
      );
      if (asFlurry) await resolveOpenHandTechnique();
      if (!asFlurry && !asBonusAction && !asReaction && damage > 0) {
        await offerTavernBrawlerPush();
      }
      return;
    }
    final dc = 8 + modifier + character.proficiencyBonus;
    final effect = choice == 'Grapple'
        ? 'Target Grappled (escape DC $dc).'
        : choice == 'Shove · Prone'
        ? 'Target falls Prone.'
        : 'Push the target 5 feet away.';
    recordSessionEvent(
      SessionEventType.combat,
      '$choice attempt',
      detail:
          'Target chooses a DC $dc Strength or Dexterity save. On failure: $effect',
    );
    final failed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$choice saving throw'),
        content: Text(
          'The target chooses a DC $dc Strength or Dexterity save. '
          'On failure: $effect Resolve target rolls, immunities and conditions at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save succeeded'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save failed'),
          ),
        ],
      ),
    );
    if (!mounted || failed == null) return;
    recordSessionEvent(
      SessionEventType.combat,
      '$choice · ${failed ? 'failed save' : 'successful save'}',
      detail: failed ? effect : 'The target avoids the effect.',
    );
  }

  bool get hasTacticalMaster =>
      currentMode == CharacterMode.combat &&
      character.levelInClass('Fighter') >= 9 &&
      activeWildShape == null &&
      characterState.canConcentrate;

  List<Weapon> get tacticalMasterWeapons {
    if (!hasTacticalMaster) return const [];
    return characterInCombat.weapons
        .where(
          (weapon) =>
              weapon.mastery != null &&
              (canUseAttackAction || hasPactWeaponAttack(weapon)),
        )
        .toList();
  }

  Future<void> useTacticalMaster() async {
    final eligible = tacticalMasterWeapons;
    if (eligible.isEmpty) return;
    final round = combatRound;
    final weapon = eligible.length == 1
        ? eligible.single
        : await showDialog<Weapon>(
            context: context,
            builder: (context) => SimpleDialog(
              title: const Text('Tactical Master · Weapon'),
              children: [
                for (final option in eligible)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, option),
                    child: Text(option.name),
                  ),
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          );
    if (!mounted || weapon == null || combatRound != round) return;
    final choice = await chooseTacticalMastery(weapon);
    if (!mounted || choice == null || combatRound != round) return;
    final currentWeapon = tacticalMasterWeapons
        .where((option) => option.id == weapon.id)
        .firstOrNull;
    if (currentWeapon == null) return;
    await rollAttack(currentWeapon, tacticalMastery: choice);
  }

  Future<WeaponMastery?> chooseTacticalMastery(Weapon weapon) =>
      showDialog<WeaponMastery>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('Tactical Master · ${weapon.name}'),
          children: [
            for (final mastery in [
              WeaponMastery.push,
              WeaponMastery.sap,
              WeaponMastery.slow,
            ])
              if (mastery != weapon.mastery)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, mastery),
                  child: Text(mastery.label),
                ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

  Future<void> rollAttack(
    CharacterAction action, {
    bool asRitual = false,
    bool useFreeCast = false,
    String? scrollName,
    bool asReaction = false,
    bool retaliation = false,
    bool? beastTargetAdvantageChoice,
    bool imbueWithSacredWeapon = false,
    bool asHasteAction = false,
    WeaponMastery? tacticalMastery,
  }) async {
    if (selfGaseous) return;
    if (asHasteAction && (action is! Weapon || !canUseHasteAction)) return;
    if (imbueWithSacredWeapon &&
        (action is! Weapon ||
            !canImbueSacredWeapon ||
            !sacredWeaponChoices.contains(action))) {
      return;
    }
    if (retaliation && !canRetaliate) return;
    final modifier = scrollName != null && action is Spell
        ? action.scrollAttackBonus
        : character.attackModifierFor(action);
    if (modifier == null) return;
    final beastAttack = action.id.startsWith('wild-shape-');
    if (beastAttack && action is Weapon && !requireBeastAttackReady(action)) {
      return;
    }
    final ownWeaponAttack =
        action is Weapon && !asReaction && currentMode == CharacterMode.combat;
    bool canMakeWeaponAttack() => asHasteAction
        ? canUseHasteAction
        : !ownWeaponAttack ||
              (beastAttack && pendingBeastMultiattack.isNotEmpty
                  ? (pendingBeastMultiattack[action.id] ?? 0) > 0
                  : canUseAttackAction || hasPactWeaponAttack(action));
    if (!canMakeWeaponAttack()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No Attack action attacks remaining. Use another available Action or advance the turn.',
          ),
        ),
      );
      return;
    }
    bool canUseBeastAttack() =>
        !beastAttack ||
        (activeWildShape?.hasAttack(action.id) == true &&
            !expendedBeastAttacks.contains(action.id) &&
            characterState.canConcentrate &&
            (currentMode != CharacterMode.combat ||
                asReaction ||
                canMakeWeaponAttack()));
    if (!canUseBeastAttack()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This Beast attack is unavailable or your Action is already spent.',
          ),
        ),
      );
      return;
    }
    var beastTargetAdvantage = beastTargetAdvantageChoice ?? false;
    if (beastTargetAdvantageChoice == null &&
        beastAttack &&
        hasBeastTargetAdvantage) {
      final advantage = await chooseBeastTargetAdvantage();
      if (!mounted || advantage == null || !canUseBeastAttack()) {
        return;
      }
      beastTargetAdvantage = advantage;
    }
    if (!canUseBeastAttack()) return;
    int? slotLevel;
    if (action is Spell) {
      if (!canSpendSpellAction(action, fromScroll: scrollName != null)) return;
      if (scrollName != null) {
        if (!spendInventoryItem(scrollName)) return;
        slotLevel = action.level;
      }
      if (useFreeCast && !spendFreeCast(action)) return;
      if (scrollName == null &&
          !useFreeCast &&
          !asRitual &&
          tracksSlotsFor(action)) {
        final slot = await chooseTrackedSlot(action);
        slotLevel = slot?.$1;
        if (!mounted ||
            slot == null ||
            !canSpendSpellAction(action, fromScroll: scrollName != null) ||
            !spendSpellSlot(slot.$2)) {
          return;
        }
      }
      if (action.concentration) {
        startSpellConcentration(
          action,
          slotLevel: slotLevel,
          fromScroll: scrollName != null,
        );
      }
      trackSpellAction(action);
      if (action.isEldritchBlast || action.isScorchingRay) {
        await resolveSpellProjectiles(
          action,
          modifier,
          slotLevel: slotLevel,
          fromScroll: scrollName != null,
        );
        return;
      }
    }
    pendingAttackSlot = slotLevel == null
        ? null
        : (action.actionKey, slotLevel);
    if (retaliation && !canRetaliate) return;
    if (action case Weapon(ammunitionName: final name?)) {
      if (!spendInventoryItem(name)) return;
    }
    if (imbueWithSacredWeapon) activateSacredWeapon(action as Weapon);
    var multiattackAttack = false;
    if (asHasteAction) {
      spendHasteAction();
    } else if (ownWeaponAttack) {
      if (!canMakeWeaponAttack()) return;
      multiattackAttack = beastAttack && pendingBeastMultiattack.isNotEmpty;
      if (multiattackAttack) {
        setState(() {
          final remaining = {...pendingBeastMultiattack};
          final next = remaining[action.id]! - 1;
          if (next == 0) {
            remaining.remove(action.id);
          } else {
            remaining[action.id] = next;
          }
          beastMultiattackRemaining = remaining;
        });
        publishSession();
      } else {
        spendAttackActionAttack(weapon: action);
      }
    }
    if (beastAttack &&
        activeWildShape?.attackRecharge.containsKey(action.id) == true) {
      setState(() => expendedBeastAttacks.add(action.id));
      publishSession();
    }
    if (action is Weapon && characterState.isRaging && !asReaction) {
      extendRage();
    }
    if (ownWeaponAttack && action.isLight) {
      lightAttackWeaponId = action.id;
    }
    final threshold = action is Weapon ? character.weaponCriticalThreshold : 20;
    final aimed = consumeSteadyAimAdvantage();
    if (retaliation) spendRetaliationReaction();
    final brutal =
        ownWeaponAttack &&
        !beastAttack &&
        action.usesStrength &&
        spendBrutalStrike();
    var attackMode = D20Mode.normal;
    var attackDice = <int>[];
    var roll = rollCheck(
      '${action.name} Attack',
      modifier + sacredWeaponAttackBonus(action),
      modeOverride: brutal ? D20Mode.normal : null,
      allowLucky: !brutal,
      describe: brutal ? (_) => 'Brutal Strike · Advantage forgone' : null,
      strengthAttack: action is Weapon
          ? action.usesStrength
          : action is Spell && action.castingAbility == Ability.strength,
      reactionAttack: asReaction,
      peerlessEligible: true,
      attackRoll: true,
      criticalThreshold: threshold,
      onD20Rolled: (mode, dice) {
        attackMode = mode;
        attackDice = dice;
      },
      hasAdvantage:
          beastTargetAdvantage ||
          aimed ||
          (scrollName == null &&
              action is Spell &&
              characterForPhysicalChecks.benefitsFromInnateSorcery(action)),
    );
    if (action is Spell && scrollName == null) {
      roll = await maybeSeekSpellAttack(action, roll, attackMode, attackDice);
      if (!mounted) return;
    }
    final critical = roll.naturalRoll >= threshold;
    if (identical(strokeOfLuckRoll, roll)) {
      strokeOfLuckAttackKey = action.actionKey;
    }
    pendingCriticalActionKey =
        critical &&
            (DiceExpression.tryParse(
                      character.damageFormulaFor(action) ?? '',
                    ) !=
                    null ||
                (activeWildShape?.combatAttack?.id == action.id &&
                    DiceExpression.tryParse(
                          activeWildShape?.movingHitDamageFormula ?? '',
                        ) !=
                        null))
        ? action.actionKey
        : null;
    if (critical) offerRemarkableAthleteMovement();
    if (brutal && !roll.isNaturalOne) {
      await resolveBrutalStrike(
        roll,
        critical: critical,
        damageType: action.damageType,
      );
      if (!mounted) return;
    }
    if (action is Weapon) {
      final mastery = tacticalMastery ?? action.mastery;
      if (mastery != null &&
          (!asHasteAction || mastery != WeaponMastery.cleave)) {
        await resolveWeaponMastery(action, mastery, roll);
      }
    }
    if (action is Weapon &&
        activeWildShape?.combatAttack?.id == action.id &&
        activeWildShape?.chargeDamageFormula != null &&
        !roll.isNaturalOne) {
      await resolveBeastCharge(action, roll);
    }
    if (action is Weapon &&
        !asReaction &&
        !multiattackAttack &&
        !asHasteAction) {
      await resolveNick(action);
    }
    if (action is Weapon && ownWeaponAttack && !asHasteAction) {
      await resolveHordeBreaker(action);
    }
    final hitEffect = activeWildShape?.hitEffectFor(action.id);
    if (hitEffect != null && !roll.isNaturalOne) {
      recordSessionEvent(
        SessionEventType.combat,
        '${action.name} effect',
        detail: hitEffect,
      );
    }
    if (action is Spell &&
        scrollName == null &&
        !roll.isNaturalOne &&
        character.clericCantripVitalityFor(action) > 0) {
      pendingClericVitalitySpellId = action.id;
      publishSession();
    }
  }

  Future<void> resolveSpellProjectiles(
    Spell spell,
    int modifier, {
    required int? slotLevel,
    required bool fromScroll,
  }) async {
    pendingAttackSlot = null;
    pendingCriticalActionKey = null;
    final ray = spell.isScorchingRay;
    final attacks = ray
        ? (slotLevel ?? spell.level).clamp(2, 9) + 1
        : fromScroll
        ? 1
        : switch (character.level) {
            >= 17 => 4,
            >= 11 => 3,
            >= 5 => 2,
            _ => 1,
          };
    final damage =
        DiceExpression.tryParse(character.damageFormulaFor(spell) ?? '') ??
        (ray
            ? const DiceExpression(diceCount: 2, dieSides: 6)
            : const DiceExpression(diceCount: 1, dieSides: 10));
    final round = combatRound;
    final mode = currentMode;
    bool stillCasting() =>
        currentMode == mode &&
        combatRound == round &&
        characterState.canConcentrate;
    for (var index = 1; index <= attacks; index++) {
      if (!mounted || !stillCasting()) return;
      final label =
          '${spell.name} · ${ray ? 'Ray' : 'Beam'} $index of $attacks';
      if (index > 1) {
        final rollMode = await showDialog<D20Mode>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(label),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: Text(
                  'Choose the same target or a different creature within range.',
                ),
              ),
              for (final mode in D20Mode.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, mode),
                  child: Text('Roll · ${mode.label}'),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context),
                child: const Text('End casting'),
              ),
            ],
          ),
        );
        if (!mounted || rollMode == null || !stillCasting()) return;
        setState(() => nextRollMode = rollMode);
      }
      var attackMode = D20Mode.normal;
      var attackDice = <int>[];
      var roll = rollCheck(
        '$label Attack',
        modifier,
        attackRoll: true,
        peerlessEligible: true,
        hasAdvantage:
            consumeSteadyAimAdvantage() ||
            (!fromScroll &&
                characterForPhysicalChecks.benefitsFromInnateSorcery(spell)),
        onD20Rolled: (mode, dice) {
          attackMode = mode;
          attackDice = dice;
        },
      );
      if (!fromScroll) {
        roll = await maybeSeekSpellAttack(spell, roll, attackMode, attackDice);
        if (!mounted || !stillCasting()) return;
      }
      if (roll.isNaturalOne) continue;
      if (roll.isNaturalTwenty) offerRemarkableAthleteMovement();
      final hit =
          roll.isNaturalTwenty ||
          await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(label),
                  content: Text(
                    'Attack total ${roll.total}. Compare it to this target’s AC.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Miss'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Hit · Roll damage'),
                    ),
                  ],
                ),
              ) ==
              true;
      if (!mounted || !stillCasting()) return;
      if (!hit) continue;
      final expression = roll.isNaturalTwenty
          ? damage.withCriticalHitDice()
          : damage;
      final result = expression.roll(spell.name, diceRoller);
      addRollNotice(
        title: '$label Damage',
        calculation: '${expression.notation} · ${result.dice.join(' + ')}',
        total: math.max(0, result.total),
        detail: ray ? 'Fire damage' : 'Force damage',
        tone: RollNoticeTone.damage,
      );
    }
  }

  Future<CheckRoll> maybeSeekSpellAttack(
    Spell spell,
    CheckRoll original,
    D20Mode mode,
    List<int> dice,
  ) async {
    bool available() {
      final points = resourceWithId(sorceryPointsResourceId);
      return character.knowsMetamagic(Metamagic.seeking) &&
          points != null &&
          canPayMetamagic(Metamagic.seeking) &&
          characterState.canConcentrate &&
          !original.isNaturalTwenty &&
          dice.isNotEmpty;
    }

    if (!available()) return original;
    final index = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Seeking Spell · ${spell.name}'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Attack total ${original.total} · ${mode.label}. Use only if this attack missed. '
              'Spend ${metamagicPointCost(Metamagic.seeking)} Sorcery Points to reroll one d20 and keep its new result. '
              'The other die and the original roll mode remain unchanged.',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Attack'),
          ),
          for (var i = 0; i < dice.length; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Text('Miss · Reroll die ${i + 1} (${dice[i]})'),
            ),
        ],
      ),
    );
    final cost = metamagicPointCost(Metamagic.seeking);
    if (!mounted ||
        index == null ||
        index < 0 ||
        index >= dice.length ||
        !available() ||
        !spendMetamagic(Metamagic.seeking)) {
      return original;
    }
    final rerolled = [...dice];
    rerolled[index] = diceRoller.rollD20();
    final result = CheckRoll(
      label: original.label,
      naturalRoll: mode.select(
        rerolled.first,
        rerolled.length > 1 ? rerolled[1] : null,
      ),
      modifier: original.modifier,
      minimumRoll: original.minimumRoll,
      minimumTotal: original.minimumTotal,
    );
    if (hasPeerlessSkill) {
      peerlessSkillRoll = result.isNaturalOne || result.isNaturalTwenty
          ? null
          : result;
    }
    addRollNotice(
      title: '${spell.name} Attack · Seeking Spell',
      calculation:
          '${mode.label}: ${rerolled.join(', ')} → d20 ${result.naturalRoll} '
          '${result.displayModifier} = ${result.total}',
      total: result.total,
      detail:
          'Miss confirmed · $cost Sorcery Points spent · Die ${index + 1}: '
          '${dice[index]} → ${rerolled[index]}. New result retained.'
          '${result.isNaturalTwenty
              ? ' Natural 20.'
              : result.isNaturalOne
              ? ' Natural 1.'
              : ''}',
      tone: result.isNaturalTwenty
          ? RollNoticeTone.criticalSuccess
          : result.isNaturalOne
          ? RollNoticeTone.criticalFailure
          : RollNoticeTone.normal,
    );
    return result;
  }

  Future<String?> enterAttackTarget(String feature, {String? description}) {
    var input = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Track $feature target'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (description != null) Text(description),
            TextField(
              maxLength: 60,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Target name'),
              onChanged: (value) => input = value.trim(),
              onSubmitted: (_) => Navigator.pop(context, input),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Track at table'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input),
            child: const Text('Save target'),
          ),
        ],
      ),
    );
  }

  Future<void> trackVexTarget() async {
    final round = combatRound;
    final target = await enterAttackTarget(WeaponMastery.vex.label);
    if (!mounted ||
        currentMode != CharacterMode.combat ||
        combatRound != round ||
        target == null ||
        !CharacterSession.validVexTarget(target)) {
      return;
    }
    final label =
        vexTargets.keys
            .where((name) => name.toLowerCase() == target.toLowerCase())
            .firstOrNull ??
        target;
    if (!vexTargets.containsKey(label) &&
        vexTargets.length >= CharacterSession.maximumVexTargets) {
      return;
    }
    setState(() => vexTargets[label] = combatRound + 1);
    publishSession();
  }

  Future<void> trackShortMasteryEffect(WeaponMastery mastery) async {
    final round = combatRound;
    final target = await enterAttackTarget(mastery.label);
    if (!mounted ||
        currentMode != CharacterMode.combat ||
        combatRound != round ||
        target == null ||
        !CharacterSession.validVexTarget(target)) {
      return;
    }
    recordTargetMastery(mastery, target);
  }

  void recordTargetMastery(WeaponMastery mastery, String target) {
    final canonical =
        targetMasteryEffects.keys
            .where((name) => name.toLowerCase() == target.toLowerCase())
            .firstOrNull ??
        target;
    if (!targetMasteryEffects.containsKey(canonical) &&
        targetMasteryEffects.length >= 24) {
      return;
    }
    setState(
      () => targetMasteryEffects.putIfAbsent(canonical, () => {}).add(mastery),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${mastery.label} · $canonical',
      detail: switch (mastery) {
        WeaponMastery.sap =>
          'Disadvantage on its next attack before the start of your next turn.',
        WeaponMastery.slow =>
          'Speed reduced by 10 ft. until the start of your next turn.',
        _ => 'Prone until confirmed otherwise.',
      },
    );
  }

  Future<void> prepareAttackAgainstProne(String target, int round) async {
    final nearby = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Next attack against $target'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Within 5 ft. · Advantage'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Beyond 5 ft. · Disadvantage'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        nearby == null ||
        currentMode != CharacterMode.combat ||
        combatRound != round ||
        targetMasteryEffects[target]?.contains(WeaponMastery.topple) != true) {
      return;
    }
    setState(
      () => proneTargetAttack = (target: target, withinFiveFeet: nearby),
    );
    publishSession();
  }

  Future<void> showMasteryTargets() async {
    if (targetMasteryEffects.isEmpty || currentMode != CharacterMode.combat) {
      return;
    }
    final round = combatRound;
    final chosen = await showDialog<(String, WeaponMastery, bool)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Mastery targets'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              'Sap and Slow expire at the start of your next turn. Record when a prone target stands up.',
            ),
          ),
          for (final entry in targetMasteryEffects.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.key,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (entry.value.contains(WeaponMastery.slow))
                    const Text('Slow · Speed reduced by 10 ft.'),
                  if (entry.value.contains(WeaponMastery.sap)) ...[
                    const Text('Sap · Disadvantage on its next attack'),
                    TextButton(
                      onPressed: () => Navigator.pop(context, (
                        entry.key,
                        WeaponMastery.sap,
                        false,
                      )),
                      child: Text('Record ${entry.key} attack'),
                    ),
                  ],
                  if (entry.value.contains(WeaponMastery.topple)) ...[
                    const Text('Topple · Prone'),
                    TextButton(
                      onPressed: () => Navigator.pop(context, (
                        entry.key,
                        WeaponMastery.topple,
                        true,
                      )),
                      child: Text('Aim at ${entry.key}'),
                    ),
                    if (proneTargetAttack case final attack?
                        when attack.target == entry.key) ...[
                      Text(
                        attack.withinFiveFeet
                            ? 'Next attack within 5 ft.'
                            : 'Next attack beyond 5 ft.',
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() => proneTargetAttack = null);
                          publishSession();
                        },
                        child: const Text('Clear aim'),
                      ),
                    ],
                    TextButton(
                      onPressed: () => Navigator.pop(context, (
                        entry.key,
                        WeaponMastery.topple,
                        false,
                      )),
                      child: Text('Clear Prone for ${entry.key}'),
                    ),
                  ],
                ],
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted ||
        chosen == null ||
        combatRound != round ||
        targetMasteryEffects[chosen.$1]?.contains(chosen.$2) != true) {
      return;
    }
    final (target, mastery, aim) = chosen;
    if (aim) {
      await prepareAttackAgainstProne(target, round);
      return;
    }
    final sap = mastery == WeaponMastery.sap;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$target · ${mastery.label}'),
        content: Text(
          sap
              ? 'Confirm this was the target’s next attack. Apply Disadvantage to its roll at the table.'
              : 'Confirm the creature stood up or is no longer Prone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(sap ? 'Confirm attack' : 'Confirm Prone ended'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        combatRound != round ||
        currentMode != CharacterMode.combat ||
        targetMasteryEffects[target]?.contains(mastery) != true) {
      return;
    }
    setState(() {
      if (mastery == WeaponMastery.topple &&
          proneTargetAttack?.target == target) {
        proneTargetAttack = null;
      }
      final effects = targetMasteryEffects[target]!..remove(mastery);
      if (effects.isEmpty) targetMasteryEffects.remove(target);
    });
    recordSessionEvent(
      SessionEventType.combat,
      sap ? 'Sap consumed · $target' : 'Prone ended · $target',
      detail: sap ? 'The recorded attack had Disadvantage.' : null,
    );
  }

  String? matchingAttackTarget(Map<String, int> targets, String? label) =>
      label == null
      ? null
      : targets.keys
            .where((target) => target.toLowerCase() == label.toLowerCase())
            .firstOrNull;

  bool get canStudyAttacks =>
      currentMode == CharacterMode.combat &&
      character.levelInClass('Fighter') >= 13;

  Future<void> recordStudiedMiss() async {
    final attack = pendingStudiedAttack;
    if (!canStudyAttacks || attack == null) return;
    final target = await enterAttackTarget(
      'Studied Attacks',
      description:
          'Confirm ${attack.label} (${attack.total}) missed this creature after any modifiers.',
    );
    if (!mounted ||
        !canStudyAttacks ||
        !identical(pendingStudiedAttack, attack) ||
        target == null ||
        !CharacterSession.validVexTarget(target)) {
      return;
    }
    final label = matchingAttackTarget(studiedAttackTargets, target) ?? target;
    if (!studiedAttackTargets.containsKey(label) &&
        studiedAttackTargets.length >= CharacterSession.maximumVexTargets) {
      return;
    }
    setState(() {
      studiedAttackTargets[label] = combatRound + 1;
      pendingStudiedAttack = null;
    });
    recordSessionEvent(
      SessionEventType.combat,
      'Studied Attacks · $label',
      detail:
          'Advantage on your next attack against this target before the end of your next turn.',
    );
  }

  Future<void> chooseAttackAdvantageTarget({bool studied = false}) async {
    final targets = studied ? studiedAttackTargets : vexTargets;
    if (currentMode != CharacterMode.combat ||
        targets.isEmpty ||
        (studied && !canStudyAttacks)) {
      return;
    }
    if ((studied ? armedStudiedAttackTarget : armedVexTarget) != null) {
      setState(() {
        if (studied) {
          armedStudiedAttackTarget = null;
        } else {
          armedVexTarget = null;
        }
      });
      publishSession();
      return;
    }
    final feature = studied ? 'Studied Attacks' : 'Vex';
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('$feature · Confirm next attack target'),
        children: [
          for (final target in targets.keys)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, target),
              child: Text(target),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        currentMode != CharacterMode.combat ||
        (studied && !canStudyAttacks) ||
        !targets.containsKey(choice)) {
      return;
    }
    setState(() {
      armedVexTarget = studied ? null : choice;
      armedStudiedAttackTarget = studied ? choice : null;
    });
    publishSession();
  }

  Future<void> resolveWeaponMastery(
    Weapon weapon,
    WeaponMastery mastery,
    CheckRoll roll,
  ) async {
    if (mastery == WeaponMastery.cleave) {
      await resolveCleave(weapon, roll);
      return;
    }
    final modifier = character.abilityModifierFor(weapon.attackAbility);
    final grazeDamage = modifier > 0 ? modifier : 0;
    final toppleDc = 8 + modifier + character.proficiencyBonus;
    final effect = switch (mastery) {
      WeaponMastery.graze when grazeDamage > 0 =>
        'The target takes $grazeDamage ${weapon.damageType ?? 'weapon'} damage.',
      WeaponMastery.push =>
        'You can push a Large or smaller target up to 10 feet directly away.',
      WeaponMastery.sap =>
        'The target has Disadvantage on its next attack before your next turn.',
      WeaponMastery.slow =>
        'Reduce the target’s Speed by 10 feet until your next turn. Slow does not stack.',
      WeaponMastery.topple =>
        'The target falls Prone if it fails a DC $toppleDc Constitution save.',
      WeaponMastery.vex =>
        'Your next attack against this target has Advantage before the end of your next turn.',
      _ => null,
    };
    if (effect == null) return;
    final onMiss = mastery == WeaponMastery.graze;
    if (onMiss
        ? roll.naturalRoll >= character.weaponCriticalThreshold
        : roll.isNaturalOne) {
      return;
    }
    final requiresDamage =
        mastery == WeaponMastery.slow || mastery == WeaponMastery.vex;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${weapon.name} · ${mastery.label}'),
        content: Text('Attack total ${roll.total}\n\n$effect'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              onMiss
                  ? 'Attack missed'
                  : mastery == WeaponMastery.topple
                  ? 'Hit and force save'
                  : requiresDamage
                  ? 'Hit and dealt damage'
                  : 'Attack hit',
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    if (mastery == WeaponMastery.graze) {
      addRollNotice(
        title: '${weapon.name} Graze Damage',
        calculation: '$grazeDamage damage from your attack ability modifier',
        total: grazeDamage,
        tone: RollNoticeTone.damage,
        detail: weapon.damageType,
      );
      return;
    }
    recordSessionEvent(
      SessionEventType.combat,
      '${weapon.name} · ${mastery.label}',
      detail: effect,
    );
    if (currentMode == CharacterMode.combat) {
      if (mastery == WeaponMastery.vex) {
        await trackVexTarget();
        return;
      }
      if (mastery == WeaponMastery.sap || mastery == WeaponMastery.slow) {
        await trackShortMasteryEffect(mastery);
        return;
      }
    }
    if (mastery == WeaponMastery.topple) {
      final round = combatRound;
      var target = '';
      final failed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Topple saving throw'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'The target makes a DC $toppleDc Constitution save. '
                'Resolve its roll and any immunities at the table.',
              ),
              if (currentMode == CharacterMode.combat)
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Prone target name (optional)',
                  ),
                  maxLength: 60,
                  onChanged: (value) => target = value.trim(),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Resolve later'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Save succeeded'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save failed · Prone'),
            ),
          ],
        ),
      );
      if (!mounted || failed == null || combatRound != round) return;
      recordSessionEvent(
        SessionEventType.combat,
        '${weapon.name} · Topple ${failed ? 'failed save' : 'successful save'}',
        detail: failed
            ? 'The target falls Prone (DC $toppleDc Constitution save).'
            : 'The target stays standing (DC $toppleDc Constitution save).',
      );
      if (failed &&
          currentMode == CharacterMode.combat &&
          CharacterSession.validVexTarget(target)) {
        recordTargetMastery(WeaponMastery.topple, target);
      }
    }
  }

  Future<void> resolveBeastCharge(Weapon weapon, CheckRoll attack) async {
    final form = activeWildShape;
    final base = DiceExpression.tryParse(form?.chargeDamageFormula ?? '');
    if (form == null || base == null || form.chargeTargetSize == null) return;
    bool eligible() =>
        mounted &&
        activeWildShape?.name == form.name &&
        activeWildShape?.combatAttack?.id == weapon.id &&
        characterState.canConcentrate;
    if (!eligible()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${form.name} Charge'),
        scrollable: true,
        content: Text(
          'Attack total ${attack.total}. Confirm this attack hit a ${form.chargeTargetSize} or smaller creature immediately after you moved at least 20 feet straight toward it. Charge adds ${form.chargeDamageFormula} ${weapon.damageType} damage and the target is Prone. Resolve movement, the actual hit, target defenses and Prone at the table. This adds no action cost. ${attack.naturalRoll >= character.weaponCriticalThreshold ? 'Critical hit: double Charge dice.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip Charge'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Qualifying hit · Roll Charge'),
          ),
        ],
      ),
    );
    if (confirmed != true || !eligible()) return;
    var expression = base;
    final critical = attack.naturalRoll >= character.weaponCriticalThreshold;
    if (critical) expression = expression.withCriticalHitDice();
    final damage = expression.roll('${form.name} Charge', diceRoller);
    addRollNotice(
      title: '${form.name} Charge Damage',
      calculation:
          '${expression.notation} · ${damage.dice.join(' + ')} = ${damage.total}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail:
          '${weapon.damageType} · Confirmed qualifying hit; target is Prone. Resolve target defenses and any later damage-dice features at the table.',
    );
  }

  List<Weapon> get lightExtraWeapons {
    final opener = lightAttackWeaponId;
    if (opener == null ||
        currentMode != CharacterMode.combat ||
        nickUsedThisTurn ||
        usedCombatActions.contains(CombatActionCost.bonusAction) ||
        !characterState.canConcentrate) {
      return const [];
    }
    return characterInCombat.weapons
        .where((weapon) => weapon.id != opener && weapon.isLight)
        .toList();
  }

  Future<void> useLightExtraAttack() async {
    final options = lightExtraWeapons;
    if (options.isEmpty) return;
    final selectedId = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Light weapon · Bonus Action attack'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose a different Light weapon you are able to wield. '
              'Confirm that you have not used the Light property’s extra attack this turn.',
            ),
          ),
          for (final weapon in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon.id),
              child: Text(weapon.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || selectedId == null) return;
    final target = await choosePreciseHunterExtraTarget('Light weapon');
    if (!mounted || target == null) return;
    final weapon = lightExtraWeapons
        .where((w) => w.id == selectedId)
        .firstOrNull;
    if (weapon == null) return;
    if (weapon.ammunitionName case final name?) {
      if (!spendInventoryItem(name)) return;
    }
    setState(() {
      nickUsedThisTurn = true;
      usedCombatActions.add(CombatActionCost.bonusAction);
    });
    await rollMasteryExtraAttack(
      weapon,
      'Light weapon',
      isLightAttack: true,
      confirmedMarkTarget: target.$1,
    );
  }

  Future<void> resolveNick(Weapon original) async {
    if (!mounted ||
        currentMode != CharacterMode.combat ||
        nickUsedThisTurn ||
        !original.isLight ||
        !characterState.canConcentrate) {
      return;
    }
    final eligible = characterInCombat.weapons
        .where(
          (weapon) =>
              weapon.id != original.id &&
              weapon.isLight &&
              weapon.mastery == WeaponMastery.nick &&
              weapon.ammunitionName == null,
        )
        .toList();
    if (eligible.isEmpty) return;
    final selected = await showDialog<Weapon>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Nick extra attack'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'If this was an Attack action on your turn, choose a different Light '
              'weapon for the Light property extra attack. Confirm you have not '
              'already used that extra attack this turn. Nick uses no Bonus Action.',
            ),
          ),
          for (final weapon in eligible)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon),
              child: Text('Nick · ${weapon.name}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
        ],
      ),
    );
    if (!mounted ||
        selected == null ||
        nickUsedThisTurn ||
        currentMode != CharacterMode.combat ||
        !characterState.canConcentrate) {
      return;
    }
    final target = await choosePreciseHunterExtraTarget('Nick');
    if (!mounted ||
        target == null ||
        nickUsedThisTurn ||
        currentMode != CharacterMode.combat ||
        !characterState.canConcentrate) {
      return;
    }
    nickUsedThisTurn = true;
    await rollMasteryExtraAttack(
      selected,
      'Nick',
      isLightAttack: true,
      confirmedMarkTarget: target.$1,
    );
  }

  Future<void> resolveCleave(Weapon weapon, CheckRoll original) async {
    if (currentMode != CharacterMode.combat ||
        cleaveUsedThisTurn ||
        original.isNaturalOne ||
        !characterState.canConcentrate) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${weapon.name} · Cleave'),
        content: Text(
          'Attack total ${original.total}. If this melee attack hit, '
          'you can attack a second creature within 5 feet of the first '
          'and within your reach.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hit · Make Cleave Attack'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        cleaveUsedThisTurn ||
        currentMode != CharacterMode.combat ||
        !characterState.canConcentrate) {
      return;
    }
    final target = await choosePreciseHunterExtraTarget('Cleave');
    if (!mounted ||
        target == null ||
        cleaveUsedThisTurn ||
        currentMode != CharacterMode.combat ||
        !characterState.canConcentrate) {
      return;
    }
    cleaveUsedThisTurn = true;
    await rollMasteryExtraAttack(
      weapon,
      'Cleave',
      confirmedMarkTarget: target.$1,
    );
  }

  Future<void> resolveHordeBreaker(Weapon weapon) async {
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.hasHunterSubclass &&
        character.hunterPrey == HunterPrey.hordeBreaker &&
        characterState.canConcentrate &&
        !hordeBreakerUsedThisTurn &&
        (weapon.ammunitionName == null ||
            inventory.any(
              (item) =>
                  item.quantity > 0 &&
                  matchesAmmunition(item, weapon.ammunitionName!),
            ));
    if (!eligible()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Horde Breaker · Confirm second target'),
        scrollable: true,
        content: Text(
          'Confirm you just made this ${weapon.name} attack on your own turn. The original attack need not hit. The second creature must be different, within 5 feet of the original target, within this weapon’s range, and not attacked by you earlier this turn. Use the same weapon for one extra attack without another Action or Reaction. Ammunition is still required. Resolve targets and extra-attack Weapon Mastery effects at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eligible target · Make Horde Breaker attack'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !eligible()) return;
    final target = await choosePreciseHunterExtraTarget('Horde Breaker');
    if (target == null || !eligible()) return;
    if (weapon.ammunitionName case final name?) {
      if (!spendInventoryItem(name)) return;
    }
    hordeBreakerUsedThisTurn = true;
    publishSession();
    await rollMasteryExtraAttack(
      weapon,
      'Horde Breaker',
      fullWeaponDamage: true,
      confirmedMarkTarget: target.$1,
    );
  }

  Future<void> rollMasteryExtraAttack(
    Weapon weapon,
    String mastery, {
    bool fullWeaponDamage = false,
    bool isLightAttack = false,
    String? confirmedMarkTarget,
  }) async {
    pendingPreciseHunterTarget =
        confirmedMarkTarget != null &&
            confirmedMarkTarget == eligiblePreciseHunterTarget
        ? confirmedMarkTarget
        : null;
    final attack = rollCheck(
      '${weapon.name} $mastery Attack',
      (character.attackModifierFor(weapon) ?? weapon.attackModifier) +
          sacredWeaponAttackBonus(weapon),
      strengthAttack: weapon.usesStrength,
      peerlessEligible: true,
      attackRoll: true,
      criticalThreshold: character.weaponCriticalThreshold,
      hasAdvantage: consumeSteadyAimAdvantage(),
    );
    publishSession();
    if (attack.isNaturalOne) return;
    final hit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$mastery result'),
        content: Text(
          'Attack total ${attack.total}. Did the second attack hit?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Miss'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hit · Roll $mastery Damage'),
          ),
        ],
      ),
    );
    if (!mounted || hit != true) return;
    if (attack.naturalRoll >= character.weaponCriticalThreshold) {
      offerRemarkableAthleteMovement();
    }
    if (fullWeaponDamage) {
      final originalCritical = pendingCriticalActionKey;
      pendingCriticalActionKey =
          attack.naturalRoll >= character.weaponCriticalThreshold
          ? weapon.actionKey
          : null;
      try {
        await rollDamage(weapon);
      } finally {
        pendingCriticalActionKey = originalCritical;
      }
      return;
    }
    final formula = character.damageFormulaFor(
      weapon,
      raging: characterState.isRaging,
    );
    var expression = DiceExpression.tryParse(formula ?? '');
    if (expression == null) return;
    var damageType = weapon.damageType;
    if (sacredWeaponAttackBonus(weapon) > 0) {
      final radiant = await chooseSacredWeaponRadiantDamage(weapon);
      if (radiant == null) return;
      if (radiant) damageType = 'Radiant';
    }
    final modifier = character.abilityModifierFor(weapon.attackAbility);
    if (modifier > 0 && !(isLightAttack && character.hasTwoWeaponFighting)) {
      expression = expression.withModifierBonus(-modifier);
    }
    if (attack.naturalRoll >= character.weaponCriticalThreshold) {
      expression = expression.withCriticalHitDice();
    }
    final damage = expression.roll(mastery, diceRoller);
    addRollNotice(
      title: '${weapon.name} $mastery Damage',
      calculation:
          '${expression.notation} · ${damage.dice.join(' + ')} = ${damage.total}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail: damageType,
    );
    if (weapon.isMelee) {
      rollRadiantStrikes(
        critical: attack.naturalRoll >= character.weaponCriticalThreshold,
      );
    }
    await resolveSneakAttack(
      weapon,
      critical: attack.naturalRoll >= character.weaponCriticalThreshold,
    );
    await resolveColossusSlayer(
      critical: attack.naturalRoll >= character.weaponCriticalThreshold,
      damageType: weapon.damageType,
    );
    await resolveFrenzy(
      usesStrength: weapon.usesStrength,
      critical: attack.naturalRoll >= character.weaponCriticalThreshold,
      damageType: weapon.damageType,
    );
    final lightMastery = weapon.mastery;
    if (mounted &&
        isLightAttack &&
        lightMastery != null &&
        (lightMastery == WeaponMastery.vex ||
            lightMastery == WeaponMastery.slow)) {
      await resolveWeaponMastery(weapon, lightMastery, attack);
    }
  }

  void rollRadiantStrikes({required bool critical}) {
    if (character.levelInClass('Paladin') < 11) return;
    final expression = DiceExpression(diceCount: critical ? 2 : 1, dieSides: 8);
    final roll = expression.roll('Radiant Strikes', diceRoller);
    addRollNotice(
      title: critical
          ? 'Radiant Strikes Critical Damage'
          : 'Radiant Strikes Damage',
      calculation:
          '${expression.notation}: ${roll.dice.join(' + ')} = ${roll.total}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          'Radiant damage. Apply resistance separately from the strike’s other damage.',
    );
  }

  bool get hasPoisonersKit => inventory.any(
    (item) =>
        item.quantity > 0 &&
        item.name.toLowerCase().replaceAll(RegExp('[^a-z]'), '') ==
            'poisonerskit',
  );

  Future<void> resolveCunningStrike(CunningStrike effect) async {
    if (!mounted) return;
    if (effect.save == null) {
      recordSessionEvent(
        SessionEventType.combat,
        'Cunning Strike · ${effect.label}',
        detail: effect.effect,
      );
      return;
    }
    final dc =
        8 +
        characterForPhysicalChecks.abilityModifierFor(Ability.dexterity) +
        character.proficiencyBonus;
    recordSessionEvent(
      SessionEventType.combat,
      'Cunning Strike · ${effect.label}',
      detail: 'DC $dc ${effect.save!.label} save · ${effect.effect}',
    );
    final failed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cunning Strike · ${effect.label}'),
        content: Text(
          'DC $dc ${effect.save!.label} save. ${effect.effect} '
          'Resolve target rolls, eligibility and immunity at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Save succeeded'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save failed'),
          ),
        ],
      ),
    );
    if (!mounted || failed == null) return;
    recordSessionEvent(
      SessionEventType.combat,
      'Cunning Strike · ${effect.label} · ${failed ? 'failed save' : 'successful save'}',
      detail: failed ? effect.effect : 'The target avoids the effect.',
    );
  }

  Future<void> resolveSneakAttack(
    Weapon weapon, {
    required bool critical,
  }) async {
    bool canUse() =>
        currentMode == CharacterMode.combat &&
        characterState.canConcentrate &&
        character.sneakAttackDice > 0 &&
        weapon.sneakAttackEligible &&
        !sneakAttackUsedThisTurn;
    if (!canUse()) return;
    final selection = await showDialog<SneakAttackSelection>(
      context: context,
      builder: (context) => SneakAttackDialog(
        weaponName: weapon.name,
        damageType: weapon.damageType ?? 'weapon',
        rogueLevel: character.levelInClass('Rogue'),
        diceCount: character.sneakAttackDice,
        critical: critical,
        hasPoisonersKit: hasPoisonersKit,
      ),
    );
    if (!mounted ||
        selection == null ||
        !canUse() ||
        !selection.isValid(
          rogueLevel: character.levelInClass('Rogue'),
          sneakDice: character.sneakAttackDice,
          hasPoisonersKit: hasPoisonersKit,
        )) {
      return;
    }
    sneakAttackUsedThisTurn = true;
    final expression = DiceExpression(
      diceCount:
          (character.sneakAttackDice - selection.diceCost) * (critical ? 2 : 1),
      dieSides: 6,
    );
    final roll = expression.roll('Sneak Attack', diceRoller);
    addRollNotice(
      title: critical ? 'Sneak Attack Critical Damage' : 'Sneak Attack Damage',
      calculation: roll.dice.isEmpty
          ? 'All Sneak Attack dice traded for Cunning Strike · 0 damage'
          : '${expression.notation}: ${roll.dice.join(' + ')} = ${roll.total}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          'Add to this hit’s ${weapon.damageType ?? 'weapon'} damage before applying resistance.',
    );
    for (final effect in selection.effects) {
      await resolveCunningStrike(effect);
      if (!mounted) return;
    }
  }

  Future<void> confirmNewSneakAttackTurn() async {
    if (currentMode != CharacterMode.combat ||
        (!sneakAttackUsedThisTurn &&
            characterState.hunterDefenseMarkers.isEmpty &&
            characterState.hunterSuperiorDefenseMarkers.isEmpty &&
            !colossusSlayerUsedThisTurn &&
            !superiorHunterPreyUsedThisTurn &&
            !savageAttackerUsedThisTurn &&
            !stunningStrikeUsedThisTurn &&
            !eldritchSmiteUsedThisTurn &&
            !lifedrinkerUsedThisTurn &&
            pendingBeastMultiattack.isEmpty &&
            !characterState.activeConditions.contains(steadyAimCondition))) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Another creature’s turn'),
        content: const Text(
          'Confirm that a different creature’s turn has begun. This refreshes Sneak Attack, Colossus Slayer, Superior Hunter’s Prey, Savage Attacker, Stunning Strike, Eldritch Smite and Lifedrinker, ends Steady Aim and Hunter defense effects, and clears pending Flurry strikes. '
          'It clears pending Beast Multiattack attacks and does not restore your Action, Bonus Action, or Reaction.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Different turn confirmed'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        currentMode != CharacterMode.combat ||
        (!sneakAttackUsedThisTurn &&
            characterState.hunterDefenseMarkers.isEmpty &&
            characterState.hunterSuperiorDefenseMarkers.isEmpty &&
            !colossusSlayerUsedThisTurn &&
            !superiorHunterPreyUsedThisTurn &&
            !savageAttackerUsedThisTurn &&
            !stunningStrikeUsedThisTurn &&
            !eldritchSmiteUsedThisTurn &&
            !lifedrinkerUsedThisTurn &&
            pendingBeastMultiattack.isEmpty &&
            !characterState.activeConditions.contains(steadyAimCondition))) {
      return;
    }
    beginAnotherCreatureTurn();
  }

  Future<(DamageRoll, String)?> rollSavageAttackerDamage(
    Weapon weapon,
    DiceExpression expression,
  ) async {
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        activeWildShape == null &&
        characterState.canConcentrate &&
        character.origin?.hasFeat('savageAttacker') == true &&
        !savageAttackerUsedThisTurn;
    if (!eligible()) return (expression.roll(weapon.name, diceRoller), '');
    final use = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Savage Attacker'),
        content: Text(
          'Confirm ${weapon.name} hit a target on this turn. Use Savage Attacker to roll the weapon damage dice twice and choose one complete roll. Extra damage sources are rolled separately. Once per turn; no additional action cost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel damage'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Normal damage'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hit confirmed · Use Savage Attacker'),
          ),
        ],
      ),
    );
    if (!mounted || use == null) return null;
    if (!use) return (expression.roll(weapon.name, diceRoller), '');
    if (!eligible()) return null;
    savageAttackerUsedThisTurn = true;
    publishSession();
    final first = expression.roll(weapon.name, diceRoller);
    final second = expression.roll(weapon.name, diceRoller);
    final chosen = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Savage Attacker · Choose damage'),
        content: Text(
          'First: ${first.dice.join(' + ')} + ${expression.modifier} = ${first.total}\nSecond: ${second.dice.join(' + ')} + ${expression.modifier} = ${second.total}\nUse either complete roll. Closing keeps the first; the turn’s use is spent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep first roll'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use second roll'),
          ),
        ],
      ),
    );
    return (
      chosen == true ? second : first,
      ' · Savage Attacker: first [${first.dice.join(', ')}], second [${second.dice.join(', ')}]; ${chosen == true ? 'second' : 'first'} chosen',
    );
  }

  Future<void> rollDamage(
    CharacterAction action, {
    bool repeatingEffect = false,
    bool castingSpell = false,
    bool asRitual = false,
    bool useFreeCast = false,
    String? scrollName,
  }) async {
    final wallOfFire = action is Spell && action.isWallOfFire;
    final insectPlague = action is Spell && action.isInsectPlague;
    if (wallOfFire && repeatingEffect) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Wall of Fire · Later damage'),
          scrollable: true,
          content: const Text(
            'Confirm the creature just entered the wall for the first time '
            'this turn, or ended its turn inside it or within 10 ft. of its '
            'damaging side. No saving throw applies.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Roll wall damage'),
            ),
          ],
        ),
      );
      if (!mounted ||
          confirmed != true ||
          characterState.concentrationSpellId != action.id ||
          !characterState.canConcentrate) {
        return;
      }
    }
    var damageType = action is Spell
        ? effectiveSpellDamageType(action)
        : action.damageType;
    if (action is Weapon && activeShillelaghWeapon?.weaponId == action.id) {
      final useForce = await showDialog<bool>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Shillelagh · Damage type'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, false),
              child: Text(action.damageType ?? 'Bludgeoning'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Force'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted ||
          useForce == null ||
          activeShillelaghWeapon?.weaponId != action.id) {
        return;
      }
      if (useForce) damageType = 'Force';
    }
    if (action is Weapon && sacredWeaponAttackBonus(action) > 0) {
      final radiant = await chooseSacredWeaponRadiantDamage(action);
      if (!mounted || radiant == null) return;
      if (radiant) damageType = 'Radiant';
    }
    final formAttack = activeWildShape;
    String? movingHitFormula;
    if (formAttack?.combatAttack?.id == action.id &&
        formAttack?.movingHitDamageFormula != null) {
      final movingHit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${action.name} damage'),
          scrollable: true,
          content: Text(
            'Did this Ram hit immediately after you moved at least 20 feet straight toward its target? If so, use ${formAttack!.movingHitDamageFormula} instead of the base damage. Confirm the hit and movement at the table. This is replacement damage, not an additional hit or Prone effect.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel damage'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Normal Ram'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Moving hit confirmed'),
            ),
          ],
        ),
      );
      if (!mounted ||
          movingHit == null ||
          activeWildShape?.combatAttack?.id != action.id ||
          !characterState.canConcentrate) {
        return;
      }
      if (movingHit) movingHitFormula = formAttack!.movingHitDamageFormula;
    }
    if (formAttack?.fixedDamage != null &&
        movingHitFormula == null &&
        action.id == formAttack!.combatAttack?.id) {
      final fixedDamage = activeFormFixedDamage ?? formAttack.fixedDamage!;
      final rageBonus = fixedDamage - formAttack.fixedDamage!;
      pendingCriticalActionKey = null;
      addRollNotice(
        title: '${action.name} Damage',
        calculation:
            '${formAttack.fixedDamage}${rageBonus == 0 ? '' : ' + $rageBonus Rage'} $damageType damage',
        total: fixedDamage,
        tone: RollNoticeTone.damage,
        fixedEffect: true,
        detail: '$damageType damage',
      );
      return;
    }
    if (formAttack != null &&
        action.id == formAttack.combatAttack?.id &&
        formAttack.damageParts.isNotEmpty) {
      // Validate every component before spending the pending critical or dice.
      if (formAttack.damageParts.any(
        (part) =>
            part.formula != null &&
            DiceExpression.tryParse(part.formula!) == null,
      )) {
        return;
      }
      final critical = pendingCriticalActionKey == action.actionKey;
      pendingCriticalActionKey = null;
      final amounts = <String>[];
      final diceDetails = <String>[];
      var total = 0;
      for (var index = 0; index < formAttack.damageParts.length; index++) {
        final part = formAttack.damageParts[index];
        final bonus = index == 0 && characterState.isRaging
            ? character.rageDamageBonusFor(action)
            : 0;
        var value = (part.fixedDamage ?? 0) + bonus;
        if (part.formula != null) {
          var expression = DiceExpression.tryParse(
            part.formula!,
          )!.withModifierBonus(bonus);
          if (critical) expression = expression.withCriticalHitDice();
          final roll = expression.roll(
            '${action.name} ${part.damageType}',
            diceRoller,
          );
          value = roll.total;
          diceDetails.add(
            '${part.damageType}: ${expression.notation} [${roll.dice.join(', ')}]',
          );
        }
        if (value < 0) value = 0;
        total += value;
        amounts.add('$value ${part.damageType}');
      }
      addRollNotice(
        title: '${action.name} ${critical ? 'Critical Damage' : 'Damage'}',
        calculation: amounts.join(' + '),
        total: total,
        tone: RollNoticeTone.damage,
        detail:
            '${diceDetails.join(' · ')} · Apply each damage type’s resistance, immunity and other defenses separately at the table.',
      );
      return;
    }
    int? slotLevel = repeatingEffect
        ? characterState.concentrationSlotLevel
        : null;
    final attackSlot = pendingAttackSlot;
    final useAttackSlot =
        !castingSpell && !repeatingEffect && attackSlot?.$1 == action.actionKey;
    if (useAttackSlot) slotLevel = attackSlot?.$2;
    final spendSlot =
        castingSpell &&
        scrollName == null &&
        !asRitual &&
        !useFreeCast &&
        action is Spell &&
        tracksSlotsFor(action);
    String? chosenSlotId;
    if (spendSlot) {
      final slot = await chooseTrackedSlot(action);
      if (!mounted || slot == null) return;
      (slotLevel, chosenSlotId) = slot;
    } else if (action
        case Spell(additionalDicePerSlotLevel: > 0, level: > 0 && < 9)
        when scrollName == null &&
            !repeatingEffect &&
            !useAttackSlot &&
            !asRitual &&
            !useFreeCast) {
      slotLevel = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('${action.name} slot level'),
          children: [
            for (var level = action.level; level <= 9; level++)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, level),
                child: Text(
                  'Level $level · ${character.damageFormulaFor(action, slotLevel: level)}',
                ),
              ),
          ],
        ),
      );
      if (!mounted || slotLevel == null) return;
    }
    var halfDamage = false;
    var noDamage = false;
    var protectedTarget = false;
    var noInitialTarget = false;
    final areaGuidance = action is Spell ? action.areaDamageGuidance : null;
    var pushedByThunderwave = false;
    if (action
        case Spell(
          savingThrowAbility: final ability?,
          damageFormula: final formula?,
        )
        when formula.isNotEmpty &&
            !(wallOfFire && repeatingEffect) &&
            character.attackModifierFor(action) == null) {
      final dc = scrollName == null
          ? (action.isCircleGrant ||
                    (castingSpell &&
                        (wallOfFire || insectPlague || areaGuidance != null)) ||
                    characterForPhysicalChecks.benefitsFromInnateSorcery(action)
                ? characterForPhysicalChecks.spellSaveDc(action)
                : null)
          : action.scrollSaveDc;
      final result = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(action.name),
          scrollable: true,
          content: Text(
            '${areaGuidance == null ? '' : '$areaGuidance\n\n'}'
            '${wallOfFire && castingSpell ? 'Confirm the wall and choose its damaging side at the table.\n\n' : ''}'
            '${insectPlague && repeatingEffect ? 'Confirm that the creature entered the swarm for the first time this turn or ended its turn there, and has yet to save this turn.\n\n' : ''}'
            '${dc == null ? 'Did the target succeed on its ${ability.label} save?' : 'Did the target succeed on its DC $dc ${ability.label} save?'}'
            '\n${saveEffectFor(action, newCast: castingSpell)?.guidance ?? ''}',
          ),
          actions: [
            if (castingSpell && (wallOfFire || insectPlague))
              TextButton(
                onPressed: () {
                  noInitialTarget = true;
                  Navigator.pop(context, true);
                },
                child: const Text('No creature in the area'),
              ),
            if (saveEffectFor(action, newCast: castingSpell)?.option ==
                Metamagic.careful)
              TextButton(
                onPressed: () {
                  protectedTarget = true;
                  Navigator.pop(context, true);
                },
                child: const Text('Protected target · Automatic save'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Failed save'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Successful save'),
            ),
          ],
        ),
      );
      if (!mounted || result == null) return;
      pushedByThunderwave =
          !result &&
          areaGuidance != null &&
          Spell.normalizedName(action.name) == 'thunderwave';
      halfDamage = result && action.halfDamageOnSave && !protectedTarget;
      noDamage = protectedTarget || (result && !action.halfDamageOnSave);
    }
    var formula = character.damageFormulaFor(
      action,
      slotLevel: slotLevel,
      raging: characterState.isRaging,
      applyPotentSpellcasting: scrollName == null,
    );
    if (movingHitFormula != null) {
      formula = DiceExpression.tryParse(movingHitFormula)
          ?.withModifierBonus(
            characterState.isRaging ? character.rageDamageBonusFor(action) : 0,
          )
          .notation;
    }
    final conditionalForm = activeWildShape;
    if (conditionalForm?.combatAttack?.id == action.id &&
        conditionalForm?.bloodiedTargetDamageFormula != null) {
      final bloodied = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${action.name} damage'),
          scrollable: true,
          content: const Text(
            'Was the creature hit already Bloodied, at no more than half its maximum HP, before this hit’s damage? This attack uses its larger damage die against a Bloodied target. Confirm the target’s HP and defenses at the table.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel damage'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Target not Bloodied'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Target already Bloodied'),
            ),
          ],
        ),
      );
      if (!mounted ||
          bloodied == null ||
          activeWildShape?.combatAttack?.id != action.id ||
          !characterState.canConcentrate) {
        return;
      }
      if (bloodied) formula = conditionalForm!.bloodiedTargetDamageFormula;
    }
    final twoHanded = action is Weapon
        ? character.damageFormulaFor(
            action,
            raging: characterState.isRaging,
            twoHanded: true,
          )
        : null;
    if (twoHanded != null && formula != null) {
      formula = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('${action.name} damage'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, formula),
              child: Text('One-handed · $formula'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, twoHanded),
              child: Text('Two-handed · $twoHanded'),
            ),
          ],
        ),
      );
      if (!mounted || formula == null) return;
    }
    final baseExpression = DiceExpression.tryParse(formula ?? '');
    if (baseExpression == null) return;
    if (repeatingEffect && characterState.concentrationSpellId != action.id) {
      return;
    }
    if (castingSpell &&
        action is Spell &&
        !canSpendSpellAction(action, fromScroll: scrollName != null)) {
      return;
    }
    final critical =
        !castingSpell &&
        !repeatingEffect &&
        pendingCriticalActionKey == action.actionKey;
    final vitalityFromAttack =
        !castingSpell && pendingClericVitalitySpellId == action.id;
    if (!repeatingEffect && pendingClericVitalitySpellId != null) {
      pendingClericVitalitySpellId = null;
      publishSession();
    }
    if (castingSpell && action is Spell) {
      if (scrollName != null && !spendInventoryItem(scrollName)) return;
      if (useFreeCast && !spendFreeCast(action)) return;
      if (chosenSlotId != null && !spendSpellSlot(chosenSlotId)) return;
      trackSpellAction(action);
      pendingAttackSlot = null;
      pendingCriticalActionKey = null;
      if (action.concentration) {
        startSpellConcentration(
          action,
          slotLevel: slotLevel,
          fromScroll: scrollName != null,
        );
      }
      if (noInitialTarget) {
        recordSessionEvent(
          SessionEventType.combat,
          '${action.name} cast',
          detail: 'No creature was in the area when the spell appeared.',
        );
        return;
      }
    } else if (!repeatingEffect &&
        slotLevel != null &&
        characterState.concentrationSpellId == action.id &&
        action is Spell) {
      updateCharacterState(
        characterState.copyWith(concentrationSlotLevel: slotLevel),
      );
    }
    if (useAttackSlot) pendingAttackSlot = null;
    if (critical) pendingCriticalActionKey = null;
    if (strokeOfLuckAttackKey == action.actionKey) {
      strokeOfLuckAttackKey = null;
      strokeOfLuckRoll = null;
    }
    if (action is Spell) damageType = effectiveSpellDamageType(action);
    if (noDamage) {
      addRollNotice(
        title: repeatingEffect
            ? '${action.name} Repeat Effect'
            : '${action.name} Damage',
        calculation: protectedTarget
            ? 'Careful Spell · Protected target · No damage'
            : 'Successful save · No damage',
        total: 0,
        tone: RollNoticeTone.damage,
        detail: damageType == null ? null : '$damageType damage',
      );
      return;
    }
    var expression = critical
        ? baseExpression.withCriticalHitDice()
        : baseExpression;
    final iceStorm = action is Spell && action.isIceStorm;
    final affinityBonus = action is Spell
        ? await confirmElementalAffinityBonus(
            action,
            iceStorm ? 'cold' : damageType,
          )
        : 0;
    if (!mounted) return;
    if (!iceStorm && affinityBonus != 0) {
      expression = expression.withModifierBonus(affinityBonus);
    }
    String savageDetails = '';
    DamageRoll roll;
    if (action is Weapon) {
      final result = await rollSavageAttackerDamage(action, expression);
      if (!mounted || result == null) {
        if (critical) pendingCriticalActionKey = action.actionKey;
        return;
      }
      (roll, savageDetails) = result;
    } else {
      roll = expression.roll(action.name, diceRoller);
    }
    if (action is Spell && !iceStorm) {
      roll = await maybeEmpowerSpellDamage(action, roll);
      if (!mounted) return;
    }
    if (iceStorm) {
      final cold = const DiceExpression(
        diceCount: 4,
        dieSides: 6,
      ).withModifierBonus(affinityBonus).roll('Ice Storm cold', diceRoller);
      final bludgeoningDamage = halfDamage ? roll.total ~/ 2 : roll.total;
      final coldTotal = cold.total.clamp(0, 999999);
      final coldDamage = halfDamage ? coldTotal ~/ 2 : coldTotal;
      if (bludgeoningDamage + coldDamage > 0) {
        endSelfInvisibility('You dealt damage.');
      }
      addRollNotice(
        title: 'Ice Storm Damage',
        calculation: '$bludgeoningDamage bludgeoning + $coldDamage cold',
        total: bludgeoningDamage + coldDamage,
        detail:
            'Apply each damage type’s resistance separately. Hail creates Difficult Terrain until the end of your next turn.',
        tone: RollNoticeTone.damage,
      );
      return;
    }
    final adjustedTotal = action is Spell && affinityBonus != 0
        ? roll.total.clamp(0, 999999)
        : roll.total;
    final total = halfDamage
        ? (adjustedTotal < 0 ? 0 : adjustedTotal ~/ 2)
        : adjustedTotal;
    if (total > 0) endSelfInvisibility('You dealt damage.');
    final dice = roll.dice.join(' + ');
    final modifier = expression.modifier;
    final modifierText = modifier == 0
        ? ''
        : modifier > 0
        ? ' + $modifier'
        : ' - ${modifier.abs()}';
    addRollNotice(
      title: repeatingEffect
          ? '${action.name} Repeat Effect'
          : critical
          ? '${action.name} Critical Damage'
          : '${action.name} Damage',
      calculation:
          '${expression.notation}: $dice$modifierText = ${roll.total}$savageDetails'
          '${adjustedTotal != roll.total ? ' → $adjustedTotal minimum damage' : ''}'
          '${halfDamage ? ' → $total after save' : ''}',
      total: total,
      detail:
          '${damageType == null ? 'Damage' : '$damageType damage'}'
          '${pushedByThunderwave ? ' · Push this failed-save target 10 ft. away.' : ''}',
      tone: RollNoticeTone.damage,
    );
    if (action is Spell &&
        !repeatingEffect &&
        scrollName == null &&
        (castingSpell || vitalityFromAttack) &&
        total > 0) {
      await offerClericCantripVitality(action);
    }
    if (action is Weapon && action.isMelee) {
      rollRadiantStrikes(critical: critical);
    }
    if (action is Weapon) {
      await resolveSneakAttack(action, critical: critical);
      await resolveColossusSlayer(critical: critical, damageType: damageType);
      await resolveFrenzy(
        usesStrength: action.usesStrength,
        critical: critical,
        damageType: damageType,
      );
    }
  }

  Future<void> offerClericCantripVitality(Spell spell) async {
    final amount = character.clericCantripVitalityFor(spell);
    if (amount <= 0 || !characterState.canConcentrate) return;
    final self = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Improved Potent Spellcasting · Vitality'),
        content: Text(
          'Confirm this casting of ${spell.name} actually dealt damage to a creature. '
          'You may grant $amount temporary HP to yourself or one other creature within 60 feet. '
          'Temporary HP do not add together; keep the higher amount. Skip if damage was prevented or the trigger is ineligible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Another creature'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yourself'),
          ),
        ],
      ),
    );
    if (!mounted ||
        self == null ||
        !characterState.canConcentrate ||
        character.clericCantripVitalityFor(spell) != amount) {
      return;
    }
    final before = characterState.temporaryHp;
    if (self && amount > before) {
      updateCharacterState(characterState.copyWith(temporaryHp: amount));
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Improved Potent Spellcasting · $amount temporary HP',
      detail: self
          ? '${spell.name} damaged a confirmed creature. Your temporary HP: $before → ${characterState.temporaryHp}; higher existing temporary HP are retained. HP and concentration are unchanged.'
          : '${spell.name} damaged a confirmed creature. Grant $amount temporary HP to the confirmed creature within 60 feet at the table; do not stack with its existing temporary HP. Your state is unchanged.',
    );
  }

  Future<void> rollDeathSave() async {
    if (!characterState.canRollDeathSave) return;
    final defyDeath = character.championLevel >= 18;
    final survivor = character.levelInClass('Monk') >= 14;
    int result(CheckRoll roll) => defyDeath && roll.naturalRoll >= 18
        ? 20
        : roll.naturalRoll == 1 || roll.naturalRoll == 20
        ? roll.naturalRoll
        : roll.total >= 10
        ? 10
        : 2;
    final originalMode = prospectiveD20Mode(
      hasAdvantage: defyDeath,
      useSelectedMode: false,
    );
    var roll = rollCheck(
      'Death Save',
      survivor ? character.proficiencyBonus : 0,
      useSelectedMode: false,
      hasAdvantage: defyDeath,
      criticalThreshold: defyDeath ? 18 : 20,
      describe: (roll) {
        final updated = characterState.applyDeathSave(result(roll));
        return switch (result(roll)) {
          20 => 'Natural ${roll.naturalRoll} · Recovered 1 HP',
          1 when updated.deathSaveFailures == 3 => 'Natural 1 · Dead',
          1 => 'Natural 1 · Two failures',
          _ when updated.deathSaveFailures == 3 => 'Dead',
          _ when updated.deathSaveSuccesses == 3 => 'Stable',
          >= 10 => 'Success · ${updated.deathSaveSuccesses} of 3',
          _ => 'Failure · ${updated.deathSaveFailures} of 3',
        };
      },
    );
    if (result(roll) < 10) {
      roll = await rerollWithDisciplinedSurvivor(
        roll,
        originalMode,
        knownFailure: true,
      );
    }
    if (!mounted || !characterState.canRollDeathSave) return;
    if (result(roll) < 10 && !roll.isNaturalOne) {
      roll = await boostFailedSaveWithDarkLuck(roll, dc: 10);
    }
    if (!mounted || !characterState.canRollDeathSave) return;
    updateCharacterState(characterState.applyDeathSave(result(roll)));
  }

  Future<CheckRoll> rerollWithDisciplinedSurvivor(
    CheckRoll original,
    D20Mode mode, {
    bool knownFailure = false,
    bool tableResolvedSave = false,
  }) async {
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    if (character.levelInClass('Monk') < 14 ||
        focus == null ||
        remainingUses(focus) < 1) {
      return original;
    }
    final reroll = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disciplined Survivor'),
        content: Text(
          '${original.label} total ${original.total}. ${knownFailure ? 'The save failed.' : 'Confirm that this save failed before rerolling.'} Spend 1 Focus Point to reroll and use the new result, even if lower.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Result'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend 1 Focus · Reroll Failed Save'),
          ),
        ],
      ),
    );
    if (!mounted || reroll != true || remainingUses(focus) < 1) return original;
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          focus.id: remainingUses(focus) - 1,
        },
      ),
    );
    return rollCheck(
      '${original.label} · Disciplined Survivor',
      original.modifier,
      applyExhaustion: false,
      modeOverride: mode,
      allowLucky: false,
      minimumTotal: original.minimumTotal,
      darkLuckEligible: tableResolvedSave,
    );
  }

  Future<DamageRoll> maybeEmpowerSpellDamage(
    Spell spell,
    DamageRoll roll,
  ) async {
    bool available() {
      final points = resourceWithId(sorceryPointsResourceId);
      return character.knowsMetamagic(Metamagic.empowered) &&
          points != null &&
          canPayMetamagic(Metamagic.empowered) &&
          characterState.canConcentrate &&
          roll.dice.isNotEmpty &&
          IncomingDamageType.values.any(
            (type) =>
                type != IncomingDamageType.other &&
                type.label.toLowerCase() ==
                    spell.damageType?.trim().toLowerCase(),
          );
    }

    if (!available()) return roll;
    final maximum = character
        .abilityModifierFor(Ability.charisma)
        .clamp(1, roll.dice.length);
    final selected = await showDialog<Set<int>>(
      context: context,
      builder: (context) => EmpoweredSpellDialog(
        roll: roll,
        maximum: maximum,
        pointCost: metamagicPointCost(Metamagic.empowered),
      ),
    );
    final cost = metamagicPointCost(Metamagic.empowered);
    if (!mounted ||
        selected == null ||
        selected.isEmpty ||
        selected.length > maximum ||
        selected.any((i) => i < 0 || i >= roll.dice.length) ||
        !available() ||
        !spendMetamagic(Metamagic.empowered)) {
      return roll;
    }
    final dice = [
      for (var i = 0; i < roll.dice.length; i++)
        selected.contains(i)
            ? diceRoller.rollDie(roll.expression.dieSides)
            : roll.dice[i],
    ];
    recordSessionEvent(
      SessionEventType.roll,
      'Empowered Spell · ${spell.name}',
      detail:
          '$cost Sorcery Points spent. ${roll.dice.join(', ')} → ${dice.join(', ')}. New results retained; modifiers unchanged.',
    );
    return DamageRoll(
      label: roll.label,
      expression: roll.expression,
      dice: dice,
    );
  }

  CharacterResource? get luckPool => resourceWithId('${originGrantPrefix}luck');
  bool get canUseLucky =>
      character.origin?.hasFeat('lucky') == true &&
      luckPool != null &&
      remainingUses(luckPool!) > 0 &&
      characterState.exhaustionLevel < 6 &&
      characterState.deathSaveFailures < 3;

  D20Mode prospectiveD20Mode({
    bool hasAdvantage = false,
    bool hasDisadvantage = false,
    bool useSelectedMode = true,
    bool includeLucky = true,
  }) {
    final selected = useSelectedMode ? nextRollMode : D20Mode.normal;
    final advantage =
        hasAdvantage ||
        selected == D20Mode.advantage ||
        (includeLucky && luckyAdvantageArmed && canUseLucky);
    final disadvantage = hasDisadvantage || selected == D20Mode.disadvantage;
    if (advantage == disadvantage) return D20Mode.normal;
    return advantage ? D20Mode.advantage : D20Mode.disadvantage;
  }

  Future<void> showLucky() async {
    final pool = luckPool;
    if (pool == null || character.origin?.hasFeat('lucky') != true) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Lucky · ${remainingUses(pool)} Luck Points'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Arm Lucky for your next tracked D20 Test. A point is spent only if it adds Advantage or cancels Disadvantage; Advantage never stacks. Reloads keep the pending choice; resting cancels it. Attacks against you are resolved at the table.',
            ),
          ),
          SimpleDialogOption(
            onPressed: !luckyAdvantageArmed && canUseLucky
                ? () => Navigator.pop(context, 'arm')
                : null,
            child: const Text('Arm next D20 Test'),
          ),
          if (luckyAdvantageArmed)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'cancel'),
              child: const Text('Cancel pending Lucky'),
            ),
          SimpleDialogOption(
            onPressed: canUseLucky
                ? () => Navigator.pop(context, 'defend')
                : null,
            child: const Text('Disadvantage on an attack against me'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'cancel' || choice == 'arm' && canUseLucky) {
      setState(() => luckyAdvantageArmed = choice == 'arm');
      publishSession();
      recordSessionEvent(
        SessionEventType.combat,
        choice == 'arm' ? 'Lucky armed' : 'Pending Lucky cancelled',
        detail: 'No Luck Point spent.',
      );
      return;
    }
    if (choice != 'defend' || !canUseLucky) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lucky · Incoming attack'),
        content: const Text(
          'Confirm a creature is making an attack roll against you. Spend one Luck Point to impose Disadvantage. Apply the normal Advantage/Disadvantage cancellation rules and resolve the roll at the table. No Action, Bonus Action or Reaction is required.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Attack confirmed · Spend 1 Luck Point'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUseLucky) return;
    final left = remainingUses(pool) - 1;
    if (left == 0) luckyAdvantageArmed = false;
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {...characterState.resourceValues, pool.id: left},
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Lucky · Attack Disadvantage',
      detail:
          'One Luck Point spent; $left remaining. Apply Disadvantage to the confirmed incoming attack at the table. Action, Bonus Action and Reaction unchanged.',
    );
  }

  CheckRoll rollCheck(
    String label,
    int modifier, {
    bool applyExhaustion = true,
    bool useSelectedMode = true,
    bool allowLucky = true,
    Ability? checkAbility,
    int? minimumTotal,
    bool peerlessEligible = false,
    bool darkLuckEligible = false,
    bool attackRoll = false,
    bool strengthAttack = false,
    bool reactionAttack = false,
    bool hasAdvantage = false,
    D20Mode? modeOverride,
    int criticalThreshold = 20,
    int? minimumRoll,
    String? minimumRollReason,
    String Function(CheckRoll)? describe,
    void Function(D20Mode, List<int>)? onD20Rolled,
  }) {
    strokeOfLuckAttackKey = null;
    strokeOfLuckRoll = null;
    final exhaustionPenalty = applyExhaustion
        ? characterState.exhaustionPenalty
        : 0;
    modifier -= exhaustionPenalty;
    final preciseTarget = attackRoll && preciseHunterArmed
        ? pendingPreciseHunterTarget
        : null;
    pendingPreciseHunterTarget = null;
    final bloodiedFury =
        attackRoll &&
        activeWildShape?.bloodiedFury == true &&
        characterState.canConcentrate &&
        characterState.currentHp * 2 <= characterState.maxHp;
    final prone = attackRoll && currentMode == CharacterMode.combat
        ? proneTargetAttack
        : null;
    if (prone != null) proneTargetAttack = null;
    final faerieFireActive =
        activeConcentrationSpell?.isFaerieFire == true &&
        characterState.canConcentrate;
    final litTarget =
        attackRoll &&
            currentMode == CharacterMode.combat &&
            (armedLitTarget == shiningSmiteTarget ||
                (faerieFireActive &&
                    characterState.concentrationAffectedTargets.contains(
                      armedLitTarget,
                    )))
        ? armedLitTarget
        : null;
    if (attackRoll) armedLitTarget = null;
    final confirmedAttackTarget =
        attackRoll && currentMode == CharacterMode.combat
        ? preciseTarget ??
              prone?.target ??
              litTarget ??
              armedVexTarget ??
              (canStudyAttacks ? armedStudiedAttackTarget : null)
        : null;
    final vexTarget = matchingAttackTarget(vexTargets, confirmedAttackTarget);
    final studiedTarget = canStudyAttacks
        ? matchingAttackTarget(studiedAttackTargets, confirmedAttackTarget)
        : null;
    final proneApplies =
        prone != null &&
        prone.target.toLowerCase() == confirmedAttackTarget?.toLowerCase() &&
        targetMasteryEffects[prone.target]?.contains(WeaponMastery.topple) ==
            true;
    final proneDisadvantage = proneApplies && !prone.withinFiveFeet;
    final shiningApplies =
        confirmedAttackTarget != null &&
        confirmedAttackTarget.toLowerCase() ==
            shiningSmiteTarget?.toLowerCase();
    final faerieFireApplies =
        faerieFireActive &&
        litTarget != null &&
        litTarget.toLowerCase() == confirmedAttackTarget?.toLowerCase();
    if (vexTarget != null) {
      vexTargets.remove(vexTarget);
      if (armedVexTarget == vexTarget) armedVexTarget = null;
    }
    if (studiedTarget != null) {
      studiedAttackTargets.remove(studiedTarget);
      if (armedStudiedAttackTarget == studiedTarget) {
        armedStudiedAttackTarget = null;
      }
    }
    hasAdvantage =
        hasAdvantage ||
        preciseTarget != null ||
        vexTarget != null ||
        studiedTarget != null ||
        (proneApplies && prone.withinFiveFeet) ||
        shiningApplies ||
        faerieFireApplies ||
        bloodiedFury;
    pendingClericVitalitySpellId = null;
    tacticalMindCheck = null;
    peerlessSkillRoll = null;
    darkLuckRoll = null;
    if (attackRoll) {
      recordAttackForReckless(asReaction: reactionAttack);
      hasAdvantage =
          hasAdvantage ||
          (strengthAttack &&
              currentMode == CharacterMode.combat &&
              character.levelInClass('Barbarian') >= 2 &&
              characterState.activeConditions.contains(
                recklessAttackCondition,
              ));
    }
    final selectedMode = useSelectedMode ? nextRollMode : D20Mode.normal;
    final baseMode = prospectiveD20Mode(
      hasAdvantage: hasAdvantage,
      hasDisadvantage: proneDisadvantage,
      useSelectedMode: useSelectedMode,
      includeLucky: false,
    );
    final mode =
        modeOverride ??
        prospectiveD20Mode(
          hasAdvantage: hasAdvantage,
          hasDisadvantage: proneDisadvantage,
          useSelectedMode: useSelectedMode,
          includeLucky: allowLucky,
        );
    final luckyAttempt = allowLucky && luckyAdvantageArmed;
    final luckySpent =
        luckyAttempt && canUseLucky && modeOverride == null && mode != baseMode;
    if (luckyAttempt) {
      luckyAdvantageArmed = false;
      if (luckySpent) {
        final pool = luckPool!;
        updateCharacterState(
          characterState.copyWith(
            resourceValues: {
              ...characterState.resourceValues,
              pool.id: remainingUses(pool) - 1,
            },
          ),
        );
      } else {
        publishSession();
      }
    }
    if (selectedMode != D20Mode.normal) {
      setState(() => nextRollMode = D20Mode.normal);
    }
    final first = diceRoller.rollD20();
    final second = mode == D20Mode.normal ? null : diceRoller.rollD20();
    onD20Rolled?.call(mode, [first, ?second]);
    if (attackRoll) endSelfInvisibility('You made an attack roll.');
    final roll = CheckRoll(
      label: label,
      naturalRoll: mode.select(first, second),
      modifier: modifier,
      minimumRoll: minimumRoll,
      minimumTotal:
          minimumTotal ??
          (checkAbility == Ability.strength &&
                  character.levelInClass('Barbarian') >= 18
              ? characterForPhysicalChecks.scoreFor(Ability.strength)
              : null),
    );
    final minimumApplied = roll.effectiveRoll != roll.naturalRoll;
    if (darkLuckEligible && hasDarkOnesOwnLuck) darkLuckRoll = roll;
    if (character.levelInClass('Rogue') >= 20 &&
        (attackRoll || peerlessEligible || darkLuckEligible) &&
        describe == null &&
        !roll.isNaturalTwenty) {
      strokeOfLuckRoll = roll;
    }
    final totalMinimumApplied = roll.total != roll.unadjustedTotal;
    if (hasPeerlessSkill &&
        peerlessEligible &&
        (!attackRoll ||
            (!roll.isNaturalOne && roll.naturalRoll < criticalThreshold))) {
      peerlessSkillRoll = roll;
    }
    final critical = roll.naturalRoll >= criticalThreshold;
    pendingStudiedAttack = attackRoll && !critical && canStudyAttacks
        ? roll
        : null;
    final operator = modifier >= 0 ? '+' : '-';
    addRollNotice(
      title: label,
      calculation: [
        if (preciseTarget != null) 'Precise Hunter · $preciseTarget ·',
        if (vexTarget != null) 'Vex · $vexTarget ·',
        if (studiedTarget != null) 'Studied Attacks · $studiedTarget ·',
        if (bloodiedFury) 'Bloodied Fury ·',
        if (proneApplies) 'Prone: ${prone.target} ·',
        if (shiningApplies) 'Shining Smite: $confirmedAttackTarget ·',
        if (faerieFireApplies) 'Faerie Fire: $confirmedAttackTarget ·',
        if (exhaustionPenalty > 0) 'Exhaustion −$exhaustionPenalty ·',
        if (luckyAttempt)
          luckySpent
              ? 'Lucky · 1 Luck Point spent ·'
              : 'Lucky · no point spent ·',
        if (second != null) '${mode.label}: $first, $second →',
        'd20 ${roll.naturalRoll}${minimumApplied ? ' → ${roll.effectiveRoll}' : ''} $operator ${modifier.abs()} = ${roll.unadjustedTotal}${totalMinimumApplied ? ' → ${roll.total}' : ''}',
      ].join(' '),
      total: roll.total,
      detail: totalMinimumApplied
          ? 'Indomitable Might: use Strength score ${roll.minimumTotal}'
                '${minimumApplied ? ' · ${minimumRollReason ?? 'Minimum roll'}: use ${roll.effectiveRoll}' : ''}'
                '${describe == null ? '' : ' · ${describe(roll)}'}'
          : minimumApplied
          ? '${minimumRollReason ?? 'Minimum roll'}: use ${roll.effectiveRoll}'
                '${describe == null ? '' : ' · ${describe(roll)}'}'
          : describe?.call(roll) ??
                (critical
                    ? roll.isNaturalTwenty
                          ? 'Natural 20'
                          : 'Critical hit · Natural ${roll.naturalRoll}'
                    : roll.isNaturalOne
                    ? 'Natural 1'
                    : null),
      tone: critical
          ? RollNoticeTone.criticalSuccess
          : roll.isNaturalOne && !minimumApplied && !totalMinimumApplied
          ? RollNoticeTone.criticalFailure
          : RollNoticeTone.normal,
    );
    return roll;
  }

  void addRollNotice({
    required String title,
    required String calculation,
    required int total,
    required RollNoticeTone tone,
    String? detail,
    bool fixedEffect = false,
  }) {
    unawaited(
      RollFeedback.play(
        tone,
        sounds: widget.rollSoundsEnabled,
        haptics: widget.rollHapticsEnabled,
        fixedEffect: fixedEffect,
      ),
    );
    final notice = RollNotice(
      id: nextRollNoticeId++,
      title: title,
      calculation: calculation,
      total: total,
      detail: detail,
      tone: tone,
    );
    setState(() {
      rollNotices.insert(0, notice);
      if (rollNotices.length > 5) {
        final removed = rollNotices.removeLast();
        for (final timer in rollNoticeTimers.remove(removed.id) ?? <Timer>[]) {
          timer.cancel();
        }
      }
    });
    recordSessionEvent(
      SessionEventType.roll,
      '$title: $total',
      detail: detail == null ? calculation : '$calculation | $detail',
    );

    rollNoticeTimers[notice.id] = [
      Timer(const Duration(seconds: 4), () {
        if (!mounted) return;
        final index = rollNotices.indexWhere((item) => item.id == notice.id);
        if (index == -1) return;
        setState(() {
          rollNotices[index] = rollNotices[index].copyWith(visible: false);
        });
      }),
      Timer(const Duration(seconds: 5), () {
        if (!mounted) return;
        setState(() {
          rollNotices.removeWhere((item) => item.id == notice.id);
        });
        rollNoticeTimers.remove(notice.id);
      }),
    ];
  }

  void togglePinnedAction(CharacterAction action) {
    final pinnedActionKeys = {...characterState.pinnedActionKeys};
    final wasPinned = pinnedActionKeys.remove(action.actionKey);

    if (!wasPinned) {
      pinnedActionKeys.add(action.actionKey);
    }

    updateCharacterState(
      characterState.copyWith(pinnedActionKeys: pinnedActionKeys),
    );
    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasPinned
              ? '${action.name} unpinned from Combat'
              : '${action.name} pinned to Combat',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> adjustResource(CharacterResource resource) async {
    final currentValue =
        characterState.resourceValues[resource.id] ?? resource.initialValue;
    final adjustment = await showDialog<ResourceAdjustment>(
      context: context,
      builder: (context) => ResourceAdjustDialog(
        resource: resource,
        currentValue: currentValue,
        canConvertSlot: canRefillWithSlot(resource),
        canCreateWildResurgenceSlot: canCreateWildResurgenceSlot(resource),
        canUseTacticalMind:
            resource.id == secondWindResourceId &&
            character.levelInClass('Fighter') >= 2 &&
            tacticalMindCheck != null &&
            currentValue > 0,
      ),
    );

    if (!mounted || adjustment == null) {
      return;
    }
    if (adjustment == ResourceAdjustment.tacticalMind) {
      await useTacticalMind(resource);
      return;
    }
    if (adjustment == ResourceAdjustment.createWildResurgenceSlot) {
      if (!canCreateWildResurgenceSlot(resource)) return;
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            resource.id: remainingUses(resource) - 1,
            wildResurgenceSlot.id: 1,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.resource,
        'Wild Resurgence · Level 1 spell slot created',
      );
      return;
    }
    if (adjustment == ResourceAdjustment.convertSlot) {
      final wildResurgence = resource.id == wildShapeResourceId;
      final slot = await chooseAvailableSlot(
        1,
        wildResurgence ? 'Wild Resurgence' : 'Font of Inspiration',
      );
      if (!mounted || slot == null || !canRefillWithSlot(resource)) {
        return;
      }
      final pool = castingResources
          .where((entry) => entry.id == slot.$2)
          .firstOrNull;
      if (pool == null || remainingUses(pool) <= 0) return;
      if (wildResurgence && currentMode == CharacterMode.combat) {
        wildResurgenceUsedThisTurn = true;
      }
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            pool.id: remainingUses(pool) - 1,
            resource.id: remainingUses(resource) + 1,
          },
        ),
      );
      return;
    }

    final updatedValue = switch (adjustment) {
      ResourceAdjustment.spend => currentValue > 0 ? currentValue - 1 : 0,
      ResourceAdjustment.restore =>
        currentValue < resource.maximum ? currentValue + 1 : resource.maximum,
      ResourceAdjustment.refill => resource.maximum,
      ResourceAdjustment.convertSlot => currentValue,
      ResourceAdjustment.tacticalMind => currentValue,
      ResourceAdjustment.createWildResurgenceSlot => currentValue,
    };
    final resourceValues = {...characterState.resourceValues};
    resourceValues[resource.id] = updatedValue;

    updateCharacterState(
      characterState.copyWith(resourceValues: resourceValues),
    );
    HapticFeedback.selectionClick();
  }

  bool canRefillWithSlot(CharacterResource resource) => switch (resource.id) {
    bardicInspirationResourceId =>
      character.levelInClass('Bard') >= 5 &&
          remainingUses(resource) < resource.maximum,
    wildShapeResourceId =>
      character.levelInClass('Druid') >= 5 &&
          remainingUses(resource) == 0 &&
          !wildResurgenceUsedThisTurn,
    _ => false,
  };

  bool canCreateWildResurgenceSlot(CharacterResource resource) =>
      resource.id == wildShapeResourceId &&
      character.levelInClass('Druid') >= 5 &&
      remainingUses(resource) > 0 &&
      !characterState.resourceValues.containsKey(wildResurgenceSlot.id);

  Future<void> useTacticalMind(CharacterResource resource) async {
    final check = tacticalMindCheck;
    if (check == null || !characterState.canConcentrate) return;
    final dc = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        title: '${check.label} ${check.total} · Enter the failed check DC',
        initialValue: check.total >= 0 ? check.total + 1 : 1,
      ),
    );
    if (!mounted ||
        dc == null ||
        dc <= check.total ||
        !identical(check, tacticalMindCheck) ||
        remainingUses(resource) <= 0) {
      return;
    }
    tacticalMindCheck = null;
    final bonus = diceRoller.rollDie(10);
    peerlessSkillRoll = null;
    darkLuckRoll = null;
    final total = check.total + bonus;
    final success = total >= dc;
    if (success) spendCastResource(resource.id);
    addRollNotice(
      title: 'Tactical Mind · ${check.label}',
      calculation: '${check.total} + d10 $bonus = $total',
      total: total,
      detail: success ? 'DC $dc · Success' : 'DC $dc · Failed, use retained',
      tone: RollNoticeTone.normal,
    );
  }

  Future<void> useWholenessOfBody(CharacterResource resource) async {
    bool canUse() =>
        mounted &&
        character.levelInClass('Monk') >= 6 &&
        character.subclasses['Monk'] == 'Warrior of the Open Hand' &&
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canUse()) return;
    final wisdom = character.abilityModifierFor(Ability.wisdom);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wholeness of Body'),
        content: Text(
          'Use one Wholeness of Body and ${currentMode == CharacterMode.combat ? 'your Bonus Action' : 'a Bonus Action'} to heal 1d${character.martialArtsDieSides} + $wisdom Wisdom (minimum 1 HP). Uses recover on a Long Rest. Focus Points are not spent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use Wholeness · Heal yourself'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    final die = diceRoller.rollDie(character.martialArtsDieSides);
    final healing = (die + wisdom).clamp(1, 999999);
    final hp = (characterState.currentHp + healing).clamp(
      0,
      characterState.maxHp,
    );
    final gained = hp - characterState.currentHp;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        currentHp: hp,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Wholeness of Body',
      detail:
          '1d${character.martialArtsDieSides} ($die) + $wisdom Wisdom = $healing healing · $gained HP recovered. One use spent.',
    );
  }

  bool get canUseStoneEndurance {
    final pool = resourceWithId('${originGrantPrefix}giant-ancestry');
    return character.origin?.speciesId == 'goliath' &&
        character.origin?.lineage == 'Stone' &&
        pool != null &&
        remainingUses(pool) > 0 &&
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.reaction));
  }

  Future<void> useGiantAncestry() async {
    final pool = resourceWithId('${originGrantPrefix}giant-ancestry');
    final lineage = character.origin?.lineage;
    final name = giantAncestryNames[lineage];
    if (character.origin?.speciesId != 'goliath' ||
        pool == null ||
        name == null) {
      return;
    }
    final guidance = giantAncestryGuidance[lineage]!;
    final cost = lineage == 'Cloud'
        ? CombatActionCost.bonusAction
        : lineage == 'Storm'
        ? CombatActionCost.reaction
        : null;
    bool eligible() =>
        mounted &&
        remainingUses(pool) > 0 &&
        characterState.canConcentrate &&
        (cost == null ||
            currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(cost));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name),
        scrollable: true,
        content: Text(
          '$guidance\n\nUses recover on Long Rest. Confirm this specific trigger before spending a use.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (lineage != 'Stone')
            FilledButton(
              onPressed: eligible() ? () => Navigator.pop(context, true) : null,
              child: const Text('Confirm trigger · Use ancestry'),
            ),
        ],
      ),
    );
    if (!mounted || confirmed != true || lineage == 'Stone' || !eligible()) {
      return;
    }
    if (cost != null && currentMode == CharacterMode.combat) {
      usedCombatActions.add(cost);
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          pool.id: remainingUses(pool) - 1,
        },
      ),
    );
    final sides = switch (lineage) {
      'Fire' => 10,
      'Frost' => 6,
      'Storm' => 8,
      _ => null,
    };
    final die = sides == null ? null : diceRoller.rollDie(sides);
    final type = lineage == 'Fire'
        ? 'Fire'
        : lineage == 'Frost'
        ? 'Cold'
        : 'Thunder';
    recordSessionEvent(
      SessionEventType.combat,
      name,
      detail:
          'One ancestry use spent${cost == null ? '; no additional action' : '; ${cost.label} used'}. '
          '${die == null ? '' : '1d$sides ($die) = $die $type damage. '}$guidance',
    );
    if (die != null) {
      addRollNotice(
        title: name,
        calculation: '1d$sides ($die)',
        total: die,
        tone: RollNoticeTone.damage,
        detail: '$type damage · Apply to the confirmed target at the table.',
      );
    }
  }

  Future<void> useDragonbornBreath() async {
    final resource = resourceWithId('${originGrantPrefix}breath');
    final type = dragonbornAncestryDamage[character.origin?.lineage];
    bool canUse() =>
        mounted &&
        character.origin?.speciesId == 'dragonborn' &&
        resource != null &&
        type != null &&
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        activeWildShape == null &&
        (currentMode != CharacterMode.combat || canUseAttackAction);
    if (!canUse()) return;
    final count = dragonbornBreathDice(character.level);
    final dc =
        8 +
        character.proficiencyBonus +
        character.abilityModifierFor(Ability.constitution);
    bool canExtendRage() =>
        currentMode == CharacterMode.combat &&
        characterState.isRaging &&
        !hasPersistentRage;
    final canConfirmEnemy = canExtendRage();
    var enemyForcedToSave = false;
    final shape = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Breath Weapon · Replace one attack'),
        scrollable: true,
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Confirm this is your Attack action on your own turn and choose an area. Spend one Breath Weapon use and replace one attack; Extra Attack retains any remaining attacks. Each creature in the area makes a DC $dc Dexterity save: ${count}d10 $type damage on failure, half (rounded down) on success. Roll damage once for the area. No attack roll, critical dice, ability damage bonus or weapon-hit benefits apply. Resolve target saves, positioning and damage at the table. Uses recover on Long Rest.',
              ),
              if (canConfirmEnemy)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('An enemy must save against this breath'),
                  subtitle: const Text('Extend Rage without a Bonus Action'),
                  value: enemyForcedToSave,
                  onChanged: (value) =>
                      setDialogState(() => enemyForcedToSave = value ?? false),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, '15-foot Cone'),
            child: const Text('Use 15-foot Cone'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, '30-foot Line (5 feet wide)'),
            child: const Text('Use 30-foot Line'),
          ),
        ],
      ),
    );
    if (!mounted || shape == null || !canUse()) return;
    if (currentMode == CharacterMode.combat) spendAttackActionAttack();
    final extendsRage = enemyForcedToSave && canExtendRage();
    updateCharacterState(
      characterState.copyWith(
        conditionTurns: extendsRage
            ? {...characterState.conditionTurns, ragingCondition: 2}
            : null,
        resourceValues: {
          ...characterState.resourceValues,
          resource!.id: remainingUses(resource) - 1,
        },
      ),
    );
    final roll = DiceExpression(
      diceCount: count,
      dieSides: 10,
    ).roll('Breath Weapon', diceRoller);
    recordSessionEvent(
      SessionEventType.combat,
      'Breath Weapon · $shape',
      detail:
          'One attack replaced and one use spent · DC $dc Dexterity save · '
          '${count}d10 (${roll.dice.join(' + ')}) = ${roll.total} $type damage on failure, ${roll.total ~/ 2} on success. '
          '${extendsRage ? 'Rage extended by enemy save. ' : ''}'
          'Apply this area roll and each target save, resistance and immunity at the table.',
    );
    addRollNotice(
      title: 'Breath Weapon · $shape',
      total: roll.total,
      calculation: '${count}d10 (${roll.dice.join(' + ')})',
      tone: RollNoticeTone.damage,
      detail: '$type · DC $dc Dexterity · ${roll.total ~/ 2} on success',
    );
  }

  Future<void> useOriginTimedTrait(OriginTimedTrait trait) async {
    if (!trait.availableTo(character)) return;
    final pool = resourceWithId(trait.resourceId)!;
    final active = characterState.activeConditions.contains(trait.condition);
    final canStart =
        characterState.canConcentrate &&
        remainingUses(pool) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(trait.condition),
        scrollable: true,
        content: Text(
          '${trait.guidance}\n\n'
          '${active ? '${characterState.conditionTurns[trait.condition] ?? 100} six-second turns remaining. Advance minutes for elapsed time outside combat; Next Turn advances one combat turn.' : 'Activation spends one use and a Bonus Action. Duration: 10 minutes (100 six-second turns).'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (active) ...[
            TextButton(
              onPressed: () => Navigator.pop(context, 'time'),
              child: const Text('Advance minutes'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'end'),
              child: Text('End ${trait.condition}'),
            ),
          ] else
            FilledButton(
              onPressed: canStart
                  ? () => Navigator.pop(context, 'start')
                  : null,
              child: Text('Activate ${trait.condition}'),
            ),
        ],
      ),
    );
    if (!mounted || choice == null || !trait.availableTo(character)) return;
    if (choice == 'start') {
      if (!characterState.canConcentrate ||
          remainingUses(pool) < 1 ||
          characterState.activeConditions.contains(trait.condition) ||
          (currentMode == CharacterMode.combat &&
              usedCombatActions.contains(CombatActionCost.bonusAction))) {
        return;
      }
      if (currentMode == CharacterMode.combat) {
        usedCombatActions.add(CombatActionCost.bonusAction);
      }
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {
            ...characterState.activeConditions,
            trait.condition,
          },
          conditionTurns: {
            ...characterState.conditionTurns,
            trait.condition: 100,
          },
          resourceValues: {
            ...characterState.resourceValues,
            pool.id: remainingUses(pool) - 1,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.condition,
        '${trait.condition} activated',
        detail:
            'One use and a Bonus Action spent · 10 minutes. ${trait.guidance}',
      );
      return;
    }
    if (!characterState.activeConditions.contains(trait.condition)) return;
    var remaining = 0;
    var detail = 'Ended early without spending an action or refunding a use.';
    if (choice == 'time') {
      final minutes = await showDialog<int>(
        context: context,
        builder: (_) => StatEditDialog(
          initialValue: 1,
          title: 'Minutes elapsed · ${trait.condition}',
        ),
      );
      if (!mounted ||
          minutes == null ||
          !characterState.activeConditions.contains(trait.condition)) {
        return;
      }
      remaining =
          (characterState.conditionTurns[trait.condition] ?? 100) -
          minutes * 10;
      detail =
          '$minutes minutes elapsed for ${trait.condition}; other effect timers are unchanged.';
    }
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..removeWhere((c) => c == trait.condition && remaining <= 0),
        conditionTurns: {
          ...characterState.conditionTurns,
          if (remaining > 0) trait.condition: remaining,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      '${trait.condition} ${remaining <= 0 ? 'ended' : 'time advanced'}',
      detail: detail,
    );
  }

  Future<void> useAdrenalineRush(CharacterResource resource) async {
    bool canUse() =>
        mounted &&
        character.origin?.speciesId == 'orc' &&
        resource.id == '${originGrantPrefix}adrenaline' &&
        characterState.canConcentrate &&
        character.proficiencyBonus > 0 &&
        remainingUses(resource) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canUse()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adrenaline Rush'),
        scrollable: true,
        content: Text(
          'Spend one use and a Bonus Action to Dash and gain ${character.proficiencyBonus} temporary HP. Keep higher existing temporary HP; pools do not stack. Dash grants extra movement equal to your current Speed for this turn. Resolve actual movement, terrain and any Speed restrictions at the table. Uses recover on a Short or Long Rest.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use Adrenaline Rush'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    final combat = currentMode == CharacterMode.combat;
    final before = characterState.temporaryHp;
    if (combat) usedCombatActions.add(CombatActionCost.bonusAction);
    if (combat) turnMovement = turnMovement.addDash();
    updateCharacterState(
      characterState.copyWith(
        temporaryHp: before > character.proficiencyBonus
            ? before
            : character.proficiencyBonus,
        activeConditions: {
          ...characterState.activeConditions,
          if (combat) dashingCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          if (combat) dashingCondition: 1,
        },
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Adrenaline Rush',
      detail:
          'One use and a Bonus Action spent · Dash this turn, movement equal to current Speed resolved at the table · '
          'Temporary HP $before → ${characterState.temporaryHp}; no stacking.',
    );
  }

  Future<void> useNaturesVeil() async {
    final pool = resourceWithId(naturesVeilResourceId);
    if (pool == null || character.levelInClass('Ranger') < 14) return;
    bool active() =>
        characterState.activeConditions.contains(naturesVeilCondition);
    bool canStart() =>
        characterState.canConcentrate &&
        remainingUses(pool) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nature’s Veil'),
        scrollable: true,
        content: Text(
          active()
              ? 'Invisible until the end of your next turn. ${characterState.conditionTurns[naturesVeilCondition] == 2 ? 'Your next turn has not started.' : 'Your next turn has started; end the veil when that turn ends.'} Next Turn advances the tracker, and a confirmed different creature’s turn after your next turn ends it. Outside combat, end the effect when its brief duration passes. Ending spends no action and refunds no use. Other sources of invisibility remain independent.'
              : 'Spend one use and a Bonus Action to become Invisible until the end of your next turn. No spell slot or Concentration is required, and attacking does not end the effect. Confirm what each target can see and select any attack Advantage or incoming Disadvantage at the table. Uses recover on Long Rest.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (active())
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('End Nature’s Veil'),
            ),
          if (!active())
            FilledButton(
              onPressed: canStart() ? () => Navigator.pop(context, true) : null,
              child: const Text('Activate Nature’s Veil'),
            ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (!choice) {
      if (!active()) return;
      updateCharacterState(characterState.endNaturesVeil());
      recordSessionEvent(
        SessionEventType.condition,
        'Nature’s Veil ended',
        detail: 'No action spent or use refunded.',
      );
    } else {
      if (active() || !canStart()) return;
      if (currentMode == CharacterMode.combat) {
        usedCombatActions.add(CombatActionCost.bonusAction);
      }
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {
            ...characterState.activeConditions,
            naturesVeilCondition,
          },
          conditionTurns: {
            ...characterState.conditionTurns,
            naturesVeilCondition: 2,
          },
          resourceValues: {
            ...characterState.resourceValues,
            pool.id: remainingUses(pool) - 1,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.condition,
        'Nature’s Veil activated',
        detail:
            'One use and a Bonus Action spent. Invisible until the end of your next turn; target sight and roll modes remain table-confirmed.',
      );
    }
  }

  Future<void> useTireless(CharacterResource resource) async {
    bool canUse() =>
        mounted &&
        character.levelInClass('Ranger') >= 10 &&
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
    if (!canUse()) return;
    final wisdom = character.abilityModifierFor(Ability.wisdom);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tireless · Temporary HP'),
        scrollable: true,
        content: Text(
          'Spend one Tireless use and a Magic action to roll 1d8 + $wisdom Wisdom temporary HP (minimum 1). Keep a higher existing temporary HP pool; these do not stack. Uses recover on Long Rest. This is a class feature, not a spell; it spends no spell slot and does not replace Concentration. Action Surge cannot supply a Magic action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use Tireless · Roll temporary HP'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    final die = diceRoller.rollDie(8);
    final grant = (die + wisdom).clamp(1, 999999);
    final previous = characterState.temporaryHp;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.action);
    }
    updateCharacterState(
      characterState.copyWith(
        temporaryHp: grant > previous ? grant : previous,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.health,
      'Tireless',
      detail:
          'One use and a Magic action spent. 1d8 ($die) + $wisdom Wisdom = $grant temporary HP (minimum 1); pool $previous → ${characterState.temporaryHp}. HP and Concentration are unchanged.',
    );
    addRollNotice(
      title: 'Tireless · Temporary HP',
      calculation: '1d8 ($die) + $wisdom Wisdom · minimum 1',
      total: grant,
      tone: RollNoticeTone.normal,
      detail:
          'Temporary HP $previous → ${characterState.temporaryHp}; no stacking.',
    );
  }

  Future<void> spendResource(CharacterResource resource) async {
    if (resource.id == giftOfTheProtectorsId) {
      await manageGiftOfTheProtectors();
      return;
    }
    if (resource.id == boonOfFateResource.id) {
      await useBoonOfFate();
      return;
    }
    if (resource.id == strokeOfLuckResourceId) {
      await useStrokeOfLuck();
      return;
    }
    if (resource.id == paladinChannelDivinityId &&
        characterState.activeConditions.contains(sacredWeaponCondition)) {
      await usePaladinChannelDivinity(resource);
      return;
    }
    if (resource.id == holyNimbusResourceId) {
      await manageHolyNimbus(resource);
      return;
    }
    if (resource.id == naturesVeilResourceId) {
      await useNaturesVeil();
      return;
    }
    if (resource.id == tirelessResourceId) {
      await useTireless(resource);
      return;
    }
    if (resource.id == favoredEnemyResourceId && remainingUses(resource) > 0) {
      final mark = character.spells
          .where((s) => s.id == huntersMarkSpellId)
          .firstOrNull;
      if (mark != null) await castSpell(mark, useFreeCast: true);
      return;
    }
    if (resource.id == '${originGrantPrefix}giant-ancestry' &&
        character.origin?.speciesId == 'goliath') {
      await useGiantAncestry();
      return;
    }
    if (resource.id == '${originGrantPrefix}breath' &&
        character.origin?.speciesId == 'dragonborn') {
      await useDragonbornBreath();
      return;
    }
    final timedTrait = originTimedTraits
        .where((t) => t.resourceId == resource.id && t.availableTo(character))
        .firstOrNull;
    if (timedTrait != null) {
      await useOriginTimedTrait(timedTrait);
      return;
    }
    if (resource.id == '${originGrantPrefix}endurance' &&
        character.origin?.speciesId == 'orc') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Relentless Endurance is offered when tracked damage reduces you to 0 HP without killing you outright. Long press the pool for a manual adjustment.',
          ),
        ),
      );
      return;
    }
    if (resource.id == '${originGrantPrefix}adrenaline' &&
        character.origin?.speciesId == 'orc') {
      await useAdrenalineRush(resource);
      return;
    }
    if (resource.id == '${originGrantPrefix}luck' &&
        character.origin?.hasFeat('lucky') == true) {
      await showLucky();
      return;
    }
    final currentValue =
        characterState.resourceValues[resource.id] ?? resource.initialValue;
    if (currentValue <= 0) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resource.id == divineInterventionResourceId &&
                    characterState.divineInterventionRestsRemaining > 0
                ? 'Divine Intervention requires ${characterState.divineInterventionRestsRemaining} more Long Rests after Wish.'
                : 'No ${resource.name} remaining',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    final resourceValues = {
      ...characterState.resourceValues,
      resource.id: currentValue - 1,
    };
    if (resource.id == rageResourceId) {
      startRage(resourceValues);
    } else if (resource.id == secondWindResourceId) {
      applySecondWind(resourceValues);
    } else if (resource.id == arcaneRecoveryResourceId) {
      await useArcaneRecovery();
    } else if (resource.id == wholenessOfBodyResourceId) {
      await useWholenessOfBody(resource);
    } else if (resource.id == layOnHandsResourceId) {
      await useLayOnHands(resource);
    } else if (resource.id == divineInterventionResourceId) {
      await useDivineIntervention();
    } else if (resource.id == clericChannelDivinityId &&
        character.levelInClass('Cleric') >= 2) {
      await useClericChannelDivinity(resource);
    } else if (resource.id == paladinChannelDivinityId &&
        character.levelInClass('Paladin') >= 3) {
      await usePaladinChannelDivinity(resource);
    } else if (resource.id == wildShapeResourceId) {
      await useWildShape(resource);
    } else if (resource.id == actionSurgeResourceId) {
      if (currentMode != CharacterMode.combat ||
          !characterState.canConcentrate ||
          character.levelInClass('Fighter') < 2 ||
          actionSurge != null) {
        return;
      }
      actionSurge = ActionSurgeState.available;
      updateCharacterState(
        characterState.copyWith(resourceValues: resourceValues),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Action Surge used',
        detail: 'One additional action, except the Magic action, this turn.',
      );
    } else {
      updateCharacterState(
        characterState.copyWith(resourceValues: resourceValues),
      );
    }
    HapticFeedback.selectionClick();
  }

  Future<CheckRoll> boostFailedSaveWithDarkLuck(
    CheckRoll original, {
    required int dc,
  }) async {
    final resource = resourceWithId(darkOnesOwnLuckResourceId);
    bool eligible() =>
        mounted &&
        hasDarkOnesOwnLuck &&
        resource != null &&
        remainingUses(resource) > 0 &&
        original.total < dc &&
        !(characterState.currentHp == 0 &&
            characterState.deathSaveFailures >= 3);
    if (!eligible()) return original;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dark One’s Own Luck · Failed save'),
        content: Text(
          '${original.label}: ${original.total} against DC $dc. Spend one use to add 1d10 before the save outcome is applied. Other offered rerolls have already been resolved. The original d20 is unchanged and the use is spent even if the save still fails.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep save result'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend use · Boost save'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !eligible() ||
        !spendCastResource(resource!.id)) {
      return original;
    }
    darkLuckRoll = null;
    peerlessSkillRoll = null;
    tacticalMindCheck = null;
    final bonus = diceRoller.rollDie(10);
    final boosted = CheckRoll(
      label: original.label,
      naturalRoll: original.naturalRoll,
      modifier: original.modifier + bonus,
      minimumRoll: original.minimumRoll,
      minimumTotal: original.minimumTotal,
    );
    addRollNotice(
      title: '${original.label} · Dark One’s Own Luck',
      calculation: '${original.total} + 1d10 ($bonus) = ${boosted.total}',
      total: boosted.total,
      tone: RollNoticeTone.normal,
      detail:
          'DC $dc · ${boosted.total >= dc ? 'Success' : 'Failed'} · One use spent. Original d20 ${original.naturalRoll} unchanged.',
    );
    return boosted;
  }

  bool get hasDarkOnesOwnLuck =>
      character.levelInClass('Warlock') >= 6 &&
      character.subclasses['Warlock'] == 'Fiend Patron';

  bool get darkLuckAvailable =>
      hasDarkOnesOwnLuck &&
      darkLuckRoll != null &&
      !(characterState.currentHp == 0 &&
          characterState.deathSaveFailures >= 3) &&
      character.resources.any(
        (resource) =>
            resource.id == darkOnesOwnLuckResourceId &&
            remainingUses(resource) > 0,
      );

  Future<void> useDarkOnesOwnLuck() async {
    if (!darkLuckAvailable) return;
    final original = darkLuckRoll!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dark One’s Own Luck'),
        content: Text(
          '${original.label} total ${original.total}. Confirm no effects of this roll have been resolved yet. Spend one use to add 1d10, with no action cost. Only one use may apply to this roll. Resolve the final check or save at the table; this control excludes attacks, initiative and automatically resolved saves.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend use · Add 1d10'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !darkLuckAvailable ||
        !identical(original, darkLuckRoll)) {
      return;
    }
    if (!spendCastResource(darkOnesOwnLuckResourceId)) return;
    darkLuckRoll = null;
    peerlessSkillRoll = null;
    tacticalMindCheck = null;
    final bonus = diceRoller.rollDie(10);
    addRollNotice(
      title: 'Dark One’s Own Luck · ${original.label}',
      calculation:
          '${original.total} + 1d10 ($bonus) = ${original.total + bonus}',
      total: original.total + bonus,
      tone: RollNoticeTone.normal,
      detail:
          'One use spent · Original d20 ${original.naturalRoll} unchanged. Resolve the new total before applying effects.',
    );
  }

  bool get hasPeerlessSkill =>
      character.levelInClass('Bard') >= 14 &&
      character.subclasses['Bard'] == 'College of Lore';

  bool get peerlessSkillAvailable =>
      hasPeerlessSkill &&
      peerlessSkillRoll != null &&
      characterState.canConcentrate &&
      character.resources.any(
        (resource) =>
            resource.id == bardicInspirationResourceId &&
            remainingUses(resource) > 0,
      );

  Future<void> usePeerlessSkill() async {
    if (!peerlessSkillAvailable) return;
    final roll = peerlessSkillRoll!;
    final dc = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        title:
            'Peerless Skill · ${roll.label} ${roll.total} · Enter failed DC or AC',
        initialValue: (roll.total + 1).clamp(1, 999),
      ),
    );
    if (!mounted ||
        dc == null ||
        dc <= roll.total ||
        !identical(roll, peerlessSkillRoll) ||
        !peerlessSkillAvailable) {
      return;
    }
    peerlessSkillRoll = null;
    darkLuckRoll = null;
    // A die can be applied only once to this roll, even when the use is retained.
    tacticalMindCheck = null;
    final die = diceRoller.rollDie(character.bardicInspirationDieSides);
    final total = roll.total + die;
    final success = total >= dc;
    if (success) spendCastResource(bardicInspirationResourceId);
    addRollNotice(
      title: 'Peerless Skill · ${roll.label}',
      calculation:
          '${roll.total} + d${character.bardicInspirationDieSides} $die = $total',
      total: total,
      detail:
          'DC/AC $dc · ${success ? 'Success · One Inspiration spent' : 'Failed · Inspiration retained'}. '
          'No extra action spent. Resolve the resulting check or hit at the table.',
      tone: RollNoticeTone.normal,
    );
  }

  bool get bardicInspirationAvailable =>
      character.levelInClass('Bard') >= 1 &&
      characterState.canConcentrate &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.bonusAction)) &&
      character.resources.any(
        (resource) =>
            resource.id == bardicInspirationResourceId &&
            remainingUses(resource) > 0,
      );

  Future<void> grantBardicInspiration() async {
    if (!bardicInspirationAvailable) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Grant Bardic Inspiration'),
        content: Text(
          'Confirm another creature within 60 feet can see or hear you and does not already have a Bardic Inspiration die. '
          'Grant it one d${character.bardicInspirationDieSides} for up to 1 hour. '
          'It can roll the die after failing a D20 Test and add the result, expending the die when rolled. '
          'Spend one Inspiration use${currentMode == CharacterMode.combat ? ' and your Bonus Action' : ''}. '
          'The recipient tracks the die, its expiry and its eventual roll at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Grant die'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !bardicInspirationAvailable) return;
    final resource = character.resources.firstWhere(
      (resource) => resource.id == bardicInspirationResourceId,
    );
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Bardic Inspiration granted · d${character.bardicInspirationDieSides}',
      detail:
          'One Inspiration use spent${currentMode == CharacterMode.combat ? ' · Bonus Action spent' : ''}. '
          'Another creature within 60 feet receives the die for up to 1 hour; '
          'one die per recipient. Recipient resolves the failed D20 Test bonus and expiry at the table.',
    );
  }

  Future<void> useCountercharm() async {
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        character.levelInClass('Bard') >= 7 &&
        characterState.canConcentrate &&
        !usedCombatActions.contains(CombatActionCost.reaction);
    if (!canUse()) return;
    var ability = Ability.wisdom;
    var disadvantage = false;
    final choice = await showDialog<(bool, Ability, bool)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Countercharm · Confirm failed save'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Confirm you or a creature within 30 feet just failed a saving throw against an effect that applies Charmed or Frightened. Spend your Reaction for a reroll with Advantage. No Bardic Inspiration is spent. Resolve the new outcome at the table; existing conditions are not removed automatically.',
                ),
                DropdownButtonFormField<Ability>(
                  initialValue: ability,
                  decoration: const InputDecoration(
                    labelText: 'Your save ability',
                  ),
                  items: [
                    for (final value in Ability.values)
                      DropdownMenuItem(value: value, child: Text(value.label)),
                  ],
                  onChanged: (value) =>
                      update(() => ability = value ?? Ability.wisdom),
                ),
                CheckboxListTile(
                  title: const Text('Your save also has Disadvantage'),
                  subtitle: const Text(
                    'Advantage and Disadvantage cancel for your reroll.',
                  ),
                  value: disadvantage,
                  onChanged: (value) =>
                      update(() => disadvantage = value ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, (false, ability, disadvantage)),
              child: const Text('Help another creature'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (true, ability, disadvantage)),
              child: const Text('Reroll your failed save'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || !canUse()) return;
    usedCombatActions.add(CombatActionCost.reaction);
    recordSessionEvent(
      SessionEventType.combat,
      'Countercharm',
      detail: choice.$1
          ? 'Reaction spent · Reroll your failed save against Charmed/Frightened with Advantage.'
          : 'Reaction spent · Another creature within 30 feet rerolls the failed Charmed/Frightened save with Advantage. Resolve its roll and outcome at the table.',
    );
    if (choice.$1) {
      final check = characterInCombat.savingThrowFor(choice.$2);
      rollCheck(
        '${choice.$2.label} Save · Countercharm',
        check.modifier,
        useSelectedMode: false,
        checkAbility: choice.$2,
        darkLuckEligible: true,
        modeOverride: choice.$3 ? D20Mode.normal : D20Mode.advantage,
        allowLucky: false,
        describe: (_) => choice.$3
            ? 'Countercharm Advantage cancelled by Disadvantage. Resolve the new save outcome at the table.'
            : 'Countercharm reroll with Advantage. Resolve the new save outcome at the table.',
      );
    }
  }

  bool get hasCuttingWords =>
      character.levelInClass('Bard') >= 3 &&
      character.subclasses['Bard'] == 'College of Lore';

  Future<void> useCuttingWords() async {
    final inspiration = character.resources
        .where((resource) => resource.id == bardicInspirationResourceId)
        .firstOrNull;
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        hasCuttingWords &&
        characterState.canConcentrate &&
        !usedCombatActions.contains(CombatActionCost.reaction) &&
        inspiration != null &&
        remainingUses(inspiration) > 0;
    if (!canUse()) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Cutting Words · Confirm trigger'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm you can see the creature within 60 feet. It just made a damage roll, or succeeded on an attack roll or ability check. Spend your Reaction and one Bardic Inspiration use to subtract your Inspiration die from that roll. Saving throws are not eligible. Resolve whether the reduced total changes the outcome at the table.',
            ),
          ),
          for (final type in [
            'Successful attack roll',
            'Successful ability check',
            'Damage roll',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, type),
              child: Text(type),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || !canUse()) return;
    final die = diceRoller.rollDie(character.bardicInspirationDieSides);
    usedCombatActions.add(CombatActionCost.reaction);
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          inspiration!.id: remainingUses(inspiration) - 1,
        },
      ),
    );
    addRollNotice(
      title: 'Cutting Words',
      tone: RollNoticeTone.normal,
      calculation: '1d${character.bardicInspirationDieSides} ($die) reduction',
      total: die,
      detail:
          'Subtract $die from the creature’s ${choice.toLowerCase()}. One Bardic Inspiration and Reaction spent. Resolve the reduced total and outcome at the table.',
    );
  }

  bool get canUseDivineIntervention {
    final pool = resourceWithId(divineInterventionResourceId);
    return character.levelInClass('Cleric') >= 10 &&
        pool != null &&
        remainingUses(pool) > 0 &&
        characterState.canConcentrate &&
        !characterState.isRaging &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
  }

  bool supportsDivineInterventionSpell(Spell spell) =>
      !(spell.castingTime?.toLowerCase().contains('reaction') ?? false) &&
      ((character.levelInClass('Cleric') >= 20 &&
              spell.id == 'whetstone:intervention-wish' &&
              spell.level == 9) ||
          (spell.level >= 0 &&
              spell.level <= 5 &&
              (spell.isLifeDomainGrant ||
                  (spell.isCantrip &&
                      spell.castingAbility == Ability.wisdom &&
                      character.clericCantripIds.contains(spell.id)) ||
                  spell.id == 'whetstone:intervention-manual')));

  Future<void> useDivineIntervention() async {
    if (!canUseDivineIntervention) return;
    var manualConcentration = false;
    var wishNotes = '';
    var spell = await showDialog<Spell>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Divine Intervention · Spell'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose a Cleric spell of level 5 or lower that does not require a Reaction. '
              'It uses a Magic action, one Divine Intervention use and no spell slot or Material components. '
              'Tracked Life Domain spells and marked Wisdom-based Cleric cantrips use their normal effect workflows. '
              'Other Cleric spells can be resolved at the table, even if you do not have them prepared.',
            ),
          ),
          for (final spell in character.spells.where(
            supportsDivineInterventionSpell,
          ))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, spell),
              child: Text('Cast ${spell.name}'),
            ),
          if (character.levelInClass('Cleric') >= 20)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(
                context,
                const Spell(
                  id: 'whetstone:intervention-wish',
                  name: 'Wish',
                  level: 9,
                  prepared: false,
                  castingTime: 'Action',
                  castingAbility: Ability.wisdom,
                  summary: 'Resolve Wish effects at the table.',
                ),
              ),
              child: const Text('Wish · Greater Divine Intervention'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(
              context,
              const Spell(
                id: 'whetstone:intervention-manual',
                name: '',
                level: 0,
                prepared: false,
                summary: '',
              ),
            ),
            child: const Text('Another Cleric spell · At the table'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || spell == null || !canUseDivineIntervention) return;
    if (spell.id == 'whetstone:intervention-wish') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Greater Divine Intervention · Wish'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Resolve the chosen Wish effect, its limits and any stress at the table. '
                  'This casting uses a Magic action, no spell slot and no Material components. '
                  'After casting, roll 2d4: Divine Intervention cannot be used again until that many Long Rests are completed.',
                ),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Wish effect or notes (optional)',
                  ),
                  onChanged: (v) => wishNotes = v.trim(),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chosen effect requires Concentration'),
                  value: manualConcentration,
                  onChanged: (v) =>
                      setDialogState(() => manualConcentration = v ?? false),
                ),
                if (manualConcentration)
                  const Text(
                    'End current tracked concentration when cast; track the new effect at the table.',
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Cast Wish'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || confirmed != true || !canUseDivineIntervention) return;
    }
    if (spell.id == 'whetstone:intervention-manual') {
      var name = '';
      var notes = '';
      var level = 0;
      var confirmed = false;
      spell = await showDialog<Spell>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Divine Intervention · Table casting'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Spell name'),
                  onChanged: (v) => setDialogState(() => name = v.trim()),
                ),
                DropdownButtonFormField<int>(
                  initialValue: level,
                  decoration: const InputDecoration(labelText: 'Spell level'),
                  items: [
                    for (var n = 0; n <= 5; n++)
                      DropdownMenuItem(value: n, child: Text('Level $n')),
                  ],
                  onChanged: (v) => setDialogState(() => level = v ?? 0),
                ),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Target or notes (optional)',
                  ),
                  onChanged: (v) => notes = v.trim(),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Confirmed Cleric spell, level 0–5, not a Reaction',
                  ),
                  value: confirmed,
                  onChanged: (v) =>
                      setDialogState(() => confirmed = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Requires Concentration'),
                  value: manualConcentration,
                  onChanged: (v) =>
                      setDialogState(() => manualConcentration = v ?? false),
                ),
                const Text(
                  'Resolve spell effects and targets at the table. Material components are waived. Concentration, Verbal/Somatic components and other casting requirements still apply.',
                ),
                if (manualConcentration)
                  const Text(
                    'Casting ends your current tracked concentration. Track concentration on this new spell at the table.',
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: !confirmed || name.isEmpty
                    ? null
                    : () => Navigator.pop(
                        context,
                        Spell(
                          id: 'whetstone:intervention-manual',
                          name: name,
                          level: level,
                          prepared: false,
                          castingTime: 'Action',
                          castingAbility: Ability.wisdom,
                          summary:
                              'Resolve the confirmed spell effects at the table.${notes.isEmpty ? '' : ' $notes'}',
                        ),
                      ),
                child: const Text('Cast at the table'),
              ),
            ],
          ),
        ),
      );
    }
    if (!mounted || spell == null || !canUseDivineIntervention) return;
    final pool = resourceWithId(divineInterventionResourceId)!;
    final before = remainingUses(pool);
    interveningSpellId = spell.id;
    try {
      await castSpell(spell, useFreeCast: true);
    } finally {
      interveningSpellId = null;
    }
    if (mounted && remainingUses(pool) < before) {
      var recovery = 'Recover on Long Rest.';
      if (spell.id == 'whetstone:intervention-wish') {
        final first = diceRoller.rollDie(4);
        final second = diceRoller.rollDie(4);
        updateCharacterState(
          characterState.copyWith(
            divineInterventionRestsRemaining: first + second,
          ),
        );
        recovery =
            'Wish cooldown: 2d4 ($first + $second) = ${first + second} completed Long Rests. Short Rests do not reduce it.';
      }
      if (manualConcentration) {
        updateCharacterState(characterState.copyWith(clearConcentration: true));
      }
      recordSessionEvent(
        SessionEventType.combat,
        'Divine Intervention · ${spell.name}',
        detail:
            'One use spent. $recovery Cast as a Magic action without a spell slot or Material components. '
            '${spell.id == 'whetstone:intervention-manual' ? spell.summary : 'Other spell requirements and effects still apply.'}'
            '${wishNotes.isEmpty ? '' : ' Wish: $wishNotes.'}'
            '${manualConcentration ? ' Previous tracked concentration ended; track this spell’s concentration at the table.' : ''}',
      );
    }
  }

  Future<void> useClericChannelDivinity(CharacterResource resource) async {
    final level = character.levelInClass('Cleric');
    bool canUse() =>
        level >= 2 &&
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
    if (!canUse()) return;
    final wisdom = character.abilityModifierFor(Ability.wisdom);
    final dc = 8 + character.proficiencyBonus + wisdom;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Cleric Channel Divinity'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Use your Holy Symbol and one Channel Divinity use. Magic Action in combat. '
              'Divine Spark targets another creature you can see within 30 feet; resolve target eligibility and defenses at the table.',
            ),
          ),
          for (final (value, label) in [
            ('heal', 'Divine Spark · Heal another creature'),
            ('radiant', 'Divine Spark · Radiant damage'),
            ('necrotic', 'Divine Spark · Necrotic damage'),
            ('turn', 'Turn Undead'),
            if (level >= 5) ('sear', 'Turn Undead + Sear Undead'),
            if (level >= 3 && character.subclasses['Cleric'] == 'Life Domain')
              ('preserve', 'Preserve Life'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, value),
              child: Text(label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || !canUse()) return;
    if (choice == 'preserve') {
      await usePreserveLife(resource);
      return;
    }
    bool? successfulSave;
    final turning = choice == 'turn' || choice == 'sear';
    if (turning || choice != 'heal') {
      final outcome = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            turning
                ? 'Turn Undead · Confirm targets'
                : 'Divine Spark · Target save',
          ),
          content: Text(
            turning
                ? 'Choose Undead within 30 feet. Each makes a DC $dc Wisdom save. '
                      'A failed save causes Frightened and Incapacitated for 1 minute, with movement away from you. '
                      'Ends early on a target if it takes damage, or if you become Incapacitated or die. '
                      '${choice == 'sear' ? 'Sear Undead adds Radiant damage to each failed save without ending this effect. ' : ''}'
                      'Resolve individual targets, saves and expiry at the table.'
                : 'Another visible creature within 30 feet makes a DC $dc Constitution save. '
                      'A success halves damage, rounded down. Confirm its outcome or resolve the rolled total at the table.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (!turning) ...[
              TextButton(
                onPressed: () => Navigator.pop(context, 'failed'),
                child: const Text('Failed save'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'success'),
                child: const Text('Successful save'),
              ),
            ],
            FilledButton(
              onPressed: () => Navigator.pop(context, 'table'),
              child: Text(turning ? 'Confirm Turn Undead' : 'Resolve at Table'),
            ),
          ],
        ),
      );
      if (!mounted || outcome == null || !canUse()) return;
      successfulSave = outcome == 'table' ? null : outcome == 'success';
    }
    final dice = turning
        ? (choice == 'sear' ? wisdom.clamp(1, 99) : 0)
        : level >= 18
        ? 4
        : level >= 13
        ? 3
        : level >= 7
        ? 2
        : 1;
    final supremeHealing =
        choice == 'heal' &&
        level >= 17 &&
        character.subclasses['Cleric'] == 'Life Domain';
    final rolls = [
      for (var i = 0; i < dice; i++) supremeHealing ? 8 : diceRoller.rollDie(8),
    ];
    final total =
        (rolls.fold(0, (sum, die) => sum + die) + (turning ? 0 : wisdom)).clamp(
          0,
          9999,
        );
    final result = successfulSave == true ? total ~/ 2 : total;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.action);
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    final type = choice == 'necrotic' ? 'Necrotic' : 'Radiant';
    recordSessionEvent(
      SessionEventType.combat,
      turning
          ? (choice == 'sear' ? 'Turn Undead + Sear Undead' : 'Turn Undead')
          : choice == 'heal'
          ? 'Divine Spark healing: $total'
          : 'Divine Spark $type: $result',
      detail: turning
          ? 'DC $dc Wisdom saves · Undead within 30 feet. Frightened and Incapacitated for 1 minute on failure; move away. '
                'Damage, your Incapacitation or your death ends the effect. '
                '${choice == 'sear' ? '${rolls.join(' + ')} = $total Radiant damage per failed save; this damage does not end turning. ' : ''}'
                'Targets, saves, movement and expiry remain table-managed.'
          : '${supremeHealing ? 'Supreme Healing: dice maximized. ' : ''}${rolls.join(' + ')} + Wisdom $wisdom = $total. '
                '${choice == 'heal' ? 'Apply $total HP to the other creature; your HP is unchanged.' : 'DC $dc Constitution · ${successfulSave == null
                          ? 'Apply target save and defenses at the table; displayed damage is before the save'
                          : successfulSave
                          ? 'Successful save; damage halved'
                          : 'Failed save'}. $type damage.'} '
                'One Cleric Channel Divinity use spent.',
    );
  }

  Future<void> usePreserveLife(CharacterResource resource) async {
    final level = character.levelInClass('Cleric');
    final budget = 5 * level;
    bool canUse() =>
        level >= 3 &&
        character.subclasses['Cleric'] == 'Life Domain' &&
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
    int selfLimit() =>
        (characterState.maxHp ~/ 2 - characterState.currentHp).clamp(0, budget);
    if (!canUse()) return;
    var selfText = '0';
    var otherText = '0';
    var confirmedOthers = false;
    final allocation = await showDialog<(int, int)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final self = int.tryParse(selfText.trim());
          final others = int.tryParse(otherText.trim());
          final valid =
              self != null &&
              others != null &&
              self >= 0 &&
              self <= selfLimit() &&
              others >= 0 &&
              self + others > 0 &&
              self + others <= budget &&
              (others == 0 || confirmedOthers);
          return AlertDialog(
            title: const Text('Preserve Life · Allocate healing'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Present your Holy Symbol. Share up to $budget HP among Bloodied creatures within 30 feet, including yourself. '
                    'Each creature can recover only up to half its maximum HP. You can currently regain up to ${selfLimit()} HP. '
                    'Unused healing is lost; one Channel Divinity use and your Magic Action are spent.',
                  ),
                  TextFormField(
                    key: const ValueKey('preserve-life-self'),
                    initialValue: '0',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'HP for yourself',
                    ),
                    onChanged: (value) => update(() => selfText = value),
                  ),
                  TextFormField(
                    key: const ValueKey('preserve-life-others'),
                    initialValue: '0',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total HP for others',
                    ),
                    onChanged: (value) => update(() => otherText = value),
                  ),
                  if ((others ?? 0) > 0)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'I confirmed other targets are Bloodied, within 30 feet, and will remain at or below half maximum HP.',
                      ),
                      value: confirmedOthers,
                      onChanged: (value) =>
                          update(() => confirmedOthers = value ?? false),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid
                    ? () => Navigator.pop(context, (self, others))
                    : null,
                child: const Text('Use Preserve Life'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || allocation == null || !canUse()) return;
    final (self, others) = allocation;
    if (self < 0 ||
        self > selfLimit() ||
        others < 0 ||
        self + others <= 0 ||
        self + others > budget ||
        (others > 0 && !confirmedOthers)) {
      return;
    }
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.action);
    }
    updateCharacterState(
      characterState.copyWith(
        currentHp: characterState.currentHp + self,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Preserve Life · ${self + others} HP',
      detail:
          '$self HP restored to you; apply $others HP among the confirmed other targets at the table. '
          '${budget - self - others} unused healing lost. No target may exceed half maximum HP. '
          'One Cleric Channel Divinity use spent.',
    );
  }

  bool get hasSacredWeapon =>
      character.levelInClass('Paladin') >= 3 &&
      character.subclasses['Paladin'] == 'Oath of Devotion';

  bool get hasSmiteOfProtection =>
      hasSacredWeapon && character.levelInClass('Paladin') >= 15;

  bool get hasHolyNimbus =>
      hasSacredWeapon && character.levelInClass('Paladin') >= 20;

  bool get holyNimbusBenefitsActive =>
      hasHolyNimbus &&
      characterState.canConcentrate &&
      characterState.activeConditions.contains(holyNimbusCondition);

  CharacterState normalizeHolyNimbus(CharacterState state) {
    if (!state.activeConditions.contains(holyNimbusCondition) ||
        (hasHolyNimbus &&
            (state.conditionTurns[holyNimbusCondition] ?? 0) > 0)) {
      return state;
    }
    return state.copyWith(
      activeConditions: {...state.activeConditions}
        ..remove(holyNimbusCondition),
    );
  }

  Future<void> manageHolyNimbus(CharacterResource pool) async {
    if (!hasHolyNimbus) return;
    bool canStart() =>
        characterState.canConcentrate &&
        remainingUses(pool) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    bool isActive() =>
        characterState.activeConditions.contains(holyNimbusCondition);
    final slot = resourceWithId(spellSlotId(5));
    bool canRestore() =>
        remainingUses(pool) == 0 && slot != null && remainingUses(slot) > 0;
    final damage =
        (character.abilityModifierFor(Ability.charisma) +
                character.proficiencyBonus)
            .clamp(0, 999);
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(isActive() ? 'Holy Nimbus Active' : 'Holy Nimbus'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Your 30-foot aura shines with sunlight. Holy Ward grants Advantage on saves forced by Fiends or Undead. An enemy starting its turn inside the aura takes $damage Radiant damage. The aura is inactive while you are Incapacitated. Outside combat, track elapsed time at the table.',
            ),
          ),
          if (canStart())
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'start'),
              child: const Text('Activate Holy Nimbus · Bonus Action'),
            ),
          if (holyNimbusBenefitsActive)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'damage'),
              child: Text(
                'Confirm enemy starts in aura · $damage Radiant damage',
              ),
            ),
          if (canRestore())
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'restore'),
              child: const Text('Spend a level 5 slot to restore use'),
            ),
          if (isActive())
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'end'),
              child: const Text('End Holy Nimbus'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted || !hasHolyNimbus) return;
    switch (choice) {
      case 'start' when canStart():
        if (currentMode == CharacterMode.combat) {
          usedCombatActions.add(CombatActionCost.bonusAction);
        }
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {
              ...characterState.activeConditions,
              holyNimbusCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              holyNimbusCondition: 100,
            },
            resourceValues: {...characterState.resourceValues, pool.id: 0},
          ),
        );
        recordSessionEvent(
          SessionEventType.combat,
          'Holy Nimbus activated',
          detail:
              'One use spent · Bonus Action · 10 minutes of Holy Ward, Radiant damage and sunlight in your aura.',
        );
      case 'restore' when slot != null && canRestore():
        updateCharacterState(
          characterState.copyWith(
            resourceValues: {
              ...characterState.resourceValues,
              slot.id: remainingUses(slot) - 1,
              pool.id: 1,
            },
          ),
        );
        recordSessionEvent(
          SessionEventType.resource,
          'Holy Nimbus use restored',
          detail: 'One level 5 spell slot spent · No action cost.',
        );
      case 'damage' when holyNimbusBenefitsActive:
        addRollNotice(
          title: 'Holy Nimbus damage',
          calculation: '$damage Radiant damage',
          total: damage,
          detail: 'Enemy confirmed to have started its turn in your aura.',
          tone: RollNoticeTone.damage,
          fixedEffect: true,
        );
      case 'end' when isActive():
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {...characterState.activeConditions}
              ..remove(holyNimbusCondition),
          ),
        );
    }
  }

  bool get hasSmiteOfProtectionCover =>
      currentMode == CharacterMode.combat &&
      hasSmiteOfProtection &&
      characterState.canConcentrate &&
      characterState.activeConditions.contains(smiteOfProtectionCondition);

  CharacterState clearSmiteOfProtection(CharacterState state) =>
      state.activeConditions.contains(smiteOfProtectionCondition)
      ? state.copyWith(
          activeConditions: {...state.activeConditions}
            ..remove(smiteOfProtectionCondition),
        )
      : state;

  List<Weapon> get sacredWeaponChoices => [
    for (final weapon in character.weapons)
      if (weapon.isMelee &&
          weapon.name.trim().toLowerCase() != 'unarmed strike')
        weapon,
  ];

  CharacterState normalizeSacredWeapon(CharacterState state) {
    final active = state.activeConditions.contains(sacredWeaponCondition);
    if (!active && state.sacredWeaponId == null) return state;
    if (active &&
        hasSacredWeapon &&
        (state.conditionTurns[sacredWeaponCondition] ?? 0) > 0 &&
        sacredWeaponChoices.any(
          (weapon) => weapon.id == state.sacredWeaponId,
        )) {
      return state;
    }
    return state.copyWith(
      activeConditions: {...state.activeConditions}
        ..remove(sacredWeaponCondition),
    );
  }

  Future<bool?> chooseSacredWeaponRadiantDamage(Weapon weapon) async {
    final damageType = weapon.damageType;
    final radiant = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sacred Weapon · Hit damage'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              damageType == null
                  ? 'Normal weapon damage'
                  : '$damageType damage',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Radiant damage'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    return mounted && sacredWeaponAttackBonus(weapon) > 0 ? radiant : null;
  }

  bool get canImbueSacredWeapon {
    final pool = resourceWithId(paladinChannelDivinityId);
    return hasSacredWeapon &&
        characterState.canConcentrate &&
        activeWildShape == null &&
        pool != null &&
        remainingUses(pool) > 0 &&
        sacredWeaponChoices.isNotEmpty &&
        (currentMode != CharacterMode.combat ||
            (canUseAttackAction && attackActionAttacksRemaining == 0));
  }

  int sacredWeaponAttackBonus(CharacterAction action) =>
      hasSacredWeapon &&
          action is Weapon &&
          action.isMelee &&
          action.id == characterState.sacredWeaponId &&
          characterState.activeConditions.contains(sacredWeaponCondition)
      ? character.abilityModifierFor(Ability.charisma).clamp(1, 30)
      : 0;

  Future<void> chooseSacredWeapon() async {
    if (!canImbueSacredWeapon) return;
    final weapon = await showDialog<Weapon>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sacred Weapon · Attack'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm the melee weapon you are holding. Take the Attack action and spend one Channel Divinity use to imbue it for 10 minutes.',
            ),
          ),
          for (final weapon in sacredWeaponChoices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon),
              child: Text(weapon.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (mounted && weapon != null) {
      await rollAttack(weapon, imbueWithSacredWeapon: true);
    }
  }

  void activateSacredWeapon(Weapon weapon) {
    final pool = resourceWithId(paladinChannelDivinityId)!;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {
          ...characterState.activeConditions,
          sacredWeaponCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          sacredWeaponCondition: 100,
        },
        sacredWeaponId: weapon.id,
        resourceValues: {
          ...characterState.resourceValues,
          pool.id: remainingUses(pool) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Sacred Weapon · ${weapon.name}',
      detail:
          'One Channel Divinity use spent. +${sacredWeaponAttackBonus(weapon)} to this weapon’s attacks, optional Radiant hit damage, and 20 feet of Bright Light plus 20 feet of Dim Light.',
    );
  }

  Future<void> usePaladinChannelDivinity(CharacterResource resource) async {
    bool canUse(String choice) =>
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        (choice != 'abjure' || character.levelInClass('Paladin') >= 9) &&
        (currentMode != CharacterMode.combat ||
            choice == 'manual' ||
            !usedCombatActions.contains(
              choice == 'sense'
                  ? CombatActionCost.bonusAction
                  : CombatActionCost.action,
            ));
    final sacredActive = characterState.activeConditions.contains(
      sacredWeaponCondition,
    );
    if (!canUse('manual') && !sacredActive) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Paladin Channel Divinity'),
        children: [
          if (canUse('sense'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'sense'),
              child: const Text('Divine Sense · Bonus Action'),
            ),
          if (canUse('abjure'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'abjure'),
              child: const Text('Abjure Foes · Magic Action'),
            ),
          if (canImbueSacredWeapon)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'sacred'),
              child: const Text('Sacred Weapon · Attack'),
            ),
          if (sacredActive)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'end-sacred'),
              child: const Text('End Sacred Weapon'),
            ),
          if (canUse('manual'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'manual'),
              child: const Text(
                'Spend one use · Resolve another effect at the table',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'end-sacred') {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..remove(sacredWeaponCondition),
        ),
      );
      return;
    }
    if (choice == 'sacred') {
      await chooseSacredWeapon();
      return;
    }
    if (choice == null || !canUse(choice)) return;
    final maximum = character.abilityModifierFor(Ability.charisma).clamp(1, 99);
    var targets = 0;
    if (choice == 'abjure') {
      final count = await showDialog<int>(
        context: context,
        builder: (context) => const StatEditDialog(
          title: 'Visible foes within 60 feet',
          initialValue: 1,
        ),
      );
      if (!mounted || count == null || !canUse(choice)) return;
      if (count < 1 || count > maximum) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Choose 1 to $maximum targets.')),
        );
        return;
      }
      targets = count;
    }
    if (currentMode == CharacterMode.combat && choice != 'manual') {
      usedCombatActions.add(
        choice == 'sense'
            ? CombatActionCost.bonusAction
            : CombatActionCost.action,
      );
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
        activeConditions: choice == 'sense'
            ? {...characterState.activeConditions, divineSenseCondition}
            : null,
        conditionTurns: choice == 'sense'
            ? {...characterState.conditionTurns, divineSenseCondition: 100}
            : null,
      ),
    );
    if (choice == 'sense') {
      recordSessionEvent(
        SessionEventType.combat,
        'Divine Sense',
        detail:
            'For 10 minutes, detect Celestial, Fiend and Undead locations and types within 60 feet, '
            'plus consecrated or desecrated places and objects. Ends if incapacitated. Resolve detection at the table.',
      );
      return;
    }
    if (choice == 'manual') {
      recordSessionEvent(
        SessionEventType.resource,
        'Paladin Channel Divinity used',
        detail: 'Resolve the chosen effect and its action cost at the table.',
      );
      return;
    }
    if (characterState.isRaging && currentMode == CharacterMode.combat) {
      extendRage();
    }
    final dc =
        8 +
        character.abilityModifierFor(Ability.charisma) +
        character.proficiencyBonus;
    recordSessionEvent(
      SessionEventType.combat,
      'Abjure Foes',
      detail:
          '$targets targets · DC $dc Wisdom save. Failed targets are Frightened for 1 minute or until damaged. '
          'While affected, each can only move, take an action, or take a Bonus Action on its turn. Track targets at the table.',
    );
    final failed = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Abjure Foes saving throws'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '$targets targets · DC $dc Wisdom save. How many failed?',
            ),
          ),
          for (var i = 0; i <= targets; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Text('$i failed ${i == 1 ? 'save' : 'saves'}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve later'),
          ),
        ],
      ),
    );
    if (!mounted || failed == null) return;
    recordSessionEvent(
      SessionEventType.combat,
      'Abjure Foes results',
      detail:
          '$failed of $targets targets Frightened; the others saved. Apply immunity and effects at the table.',
    );
  }

  bool get canUseWildShape =>
      character.levelInClass('Druid') >= 2 &&
      characterState.canConcentrate &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.bonusAction));

  int get landDruidLevel =>
      character.subclasses['Druid'] == 'Circle of the Land'
      ? character.levelInClass('Druid')
      : 0;

  bool get canUsePrimalStrike =>
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      !primalStrikeUsedThisTurn &&
      character.levelInClass('Druid') >= 7 &&
      character.elementalFury == ElementalFury.primalStrike;

  bool get hasDivineStrike =>
      character.levelInClass('Cleric') >= 7 &&
      character.blessedStrikes == BlessedStrikes.divineStrike;

  bool get canUseDivineStrike =>
      hasDivineStrike &&
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      !divineStrikeUsedThisTurn;

  Future<void> useDivineStrike() async {
    if (!canUseDivineStrike) return;
    var critical = false;
    final type = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => SimpleDialog(
          title: const Text('Divine Strike'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Confirm a weapon attack hit a creature on your own turn. This extra damage uses no additional action and can be applied once on your turn.',
              ),
            ),
            CheckboxListTile(
              title: const Text('Critical hit'),
              value: critical,
              onChanged: (v) => setDialogState(() => critical = v ?? false),
            ),
            for (final type in ['Radiant', 'Necrotic'])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, type),
                child: Text(type),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || type == null || !canUseDivineStrike) return;
    final dice = character.levelInClass('Cleric') >= 14 ? 2 : 1;
    final expression = DiceExpression(
      diceCount: critical ? 2 * dice : dice,
      dieSides: 8,
    );
    final roll = expression.roll('Divine Strike', diceRoller);
    divineStrikeUsedThisTurn = true;
    addRollNotice(
      title: 'Divine Strike',
      calculation:
          '${expression.notation} · ${roll.dice.join(' + ')} = ${roll.total}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: '$type damage · Once on your turn',
    );
  }

  Future<void> usePrimalStrike() async {
    if (!canUsePrimalStrike) return;
    var critical = false;
    final type = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => SimpleDialog(
          title: const Text('Primal Strike'),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'After a weapon or Beast attack hits on your turn, choose the extra damage type.',
              ),
            ),
            CheckboxListTile(
              title: const Text('Critical hit'),
              value: critical,
              onChanged: (value) =>
                  setDialogState(() => critical = value ?? false),
            ),
            for (final type in ['Cold', 'Fire', 'Lightning', 'Thunder'])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, type),
                child: Text(type),
              ),
          ],
        ),
      ),
    );
    if (!mounted || type == null || !canUsePrimalStrike) return;
    final dice = character.levelInClass('Druid') >= 15 ? 2 : 1;
    final expression = DiceExpression(
      diceCount: critical ? dice * 2 : dice,
      dieSides: 8,
    );
    final roll = expression.roll('Primal Strike', diceRoller);
    primalStrikeUsedThisTurn = true;
    addRollNotice(
      title: 'Primal Strike',
      calculation:
          '${expression.notation} · ${roll.dice.join(' + ')} = ${roll.total}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: '$type damage',
    );
  }

  bool get canUseNatureMagician {
    final pool = wildShapePool;
    return character.levelInClass('Druid') >= 20 &&
        pool != null &&
        remainingUses(pool) > 0 &&
        !natureMagicianSlots.any(
          (slot) => characterState.resourceValues.containsKey(slot.id),
        );
  }

  Future<void> useNatureMagician() async {
    final pool = wildShapePool;
    if (pool == null || !canUseNatureMagician) return;
    final payment = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Nature Magician'),
        children: [
          for (var uses = 1; uses <= remainingUses(pool).clamp(0, 4); uses++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, uses),
              child: Text('Spend $uses · Create level ${uses * 2} slot'),
            ),
        ],
      ),
    );
    if (!mounted ||
        payment == null ||
        !canUseNatureMagician ||
        remainingUses(pool) < payment) {
      return;
    }
    final slot = natureMagicianSlots[payment - 1];
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          pool.id: remainingUses(pool) - payment,
          slot.id: 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Nature Magician',
      detail: 'Created a level ${payment * 2} spell slot.',
    );
  }

  Future<void> chooseDruidLand() async {
    if (landDruidLevel < 3) return;
    final land = await showDialog<DruidLand>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Circle of the Land terrain'),
        children: [
          for (final land in DruidLand.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, land),
              child: Text(land.label),
            ),
        ],
      ),
    );
    if (!mounted || land == null || land == characterState.druidLand) return;
    saveSpellChanges(
      character.spells,
      characterState.pinnedActionKeys,
      land: land,
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Circle of the Land · ${land.label}',
    );
  }

  Future<void> useNaturesSanctuary() async {
    final resistance = characterState.landResistanceFor(character);
    final pool = wildShapePool;
    bool canUse() =>
        landDruidLevel >= 14 &&
        pool != null &&
        remainingUses(pool) > 0 &&
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
    if (!canUse() || resistance == null) return;
    final detail =
        'Place a 15-foot cube on the ground within 120 feet. '
        'You and allies have half cover inside. Allies inside gain ${resistance.label} resistance. '
        'The sanctuary lasts one minute or until you are incapacitated.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nature’s Sanctuary'),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Create Sanctuary'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.action);
    }
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {
          ...characterState.activeConditions,
          naturesSanctuaryCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          naturesSanctuaryCondition: 10,
        },
        resourceValues: {
          ...characterState.resourceValues,
          pool!.id: remainingUses(pool) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Nature’s Sanctuary',
      detail: detail,
    );
  }

  bool get canMoveNaturesSanctuary =>
      landDruidLevel >= 14 &&
      characterState.canConcentrate &&
      characterState.activeConditions.contains(naturesSanctuaryCondition) &&
      (currentMode != CharacterMode.combat ||
          !usedCombatActions.contains(CombatActionCost.bonusAction));

  Future<void> moveNaturesSanctuary() async {
    if (!canMoveNaturesSanctuary) return;
    final move = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Move Nature’s Sanctuary'),
        content: const Text(
          'Move the cube up to 60 feet to ground within 120 feet of you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Move Sanctuary'),
          ),
        ],
      ),
    );
    if (!mounted || move != true || !canMoveNaturesSanctuary) return;
    if (currentMode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Nature’s Sanctuary moved',
      detail:
          'Up to 60 feet, to ground within 120 feet. Resolve placement at the table.',
    );
  }

  CharacterResource? get wildShapePool => character.resources
      .where((resource) => resource.id == wildShapeResourceId)
      .firstOrNull;

  static const wildCompanionSpell = Spell(
    id: 'whetstone:wild-companion',
    name: 'Wild Companion',
    level: 1,
    prepared: true,
    castingTime: 'Action',
    summary: 'Summon a Fey familiar that disappears after a long rest.',
  );

  Future<void> summonWildCompanion() async {
    if (character.levelInClass('Druid') < 2 ||
        !canSpendSpellAction(wildCompanionSpell)) {
      return;
    }
    final pool = wildShapePool;
    var form = '';
    final selection = await showDialog<(String, bool)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wild Companion'),
        content: TextField(
          decoration: const InputDecoration(labelText: 'Fey familiar form'),
          maxLength: 60,
          onChanged: (text) => form = text.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (pool != null && remainingUses(pool) > 0)
            TextButton(
              onPressed: () {
                if (form.isNotEmpty) Navigator.pop(context, (form, false));
              },
              child: const Text('Spend Wild Shape'),
            ),
          FilledButton(
            onPressed: () {
              if (form.isNotEmpty) Navigator.pop(context, (form, true));
            },
            child: const Text('Choose Spell Slot'),
          ),
        ],
      ),
    );
    if (!mounted ||
        selection == null ||
        !canSpendSpellAction(wildCompanionSpell)) {
      return;
    }
    final (familiar, useSlot) = selection;
    final slot = useSlot
        ? await chooseAvailableSlot(1, 'Wild Companion spell slot')
        : null;
    if (!mounted || !canSpendSpellAction(wildCompanionSpell)) return;
    final resource = useSlot
        ? castingResources.where((entry) => entry.id == slot?.$2).firstOrNull
        : wildShapePool;
    if (resource == null || remainingUses(resource) <= 0) return;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.action);
    }
    updateCharacterState(
      characterState.copyWith(
        wildCompanion: familiar,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Wild Companion · $familiar',
      detail: 'Fey familiar. Disappears after a long rest.',
    );
  }

  Future<void> useLandsAid() async {
    final pool = wildShapePool;
    bool canUse() =>
        landDruidLevel >= 3 &&
        pool != null &&
        remainingUses(pool) > 0 &&
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
    if (!canUse()) return;
    final dc =
        8 +
        character.proficiencyBonus +
        character.abilityModifierFor(Ability.wisdom);
    final self = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Land’s Aid'),
        content: Text(
          'Choose a point within 60 feet. Selected creatures in its 10-foot sphere make a DC $dc Constitution save for half damage. Choose one creature in the area to heal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Heal a creature'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Heal yourself'),
          ),
        ],
      ),
    );
    if (!mounted || self == null || !canUse()) return;
    final count = landDruidLevel >= 14
        ? 4
        : landDruidLevel >= 10
        ? 3
        : 2;
    int rollDice() => List.generate(
      count,
      (_) => diceRoller.rollDie(6),
    ).fold(0, (total, die) => total + die);
    final damage = rollDice();
    final healing = rollDice();
    final restored = healing.clamp(
      0,
      characterState.maxHp - characterState.currentHp,
    );
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.action);
    }
    updateCharacterState(
      characterState.copyWith(
        currentHp: self ? characterState.currentHp + restored : null,
        resourceValues: {
          ...characterState.resourceValues,
          pool!.id: remainingUses(pool) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Land’s Aid',
      detail:
          'DC $dc Constitution save · $damage Necrotic damage (${damage ~/ 2} on success) · '
          '${self ? '$restored HP recovered' : '$healing HP healing for the chosen creature'}',
    );
  }

  bool get canReplaceKnownFormAtRest {
    final level = character.levelInClass('Druid');
    final saved = character.knownWildShapeForms;
    if (level < 2 || saved == null) return false;
    return saved.length == wildShapeKnownFormLimit(level) &&
        eligibleKnownWildShapeForms(saved, level).length == saved.length;
  }

  Future<bool> manageKnownWildShapeForms({bool afterLongRest = false}) async {
    final level = character.levelInClass('Druid');
    if (level < 2 || (afterLongRest && !canReplaceKnownFormAtRest)) {
      return false;
    }
    final previous = character.knownWildShapeForms ?? const [];
    final selected = await showDialog<List<String>>(
      context: context,
      builder: (_) => WildShapeKnownFormsDialog(
        druidLevel: level,
        initialForms: previous,
        afterLongRest: afterLongRest,
      ),
    );
    if (!mounted ||
        selected == null ||
        character.levelInClass('Druid') != level) {
      return false;
    }
    final eligible = eligibleKnownWildShapeForms(selected, level);
    if (eligible.length != wildShapeKnownFormLimit(level)) return false;
    if (afterLongRest &&
        (!identical(previous, character.knownWildShapeForms) ||
            eligible.where((name) => !previous.contains(name)).length != 1)) {
      return false;
    }
    final updated = character.copyWith(knownWildShapeForms: eligible);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Known Wild Shape forms saved',
      detail:
          '${eligible.length} known forms · ${eligible.join(', ')} · No action or Wild Shape use spent.',
    );
    return true;
  }

  Future<void> useWildShape(CharacterResource resource) async {
    if (!canUseWildShape || remainingUses(resource) <= 0) return;
    final level = character.levelInClass('Druid');
    final savedForms = character.knownWildShapeForms;
    final knownForms = savedForms == null
        ? null
        : eligibleKnownWildShapeForms(savedForms, level);
    if (knownForms != null &&
        (knownForms.length != wildShapeKnownFormLimit(level) ||
            savedForms!.length != knownForms.length)) {
      if (await manageKnownWildShapeForms() && mounted) {
        await useWildShape(resource);
      }
      return;
    }
    final maxCr = level >= 8
        ? '1'
        : level >= 4
        ? '½'
        : '¼';
    var otherForm = '';
    final availableForms =
        suggestedWildShapeForms
            .where(
              (form) =>
                  wildShapeFormAvailableAt(form, level) &&
                  (knownForms == null || knownForms.contains(form.name)),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    final form = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => SimpleDialog(
          title: const Text('Choose a Wild Shape form'),
          children: [
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, '\u0000manage-known-forms'),
              child: const Text('Manage known forms'),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                decoration: InputDecoration(
                  labelText: 'Search or enter a known Beast',
                  helperText:
                      'CR $maxCr or lower${level < 8 ? ', no Fly Speed' : ''}',
                ),
                maxLength: 60,
                onChanged: (name) => refresh(() => otherForm = name.trim()),
              ),
            ),
            for (final form in availableForms)
              if (form.name.toLowerCase().contains(otherForm.toLowerCase()))
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, form.name),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(form.name),
                    subtitle: Text(
                      '${form.reference == null ? '' : '${form.reference!.description} · HP ${form.reference!.hitPoints}\n'}AC ${form.armourClass} · ${form.speed}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Preview ${form.name}',
                      onPressed: () =>
                          showWildShapeReferenceDialog(context, form),
                      icon: const Icon(Icons.info_outline),
                    ),
                  ),
                ),
            if (knownForms != null)
              for (final name in knownForms.where(
                (name) =>
                    wildShapeFormNamed(name) == null &&
                    name.toLowerCase().contains(otherForm.toLowerCase()),
              ))
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, name),
                  child: ListTile(
                    title: Text(name),
                    subtitle: const Text(
                      'Statistics and eligibility confirmed at the table',
                    ),
                  ),
                ),
            if (!availableForms.any(
              (form) =>
                  form.name.toLowerCase().contains(otherForm.toLowerCase()),
            ))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  knownForms == null
                      ? 'No suggested forms match. You can enter another known Beast within the limits above and use its statistics at the table.'
                      : 'Choose one of your saved known forms, or update your choices in Manage known forms.',
                ),
              ),
            SimpleDialogOption(
              onPressed: () {
                if (otherForm.isNotEmpty) Navigator.pop(context, otherForm);
              },
              child: const Text('Use another known form'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        form == null ||
        character.levelInClass('Druid') != level ||
        !canUseWildShape ||
        remainingUses(resource) <= 0) {
      return;
    }
    if (form == '\u0000manage-known-forms') {
      if (await manageKnownWildShapeForms() && mounted) {
        await useWildShape(resource);
      }
      return;
    }
    if (knownForms != null &&
        !knownForms.any(
          (name) => name.toLowerCase() == form.trim().toLowerCase(),
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose one of your saved known forms.')),
      );
      return;
    }
    final selectedForm = wildShapeFormNamed(form);
    if (selectedForm != null && level < selectedForm.minimumDruidLevel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${selectedForm.name} requires Druid level ${selectedForm.minimumDruidLevel}.',
          ),
        ),
      );
      return;
    }
    if (selectedForm?.flies == true && character.levelInClass('Druid') < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Flying Wild Shape forms require Druid level 8.'),
        ),
      );
      return;
    }
    // Every paid transformation ends the previous instance, even with the same name.
    clearBeastFormInstance();
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        wildShapeForm: selectedForm?.name ?? form,
        wildShapeTurnsRemaining: (level ~/ 2) * 600,
        temporaryHp: characterState.temporaryHp < level
            ? level
            : characterState.temporaryHp,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - 1,
        },
      ),
    );
    if (selectedForm?.reference case final reference?) {
      setState(
        () => formHitPoints = FormHitPoints(
          formName: selectedForm!.name,
          maximum: reference.hitPoints,
          current: reference.hitPoints,
        ),
      );
    }
    if (selectedForm != null) {
      setState(
        () => formConditionsState = FormConditionState(
          formName: selectedForm.name,
        ),
      );
    }
    if (selectedForm?.swallow != null) {
      setState(
        () =>
            beastSwallowState = BeastSwallowState(formName: selectedForm!.name),
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Wild Shape · $form',
      detail:
          'Up to ${level ~/ 2} hours. Apply the Beast’s statistics at the table.',
    );
  }

  void revertWildShape() {
    if (!canUseWildShape || characterState.wildShapeForm == null) return;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(characterState.copyWith(clearWildShape: true));
    recordSessionEvent(SessionEventType.combat, 'Wild Shape ended');
  }

  void showWildShapeForm() {
    final name = characterState.wildShapeForm;
    if (name == null) return;
    final form = wildShapeFormNamed(name);
    final remaining = characterState.wildShapeTurnsRemaining;
    final duration = remaining == null
        ? 'Remaining duration is unknown. Use the Druid form time control to record it.'
        : '$remaining combat turns remaining.';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name),
        scrollable: true,
        content: form == null
            ? Text(
                'Use the chosen Beast’s statistics at the table.\n'
                '$duration',
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WildShapeStatBlock(form: form),
                  const SizedBox(height: 16),
                  Text(
                    '$duration '
                    'Track elapsed time outside combat at the table.',
                  ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> advanceWildShapeTime() async {
    final form = characterState.wildShapeForm;
    if (form == null) return;
    final remaining = characterState.wildShapeTurnsRemaining;
    final generation = formInstanceGeneration;
    final maximum = (character.levelInClass('Druid') ~/ 2) * 600;
    final input = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        title: remaining == null
            ? 'Wild Shape turns remaining · 0 ends the form'
            : 'Minutes elapsed in Wild Shape',
        initialValue: remaining == null ? 0 : 10,
        allowZero: remaining == null,
      ),
    );
    if (!mounted ||
        input == null ||
        formInstanceGeneration != generation ||
        characterState.wildShapeForm != form ||
        characterState.wildShapeTurnsRemaining != remaining) {
      return;
    }
    if (remaining == null && input > maximum) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter 0 to $maximum turns remaining.')),
      );
      return;
    }
    final next = remaining == null ? input : remaining - input * 10;
    updateCharacterState(
      next <= 0
          ? characterState.copyWith(clearWildShape: true)
          : characterState.copyWith(wildShapeTurnsRemaining: next),
    );
    recordSessionEvent(
      SessionEventType.combat,
      next <= 0 ? 'Wild Shape expired' : 'Wild Shape time updated',
      detail: remaining == null
          ? '$input combat turns recorded for $form.'
          : '$input minutes elapsed in $form.',
    );
  }

  Future<void> escapeWithFreedomOfMovement() async {
    if (!characterState.activeConditions.contains(freedomOfMovementCondition)) {
      return;
    }
    final conditions = characterState.activeConditions
        .where(const {'Grappled', 'Restrained'}.contains)
        .toList();
    if (conditions.isEmpty) return;
    final condition = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Escape nonmagical restraints'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Spend 5 feet of movement. Confirm the restraint is nonmagical before removing it.',
            ),
          ),
          for (final condition in conditions)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, condition),
              child: Text('Escape $condition'),
            ),
        ],
      ),
    );
    if (!mounted ||
        condition == null ||
        !characterState.activeConditions.contains(freedomOfMovementCondition)) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(condition),
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Freedom of Movement escape',
      detail: 'Removed $condition · Spend 5 feet of movement.',
    );
  }

  Future<void> useLayOnHands(CharacterResource resource) async {
    if (character.levelInClass('Paladin') >= 14) {
      await useRestoringTouch(resource);
      return;
    }
    bool canUse() =>
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canUse()) return;
    final available = remainingUses(resource);
    final missingHp = characterState.maxHp - characterState.currentHp;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Lay on Hands'),
        children: [
          if (missingHp > 0)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'self'),
              child: const Text('Heal yourself'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'ally'),
            child: const Text('Heal an ally'),
          ),
          if (available >= 5 &&
              characterState.activeConditions.contains('Poisoned'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'self-cleanse'),
              child: const Text('Remove your Poisoned condition (5 points)'),
            ),
          if (available >= 5)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'cleanse'),
              child: const Text(
                'Remove an ally’s Poisoned condition (5 points)',
              ),
            ),
        ],
      ),
    );
    if (!mounted || choice == null || !canUse()) return;
    final self = choice == 'self';
    final selfCleansing = choice == 'self-cleanse';
    final cleansing = selfCleansing || choice == 'cleanse';
    final amount = cleansing
        ? 5
        : await showDialog<int>(
            context: context,
            builder: (context) => StatEditDialog(
              title: 'Healing points to spend',
              initialValue: self ? missingHp.clamp(1, available) : available,
            ),
          );
    if (!mounted || amount == null || !canUse()) return;
    if (amount > remainingUses(resource) ||
        (selfCleansing &&
            !characterState.activeConditions.contains('Poisoned')) ||
        (self && amount > characterState.maxHp - characterState.currentHp)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose an amount within the pool and missing HP.'),
        ),
      );
      return;
    }
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        currentHp: self ? characterState.currentHp + amount : null,
        activeConditions: selfCleansing
            ? ({...characterState.activeConditions}..remove('Poisoned'))
            : null,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - amount,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Lay on Hands used',
      detail: selfCleansing
          ? 'Spent 5 points and removed Poisoned.'
          : cleansing
          ? 'Spent 5 points. Apply the removal of Poisoned at the table.'
          : self
          ? 'Recovered $amount HP.'
          : 'Apply $amount healing to the ally.',
    );
  }

  Future<void> useRestoringTouch(CharacterResource resource) async {
    bool canUse() =>
        characterState.canConcentrate &&
        remainingUses(resource) > 0 &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canUse()) return;
    var self = true;
    var healingText = '';
    final selected = <String>{};
    const conditions = [
      'Poisoned',
      'Blinded',
      'Charmed',
      'Deafened',
      'Frightened',
      'Paralyzed',
      'Stunned',
    ];
    final result = await showDialog<(bool, int, Set<String>)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final healing = int.tryParse(healingText.isEmpty ? '0' : healingText);
          final cost = (healing ?? 0) + selected.length * 5;
          final valid =
              healing != null &&
              healing >= 0 &&
              cost > 0 &&
              cost <= remainingUses(resource) &&
              (!self ||
                  healing <= characterState.maxHp - characterState.currentHp);
          return AlertDialog(
            title: const Text('Lay on Hands · Restoring Touch'),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<bool>(
                      initialValue: true,
                      decoration: const InputDecoration(labelText: 'Target'),
                      items: const [
                        DropdownMenuItem(value: true, child: Text('Yourself')),
                        DropdownMenuItem(value: false, child: Text('An ally')),
                      ],
                      onChanged: (value) => update(() {
                        self = value ?? true;
                        selected.clear();
                      }),
                    ),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'HP to restore',
                        helperText: 'Each condition costs 5 additional points.',
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) =>
                          update(() => healingText = value.trim()),
                    ),
                    for (final condition in conditions)
                      CheckboxListTile(
                        title: Text(condition),
                        subtitle: const Text('5 points'),
                        value: selected.contains(condition),
                        onChanged:
                            self &&
                                !characterState.activeConditions.contains(
                                  condition,
                                )
                            ? null
                            : (checked) => update(() {
                                if (checked == true) {
                                  selected.add(condition);
                                } else {
                                  selected.remove(condition);
                                }
                              }),
                      ),
                    Text('Cost: $cost / ${remainingUses(resource)} points'),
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
                onPressed: !valid
                    ? null
                    : () => Navigator.pop(context, (
                        self,
                        healing,
                        Set<String>.of(selected),
                      )),
                child: const Text('Apply Lay on Hands'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null || !canUse()) return;
    final (targetSelf, healing, removed) = result;
    final cost = healing + removed.length * 5;
    if (cost <= 0 ||
        cost > remainingUses(resource) ||
        healing < 0 ||
        (targetSelf &&
            (healing > characterState.maxHp - characterState.currentHp ||
                !removed.every(characterState.activeConditions.contains)))) {
      return;
    }
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        currentHp: targetSelf ? characterState.currentHp + healing : null,
        activeConditions: targetSelf
            ? ({...characterState.activeConditions}..removeAll(removed))
            : null,
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - cost,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Lay on Hands · Restoring Touch',
      detail:
          'Spent $cost points · $healing HP healing · '
          '${removed.isEmpty
              ? 'No conditions removed.'
              : targetSelf
              ? 'Removed ${removed.join(', ')}.'
              : 'Apply removal of ${removed.join(', ')} to the ally at the table.'}',
    );
  }

  bool get hasPersistentRage => character.levelInClass('Barbarian') >= 15;

  Future<CharacterState> resolveDamageSurvival(
    CharacterState damaged,
    int damage,
  ) async {
    // Reduction dialogs can spend resources before the HP widget rebuilds.
    // Keep those committed expenditures when applying its damage snapshot.
    damaged = damaged.copyWith(resourceValues: characterState.resourceValues);
    final before = characterState;
    var resolved = await resolveRelentlessRage(damaged, damage);
    resolved = await resolveGiftOfTheProtectors(before, resolved, damage);
    final pool = resourceWithId('${originGrantPrefix}endurance');
    if (!mounted ||
        character.origin?.speciesId != 'orc' ||
        pool == null ||
        remainingUses(pool) < 1 ||
        before.currentHp <= 0 ||
        before.exhaustionLevel >= 6 ||
        resolved.currentHp != 0 ||
        damage >= before.temporaryHp + before.currentHp + before.maxHp) {
      return resolved;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Relentless Endurance · Remain at 1 HP?'),
        scrollable: true,
        content: const Text(
          'This damage would reduce you to 0 HP. If it did not kill you outright or impose another effect that prevents survival, spend your once-per-Long-Rest use to drop to 1 HP instead. No Action or Reaction is required. Confirm any special death effect at the table. Ongoing concentration still requires its damage save.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Take damage normally'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use Endurance · Remain at 1 HP'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || remainingUses(pool) < 1) {
      return resolved;
    }
    final survived = before.copyWith(
      currentHp: 1,
      temporaryHp: resolved.temporaryHp,
      relentlessRageAttempts: resolved.relentlessRageAttempts,
      resourceValues: {
        ...characterState.resourceValues,
        pool.id: remainingUses(pool) - 1,
      },
    );
    recordSessionEvent(
      SessionEventType.health,
      'Relentless Endurance',
      detail:
          '$damage damage after mitigation · Dropped to 1 HP instead of 0; one Long Rest use spent. No Action or Reaction spent.',
    );
    return survived;
  }

  Future<CharacterState> resolveRelentlessRage(
    CharacterState damaged,
    int damage,
  ) async {
    final barbarianLevel = character.levelInClass('Barbarian');
    if (!characterState.isRaging ||
        characterState.currentHp <= 0 ||
        damaged.currentHp != 0 ||
        barbarianLevel < 11 ||
        damage >=
            characterState.temporaryHp +
                characterState.currentHp +
                characterState.maxHp) {
      return damaged;
    }
    final attempts = characterState.relentlessRageAttempts;
    final dc = 10 + 5 * attempts;
    final hp = (2 * barbarianLevel).clamp(1, damaged.maxHp);
    var roll = rollCheck(
      'Relentless Rage',
      characterForPhysicalChecks.savingThrowFor(Ability.constitution).modifier,
      describe: (roll) => roll.total >= dc
          ? 'DC $dc · Remain conscious at $hp HP'
          : 'DC $dc · Failed save',
    );
    roll = await boostFailedSaveWithDarkLuck(roll, dc: dc);
    return damaged.copyWith(
      relentlessRageAttempts: attempts + 1,
      currentHp: roll.total >= dc ? hp : 0,
      // The save decision can spend a resource after damage was calculated.
      resourceValues: characterState.resourceValues,
    );
  }

  void startRage(Map<String, int> resourceValues) {
    if (character.heavyArmourConfirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Remove Heavy armor before starting Rage.'),
        ),
      );
      return;
    }
    if (!characterState.canConcentrate ||
        characterState.isRaging ||
        currentMode != CharacterMode.combat) {
      return;
    }
    if (usedCombatActions.contains(CombatActionCost.bonusAction)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bonus Action already used this turn.')),
      );
      return;
    }
    usedCombatActions.add(CombatActionCost.bonusAction);
    updateCharacterState(
      characterState.copyWith(
        resourceValues: resourceValues,
        rageTurnsElapsed: 0,
        activeConditions: {...characterState.activeConditions, ragingCondition},
        conditionTurns: {
          ...characterState.conditionTurns,
          ragingCondition: hasPersistentRage ? 100 : 2,
        },
        clearConcentration: true,
      ),
    );
    if (character.levelInClass('Barbarian') >= 7) {
      offerFeatureMovement(
        feature: 'Instinctive Pounce',
        movementPrompt: 'as you enter Rage.',
        detail:
            'Movement taken as part of the same Bonus Action that started Rage.',
      );
    }
  }

  void offerRemarkableAthleteMovement() {
    if (character.championLevel < 3 || currentMode != CharacterMode.combat) {
      return;
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Remarkable Athlete',
      detail:
          'You can move up to half your Speed without provoking opportunity attacks.',
    );
    offerFeatureMovement(
      feature: 'Remarkable Athlete',
      movementPrompt: 'without provoking opportunity attacks.',
      detail:
          'Movement taken immediately after a critical hit. It does not provoke opportunity attacks.',
    );
  }

  void offerFeatureMovement({
    required String feature,
    required String movementPrompt,
    required String detail,
  }) {
    final maximum = recordedWalkingSpeed ~/ 2;
    if (maximum == 0) return;
    final round = combatRound;
    final movement = turnMovement;
    final state = characterState;
    bool stillAvailable() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        combatRound == round &&
        identical(turnMovement, movement) &&
        identical(characterState, state);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature · Move up to $maximum ft. $movementPrompt'),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'Record move',
          onPressed: () async {
            if (!stillAvailable()) return;
            final feet = await showDialog<int>(
              context: context,
              builder: (_) => StatEditDialog(
                title: '$feature · Feet moved (1 to $maximum)',
                initialValue: maximum,
              ),
            );
            if (!mounted || !stillAvailable() || feet == null) return;
            if (feet > maximum) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$feature allows up to $maximum ft.')),
              );
              return;
            }
            recordSessionEvent(
              SessionEventType.combat,
              '$feature · $feet ft.',
              detail: detail,
            );
          },
        ),
      ),
    );
  }

  Future<void> recordRageEnemySave() async {
    if (!characterState.isRaging ||
        hasPersistentRage ||
        currentMode != CharacterMode.combat) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record enemy saving throw'),
        content: const Text(
          'Did you force an enemy to make a saving throw on your turn? '
          'Resolve the effect and its costs at the table. This records Rage extension only.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enemy forced to save'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !characterState.isRaging ||
        hasPersistentRage ||
        currentMode != CharacterMode.combat) {
      return;
    }
    extendRage();
    recordSessionEvent(
      SessionEventType.combat,
      'Rage extended by enemy save',
      detail: 'An enemy was forced to make a saving throw on your turn.',
    );
  }

  void extendRageWithBonusAction() {
    if (hasPersistentRage ||
        !characterState.isRaging ||
        currentMode != CharacterMode.combat ||
        usedCombatActions.contains(CombatActionCost.bonusAction)) {
      return;
    }
    usedCombatActions.add(CombatActionCost.bonusAction);
    updateCharacterState(
      characterState.copyWith(
        conditionTurns: {...characterState.conditionTurns, ragingCondition: 2},
      ),
    );
  }

  void extendRage() {
    if (hasPersistentRage ||
        characterState.conditionTurns[ragingCondition] == 2) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        conditionTurns: {...characterState.conditionTurns, ragingCondition: 2},
      ),
    );
  }

  void applySecondWind(Map<String, int> resourceValues) {
    if (!characterState.canConcentrate) return;
    final inCombat = currentMode == CharacterMode.combat;
    if (inCombat && usedCombatActions.contains(CombatActionCost.bonusAction)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bonus Action already used this turn.')),
      );
      return;
    }
    final roll = diceRoller.rollDie(10);
    final fighterLevel = character.levelInClass('Fighter');
    final bonus = fighterLevel > 0 ? fighterLevel : character.level;
    final hp = (characterState.currentHp + roll + bonus).clamp(
      0,
      characterState.maxHp,
    );
    final recovered = hp - characterState.currentHp;
    if (inCombat) usedCombatActions.add(CombatActionCost.bonusAction);
    updateCharacterState(
      characterState.copyWith(currentHp: hp, resourceValues: resourceValues),
    );
    addRollNotice(
      title: 'Second Wind',
      calculation: '1d10 ($roll) + $bonus = ${roll + bonus}',
      total: recovered,
      detail: fighterLevel >= 5 && inCombat
          ? 'HP recovered · Tactical Shift lets you move up to half your Speed without provoking opportunity attacks.'
          : 'HP recovered',
      tone: RollNoticeTone.normal,
    );
    if (fighterLevel >= 5 && inCombat) {
      offerFeatureMovement(
        feature: 'Tactical Shift',
        movementPrompt: 'without provoking opportunity attacks.',
        detail:
            'Movement taken as part of the Second Wind Bonus Action. It does not provoke opportunity attacks.',
      );
    }
  }

  Map<String, Weapon> masteryWeapons({required bool selected}) {
    final builtIn = BuiltInClass.named(character.characterClass);
    if (builtIn == null || !builtIn.hasWeaponMastery) return {};
    final known = {
      for (final weapon in character.weapons)
        if (weapon.mastery != null) WeaponMastery.weaponType(weapon.name),
    };
    return {
      for (final weapon in character.weapons)
        if (known.contains(WeaponMastery.weaponType(weapon.name)) == selected &&
            (selected || builtIn.allowsMastery(weapon.name)))
          WeaponMastery.weaponType(weapon.name): weapon,
    };
  }

  bool get hasOpenWeaponMastery {
    final primary = BuiltInClass.named(character.characterClass);
    if (primary == null || !primary.hasWeaponMastery) return false;
    final level = character.levelInClass(primary.label);
    return level > 0 &&
        masteryWeapons(selected: true).length <
            primary.weaponMasteryLimit(level) &&
        masteryWeapons(selected: false).isNotEmpty;
  }

  Future<void> chooseStartingMastery() async {
    final choices = masteryWeapons(selected: false);
    final next = await chooseMasteryWeapon('Choose a Weapon Mastery', choices);
    if (!mounted ||
        next == null ||
        !hasOpenWeaponMastery ||
        !masteryWeapons(selected: false).containsKey(next)) {
      return;
    }
    final updated = character.copyWith(
      weapons: [
        for (final weapon in character.weapons)
          if (WeaponMastery.weaponType(weapon.name) == next)
            weapon.withMastery(WeaponMastery.forWeapon(next))
          else
            weapon,
      ],
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Weapon Mastery learned',
      detail:
          '${choices[next]!.name} · ${WeaponMastery.forWeapon(next)!.label}',
    );
  }

  Future<void> changeMasteryAfterRest() async {
    final known = masteryWeapons(selected: true);
    final choices = masteryWeapons(selected: false);
    final previous = await chooseMasteryWeapon(
      'Replace a Weapon Mastery',
      known,
    );
    if (!mounted || previous == null) return;
    final next = await chooseMasteryWeapon('Choose a Weapon Mastery', choices);
    if (!mounted || next == null) return;
    final updated = character.copyWith(
      weapons: [
        for (final weapon in character.weapons)
          switch (WeaponMastery.weaponType(weapon.name)) {
            final name when name == previous => weapon.withMastery(null),
            final name when name == next => weapon.withMastery(
              WeaponMastery.forWeapon(name),
            ),
            _ => weapon,
          },
      ],
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.rest,
      'Weapon Mastery changed',
      detail: '${known[previous]!.name} → ${choices[next]!.name}',
    );
  }

  Future<String?> chooseMasteryWeapon(
    String title,
    Map<String, Weapon> weapons,
  ) => showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final entry in weapons.entries)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, entry.key),
            child: Text(entry.value.name),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Keep current choices'),
        ),
      ],
    ),
  );

  Future<void> changeHighElfCantripAfterRest() async {
    final origin = character.origin;
    if (origin == null ||
        !origin.managedGrants ||
        origin.speciesId != 'elf' ||
        origin.lineage != 'High Elf') {
      return;
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('High Elf · Long Rest cantrip'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Long Rest completed. Keep ${origin.highElfCantrip}, or replace the lineage cantrip with a Wizard cantrip. Class and other origin spells stay unchanged.',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep current cantrip'),
          ),
          for (final entry in originSpellMetadata.entries)
            if (entry.value['level'] == 0 &&
                (entry.value['classes'] as List).contains('Wizard') &&
                entry.key != origin.highElfCantrip)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, entry.key),
                child: Text(entry.key),
              ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    final updated = replaceHighElfCantrip(character, selected);
    character = character.copyWith(origin: updated.origin);
    saveSpellChanges(updated.spells, characterState.pinnedActionKeys);
    recordSessionEvent(
      SessionEventType.rest,
      'High Elf cantrip replaced',
      detail:
          '${origin.highElfCantrip} → $selected. Casting ability unchanged.',
    );
  }

  List<String> get musicianInstruments {
    final origin = character.origin;
    if (origin == null ||
        !origin.featSlots.values.contains('musician') ||
        character.proficiencyBonus < 1 ||
        !characterState.canConcentrate) {
      return const [];
    }
    return musicalInstruments.where(origin.toolProficiencies.contains).toList();
  }

  Future<void> performMusicianAfterRest(RestType restType) async {
    final instruments = musicianInstruments;
    if (instruments.isEmpty) return;
    final performance = await showDialog<MusicianPerformance>(
      context: context,
      builder: (context) => MusicianPerformanceDialog(
        performer: character.name,
        maximumAllies: character.proficiencyBonus,
        instruments: instruments,
      ),
    );
    if (!mounted || performance == null || musicianInstruments.isEmpty) return;
    recordSessionEvent(
      SessionEventType.rest,
      'Musician · Heroic Inspiration',
      detail:
          '${restType.label} · ${performance.instrument} · '
          '${performance.allies.join(', ')}. Listening allies gain Heroic Inspiration; '
          'non-stacking pools and any transfer are resolved on their sheets at the table.',
    );
  }

  List<String> get rangerRestSpellOptions =>
      rangerPreparedChoices(character).isEmpty
      ? const []
      : rangerAdvancementSpellOptions(
          character,
          character.levelInClass('Ranger'),
          character.spells,
        );

  List<String> get paladinRestSpellOptions =>
      paladinPreparedChoices(character).isEmpty
      ? const []
      : paladinAdvancementSpellOptions(character, character.spells);

  Future<void> changeClassPreparationsAfterRest(BuiltInClass type) async {
    final catalog = preparedCatalogOptions(type, character);
    if (catalog.isEmpty) return;
    final baseline = character;
    final supported = catalog.map(Spell.normalizedName).toSet();
    final singleClass =
        character.characterClass == type.label &&
        character.additionalClassLevels.isEmpty;
    final prefix = preparedCatalogSpellPrefix(type);
    final current = <String, Spell>{
      for (final spell in baseline.spells)
        if (spell.prepared &&
            !spell.isClassGrant &&
            supported.contains(Spell.normalizedName(spell.name)) &&
            (spell.id.startsWith(prefix) ||
                (singleClass &&
                    (spell.castingAbility == null ||
                        spell.castingAbility == Ability.wisdom))))
          Spell.normalizedName(spell.name): spell,
    };
    final currentIds = current.values.map((spell) => spell.id).toSet();
    final lockedNames = baseline.spells
        .where((spell) => !currentIds.contains(spell.id))
        .map((spell) => Spell.normalizedName(spell.name))
        .toSet();
    final choices = {
      for (final name in catalog)
        if (!lockedNames.contains(Spell.normalizedName(name)) ||
            current.containsKey(Spell.normalizedName(name)))
          Spell.normalizedName(name): name,
    };
    final limit = quickSpellCount(
      type,
      startingLevel: character.levelInClass(type.label),
    );
    final picked = {...current.keys};
    var query = '';
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) {
          final visible = choices.entries
              .where((entry) => entry.key.contains(query))
              .toList();
          return AlertDialog(
            title: Text('Prepare ${type.label} spells'),
            content: SizedBox(
              width: 400,
              height: math.min(420.0, MediaQuery.sizeOf(context).height * 0.48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${picked.length} of $limit prepared'),
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Search ${type.label} spells',
                    ),
                    onChanged: (value) =>
                        refresh(() => query = Spell.normalizedName(value)),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final entry = visible[index];
                        final checked = picked.contains(entry.key);
                        return CheckboxListTile(
                          title: Text(entry.value),
                          subtitle: Text(
                            'Level ${preparedCatalogSpellLevel(entry.value)}',
                          ),
                          value: checked,
                          onChanged: checked || picked.length < limit
                              ? (value) => refresh(() {
                                  if (value == true) {
                                    picked.add(entry.key);
                                  } else {
                                    picked.remove(entry.key);
                                  }
                                })
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Keep current spells'),
              ),
              FilledButton(
                onPressed: picked.length == limit
                    ? () => Navigator.pop(context, Set<String>.of(picked))
                    : null,
                child: const Text('Save preparations'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted ||
        selected == null ||
        !identical(character, baseline) ||
        (selected.length == current.length &&
            selected.every(current.containsKey))) {
      return;
    }
    final added = selected.difference(current.keys.toSet());
    final retained = selected.intersection(current.keys.toSet());
    final removedIds = {
      for (final entry in current.entries)
        if (!retained.contains(entry.key)) entry.value.id,
    };
    saveSpellChanges([
      ...baseline.spells.where((spell) => !removedIds.contains(spell.id)),
      for (final key in added) preparedCatalogSpell(type, choices[key]!),
    ], characterState.pinnedActionKeys);
    recordSessionEvent(
      SessionEventType.rest,
      '${type.label} preparations changed',
      detail: '${added.length} added and ${removedIds.length} replaced.',
    );
  }

  Future<void> changePreparedSpellAfterRest(
    String className, {
    required List<Spell> Function(Character) preparedChoices,
    required List<String> Function() availableOptions,
    required Spell Function(String) createSpell,
  }) async {
    final choices = preparedChoices(character);
    final options = availableOptions();
    if (options.isEmpty) return;
    final removed = await showDialog<Spell>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Replace a prepared $className spell'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: Text('Keep current $className spells'),
          ),
          for (final spell in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, spell),
              child: Text(spell.name),
            ),
        ],
      ),
    );
    if (!mounted || removed == null) return;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Replace ${removed.name}'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          for (final name in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, name),
              child: Text(name),
            ),
        ],
      ),
    );
    if (!mounted ||
        selected == null ||
        !availableOptions().contains(selected) ||
        !preparedChoices(character).any((spell) => spell.id == removed.id)) {
      return;
    }
    final replacement = createSpell(selected);
    final pins = {...characterState.pinnedActionKeys};
    if (pins.remove(removed.actionKey)) pins.add(replacement.actionKey);
    saveSpellChanges([
      for (final spell in character.spells)
        spell.id == removed.id ? replacement : spell,
    ], pins);
    recordSessionEvent(
      SessionEventType.rest,
      '$className spell replaced',
      detail: '${removed.name} → ${replacement.name}',
    );
  }

  Future<void> takeRest(RestType restType) async {
    if (characterState.exhaustionLevel >= 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Six Exhaustion levels cause death. Resolve revival at the table before resting.',
          ),
        ),
      );
      return;
    }
    final canRecoverSlots =
        restType == RestType.shortRest &&
        landDruidLevel >= 6 &&
        !characterState.naturalRecoveryUsed &&
        naturalRecoverySlots.isNotEmpty;
    final canChangeMastery =
        restType == RestType.longRest &&
        masteryWeapons(selected: true).isNotEmpty &&
        masteryWeapons(selected: false).isNotEmpty;
    final preview = RestPlan.forCharacter(
      type: restType,
      character: character,
      currentState: characterState,
    );
    final canSpend =
        restType == RestType.shortRest &&
        characterState.currentHp > 0 &&
        characterState.currentHp < characterState.maxHp;
    var useSorcerousRestoration = false;
    final reviewPreparations = <BuiltInClass>{};
    var replaceKnownForm = false;
    final counts = await showDialog<Map<int, int>>(
      context: context,
      builder: (context) => RestConfirmationDialog(
        plan: preview,
        additionalBenefits: [
          if (expendedBeastAttacks.isNotEmpty)
            'Recharge expended Beast abilities',
          if (restType == RestType.longRest &&
              usedBeastDailyAbilities.isNotEmpty)
            'Restore used Beast daily abilities',
          if (musicianInstruments.isNotEmpty)
            'Offer Musician performance for up to ${character.proficiencyBonus} listening allies',
          if (bookOfShadowsOptions.isNotEmpty)
            'Offer to conjure a Book of Shadows',
          if (characterState.gazeOfTwoMindsConnection != null)
            'End the Gaze of Two Minds connection',
          if (luckyAdvantageArmed)
            'Cancel pending Lucky without spending a Luck Point',
          if (restType == RestType.longRest &&
              rangerRestSpellOptions.isNotEmpty)
            'Offer one prepared Ranger spell replacement',
          if (restType == RestType.longRest &&
              paladinRestSpellOptions.isNotEmpty)
            'Offer one prepared Paladin spell replacement',
        ],
        sorcerousRestorationAmount: preview.sorcerousRestorationAmount(
          character,
        ),
        onSorcerousRestorationChanged: (value) =>
            useSorcerousRestoration = value,
        preparationClasses: [
          if (restType == RestType.longRest)
            for (final type in fullPreparationClasses)
              if (preparedCatalogOptions(type, character).isNotEmpty) type,
        ],
        onPreparationChanged: (type, selected) {
          if (selected) {
            reviewPreparations.add(type);
          } else {
            reviewPreparations.remove(type);
          }
        },
        onKnownFormReplacementChanged:
            restType == RestType.longRest && canReplaceKnownFormAtRest
            ? (value) => replaceKnownForm = value
            : null,
        canChangeMastery: canChangeMastery,
        canChooseDruidLand:
            restType == RestType.longRest && landDruidLevel >= 3,
        canUseNaturalRecovery: canRecoverSlots,
        availableHitDice: canSpend
            ? RestPlan.availableHitDiceBySize(character, characterState)
            : const {},
      ),
    );
    if (!mounted || counts == null) return;

    var plan =
        RestPlan.forCharacter(
          type: restType,
          character: character,
          currentState: characterState,
        ).spendHitDice(
          character: character,
          countsBySize: counts,
          roller: diceRoller,
        );
    if (useSorcerousRestoration) plan = plan.recoverSorceryPoints(character);
    resetTurnMovement();
    brutalStrike = BrutalStrikeState.available;
    vexTargets.clear();
    studiedAttackTargets.clear();
    armedStudiedAttackTarget = null;
    pendingStudiedAttack = null;
    targetMasteryEffects.clear();
    proneTargetAttack = null;
    armedLitTarget = null;
    armedVexTarget = null;
    if (restType == RestType.longRest) usedBeastDailyAbilities = {};
    expendedBeastAttacks = {};
    beastMultiattackRemaining = {};
    pendingPreciseHunterTarget = null;
    luckyAdvantageArmed = false;
    levelledSpellCastThisTurn = false;
    concentrationStartedThisTurn = false;
    quickenedSpellUsedThisTurn = false;
    apotheosisUsedThisTurn = false;
    apotheosisArmed = false;
    peerlessSkillRoll = null;
    darkLuckRoll = null;
    pendingClericVitalitySpellId = null;
    updateCharacterState(
      plan.updatedState.endGazeOfTwoMinds(),
      completedRest: true,
    );
    recordSessionEvent(
      SessionEventType.rest,
      '${restType.label} completed',
      detail: plan.changes.isEmpty
          ? 'No resources needed recovery'
          : plan.changes.join(' | '),
    );
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${restType.label} complete')));
    if (mounted) await performMusicianAfterRest(restType);
    if (mounted) await offerBookOfShadowsAfterRest();
    if (!mounted) return;
    if (canChangeMastery) await changeMasteryAfterRest();
    if (restType == RestType.longRest && mounted && landDruidLevel >= 3) {
      await chooseDruidLand();
    }
    if (canRecoverSlots && mounted) await useNaturalRecovery();
    if (restType == RestType.longRest && mounted) {
      await changeHighElfCantripAfterRest();
      for (final type in reviewPreparations) {
        if (!mounted) return;
        await changeClassPreparationsAfterRest(type);
      }
      if (mounted && replaceKnownForm) {
        await manageKnownWildShapeForms(afterLongRest: true);
      }
      if (mounted) {
        await changePreparedSpellAfterRest(
          'Ranger',
          preparedChoices: rangerPreparedChoices,
          availableOptions: () => rangerRestSpellOptions,
          createSpell: rangerAdvancementSpell,
        );
      }
      if (mounted) {
        await changePreparedSpellAfterRest(
          'Paladin',
          preparedChoices: paladinPreparedChoices,
          availableOptions: () => paladinRestSpellOptions,
          createSpell: paladinAdvancementSpell,
        );
      }
      if (mounted) await changeWizardMasteryAfterRest();
    }
  }

  List<Spell> get wizardMasteredSpells =>
      character.spells.where(character.isWizardMasteredSpell).toList();

  List<Spell> get wizardSignatureChoices {
    final names = character.wizardSignatureSpells
        .map((spell) => Spell.normalizedName(spell.name))
        .toSet();
    return [
      for (final spell in character.spells)
        if (spell.isWizardSignatureCandidate &&
            names.add(Spell.normalizedName(spell.name)))
          spell,
    ];
  }

  bool get canChooseWizardSignature =>
      character.levelInClass('Wizard') >= 20 &&
      character.wizardSignatureSpells.length < 2 &&
      wizardSignatureChoices.isNotEmpty;

  Future<void> chooseWizardSignature() async {
    if (!canChooseWizardSignature) return;
    final ids = character.wizardSignatureSpells
        .map((spell) => spell.id)
        .toSet();
    final choices = wizardSignatureChoices;
    while (ids.length < 2 && choices.isNotEmpty) {
      final choice = await showDialog<Spell>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Choose a Signature Spell'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Choose a third-level Wizard spell from your spellbook. It stays prepared and has one free cast per Short or Long Rest.',
              ),
            ),
            for (final spell in choices)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, spell),
                child: Text(spell.name),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || choice == null) return;
      ids.add(choice.id);
      choices.remove(choice);
    }
    character = character.copyWith(wizardSignatureSpellIds: ids);
    saveSpellChanges(character.spells, characterState.pinnedActionKeys);
  }

  int? get pendingMysticArcanumTier =>
      warlockArcanumTiers(character.levelInClass('Warlock'))
          .where(
            (tier) => !character.spells.any(
              (spell) => spell.isMysticArcanum && spell.level == tier,
            ),
          )
          .firstOrNull;

  Future<WarlockInvocation?> pickWarlockInvocation(
    String title,
    Iterable<WarlockInvocation> choices,
  ) => showDialog<WarlockInvocation>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final choice in choices)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, choice),
            child: Text(choice.label),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  Map<String, int> get bookOfShadowsOptions {
    if (!hasPactOfTheTome(character) ||
        (characterState.currentHp == 0 &&
            characterState.deathSaveFailures >= 3)) {
      return {};
    }
    final options = pactTomeSpellOptions(character);
    if (options.values.where((level) => level == 0).length < 3 ||
        options.values.where((level) => level == 1).length < 2) {
      return {};
    }
    return options;
  }

  Future<void> offerBookOfShadowsAfterRest() async {
    final options = bookOfShadowsOptions;
    if (options.isEmpty) return;
    final selected = await Navigator.push<Set<String>>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ScaffoldMessenger(child: BookOfShadowsPicker(options: options)),
      ),
    );
    if (!mounted ||
        selected == null ||
        !isCompletePactTomeSelection(
          pactTomeSpellOptions(character),
          selected,
        )) {
      return;
    }
    saveSpellChanges(
      [
        for (final spell in character.spells)
          if (!spell.isPactTomeSpell) spell,
        for (final name in selected) pactTomeSpell(name),
      ],
      characterState.pinnedActionKeys,
      giftOfTheProtectorsNames: const {},
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Book of Shadows conjured',
      detail: selected.join(', '),
    );
  }

  Future<void> chooseWarlockInvocation() async {
    final eligible = availableWarlockInvocations(character);
    if (eligible.isEmpty) return;
    final invocation = await pickWarlockInvocation(
      'Choose an Eldritch Invocation',
      eligible,
    );
    if (!mounted ||
        invocation == null ||
        !availableWarlockInvocations(character).contains(invocation)) {
      return;
    }
    character = character.copyWith(
      features: [...character.features, invocation.feature],
      warlockInvocationThroughLevel:
          character.warlockInvocationThroughLevel ??
          character.levelInClass('Warlock'),
    );
    saveSpellChanges(character.spells, characterState.pinnedActionKeys);
  }

  Future<void> changeWarlockInvocation() async {
    if (warlockInvocationReplacements(character) == 0) return;
    final old = await pickWarlockInvocation(
      'Replace an Eldritch Invocation',
      replaceableWarlockInvocations(character),
    );
    if (!mounted || old == null) return;
    final replacement = await pickWarlockInvocation(
      'Replace ${old.label}',
      warlockInvocationAlternatives(character, replacing: old),
    );
    if (!mounted ||
        replacement == null ||
        warlockInvocationReplacements(character) == 0 ||
        !replaceableWarlockInvocations(character).contains(old) ||
        !warlockInvocationAlternatives(
          character,
          replacing: old,
        ).contains(replacement)) {
      return;
    }
    character = replaceWarlockInvocation(character, old, replacement);
    saveSpellChanges(character.spells, characterState.pinnedActionKeys);
    recordSessionEvent(
      SessionEventType.resource,
      'Eldritch Invocation replaced',
      detail: '${old.label} → ${replacement.label}',
    );
  }

  Future<void> chooseEpicBoon() async {
    final choices = availableEpicBoons(character);
    if (choices.isEmpty) return;
    final boon = await showDialog<EpicBoon>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose Epic Boon'),
        children: [
          for (final boon in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, boon),
              child: Text(boon.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        boon == null ||
        !availableEpicBoons(character).contains(boon)) {
      return;
    }
    final ability = await showDialog<Ability>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(boon.label),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '${boon.guidance}\n\nIncrease one eligible ability score by 1.',
            ),
          ),
          for (final ability in eligibleEpicBoonAbilities(character, boon))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, ability),
              child: Text(
                '${ability.label} · ${character.scoreFor(ability)} → ${character.scoreFor(ability) + 1}',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        ability == null ||
        !availableEpicBoons(character).contains(boon) ||
        !eligibleEpicBoonAbilities(character, boon).contains(ability)) {
      return;
    }
    final previous = character;
    final updated = applyEpicBoon(previous, boon, ability);
    final hpIncrease = updated.maxHp - previous.maxHp;
    final initiativeIncrease =
        updated.initiativeModifier - previous.initiativeModifier;
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    updateCharacterState(
      characterState.copyWith(
        maxHp: characterState.maxHp + hpIncrease,
        currentHp:
            characterState.currentHp +
            (characterState.currentHp > 0 ? hpIncrease : 0),
        initiativeModifier:
            characterState.initiativeModifier + initiativeIncrease,
      ),
    );
  }

  bool get canUseBoonOfFate =>
      character.epicBoon == EpicBoon.fate &&
      character.level >= 19 &&
      characterState.deathSaveFailures < 3 &&
      characterState.exhaustionLevel < 6 &&
      remainingUses(boonOfFateResource) > 0;

  Future<void> useBoonOfFate() async {
    if (!canUseBoonOfFate) return;
    final sign = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Improve Fate'),
        content: const Text(
          'Confirm that you or a creature within 60 feet just succeeded or failed on a D20 Test. Apply the bonus or penalty to that roll at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, -1),
            child: const Text('Subtract 2d4'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 1),
            child: const Text('Add 2d4'),
          ),
        ],
      ),
    );
    if (!mounted ||
        sign == null ||
        !canUseBoonOfFate ||
        !spendCastResource(boonOfFateResource.id)) {
      return;
    }
    final roll = const DiceExpression(
      diceCount: 2,
      dieSides: 4,
    ).roll('Improve Fate', diceRoller);
    addRollNotice(
      title: 'Improve Fate',
      calculation: '2d4 (${roll.dice.join(' + ')})',
      total: roll.total * sign,
      tone: RollNoticeTone.normal,
      detail: sign == 1
          ? 'Bonus to the confirmed D20 Test'
          : 'Penalty to the confirmed D20 Test',
    );
  }

  bool get canUseStrokeOfLuck {
    final resource = resourceWithId(strokeOfLuckResourceId);
    return resource != null &&
        character.levelInClass('Rogue') >= 20 &&
        characterState.deathSaveFailures < 3 &&
        characterState.exhaustionLevel < 6 &&
        remainingUses(resource) > 0;
  }

  Future<void> useStrokeOfLuck() async {
    if (!canUseStrokeOfLuck) return;
    final roll = strokeOfLuckRoll;
    final attackKey = strokeOfLuckAttackKey;
    final choose = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stroke of Luck'),
        content: Text(
          'Confirm that you just failed a D20 Test. Change the die to 20 and keep the test’s modifiers. '
          '${roll == null ? 'Resolve the new result at the table.' : '${roll.label} rolled ${roll.naturalRoll} for a total of ${roll.total}.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (roll != null)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Use on this failed test'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Use on a failed test at the table'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choose == null ||
        !canUseStrokeOfLuck ||
        (choose && (roll == null || !identical(roll, strokeOfLuckRoll))) ||
        !spendCastResource(strokeOfLuckResourceId)) {
      return;
    }
    strokeOfLuckRoll = null;
    strokeOfLuckAttackKey = null;
    final adjusted = choose ? roll : null;
    final critical = adjusted != null && attackKey != null;
    if (critical) pendingCriticalActionKey = attackKey;
    addRollNotice(
      title: 'Stroke of Luck',
      calculation: adjusted == null
          ? 'D20 result 20'
          : 'd20 20 ${adjusted.displayModifier}',
      total: 20 + (adjusted?.modifier ?? 0),
      tone: critical ? RollNoticeTone.criticalSuccess : RollNoticeTone.normal,
      detail: critical
          ? 'Critical hit · Roll the attack’s damage'
          : 'Use the new d20 result to resolve the failed test.',
    );
  }

  Future<void> chooseMysticArcanum() async {
    final tier = pendingMysticArcanumTier;
    if (tier == null) return;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Mystic Arcanum · Level $tier'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose a Warlock spell. Cast it once per Long Rest using Mystic Arcanum.',
            ),
          ),
          for (final name in mysticArcanumOptions(tier))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, name),
              child: Text(name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || name == null || pendingMysticArcanumTier != tier) return;
    saveSpellChanges([
      ...character.spells,
      mysticArcanumSpell(name),
    ], characterState.pinnedActionKeys);
  }

  List<Spell> wizardMasteryChoices(int level) => [
    for (final spell in character.spells)
      if (spell.level == level &&
          spell.isWizardMasteryCandidate &&
          !character.isWizardMasteredSpell(spell))
        spell,
  ];

  bool get canChooseWizardMastery =>
      character.levelInClass('Wizard') >= 18 &&
      [1, 2].any(
        (tier) =>
            !wizardMasteredSpells.any((spell) => spell.level == tier) &&
            wizardMasteryChoices(tier).isNotEmpty,
      );

  Future<Spell?> chooseWizardMasterySpell(int tier) => showDialog<Spell>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text('Spell Mastery · Level $tier'),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Confirm a Wizard spell from your spellbook with a casting time of one Action. You can cast it at its lowest level without a spell slot.',
          ),
        ),
        for (final spell in wizardMasteryChoices(tier))
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, spell),
            child: Text(spell.name),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  Future<void> chooseWizardMastery() async {
    if (!canChooseWizardMastery) return;
    final spells = wizardMasteredSpells;
    for (final tier in [1, 2]) {
      if (spells.any((spell) => spell.level == tier) ||
          wizardMasteryChoices(tier).isEmpty) {
        continue;
      }
      final choice = await chooseWizardMasterySpell(tier);
      if (!mounted || choice == null) return;
      spells.add(choice);
    }
    applyWizardMastery(spells);
  }

  void applyWizardMastery(List<Spell> mastered, {Spell? previous}) {
    final ids = mastered.map((spell) => spell.id).toSet();
    character = character.copyWith(wizardMasteredSpellIds: ids);
    saveSpellChanges([
      for (final spell in character.spells)
        if (spell.id == previous?.id) spell.withPrepared(false) else spell,
    ], characterState.pinnedActionKeys);
  }

  Future<void> changeWizardMasteryAfterRest() async {
    if (character.levelInClass('Wizard') < 18) return;
    final spells = wizardMasteredSpells;
    final eligible = spells
        .where((spell) => wizardMasteryChoices(spell.level).isNotEmpty)
        .toList();
    if (eligible.isEmpty) return;
    final previous = await showDialog<Spell>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Spell Mastery · Long Rest'),
        children: [
          for (final spell in eligible)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, spell),
              child: Text('Replace ${spell.name}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep mastered spells'),
          ),
        ],
      ),
    );
    if (!mounted || previous == null) return;
    final next = await chooseWizardMasterySpell(previous.level);
    if (!mounted || next == null) return;
    applyWizardMastery([
      for (final spell in spells)
        if (spell.id == previous.id) next else spell,
    ], previous: previous);
  }

  List<(int, CharacterResource)> get naturalRecoverySlots => [
    for (final resource in character.resources)
      if (spellSlotLevel(resource) case final level?
          when level <= 5 &&
              resource.rechargePeriod == RechargePeriod.longRest &&
              remainingUses(resource) < resource.maximum)
        (level, resource),
  ];

  List<(int, CharacterResource)> get arcaneRecoverySlots => [
    for (final resource in character.resources)
      for (var level = 1; level <= 5; level++)
        if ((resource.id == spellSlotId(level) ||
                resource.id == 'level_${level}_slots') &&
            resource.rechargePeriod == RechargePeriod.longRest &&
            remainingUses(resource) < resource.maximum)
          (level, resource),
  ];

  Future<void> useMemorizeSpell() async {
    bool canUse() =>
        mounted &&
        currentMode != CharacterMode.combat &&
        character.levelInClass('Wizard') >= 5 &&
        characterState.canConcentrate &&
        characterState.memorizeSpellAvailable;
    if (!canUse()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Finish a Short Rest to use Memorize Spell once.'),
        ),
      );
      return;
    }
    bool eligible(Spell spell) =>
        spell.level > 0 &&
        !character.isAlwaysPreparedSpell(spell) &&
        (spell.castingAbility == null ||
            spell.castingAbility == Ability.intelligence);
    Future<Spell?> choose(bool prepared) => showDialog<Spell>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          prepared
              ? 'Memorize Spell · Replace prepared spell'
              : 'Memorize Spell · Prepare from spellbook',
        ),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose a level 1+ Wizard spell from your spellbook. Confirm class ownership and any always-prepared feature restrictions at the table.',
            ),
          ),
          for (final spell in character.spells.where(
            (spell) => eligible(spell) && spell.prepared == prepared,
          ))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, spell),
              child: Text('${spell.name} · Level ${spell.level}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    final previous = await choose(true);
    if (!mounted || previous == null || !canUse()) return;
    final next = await choose(false);
    if (!mounted || next == null || !canUse()) return;
    if (!character.spells.any(
          (spell) => spell.id == previous.id && spell.prepared,
        ) ||
        !character.spells.any(
          (spell) => spell.id == next.id && !spell.prepared,
        )) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Memorize Spell · Confirm swap'),
        content: Text(
          'Replace ${previous.name} with ${next.name} as one prepared Wizard spell after the completed Short Rest. Confirm both are eligible spellbook spells and the old spell is not always prepared by another feature. Spell slots, ongoing concentration and summons are preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm eligible Wizard spell swap'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    updateCharacterState(
      characterState.copyWith(memorizeSpellAvailable: false),
    );
    saveSpellChanges([
      for (final spell in character.spells)
        if (spell.id == previous.id)
          spell.withPrepared(false)
        else if (spell.id == next.id)
          spell.withPrepared(true)
        else
          spell,
    ], characterState.pinnedActionKeys);
    recordSessionEvent(
      SessionEventType.rest,
      'Memorize Spell',
      detail:
          '${previous.name} → ${next.name}. One prepared spell replaced after Short Rest.',
    );
  }

  Future<void> useArcaneRecovery() async {
    final resource = character.resources
        .where((r) => r.id == arcaneRecoveryResourceId)
        .firstOrNull;
    final budget = (character.levelInClass('Wizard') + 1) ~/ 2;
    bool canUse() =>
        mounted &&
        currentMode != CharacterMode.combat &&
        budget > 0 &&
        resource != null &&
        remainingUses(resource) > 0 &&
        arcaneRecoverySlots.any((entry) => entry.$1 <= budget);
    if (!canUse()) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arcane Recovery'),
        content: Text(
          'Confirm you just finished a Short Rest studying your spellbook. Recover up to $budget spell slot levels; each slot must be level 5 or lower. Once per Long Rest. Pact Magic and temporary feature-created slots are excluded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Short Rest finished · Choose slots'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true || !canUse()) return;
    await useNaturalRecovery(arcane: true);
  }

  Future<void> chooseFiendishResilience() async {
    bool eligible() =>
        character.hasFiendishResilience &&
        currentMode == CharacterMode.exploration &&
        characterState.canConcentrate &&
        characterState.fiendishResilienceAvailable;
    if (!eligible()) return;
    final choice = await showDialog<IncomingDamageType>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Fiendish Resilience · After Rest'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose one damage type after finishing a Short or Long Rest. Force cannot be chosen. The resistance lasts until you choose a different type after another rest. Incoming damage must specify its type; resistances do not stack.',
            ),
          ),
          for (final type in IncomingDamageType.values.where(
            (type) =>
                type != IncomingDamageType.force &&
                type != IncomingDamageType.other,
          ))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, type),
              child: Text(type.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !eligible() ||
        choice == IncomingDamageType.force ||
        choice == IncomingDamageType.other) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        fiendishResistance: choice,
        fiendishResilienceAvailable: false,
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Fiendish Resilience',
      detail:
          '${choice.label} Resistance chosen after rest. No action or resource spent; select another type after your next Short or Long Rest.',
    );
  }

  bool get hasDarkOnesBlessing =>
      character.levelInClass('Warlock') >= 3 &&
      character.subclasses['Warlock'] == 'Fiend Patron';

  bool get darkOnesBlessingAvailable =>
      hasDarkOnesBlessing &&
      !(characterState.currentHp == 0 && characterState.deathSaveFailures >= 3);

  Future<void> useDarkOnesBlessing() async {
    if (!darkOnesBlessingAvailable) return;
    final level = character.levelInClass('Warlock');
    final charisma = character.abilityModifierFor(Ability.charisma);
    final grant = (level + charisma).clamp(1, 999999);
    final trigger = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dark One’s Blessing · Confirm enemy'),
        content: Text(
          'Confirm an enemy was just reduced to 0 HP. Gain $grant temporary HP: Warlock $level + Charisma $charisma, minimum 1. '
          'If someone else reduced it to 0 HP, that enemy must be within 10 feet of you. '
          'Temporary HP do not heal or stack; keep a higher existing amount. This spends no action or resource.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, 'You reduced an enemy to 0 HP'),
            child: const Text('Enemy reduced by you'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              'Another creature reduced an enemy within 10 feet to 0 HP',
            ),
            child: const Text('Nearby enemy reduced by another'),
          ),
        ],
      ),
    );
    if (!mounted || trigger == null || !darkOnesBlessingAvailable) return;
    final previous = characterState.temporaryHp;
    final temporary = previous > grant ? previous : grant;
    updateCharacterState(characterState.copyWith(temporaryHp: temporary));
    recordSessionEvent(
      SessionEventType.health,
      'Dark One’s Blessing',
      detail:
          '$trigger · Warlock $level + Charisma $charisma → $grant temporary HP (minimum 1). '
          '${previous > grant ? 'Kept higher existing temporary HP: $previous.' : 'Temporary HP set to $temporary.'} No action or resource spent.',
    );
  }

  CharacterResource? get magicalCunningPactPool {
    final expected = spellSlotsForClass(
      'Warlock',
      character.levelInClass('Warlock'),
    ).firstOrNull;
    if (expected == null) return null;
    final level = spellSlotLevel(expected);
    if (level == null) return null;
    final pact = character.resources
        .where(
          (resource) =>
              resource.id == pactSlotId(level) &&
              resource.rechargePeriod == RechargePeriod.shortRest,
        )
        .firstOrNull;
    return pact ??
        character.resources
            .where(
              (resource) =>
                  resource.id == spellSlotId(level) &&
                  resource.rechargePeriod == RechargePeriod.shortRest &&
                  resource.name.toLowerCase().contains('pact'),
            )
            .firstOrNull;
  }

  bool get hasHurlThroughHell =>
      character.levelInClass('Warlock') >= 14 &&
      character.subclasses['Warlock'] == 'Fiend Patron';

  bool get hurlThroughHellAvailable {
    final use = resourceWithId(hurlThroughHellResourceId);
    return hasHurlThroughHell &&
        currentMode == CharacterMode.combat &&
        characterState.canConcentrate &&
        !hurlThroughHellUsedThisTurn &&
        use != null &&
        remainingUses(use) > 0;
  }

  Future<void> useHurlThroughHell() async {
    if (!hurlThroughHellAvailable) return;
    final dc =
        8 +
        character.proficiencyBonus +
        character.abilityModifierFor(Ability.charisma);
    final outcome = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hurl Through Hell · Confirm attack hit'),
        content: Text(
          'Confirm you just hit a creature with an attack roll and have not used this feature this turn. '
          'The target makes a DC $dc Charisma save at the table. One use is spent even on a successful save; no extra action or attack is spent. '
          'On failure, it disappears and is incapacitated until the end of your next turn, then returns to its previous space or the nearest unoccupied space. '
          'A non-Fiend also takes 8d10 Psychic damage. This separate save effect does not double on a critical hit. '
          'Track the target, its return and turns outside the app at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'saved'),
            child: const Text('Target saved'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'fiend'),
            child: const Text('Failed · Fiend target'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'failed'),
            child: const Text('Failed · Roll Psychic damage'),
          ),
        ],
      ),
    );
    if (!mounted || outcome == null || !hurlThroughHellAvailable) return;
    hurlThroughHellUsedThisTurn = true;
    if (!spendCastResource(hurlThroughHellResourceId)) {
      hurlThroughHellUsedThisTurn = false;
      return;
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Hurl Through Hell · ${outcome == 'saved' ? 'Target saved' : 'Target banished'}',
      detail: outcome == 'saved'
          ? 'DC $dc Charisma save succeeded. One use spent; no banishment or extra damage.'
          : 'DC $dc Charisma save failed. Target disappears and is incapacitated until the end of your next turn, then returns to its prior space or the nearest unoccupied space. Resolve at the table. ${outcome == 'fiend' ? 'Fiend target: no Psychic damage.' : 'Non-Fiend: apply the separate Psychic damage roll.'}',
    );
    if (outcome == 'failed') {
      final damage = const DiceExpression(
        diceCount: 8,
        dieSides: 10,
      ).roll('Hurl Through Hell', diceRoller);
      addRollNotice(
        title: 'Hurl Through Hell Damage',
        calculation: '8d10 · ${damage.dice.join(' + ')} = ${damage.total}',
        total: damage.total,
        tone: RollNoticeTone.damage,
        detail:
            'Psychic · Separate failed-save effect; no critical doubling. Apply target damage and defenses at the table.',
      );
    }
  }

  bool get restoreHurlThroughHellAvailable {
    final use = resourceWithId(hurlThroughHellResourceId);
    final pool = magicalCunningPactPool;
    return hasHurlThroughHell &&
        characterState.canConcentrate &&
        use != null &&
        remainingUses(use) == 0 &&
        pool != null &&
        remainingUses(pool) > 0;
  }

  Future<void> restoreHurlThroughHell() async {
    if (!restoreHurlThroughHellAvailable) return;
    final pool = magicalCunningPactPool!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Hurl Through Hell'),
        content: Text(
          'Spend one ${pool.name} slot to restore one use. No action is spent. This does not activate the feature or reset its once-per-turn limit. Ordinary spell slots cannot pay this cost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend Pact slot · Restore use'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !restoreHurlThroughHellAvailable ||
        magicalCunningPactPool?.id != pool.id) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          hurlThroughHellResourceId: 1,
          pool.id: remainingUses(pool) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Hurl Through Hell restored',
      detail:
          'One Pact Magic slot spent; no action. The once-per-turn limit is unchanged.',
    );
  }

  bool get magicalCunningAvailable {
    final use = resourceWithId(magicalCunningResourceId);
    final pool = magicalCunningPactPool;
    return currentMode == CharacterMode.exploration &&
        character.levelInClass('Warlock') >= 2 &&
        characterState.canConcentrate &&
        use != null &&
        remainingUses(use) > 0 &&
        pool != null &&
        remainingUses(pool) < pool.maximum;
  }

  int get sorceryPointCapacity {
    final points = resourceWithId(sorceryPointsResourceId);
    return points == null
        ? 0
        : character.levelInClass('Sorcerer').clamp(0, points.maximum);
  }

  bool get innateSorceryActive =>
      character.levelInClass('Sorcerer') >= 1 &&
      characterState.activeConditions.contains(innateSorceryCondition);

  Future<void> chooseElementalAffinity() async {
    if (!character.hasElementalAffinity) return;
    final current = character.elementalAffinity;
    if (current != null) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Elemental Affinity · ${current.label}'),
          content: Text(
            'You have ${current.label} Resistance. When casting a spell that deals ${current.label} damage, you may add your Charisma modifier to one damage roll of that cast. Your damage type choice is saved.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      return;
    }
    final chosen = await showDialog<DraconicAffinity>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Elemental Affinity · Choose damage type'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose your permanent Draconic affinity. Gain Resistance to that type and add Charisma to one matching damage roll of a spell you cast. No action or resource is spent.',
            ),
          ),
          for (final type in DraconicAffinity.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, type),
              child: Text(type.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        chosen == null ||
        !character.hasElementalAffinity ||
        character.elementalAffinity != null) {
      return;
    }
    final updated = character.copyWith(elementalAffinity: chosen);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Elemental Affinity chosen',
      detail:
          '${chosen.label} Resistance and matching spell-damage affinity. No action or resource spent.',
    );
  }

  Future<int> confirmElementalAffinityBonus(
    Spell spell,
    String? damageType,
  ) async {
    final affinity = character.elementalAffinity;
    bool eligible() =>
        mounted &&
        character.hasElementalAffinity &&
        affinity != null &&
        damageType?.trim().toLowerCase() == affinity.name &&
        !elementalAffinityUsedSpellIds.contains(spell.id);
    if (!eligible()) return 0;
    final bonus = character.abilityModifierFor(Ability.charisma);
    if (bonus == 0) return 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Elemental Affinity · Spell damage'),
        content: Text(
          'Add ${bonus >= 0 ? '+' : ''}$bonus Charisma to this ${affinity!.label} damage roll of ${spell.name}? Confirm this belongs to a spell you cast and that you have not applied this bonus to another damage roll of the same cast. '
          'The flat bonus is not doubled on a critical hit and is included before damage is halved on a save. Concurrent casts of the same spell and manually rolled casts need table confirmation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep for another roll'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Apply Charisma bonus'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !eligible() ||
        character.elementalAffinity != affinity) {
      return 0;
    }
    elementalAffinityUsedSpellIds.add(spell.id);
    publishSession();
    return bonus;
  }

  bool get dragonWingsActive =>
      character.hasDragonWings &&
      characterState.activeConditions.contains(dragonWingsCondition);

  bool get dragonWingsAvailable {
    if (dragonWingsActive) return true;
    final use = resourceWithId(dragonWingsResourceId);
    return character.hasDragonWings &&
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction)) &&
        use != null &&
        remainingUses(use) > 0;
  }

  Future<void> toggleDragonWings() async {
    if (!dragonWingsAvailable) return;
    final dismissing = dragonWingsActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          dismissing ? 'Dismiss Dragon Wings?' : 'Activate Dragon Wings?',
        ),
        content: Text(
          dismissing
              ? 'Dismiss your wings with no action or resource cost. Resolve your position and any falling at the table.'
              : 'Spend one Dragon Wings use${currentMode == CharacterMode.combat ? ' and your Bonus Action' : ''}. Gain a Fly Speed of 60 feet for 1 hour, until you dismiss the wings. '
                    'Track flight, movement and elapsed time outside combat at the table. The app counts down 600 tracked turns. This is not a spell and does not require concentration.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(dismissing ? 'Dismiss wings' : 'Activate wings'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !dragonWingsAvailable ||
        dragonWingsActive != dismissing) {
      return;
    }
    if (dismissing) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..remove(dragonWingsCondition),
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Dragon Wings dismissed',
        detail: 'No action spent. Resolve flight and position at the table.',
      );
      return;
    }
    final use = resourceWithId(dragonWingsResourceId)!;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          use.id: remainingUses(use) - 1,
        },
        activeConditions: {
          ...characterState.activeConditions,
          dragonWingsCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          dragonWingsCondition: 600,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Dragon Wings activated',
      detail:
          'One use spent · Fly Speed 60 feet for 1 hour. Flight and outside-combat elapsed time are table-managed.',
    );
  }

  bool get restoreDragonWingsAvailable {
    final use = resourceWithId(dragonWingsResourceId);
    final points = resourceWithId(sorceryPointsResourceId);
    return character.hasDragonWings &&
        characterState.canConcentrate &&
        use != null &&
        remainingUses(use) == 0 &&
        points != null &&
        remainingUses(points) >= 3;
  }

  Future<void> restoreDragonWings() async {
    if (!restoreDragonWingsAvailable) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Dragon Wings?'),
        content: const Text(
          'Spend 3 Sorcery Points to restore one Dragon Wings use, with no action cost. This does not activate, dismiss or extend the wings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend 3 points · Restore use'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !restoreDragonWingsAvailable) {
      return;
    }
    final points = resourceWithId(sorceryPointsResourceId)!;
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          dragonWingsResourceId: 1,
          points.id: remainingUses(points) - 3,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Dragon Wings restored',
      detail:
          '3 Sorcery Points spent · No action. Existing wings and their duration are unchanged.',
    );
  }

  bool get innateSorceryAvailable {
    if (innateSorceryActive) return true;
    if (character.levelInClass('Sorcerer') < 1 ||
        !characterState.canConcentrate ||
        (currentMode == CharacterMode.combat &&
            usedCombatActions.contains(CombatActionCost.bonusAction))) {
      return false;
    }
    final use = resourceWithId(innateSorceryResourceId);
    final points = resourceWithId(sorceryPointsResourceId);
    return (use != null && remainingUses(use) > 0) ||
        (character.levelInClass('Sorcerer') >= 7 &&
            points != null &&
            remainingUses(points) >= 2);
  }

  Future<void> toggleInnateSorcery() async {
    if (!innateSorceryAvailable) return;
    final ending = innateSorceryActive;
    final use = resourceWithId(innateSorceryResourceId);
    final pointCost = use == null || remainingUses(use) <= 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          ending ? 'End Innate Sorcery?' : 'Activate Innate Sorcery?',
        ),
        content: Text(
          ending
              ? 'Record that the effect has ended or its minute elapsed at the table. No action or resource is spent.'
              : 'Spend ${pointCost ? '2 Sorcery Points using Sorcery Incarnate' : 'one Innate Sorcery use'}${currentMode == CharacterMode.combat ? ' and your Bonus Action' : ''}. '
                    'For 1 minute, marked Sorcerer spells gain +1 to their save DC and Advantage on attack rolls. Mark eligible spells in their Spellbook menu. '
                    'The effect lasts 10 tracked turns; track elapsed time outside combat at the table. It does not require concentration. '
                    '${character.levelInClass('Sorcerer') >= 7 ? 'While active, combine two supported Metamagic options in spell details. Unsupported spell metadata and target resolution remain table-managed.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(ending ? 'End effect' : 'Activate effect'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !innateSorceryAvailable ||
        innateSorceryActive != ending) {
      return;
    }
    if (ending) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..remove(innateSorceryCondition),
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Innate Sorcery ended',
        detail: 'Effect ended at the table.',
      );
      return;
    }
    final resource = pointCost
        ? resourceWithId(sorceryPointsResourceId)
        : resourceWithId(innateSorceryResourceId);
    final cost = pointCost ? 2 : 1;
    if (resource == null || remainingUses(resource) < cost) return;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          resource.id: remainingUses(resource) - cost,
        },
        activeConditions: {
          ...characterState.activeConditions,
          innateSorceryCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          innateSorceryCondition: 10,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Innate Sorcery activated',
      detail:
          '${pointCost ? '2 Sorcery Points' : 'One use'} spent · 1 minute. Marked Sorcerer spells: +1 save DC and attack Advantage.',
    );
  }

  List<int> get fontSlotCreationChoices {
    final points = resourceWithId(sorceryPointsResourceId);
    final level = character.levelInClass('Sorcerer');
    if (points == null ||
        level < 2 ||
        !characterState.canConcentrate ||
        (currentMode == CharacterMode.combat &&
            usedCombatActions.contains(CombatActionCost.bonusAction))) {
      return [];
    }
    return [
      for (final entry in fontOfMagicCreationCosts.entries)
        if (level >= entry.value.$2 && remainingUses(points) >= entry.value.$1)
          entry.key,
    ];
  }

  Future<void> createFontOfMagicSlot() async {
    final choices = fontSlotCreationChoices;
    if (choices.isEmpty) return;
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Font of Magic · Create slot'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Spend Sorcery Points to create one extra spell slot. This costs a Bonus Action in combat. Created slots survive Short Rests and vanish on Long Rest.',
            ),
          ),
          for (final level in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, level),
              child: Text(
                'Level $level · ${fontOfMagicCreationCosts[level]!.$1} points',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        chosen == null ||
        !fontSlotCreationChoices.contains(chosen)) {
      return;
    }
    final points = resourceWithId(sorceryPointsResourceId)!;
    final cost = fontOfMagicCreationCosts[chosen]!.$1;
    if (currentMode == CharacterMode.combat) {
      usedCombatActions.add(CombatActionCost.bonusAction);
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          points.id: remainingUses(points) - cost,
          fontOfMagicSlotId(chosen):
              (characterState.resourceValues[fontOfMagicSlotId(chosen)] ?? 0) +
              1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Font of Magic · Slot created',
      detail:
          '$cost Sorcery Points spent · One extra level $chosen slot. Expires on Long Rest.${currentMode == CharacterMode.combat ? ' Bonus Action spent.' : ''}',
    );
  }

  bool get slotToSorceryPointsAvailable {
    final points = resourceWithId(sorceryPointsResourceId);
    return character.levelInClass('Sorcerer') >= 2 &&
        characterState.canConcentrate &&
        points != null &&
        remainingUses(points) < sorceryPointCapacity &&
        castingResources.any(
          (r) => spellSlotLevel(r) != null && remainingUses(r) > 0,
        );
  }

  Future<void> convertSlotToSorceryPoints() async {
    if (!slotToSorceryPointsAvailable) return;
    final choice = await chooseAvailableSlot(1, 'Font of Magic · Choose slot');
    if (!mounted || choice == null || !slotToSorceryPointsAvailable) return;
    final slot = castingResources.where((r) => r.id == choice.$2).firstOrNull;
    final points = resourceWithId(sorceryPointsResourceId)!;
    if (slot == null || remainingUses(slot) <= 0) return;
    final gain = (sorceryPointCapacity - remainingUses(points)).clamp(
      0,
      choice.$1,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Convert slot to Sorcery Points'),
        content: Text(
          'Spend one level ${choice.$1} slot from ${slot.name} and recover $gain Sorcery Points, capped at $sorceryPointCapacity. '
          '${gain < choice.$1 ? 'Any excess points are lost. ' : ''}No action is spent. This does not cast a spell or recover other resources.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Spend slot · Recover points'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !slotToSorceryPointsAvailable ||
        remainingUses(slot) <= 0) {
      return;
    }
    final current = remainingUses(points);
    final recovered = (sorceryPointCapacity - current).clamp(0, choice.$1);
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          slot.id: remainingUses(slot) - 1,
          points.id: current + recovered,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Font of Magic · Slot converted',
      detail:
          'One level ${choice.$1} ${slot.name} slot spent · $current → ${current + recovered} Sorcery Points. No action spent.',
    );
  }

  Future<void> useMagicalCunning() async {
    if (!magicalCunningAvailable) return;
    final pool = magicalCunningPactPool!;
    final use = resourceWithId(magicalCunningResourceId)!;
    final master = character.levelInClass('Warlock') >= 20;
    final budget = master ? pool.maximum : (pool.maximum + 1) ~/ 2;
    final recovered = (pool.maximum - remainingUses(pool)).clamp(0, budget);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          master ? 'Eldritch Master · Magical Cunning' : 'Magical Cunning',
        ),
        content: Text(
          'Confirm you completed the uninterrupted 1-minute esoteric rite. Recover $recovered expended Pact Magic slot${recovered == 1 ? '' : 's'} in ${pool.name}. '
          '${master ? 'Eldritch Master recovers all expended Pact Magic slots.' : 'Recover up to half your maximum Pact Magic slots, rounded up.'} '
          'Once per Long Rest. Ordinary spell slots, Mystic Arcanum and temporary slots are not recovered. This does not complete a Short Rest or spend combat actions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rite complete · Recover Pact slots'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        !magicalCunningAvailable ||
        magicalCunningPactPool?.id != pool.id) {
      return;
    }
    final current = remainingUses(pool);
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {
          ...characterState.resourceValues,
          pool.id: (current + budget).clamp(0, pool.maximum),
          use.id: remainingUses(use) - 1,
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      master ? 'Eldritch Master' : 'Magical Cunning',
      detail:
          '${(current + budget).clamp(0, pool.maximum) - current} Pact Magic slots recovered after a confirmed 1-minute rite · One use spent. Long Rest restores availability.',
    );
  }

  Future<void> useNaturalRecovery({bool arcane = false}) async {
    final resource = character.resources
        .where((r) => r.id == arcaneRecoveryResourceId)
        .firstOrNull;
    bool used() => arcane
        ? resource == null || remainingUses(resource) < 1
        : characterState.naturalRecoveryUsed;
    final recoveryLevel = arcane
        ? character.levelInClass('Wizard')
        : landDruidLevel;
    if (recoveryLevel < (arcane ? 1 : 6) || used()) return;
    var budget = (recoveryLevel + 1) ~/ 2;
    final recovered = <String, int>{};
    while (mounted) {
      final available = [
        for (final (level, resource)
            in (arcane ? arcaneRecoverySlots : naturalRecoverySlots))
          if (level <= budget &&
              remainingUses(resource) + (recovered[resource.id] ?? 0) <
                  resource.maximum)
            (level, resource),
      ];
      if (available.isEmpty) break;
      final choice = await showDialog<(int, String)>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(arcane ? 'Arcane Recovery · Slots' : 'Natural Recovery'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('$budget slot levels remaining'),
            ),
            for (final (level, resource) in available)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, (level, resource.id)),
                child: Text('Recover a level $level slot'),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (0, '')),
              child: Text(recovered.isEmpty ? 'Skip' : 'Finish Recovery'),
            ),
          ],
        ),
      );
      if (!mounted || choice == null || used()) {
        return;
      }
      if (choice.$1 == 0) break;
      budget -= choice.$1;
      recovered.update(choice.$2, (count) => count + 1, ifAbsent: () => 1);
    }
    if (!mounted || recovered.isEmpty || used()) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        naturalRecoveryUsed: arcane ? characterState.naturalRecoveryUsed : true,
        resourceValues: {
          ...characterState.resourceValues,
          if (arcane) resource!.id: remainingUses(resource) - 1,
          for (final resource in character.resources)
            if (recovered.containsKey(resource.id))
              resource.id: (remainingUses(resource) + recovered[resource.id]!)
                  .clamp(0, resource.maximum),
        },
      ),
    );
    if (arcane) {
      recordSessionEvent(
        SessionEventType.rest,
        'Arcane Recovery',
        detail:
            'Recovered ${recovered.values.fold<int>(0, (sum, count) => sum + count)} spell slots after a confirmed Short Rest. Once-per-Long-Rest use spent.',
      );
    }
  }

  // ------------------------------------------------------------
  // CHARACTER MODES
  // ------------------------------------------------------------

  void beginCombat() {
    vexTargets.clear();
    studiedAttackTargets.clear();
    armedStudiedAttackTarget = null;
    pendingStudiedAttack = null;
    targetMasteryEffects.clear();
    proneTargetAttack = null;
    armedLitTarget = null;
    armedVexTarget = null;
    pendingPreciseHunterTarget = null;
    hordeBreakerUsedThisTurn = false;
    colossusSlayerUsedThisTurn = false;
    superiorHunterPreyUsedThisTurn = false;
    frenzyUsedThisTurn = false;
    brutalStrike = BrutalStrikeState.available;
    hurlThroughHellUsedThisTurn = false;
    pactFamiliarAttackUsedThisTurn = false;
    levelledSpellCastThisTurn = false;
    concentrationStartedThisTurn = false;
    quickenedSpellUsedThisTurn = false;
    apotheosisUsedThisTurn = false;
    apotheosisArmed = false;
    attackRollMadeThisTurn = false;
    recklessAttackArmed = false;
    setState(() {
      currentMode = CharacterMode.combat;
      combatRound = 1;
      combatInitiative = null;
      peerlessSkillRoll = null;
      darkLuckRoll = null;
      usedCombatActions.clear();
      hasteActionSpent = false;
      resetTurnMovement();
      actionSurge = null;
      wildResurgenceUsedThisTurn = false;
      primalStrikeUsedThisTurn = false;
      eldritchSmiteUsedThisTurn = false;
      lifedrinkerUsedThisTurn = false;
      divineStrikeUsedThisTurn = false;
      pendingClericVitalitySpellId = null;
      cleaveUsedThisTurn = false;
      nickUsedThisTurn = false;
      lightAttackWeaponId = null;
      sneakAttackUsedThisTurn = false;
      savageAttackerUsedThisTurn = false;
      tavernBrawlerPushUsedThisTurn = false;
      stunningStrikeUsedThisTurn = false;
      flurryAttacksRemaining = 0;
      steadyAimAttackPending = false;
      attackActionAttacksRemaining = 0;
      pactWeaponAttacksRemaining = 0;
      beastMultiattackRemaining = {};
      selfRestorationUsedThisTurn = false;
      fleetStepUsedThisTurn = false;
      stepOfWindUsedThisTurn = false;
      readiedAction = null;
      readiedEffect = null;
    });
    advanceBeastSwallowTurn();
    rechargeBeastAbilities();
    applyHeroicWarrior();
    recordSessionEvent(SessionEventType.combat, 'Combat began');
  }

  void applyHeroicWarrior() {
    final inspiration = resourceWithId(heroicInspirationResourceId);
    if (character.championLevel < 10 ||
        inspiration == null ||
        remainingUses(inspiration) > 0 ||
        (characterState.currentHp <= 0 &&
            characterState.deathSaveFailures >= 3)) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        resourceValues: {...characterState.resourceValues, inspiration.id: 1},
      ),
    );
    recordSessionEvent(
      SessionEventType.resource,
      'Heroic Warrior · Heroic Inspiration gained',
      detail:
          'Reroll one die immediately after rolling it, then use the new result. Resolve the reroll at the table.',
    );
  }

  Future<int?> adjustInitiativeWithDarkLuck(CheckRoll roll) async {
    final resource = resourceWithId(darkOnesOwnLuckResourceId);
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        hasDarkOnesOwnLuck &&
        resource != null &&
        remainingUses(resource) > 0 &&
        !(characterState.currentHp == 0 &&
            characterState.deathSaveFailures >= 3);
    if (!eligible()) return roll.total;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dark One’s Own Luck · Initiative'),
        content: Text(
          'Initiative total ${roll.total} (d20 ${roll.naturalRoll}, modifier ${roll.displayModifier}). '
          'You can spend one use to add 1d10 before recording the total and resolving initiative effects. No action is spent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel recording'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'keep'),
            child: const Text('Keep initiative'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'boost'),
            child: const Text('Spend use · Boost initiative'),
          ),
        ],
      ),
    );
    if (!mounted || currentMode != CharacterMode.combat || choice == null) {
      return null;
    }
    if (choice == 'keep') return roll.total;
    if (!eligible() || !spendCastResource(resource!.id)) return null;
    final bonus = diceRoller.rollDie(10);
    addRollNotice(
      title: 'Initiative · Dark One’s Own Luck',
      calculation: '${roll.total} + 1d10 ($bonus) = ${roll.total + bonus}',
      total: roll.total + bonus,
      tone: RollNoticeTone.normal,
      detail: 'One use spent · Original d20 ${roll.naturalRoll} unchanged.',
    );
    return roll.total + bonus;
  }

  Future<void> recordCombatInitiative(int total) async {
    if (currentMode != CharacterMode.combat) return;
    final firstInitiative = combatInitiative == null;
    setState(() => combatInitiative = total);
    recordSessionEvent(
      SessionEventType.combat,
      'Initiative recorded',
      detail: '$total',
    );
    if (firstInitiative &&
        character.origin?.hasFeat('alert') == true &&
        characterState.canConcentrate &&
        combatRound == 1) {
      await offerAlertInitiativeSwap(total);
    }
    if (!mounted || currentMode != CharacterMode.combat) return;
    if (firstInitiative) await recoverMonkOnInitiative();
    if (!mounted || currentMode != CharacterMode.combat) return;
    if (firstInitiative &&
        character.epicBoon == EpicBoon.fate &&
        remainingUses(boonOfFateResource) == 0) {
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {
            ...characterState.resourceValues,
            boonOfFateResource.id: 1,
          },
        ),
      );
    }
    final inspiration = character.resources
        .where((resource) => resource.id == bardicInspirationResourceId)
        .firstOrNull;
    if (firstInitiative &&
        character.levelInClass('Bard') >= 18 &&
        inspiration != null) {
      final target = inspiration.maximum.clamp(0, 2);
      if (remainingUses(inspiration) < target) {
        updateCharacterState(
          characterState.copyWith(
            resourceValues: {
              ...characterState.resourceValues,
              inspiration.id: target,
            },
          ),
        );
      }
    }
    final wildShape = character.resources
        .where((resource) => resource.id == wildShapeResourceId)
        .firstOrNull;
    if (firstInitiative &&
        character.levelInClass('Druid') >= 20 &&
        wildShape != null &&
        remainingUses(wildShape) == 0) {
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {...characterState.resourceValues, wildShape.id: 1},
        ),
      );
    }
    final rage = character.resources
        .where((resource) => resource.id == rageResourceId)
        .firstOrNull;
    if (!hasPersistentRage ||
        characterState.persistentRageRecoveryUsed ||
        rage == null ||
        remainingUses(rage) >= rage.maximum) {
      return;
    }
    final recover = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Persistent Rage'),
        content: const Text(
          'Recover all expended Rage uses? You can do this once per long rest.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Recover Rage'),
          ),
        ],
      ),
    );
    if (!mounted ||
        recover != true ||
        currentMode != CharacterMode.combat ||
        characterState.persistentRageRecoveryUsed) {
      return;
    }
    updateCharacterState(
      characterState.copyWith(
        persistentRageRecoveryUsed: true,
        resourceValues: {
          ...characterState.resourceValues,
          rage.id: rage.maximum,
        },
      ),
    );
  }

  Future<void> offerAlertInitiativeSwap(int total) async {
    var ally = '';
    int? allyInitiative;
    final swap = await showDialog<(String, int)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Alert · Initiative Swap'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your Initiative is $total. Confirm one willing ally in this '
                'combat who is not Incapacitated. They receive your original Initiative.',
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Ally name'),
                maxLength: 60,
                onChanged: (value) => setDialogState(() => ally = value.trim()),
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Ally Initiative'),
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                onChanged: (value) => setDialogState(
                  () => allyInitiative = int.tryParse(value.trim()),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keep Initiative'),
            ),
            FilledButton(
              onPressed: ally.isEmpty || allyInitiative == null
                  ? null
                  : () => Navigator.pop(context, (ally, allyInitiative!)),
              child: const Text('Swap Initiative'),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        swap == null ||
        currentMode != CharacterMode.combat ||
        combatRound != 1 ||
        combatInitiative != total ||
        !characterState.canConcentrate ||
        character.origin?.hasFeat('alert') != true) {
      return;
    }
    final (name, allyTotal) = swap;
    setState(() => combatInitiative = allyTotal);
    recordSessionEvent(
      SessionEventType.combat,
      'Alert · Initiative swapped',
      detail:
          '${character.name}: $total → $allyTotal · $name: $allyTotal → $total',
    );
  }

  Future<void> recoverMonkOnInitiative() async {
    final level = character.levelInClass('Monk');
    final focus = character.resources
        .where((resource) => resource.id == focusResourceId)
        .firstOrNull;
    final metabolism = character.resources
        .where((resource) => resource.id == uncannyMetabolismResourceId)
        .firstOrNull;
    if (level < 2 || focus == null) return;
    if (metabolism != null && remainingUses(metabolism) > 0) {
      final recover = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Uncanny Metabolism'),
          content: Text(
            'Recover all expended Focus Points and heal 1d${character.martialArtsDieSides} + $level HP. Once per Long Rest. ${level >= 15 ? 'If you skip, Perfect Focus restores your Focus to 4 when below 4.' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Skip'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Recover Focus and HP'),
            ),
          ],
        ),
      );
      if (!mounted || currentMode != CharacterMode.combat) return;
      if (recover == true && remainingUses(metabolism) > 0) {
        final die = diceRoller.rollDie(character.martialArtsDieSides);
        final hp = (characterState.currentHp + level + die).clamp(
          0,
          characterState.maxHp,
        );
        final healed = hp - characterState.currentHp;
        updateCharacterState(
          characterState.copyWith(
            currentHp: hp,
            resourceValues: {
              ...characterState.resourceValues,
              focus.id: focus.maximum,
              metabolism.id: remainingUses(metabolism) - 1,
            },
          ),
        );
        recordSessionEvent(
          SessionEventType.combat,
          'Uncanny Metabolism',
          detail:
              'Focus restored to ${focus.maximum} · 1d${character.martialArtsDieSides} ($die) + $level = ${die + level} healing, $healed HP recovered.',
        );
        return;
      }
    }
    if (level >= 15 && remainingUses(focus) < 4) {
      updateCharacterState(
        characterState.copyWith(
          resourceValues: {...characterState.resourceValues, focus.id: 4},
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Perfect Focus',
        detail:
            'Focus restored to 4 on initiative; Uncanny Metabolism was not used.',
      );
    }
  }

  Future<void> escapeGrapple() async {
    bool eligible() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        characterState.canConcentrate &&
        canUseNonMagicAction &&
        characterState.activeConditions.contains('Grappled');
    if (!eligible()) return;
    final powerful = character.origin?.speciesId == 'goliath';
    final choice = await showDialog<GrappleEscapeChoice>(
      context: context,
      builder: (_) => GrappleEscapeDialog(powerfulBuild: powerful),
    );
    if (!mounted || choice == null || !eligible()) return;
    final check = characterForPhysicalChecks.checkFor(
      standardSkills.singleWhere((s) => s.id == choice.skill),
    );
    final primal = await choosePrimalKnowledge(check);
    if (!mounted || primal == null || !eligible()) return;
    if (actionSurge == ActionSurgeState.available) {
      actionSurge = ActionSurgeState.spent;
    } else {
      usedCombatActions.add(CombatActionCost.action);
    }
    final roll = rollSkillCheck(
      check,
      label: 'Escape Grapple · ${check.skill.name}',
      usePrimalKnowledge: primal,
      hasAdvantage: powerful,
      describe: (roll) =>
          'DC ${choice.dc} · ${roll.total >= choice.dc ? 'Success' : 'Failed'}${powerful ? ' · Powerful Build' : ''}',
    );
    tacticalMindCheck = roll;
    final success = roll.total >= choice.dc;
    if (success && choice.onlyGrapple) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..remove('Grappled'),
        ),
      );
    } else {
      publishSession();
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Escape Grapple · ${success ? 'Success' : 'Failed'}',
      detail:
          '${check.skill.name} ${roll.total} against DC ${choice.dc} · Action spent · '
          '${success && choice.onlyGrapple
              ? 'Cleared Grappled.'
              : success
              ? 'Escaped one grapple; shared Grappled condition retained for other grapplers.'
              : 'Grappled retained.'} '
          'Any later post-roll bonuses and resulting condition adjustments remain table-managed.',
    );
  }

  bool get canUseNonMagicAction =>
      !usedCombatActions.contains(CombatActionCost.action) ||
      actionSurge == ActionSurgeState.available;

  bool get hasFastHands =>
      character.levelInClass('Rogue') >= 3 &&
      character.subclasses['Rogue'] == 'Thief';

  bool get hasNimbleEscape => activeWildShape?.nimbleEscape == true;

  String? get beastSaveEffectKey {
    return activeWildShape?.saveActionKey;
  }

  bool get canReplaceBeastMultiattackAttack {
    final id = activeWildShape?.saveAction?.replacesMultiattackAttackId;
    return id != null &&
        !beastMultiattackSaveUsed &&
        (pendingBeastMultiattack[id] ?? 0) > 0;
  }

  Future<void> useBeastSaveAction({
    bool asReaction = false,
    bool replaceMultiattackAttack = false,
  }) async {
    final form = activeWildShape;
    final ability = form?.saveAction;
    final expression = DiceExpression.tryParse(ability?.damageFormula ?? '');
    if (form == null ||
        ability == null ||
        (ability.damageFormula != null && expression == null) ||
        (asReaction && replaceMultiattackAttack)) {
      return;
    }
    final plan = readiedAction;
    final effectKey = beastSaveEffectKey;
    final rechargeKey = ability.rechargeMinimum == null
        ? null
        : form.saveActionKey;
    if (rechargeKey != null && expendedBeastAttacks.contains(rechargeKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${form.name} ${ability.name} must recharge before another use.',
          ),
        ),
      );
      return;
    }
    final cost = replaceMultiattackAttack
        ? 'Multiattack attack'
        : asReaction
        ? 'Reaction'
        : 'Action';
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        activeWildShape?.name == form.name &&
        activeWildShape?.saveAction == ability &&
        characterState.canConcentrate &&
        (rechargeKey == null || !expendedBeastAttacks.contains(rechargeKey)) &&
        (asReaction
            ? plan != null &&
                  readiedAction == plan &&
                  effectKey != null &&
                  readiedEffect == effectKey &&
                  !usedCombatActions.contains(CombatActionCost.reaction)
            : replaceMultiattackAttack
            ? canReplaceBeastMultiattackAttack
            : canUseNonMagicAction);
    if (!canUse()) return;
    if (asReaction &&
        !await confirmWeaponReactionTurn('readied ${ability.name}')) {
      return;
    }
    if (!mounted || !canUse()) return;
    final failed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ability.name),
        scrollable: true,
        content: Text(
          'Confirm an eligible target: ${ability.target}. Spend one $cost. '
          'The target makes a DC ${ability.dc} ${ability.saveAbility.label} saving throw at the table. '
          'Failure: ${expression == null ? '' : '${ability.damageFormula} ${ability.damageType} damage. '}${ability.failureEffect} '
          '${replaceMultiattackAttack ? 'This replaces one queued attack, at most once in this Multiattack. ' : ''}'
          'Success: no damage or effect. This is a saving-throw action; weapon criticals and attack damage bonuses do not apply.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Eligible target · Save succeeded'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eligible target · Save failed'),
          ),
        ],
      ),
    );
    if (!mounted || failed == null || !canUse()) return;
    setState(() {
      if (replaceMultiattackAttack) {
        final id = ability.replacesMultiattackAttackId!;
        final remaining = {...pendingBeastMultiattack};
        final count = remaining[id]! - 1;
        if (count == 0) {
          remaining.remove(id);
        } else {
          remaining[id] = count;
        }
        beastMultiattackRemaining = remaining;
        beastMultiattackSaveUsed = true;
      } else if (asReaction) {
        usedCombatActions.add(CombatActionCost.reaction);
        readiedAction = null;
        readiedEffect = null;
      } else if (actionSurge == ActionSurgeState.available) {
        actionSurge = ActionSurgeState.spent;
      } else {
        usedCombatActions.add(CombatActionCost.action);
      }
      if (rechargeKey != null) expendedBeastAttacks.add(rechargeKey);
    });
    publishSession();
    if (asReaction) {
      recordSessionEvent(
        SessionEventType.combat,
        'Readied action triggered',
        detail: '$plan · ${ability.name}',
      );
    }
    if (!failed) {
      recordSessionEvent(
        SessionEventType.combat,
        '${ability.name} · Target saved',
        detail:
            '$cost spent · DC ${ability.dc} ${ability.saveAbility.label} · ${ability.target} · No damage or effect.',
      );
      return;
    }
    if (expression == null) {
      recordSessionEvent(
        SessionEventType.combat,
        '${ability.name} · Target failed save',
        detail:
            '$cost spent · Eligible target failed DC ${ability.dc} ${ability.saveAbility.label} · ${ability.failureEffect}',
      );
      return;
    }
    final damage = expression.roll(ability.name, diceRoller);
    addRollNotice(
      title: '${ability.name} Damage',
      calculation:
          '${expression.notation}: ${damage.dice.join(' + ')} = ${damage.total}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail:
          '$cost spent · Eligible target failed DC ${ability.dc} ${ability.saveAbility.label} · '
          '${ability.damageType} damage · ${ability.failureEffect}',
    );
  }

  bool get hasSwallowedTarget =>
      beastSwallowState?.occupied == true &&
      beastSwallowState?.formName == activeWildShape?.name;
  bool get canResolveSwallowAcid =>
      activeWildShape?.swallow != null &&
      (beastSwallowState == null || beastSwallowState!.canResolveAcid);
  String get swallowTrackingStatus {
    final state = beastSwallowState;
    if (state == null) return 'Swallow: table-managed · no saved target slot';
    if (!state.occupied) return 'Swallow: no target';
    if (state.turnsUntilAcid > 0) {
      return 'Swallow: target inside · Acid waits for your next turn';
    }
    if (state.acidResolved) {
      return activeWildShape?.swallow?.acidOnNextTurnOnly == true
          ? 'Swallow: target inside · one-time Acid already resolved'
          : 'Swallow: target inside · Acid already resolved this turn';
    }
    return 'Swallow: target inside · confirm ending turn for Acid';
  }

  void advanceBeastSwallowTurn() {
    final swallow = activeWildShape?.swallow;
    if (swallow == null || beastSwallowState == null) return;
    beastSwallowState = beastSwallowState!.advanceTurn(
      repeats: !swallow.acidOnNextTurnOnly,
    );
  }

  Future<void> clearSwallowedTarget() async {
    final state = beastSwallowState;
    if (state == null || !hasSwallowedTarget) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm swallowed target left'),
        scrollable: true,
        content: const Text(
          'Confirm the target has left under the rules resolved at the table. Clear the occupied slot and restore Bite availability. This only updates tracking; it does not grant a free escape or disgorgement, move the target, change its conditions or spend an action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Target left · Clear slot'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        beastSwallowState != state ||
        activeWildShape?.name != state.formName) {
      return;
    }
    setState(
      () => beastSwallowState = BeastSwallowState(formName: state.formName),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${state.formName} Swallow cleared',
      detail:
          'Target departure confirmed at the table; no action cost. Bite available again.',
    );
  }

  Future<void> trackExistingSwallowedTarget() async {
    final form = activeWildShape;
    final swallow = form?.swallow;
    if (form == null || swallow == null || beastSwallowState != null) return;
    final timing = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Track an existing swallowed target'),
        scrollable: true,
        content: Text(
          'Confirm one eligible target was already swallowed and all Swallow action costs were previously paid. This records an existing table-managed target, not a new Swallow. ${swallow.acidTiming}. Choose its current timing; NPC HP, defenses and conditions remain at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (swallow.acidOnNextTurnOnly)
            TextButton(
              onPressed: () => Navigator.pop(context, 1),
              child: const Text('Waiting for next turn'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, 2),
            child: const Text('Acid already resolved'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 0),
            child: const Text('Acid due at this ending turn'),
          ),
        ],
      ),
    );
    if (!mounted ||
        timing == null ||
        activeWildShape?.name != form.name ||
        beastSwallowState != null) {
      return;
    }
    setState(
      () => beastSwallowState = BeastSwallowState(
        formName: form.name,
        occupied: true,
        turnsUntilAcid: timing == 1 ? 1 : 0,
        acidResolved: timing == 2,
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} existing Swallow tracked',
      detail:
          'Existing target and previously paid costs confirmed. $swallowTrackingStatus. No additional action or resource spent.',
    );
  }

  String? get beastSwallowEffectKey => activeWildShape?.swallow == null
      ? null
      : 'beast-swallow:${activeWildShape!.name}';

  Future<void> useBeastSwallow({
    bool resolveAcid = false,
    bool asReaction = false,
  }) async {
    final form = activeWildShape;
    final swallow = form?.swallow;
    if (form == null || swallow == null || (resolveAcid && asReaction)) return;
    if (!resolveAcid && hasSwallowedTarget) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A target is already swallowed; resolve its departure before another Swallow.',
          ),
        ),
      );
      return;
    }
    final plan = readiedAction;
    final effect = beastSwallowEffectKey;
    final cost = asReaction ? 'Reaction' : 'Action';
    final expression = DiceExpression.tryParse(swallow.acidFormula);
    if (expression == null) return;
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        characterState.canConcentrate &&
        activeWildShape?.name == form.name &&
        (resolveAcid ? canResolveSwallowAcid : !hasSwallowedTarget) &&
        (asReaction
            ? plan != null &&
                  readiedAction == plan &&
                  effect != null &&
                  readiedEffect == effect &&
                  !usedCombatActions.contains(CombatActionCost.reaction)
            : resolveAcid || canUseNonMagicAction);
    if (!canUse()) return;
    if (asReaction && !await confirmWeaponReactionTurn('readied Swallow')) {
      return;
    }
    if (!mounted || !canUse()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '${form.name} · ${resolveAcid ? 'Swallow Acid' : 'Swallow'}',
        ),
        scrollable: true,
        content: Text(
          '${swallow.rules} '
          'NPC HP, defenses, conditions and actual target eligibility remain at the table. ${beastSwallowState == null ? 'No saved target slot exists yet; current restrictions and timing are table-managed.' : 'The saved slot blocks Bite and a second Swallow while occupied; Acid timing and duplicate use are tracked.'} '
          '${resolveAcid ? 'Confirm the target is still inside and this is the correct ending turn described above. Resolve this damage only once for that ending turn. Roll Acid without another action cost; it is not Bite damage and cannot critically hit.' : 'Confirm the target size, existing grapple and that you have no other swallowed target. Spend one $cost to swallow; this is not an attack roll, saving throw or replacement for an Extra Attack. No Acid damage occurs immediately from Swallow.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              resolveAcid
                  ? 'Ending turn confirmed · Roll Acid'
                  : 'Eligible grappled target · Swallow',
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    if (!resolveAcid) {
      setState(() {
        beastSwallowState = BeastSwallowState(
          formName: form.name,
          occupied: true,
          turnsUntilAcid: swallow.acidOnNextTurnOnly ? 1 : 0,
        );
        if (asReaction) {
          usedCombatActions.add(CombatActionCost.reaction);
          readiedAction = null;
          readiedEffect = null;
        } else if (actionSurge == ActionSurgeState.available) {
          actionSurge = ActionSurgeState.spent;
        } else {
          usedCombatActions.add(CombatActionCost.action);
        }
      });
      if (asReaction) {
        recordSessionEvent(
          SessionEventType.combat,
          'Readied action triggered',
          detail: '$plan · ${form.name} Swallow',
        );
      }
      recordSessionEvent(
        SessionEventType.combat,
        '${form.name} Swallow',
        detail:
            '$cost spent; eligible grappled target confirmed. ${swallow.rules} Occupied target slot saved; Bite blocked. NPC HP, defenses and actual conditions remain at the table.',
      );
      return;
    }
    final tracked = beastSwallowState?.resolveAcid();
    if (tracked != null) setState(() => beastSwallowState = tracked);
    final damage = expression.roll('${form.name} Swallow Acid', diceRoller);
    addRollNotice(
      title: '${form.name} Swallow Acid Damage',
      calculation:
          '${expression.notation}: ${damage.dice.join(' + ')} = ${damage.total}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail:
          'Acid · ${swallow.acidTiming} confirmed; target still inside. ${swallow.afterAcid} Apply target defenses at the table. No additional Action, Bonus Action or Reaction spent.',
    );
    if (tracked != null && swallow.acidOnNextTurnOnly) {
      await resolveFrogSwallowOutcome(rolledDamage: damage.total);
    }
  }

  Future<void> resolveFrogSwallowOutcome({int? rolledDamage}) async {
    final tracked = beastSwallowState;
    final form = activeWildShape;
    if (tracked == null ||
        !tracked.occupied ||
        !tracked.acidResolved ||
        form?.swallow?.acidOnNextTurnOnly != true ||
        tracked.formName != form!.name) {
      return;
    }
    final survived = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Giant Frog · Swallow outcome'),
        scrollable: true,
        content: Text(
          '${rolledDamage == null ? 'Acid was already rolled. Review the recorded damage in Session Timeline.' : '$rolledDamage Acid rolled.'} Resolve defenses and target HP at the table. If this damage did not kill the target, it is disgorged and exits Prone. Acid is already recorded and cannot be rolled again for this Swallow, even if you resolve the outcome later. Reviewing the outcome spends no action and rolls no dice.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resolve outcome later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Target killed · Keep slot occupied'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Target survived · Disgorge'),
          ),
        ],
      ),
    );
    if (!mounted ||
        survived != true ||
        beastSwallowState != tracked ||
        activeWildShape?.name != form.name) {
      return;
    }
    setState(() => beastSwallowState = BeastSwallowState(formName: form.name));
    recordSessionEvent(
      SessionEventType.combat,
      'Giant Frog survivor disgorged',
      detail:
          'Survival confirmed after defenses; target exits Prone at the table. Occupied slot cleared; Bite available.',
    );
  }

  bool get canUseBeastRampage =>
      currentMode == CharacterMode.combat &&
      activeWildShape?.rampage == true &&
      characterState.canConcentrate &&
      !usedCombatActions.contains(CombatActionCost.bonusAction) &&
      !usedBeastDailyAbilities.contains(activeWildShape?.rampageKey);

  Future<void> useBeastRampage() async {
    final form = activeWildShape;
    final weapon = form?.combatAttack;
    if (form == null || weapon == null || !canUseBeastRampage) return;
    bool canUse() =>
        mounted && canUseBeastRampage && activeWildShape?.name == form.name;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rampage · Confirm triggering damage'),
        scrollable: true,
        content: const Text(
          'Confirm this is your own current turn and you just dealt damage to a creature that was already Bloodied before that damage. Merely making an attack or reducing a previously healthy target to Bloodied does not qualify. '
          'Spend your Bonus Action and this form’s 1/Day use. Move up to half your current Speed, then make exactly one Bite attack. Resolve actual movement, Speed restrictions and Opportunity Attacks at the table; choose an eligible target within Bite reach after moving. '
          'This does not grant an Attack action or extra attacks from Extra Attack, and does not apply the triggering damage again. The daily use returns after a Long Rest.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Trigger confirmed · Make Rampage Bite'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    setState(() {
      usedCombatActions.add(CombatActionCost.bonusAction);
      usedBeastDailyAbilities.add(form.rampageKey!);
    });
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} Rampage',
      detail:
          'Own-turn damage to an already Bloodied creature confirmed. Bonus Action and 1/Day use spent. Move up to half current Speed; movement, restrictions, Opportunity Attacks and the Bite target are resolved at the table. One Bite; existing Action/Extra Attack budget unchanged.',
    );
    await rollMasteryExtraAttack(weapon, 'Rampage', fullWeaponDamage: true);
    if (mounted &&
        characterState.canConcentrate &&
        activeWildShape?.name == form.name) {
      await resolveHordeBreaker(weapon);
    }
  }

  bool get canUseBeastInkCloud =>
      currentMode == CharacterMode.combat &&
      activeWildShape?.inkCloud != null &&
      characterState.canConcentrate &&
      !usedCombatActions.contains(CombatActionCost.reaction) &&
      !usedBeastDailyAbilities.contains(activeWildShape?.inkCloudKey);

  Future<void> useBeastInkCloud() async {
    final form = activeWildShape;
    final ink = form?.inkCloud;
    if (form == null || ink == null || !canUseBeastInkCloud) return;
    bool canUse() =>
        mounted && canUseBeastInkCloud && activeWildShape?.name == form.name;
    if (!await confirmWeaponReactionTurn('Ink Cloud reaction') ||
        !mounted ||
        !canUse()) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${form.name} · Ink Cloud'),
        scrollable: true,
        content: Text(
          'Confirm the trigger: ${ink.trigger}. '
          'Spend one Reaction and this form’s 1/Day use. Release ink in a ${ink.cubeFeet}-foot Cube centered on yourself, then move up to your current Swim Speed. '
          'The Cube is Heavily Obscured for up to 1 minute or until a strong current or similar effect disperses it. '
          'Resolve actual movement, Speed restrictions, visibility and Opportunity Attacks at the table. This does not add a full-turn Dash or Disengage benefit. '
          'Daily uses return after a Long Rest; a Short Rest or new turn does not restore them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Trigger confirmed · Use Ink Cloud'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    setState(() {
      usedCombatActions.add(CombatActionCost.reaction);
      usedBeastDailyAbilities.add(form.inkCloudKey!);
    });
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} Ink Cloud',
      detail:
          'Reaction and 1/Day use spent · Trigger confirmed: ${ink.trigger}. '
          '${ink.cubeFeet}-foot Cube centered on yourself, Heavily Obscured for up to 1 minute or until dispersed. '
          'Move up to current Swim Speed; resolve actual movement, Speed restrictions, visibility and Opportunity Attacks at the table.',
    );
  }

  String? get beastMoveEffectKey =>
      activeWildShape?.bubbleDash == BeastBubbleDash.actionFullSpeed
      ? 'beast-move:${activeWildShape!.name}:bubble-dash'
      : null;

  Future<void> useBubbleDash({bool asReaction = false}) async {
    final formName = activeWildShape?.name;
    final dash = activeWildShape?.bubbleDash;
    final asAction = dash == BeastBubbleDash.actionFullSpeed;
    final plan = readiedAction;
    final effect = beastMoveEffectKey;
    final cost = asReaction
        ? 'Reaction'
        : asAction
        ? 'Action'
        : 'Bonus Action';
    final distance = asAction
        ? 'current Swim Speed'
        : 'half current Swim Speed';
    bool canUse() =>
        mounted &&
        currentMode == CharacterMode.combat &&
        activeWildShape?.name == formName &&
        dash != null &&
        activeWildShape?.bubbleDash == dash &&
        characterState.canConcentrate &&
        (asReaction
            ? asAction &&
                  plan != null &&
                  readiedAction == plan &&
                  effect != null &&
                  readiedEffect == effect &&
                  !usedCombatActions.contains(CombatActionCost.reaction)
            : asAction
            ? canUseNonMagicAction
            : !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canUse()) return;
    if (asReaction && !await confirmWeaponReactionTurn('readied Bubble Dash')) {
      return;
    }
    if (!mounted || !canUse()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bubble Dash'),
        scrollable: true,
        content: Text(
          'Confirm you are underwater. Spend your $cost to move up to ${asAction ? 'your' : 'half your'} current Swim Speed (normally 20 feet). This movement does not provoke Opportunity Attacks. Resolve actual movement, terrain and Speed restrictions at the table; this does not grant extra movement beyond the ability or protect later movement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Underwater · Use Bubble Dash'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canUse()) return;
    setState(() {
      if (asReaction) {
        usedCombatActions.add(CombatActionCost.reaction);
        readiedAction = null;
        readiedEffect = null;
      } else if (asAction && actionSurge == ActionSurgeState.available) {
        actionSurge = ActionSurgeState.spent;
      } else {
        usedCombatActions.add(
          asAction ? CombatActionCost.action : CombatActionCost.bonusAction,
        );
      }
    });
    publishSession();
    if (asReaction) {
      recordSessionEvent(
        SessionEventType.combat,
        'Readied action triggered',
        detail: '$plan · Bubble Dash',
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Bubble Dash',
      detail:
          '$cost spent · Underwater confirmed · Move up to $distance without Opportunity Attacks during this movement only. Resolve movement and restrictions at the table.',
    );
  }

  bool get hasThievesTools => inventory.any(
    (item) =>
        item.quantity > 0 &&
        item.name.toLowerCase().replaceAll(RegExp('[^a-z]'), '') ==
            'thievestools',
  );

  bool get canUseHasteAction =>
      currentMode == CharacterMode.combat &&
      characterState.hasSelfHasteFor(character) &&
      !hasteActionSpent;

  void spendHasteAction() {
    setState(() => hasteActionSpent = true);
    publishSession();
  }

  Future<void> chooseHasteAction() async {
    if (!canUseHasteAction) return;
    final attacks = characterInCombat.weapons;
    final choice = await showDialog<Object>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Use Haste action'),
        children: [
          for (final weapon in attacks) ...[
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon),
              child: Text('Attack · ${weapon.name}'),
            ),
            if (hasTacticalMaster && weapon.mastery != null)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, (weapon: weapon)),
                child: Text('Tactical Master · ${weapon.name}'),
              ),
          ],
          for (final option in [
            if (activeWildShape == null) 'Unarmed Strike',
            'Dash',
            'Disengage',
            'Hide',
            'Utilize',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Text(option),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || !canUseHasteAction) return;
    switch (choice) {
      case Weapon():
        if (characterInCombat.weapons.any((weapon) => weapon.id == choice.id)) {
          await rollAttack(choice, asHasteAction: true);
        }
      case (weapon: final Weapon weapon):
        final mastery = await chooseTacticalMastery(weapon);
        if (mounted &&
            mastery != null &&
            hasTacticalMaster &&
            canUseHasteAction &&
            characterInCombat.weapons.any((option) => option.id == weapon.id)) {
          await rollAttack(
            weapon,
            asHasteAction: true,
            tacticalMastery: mastery,
          );
        }
      case 'Unarmed Strike':
        await useUnarmedStrike(asHasteAction: true);
      case final String action:
        await chooseCombatAction(preset: action, asHasteAction: true);
    }
  }

  Future<void> chooseCombatAction({
    String? preset,
    bool asBonusAction = false,
    bool fastHands = false,
    bool retreatDash = false,
    bool asHasteAction = false,
  }) async {
    bool canUse() =>
        characterState.canConcentrate &&
        (asHasteAction
            ? canUseHasteAction
            : asBonusAction
            ? (retreatDash
                      ? hasExpeditiousRetreat && speedBlockingCondition == null
                      : fastHands
                      ? hasFastHands
                      : character.levelInClass('Rogue') >= 2 ||
                            hasNimbleEscape) &&
                  !usedCombatActions.contains(CombatActionCost.bonusAction)
            : !fastHands && canUseNonMagicAction);
    if (!canUse()) {
      return;
    }
    final bonusActionName = character.levelInClass('Rogue') >= 2
        ? 'Cunning Action'
        : 'Nimble Escape';
    final prefix = asHasteAction
        ? 'Haste · '
        : retreatDash
        ? 'Expeditious Retreat · '
        : fastHands
        ? 'Fast Hands · '
        : asBonusAction
        ? '$bonusActionName · '
        : '';
    const actions = {
      'Pick a pocket': 'Roll Dexterity (Sleight of Hand).',
      'Pick a lock / disarm trap':
          'Requires carried Thieves’ Tools; roll Dexterity (Sleight of Hand).',
      'Magic Item': 'Take the Magic action to use a qualifying magic item.',
      'Dash': 'Gain extra movement this turn.',
      'Disengage': 'Your movement avoids opportunity attacks this turn.',
      'Dodge': 'Gain defensive benefits until your next turn.',
      'Help': 'Describe who you help and how.',
      'Hide': 'Roll a Dexterity (Stealth) check.',
      'Search': 'Choose a Wisdom skill to check.',
      'Study': 'Choose an Intelligence skill to check.',
      'Influence': 'Choose a social skill if the GM calls for a check.',
      'Utilize': 'Choose an inventory item to use.',
      'Ready': 'Describe the trigger and what you will do when it occurs.',
      'Escape Grapple':
          'Spend an Action on Athletics or Acrobatics against the escape DC.',
    };
    final choice =
        preset ??
        await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(
              fastHands
                  ? 'Fast Hands'
                  : asBonusAction
                  ? bonusActionName
                  : 'Use an Action',
            ),
            children: [
              for (final action in actions.entries)
                if (fastHands
                    ? const {
                        'Pick a pocket',
                        'Pick a lock / disarm trap',
                        'Utilize',
                        'Magic Item',
                      }.contains(action.key)
                    : asBonusAction
                    ? (character.levelInClass('Rogue') >= 2
                              ? const {'Dash', 'Disengage', 'Hide'}
                              : const {'Disengage', 'Hide'})
                          .contains(action.key)
                    : !const {
                        'Pick a pocket',
                        'Pick a lock / disarm trap',
                        'Magic Item',
                      }.contains(action.key))
                  SimpleDialogOption(
                    onPressed:
                        (action.key == 'Pick a lock / disarm trap' &&
                                !hasThievesTools) ||
                            (action.key == 'Escape Grapple' &&
                                !characterState.activeConditions.contains(
                                  'Grappled',
                                ))
                        ? null
                        : () => Navigator.pop(context, action.key),
                    child: ListTile(
                      enabled:
                          (action.key != 'Pick a lock / disarm trap' ||
                              hasThievesTools) &&
                          (action.key != 'Escape Grapple' ||
                              characterState.activeConditions.contains(
                                'Grappled',
                              )),
                      contentPadding: EdgeInsets.zero,
                      title: Text(action.key),
                      subtitle: Text(action.value),
                    ),
                  ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
    if (!mounted || choice == null || currentMode != CharacterMode.combat) {
      return;
    }
    if (choice == 'Escape Grapple') {
      await escapeGrapple();
      return;
    }
    String? plan;
    String? readyEffect;
    String? actionDetail;
    Skill? actionSkill;
    final applicableSkills = switch (choice) {
      'Pick a pocket' ||
      'Pick a lock / disarm trap' => const {'sleight_of_hand'},
      'Hide' => const {'stealth'},
      'Search' => const {'insight', 'medicine', 'perception', 'survival'},
      'Study' => const {
        'arcana',
        'history',
        'investigation',
        'nature',
        'religion',
      },
      'Influence' => const {
        'animal_handling',
        'deception',
        'intimidation',
        'performance',
        'persuasion',
      },
      _ => const <String>{},
    };
    if (applicableSkills.isNotEmpty) {
      final skills = standardSkills
          .where((skill) => applicableSkills.contains(skill.id))
          .toList();
      if (skills.length == 1) {
        actionSkill = skills.single;
      } else {
        final skillId = await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text('$choice check'),
            children: [
              for (final skill in skills)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, skill.id),
                  child: Text(skill.name),
                ),
              if (choice == 'Influence')
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, ''),
                  child: const Text('No check required'),
                ),
            ],
          ),
        );
        if (!mounted || skillId == null) return;
        actionSkill = skills.where((skill) => skill.id == skillId).firstOrNull;
      }
    }
    if (choice == 'Pick a lock / disarm trap' && !hasThievesTools) return;
    if (choice == 'Utilize' || choice == 'Magic Item') {
      final items = inventory.where((item) => item.quantity > 0).toList();
      actionDetail = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(
            choice == 'Magic Item' ? 'Use a magic item' : 'Use an item',
          ),
          children: [
            if (choice == 'Magic Item')
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Confirm the item requires a Magic action. Resolve its requirements, charges and effects at the table.',
                ),
              ),
            for (final item in items)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, item.name),
                child: Text(item.name),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(
                context,
                choice == 'Magic Item'
                    ? 'Magic item used at the table'
                    : 'Object used at the table',
              ),
              child: const Text('Use another object'),
            ),
          ],
        ),
      );
      if (!mounted || actionDetail == null) return;
      if (choice == 'Utilize' && isHealersKit(actionDetail)) {
        await useHealersKit(
          kitName: actionDetail,
          stabilize: true,
          asBonusAction: asBonusAction,
          asHasteAction: asHasteAction,
        );
        return;
      }
    }
    if (choice == 'Help') {
      actionDetail = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('How are you helping?'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(
                context,
                'Choose one of your skill or tool proficiencies and a nearby '
                'ally you can assist. They gain Advantage on their next check '
                'with it before the start of your next turn.',
              ),
              child: const Text('Assist an ability check'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(
                context,
                'An ally has Advantage on their next attack against the '
                'enemy you distract within 5 feet, before your next turn.',
              ),
              child: const Text('Distract an enemy'),
            ),
          ],
        ),
      );
      if (!mounted || actionDetail == null) return;
    }
    if (choice == 'Ready') {
      var text = '';
      var effect = '';
      final ready = await showDialog<(String, String)>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ready an Action'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Trigger and action',
                ),
                maxLength: 200,
                onChanged: (value) => text = value,
              ),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Readied effect'),
                initialValue: '',
                isExpanded: true,
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Resolve at the table'),
                  ),
                  const DropdownMenuItem(
                    value: 'move',
                    child: Text('Move up to your Speed'),
                  ),
                  for (final weapon in characterInCombat.weapons)
                    DropdownMenuItem(
                      value: weapon.actionKey,
                      child: Text('Attack with ${weapon.name}'),
                    ),
                  if (beastSaveEffectKey != null)
                    DropdownMenuItem(
                      value: beastSaveEffectKey,
                      child: Text(
                        '${activeWildShape!.saveAction!.name} (target save)',
                      ),
                    ),
                  if (beastSwallowEffectKey != null)
                    DropdownMenuItem(
                      value: beastSwallowEffectKey,
                      child: const Text('Swallow (grappled target)'),
                    ),
                  if (beastMoveEffectKey != null)
                    DropdownMenuItem(
                      value: beastMoveEffectKey,
                      child: const Text('Bubble Dash (underwater movement)'),
                    ),
                ],
                onChanged: (value) => effect = value ?? '',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (text.trim().isNotEmpty) {
                  Navigator.pop(context, (text.trim(), effect));
                }
              },
              child: const Text('Ready'),
            ),
          ],
        ),
      );
      if (!mounted || ready == null) return;
      (plan, readyEffect) = ready;
    }
    if (currentMode != CharacterMode.combat || !canUse()) {
      return;
    }
    final primal = actionSkill == null
        ? false
        : await choosePrimalKnowledge(
            characterForPhysicalChecks.checkFor(actionSkill),
          );
    if (!mounted ||
        primal == null ||
        currentMode != CharacterMode.combat ||
        !canUse()) {
      return;
    }
    final search = actionSkill == null
        ? (null,)
        : await chooseHuntersMarkSearch(
            characterForPhysicalChecks.checkFor(actionSkill),
            primal: primal,
          );
    if (!mounted ||
        search == null ||
        currentMode != CharacterMode.combat ||
        !canUse()) {
      return;
    }
    setState(() {
      if (asHasteAction) {
        hasteActionSpent = true;
      } else if (asBonusAction) {
        usedCombatActions.add(CombatActionCost.bonusAction);
      } else if (actionSurge == ActionSurgeState.available) {
        actionSurge = ActionSurgeState.spent;
      } else {
        usedCombatActions.add(CombatActionCost.action);
      }
      if (plan != null) {
        readiedAction = plan;
        readiedEffect = readyEffect;
      }
      if (choice == 'Dash') turnMovement = turnMovement.addDash();
    });
    final turnEffect = switch (choice) {
      'Dash' => dashingCondition,
      'Disengage' => disengagingCondition,
      'Dodge' => dodgingCondition,
      _ => null,
    };
    if (choice == 'Dash') {
      actionDetail =
          'Gain extra movement equal to your current Speed this turn.';
    } else if (choice == 'Disengage') {
      actionDetail =
          'Your movement does not provoke opportunity attacks this turn.';
    } else if (choice == 'Dodge') {
      actionDetail =
          'Attacks from creatures you can see have Disadvantage. '
          'Dexterity saves have Advantage. These benefits end at the start '
          'of your next turn, if you are Incapacitated, or if your Speed drops to 0.';
    }
    if (turnEffect != null) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions, turnEffect},
          conditionTurns: {...characterState.conditionTurns, turnEffect: 1},
        ),
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      asBonusAction || asHasteAction ? '$prefix$choice' : '$choice used',
      detail: plan ?? actionDetail,
    );
    if (actionSkill != null) {
      final check = characterForPhysicalChecks.checkFor(actionSkill);
      tacticalMindCheck = rollSkillCheck(
        check,
        usePrimalKnowledge: primal,
        label: '$prefix$choice · ${actionSkill.name}',
        hasAdvantage: search.$1 != null,
        describe: search.$1 != null
            ? (_) => 'Hunter’s Mark · Finding ${search.$1}'
            : choice == 'Hide'
            ? (roll) => roll.total >= 15
                  ? 'Meets DC 15 · Confirm hiding conditions with the GM'
                  : 'DC 15 · Failed check'
            : null,
      );
    }
  }

  Future<void> triggerReadiedAction({bool tactical = false}) async {
    final plan = readiedAction;
    if (plan == null ||
        !characterState.canConcentrate ||
        usedCombatActions.contains(CombatActionCost.reaction)) {
      return;
    }
    final effect = readiedEffect;
    if (effect?.startsWith('beast-swallow:') == true) {
      if (effect != beastSwallowEffectKey) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The readied Swallow is no longer available.'),
          ),
        );
        return;
      }
      await useBeastSwallow(asReaction: true);
      return;
    }
    if (effect?.startsWith('beast-move:') == true) {
      if (effect != beastMoveEffectKey) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The readied Beast movement is no longer available.'),
          ),
        );
        return;
      }
      await useBubbleDash(asReaction: true);
      return;
    }
    if (effect?.startsWith('beast-save:') == true) {
      if (effect != beastSaveEffectKey) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The readied Beast ability is no longer available.'),
          ),
        );
        return;
      }
      await useBeastSaveAction(asReaction: true);
      return;
    }
    final weapon = characterInCombat.weapons
        .where((weapon) => weapon.actionKey == effect)
        .firstOrNull;
    WeaponMastery? mastery;
    if (tactical) {
      if (!hasTacticalMaster || weapon == null || weapon.mastery == null) {
        return;
      }
      mastery = await chooseTacticalMastery(weapon);
      if (!mounted ||
          mastery == null ||
          !hasTacticalMaster ||
          readiedAction != plan ||
          readiedEffect != effect ||
          !characterInCombat.weapons.any(
            (option) => option.actionKey == effect,
          ) ||
          usedCombatActions.contains(CombatActionCost.reaction)) {
        return;
      }
    }
    if (effect?.startsWith('weapon:') == true && weapon == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The readied attack is no longer available.'),
        ),
      );
      return;
    }
    if (weapon != null && !requireBeastAttackReady(weapon)) return;
    if (weapon != null && !await confirmWeaponReactionTurn('readied attack')) {
      return;
    }
    if (!mounted) return;
    bool? beastTargetAdvantage;
    if (weapon != null &&
        activeWildShape?.hasAttack(weapon.id) == true &&
        hasBeastTargetAdvantage) {
      beastTargetAdvantage = await chooseBeastTargetAdvantage();
      if (!mounted ||
          beastTargetAdvantage == null ||
          activeWildShape?.hasAttack(weapon.id) != true ||
          !characterState.canConcentrate ||
          usedCombatActions.contains(CombatActionCost.reaction)) {
        return;
      }
    }
    if (weapon != null && !requireBeastAttackReady(weapon)) return;
    if (weapon case Weapon(ammunitionName: final name?)) {
      if (!inventory.any(
        (item) => item.quantity > 0 && matchesAmmunition(item, name),
      )) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('No $name remaining.')));
        return;
      }
    }
    setState(() {
      usedCombatActions.add(CombatActionCost.reaction);
      readiedAction = null;
      readiedEffect = null;
    });
    recordSessionEvent(
      SessionEventType.combat,
      'Readied action triggered',
      detail: effect == 'move' ? '$plan · Move up to your Speed' : plan,
    );
    if (weapon != null) {
      await rollAttack(
        weapon,
        asReaction: true,
        beastTargetAdvantageChoice: beastTargetAdvantage,
        tacticalMastery: mastery,
      );
    }
  }

  void advanceCombatTurn() {
    strokeOfLuckRoll = null;
    strokeOfLuckAttackKey = null;
    pendingPreciseHunterTarget = null;
    hordeBreakerUsedThisTurn = false;
    colossusSlayerUsedThisTurn = false;
    superiorHunterPreyUsedThisTurn = false;
    frenzyUsedThisTurn = false;
    brutalStrike = BrutalStrikeState.available;
    hurlThroughHellUsedThisTurn = false;
    pactFamiliarAttackUsedThisTurn = false;
    levelledSpellCastThisTurn = false;
    concentrationStartedThisTurn = false;
    quickenedSpellUsedThisTurn = false;
    apotheosisUsedThisTurn = false;
    apotheosisArmed = false;
    attackRollMadeThisTurn = false;
    recklessAttackArmed = false;
    tacticalMindCheck = null;
    peerlessSkillRoll = null;
    darkLuckRoll = null;
    pendingAttackSlot = null;
    pendingCriticalActionKey = null;
    setState(() {
      nextRollMode = D20Mode.normal;
      combatRound++;
      vexTargets.removeWhere((_, expires) => expires < combatRound);
      studiedAttackTargets.removeWhere((_, expires) => expires < combatRound);
      if (!studiedAttackTargets.containsKey(armedStudiedAttackTarget)) {
        armedStudiedAttackTarget = null;
      }
      pendingStudiedAttack = null;
      for (final effects in targetMasteryEffects.values) {
        effects.removeAll(const {WeaponMastery.sap, WeaponMastery.slow});
      }
      targetMasteryEffects.removeWhere((_, effects) => effects.isEmpty);
      proneTargetAttack = null;
      armedLitTarget = null;
      if (!vexTargets.containsKey(armedVexTarget)) armedVexTarget = null;
      usedCombatActions.clear();
      hasteActionSpent = false;
      resetTurnMovement();
      actionSurge = null;
      wildResurgenceUsedThisTurn = false;
      primalStrikeUsedThisTurn = false;
      eldritchSmiteUsedThisTurn = false;
      lifedrinkerUsedThisTurn = false;
      divineStrikeUsedThisTurn = false;
      pendingClericVitalitySpellId = null;
      cleaveUsedThisTurn = false;
      nickUsedThisTurn = false;
      lightAttackWeaponId = null;
      sneakAttackUsedThisTurn = false;
      savageAttackerUsedThisTurn = false;
      tavernBrawlerPushUsedThisTurn = false;
      stunningStrikeUsedThisTurn = false;
      flurryAttacksRemaining = 0;
      steadyAimAttackPending = false;
      attackActionAttacksRemaining = 0;
      pactWeaponAttacksRemaining = 0;
      beastMultiattackRemaining = {};
      selfRestorationUsedThisTurn = false;
      fleetStepUsedThisTurn = false;
      stepOfWindUsedThisTurn = false;
      readiedAction = null;
      readiedEffect = null;
    });
    if (activeConcentrationSpell?.isBanishment == true &&
        characterState.concentrationTurnsRemaining ==
            (characterState.extendedConcentration ? 11 : 1)) {
      recordSessionEvent(
        SessionEventType.combat,
        'Banishment · One minute reached',
        detail:
            'Resolve return positions when the spell ends. Banished Aberrations, Celestials, Elementals, Fey and Fiends go to a plane chosen by the GM.',
      );
    }
    var updated = characterState
        .advanceConcentrationTurn()
        .advanceConditionTurn();
    final heroismHp = updated.heroismTemporaryHpFor(character);
    if (heroismHp > updated.temporaryHp) {
      updated = updated.copyWith(temporaryHp: heroismHp);
    }
    final formTurns = updated.wildShapeTurnsRemaining;
    if (updated.wildShapeForm != null && formTurns != null) {
      updated = formTurns <= 1
          ? updated.copyWith(clearWildShape: true)
          : updated.copyWith(wildShapeTurnsRemaining: formTurns - 1);
    }
    final canRally =
        character.championLevel >= 18 &&
        updated.currentHp > 0 &&
        updated.currentHp * 2 <= updated.maxHp;
    if (canRally) {
      final healing = (5 + character.abilityModifierFor(Ability.constitution))
          .clamp(0, updated.maxHp - updated.currentHp);
      if (healing > 0) {
        updated = updated.copyWith(currentHp: updated.currentHp + healing);
        recordSessionEvent(
          SessionEventType.health,
          'Heroic Rally',
          detail: 'Recovered $healing HP',
        );
      }
    }
    if (!identical(updated, characterState)) {
      updateCharacterState(updated, advancingTurn: true);
    }
    advanceBeastSwallowTurn();
    rechargeBeastAbilities();
    applyHeroicWarrior();
    recordSessionEvent(SessionEventType.combat, 'Round $combatRound began');
  }

  void setCombatActionUsed(CombatActionCost cost, bool used) {
    setState(() {
      if (used) {
        usedCombatActions.add(cost);
      } else {
        if (cost == CombatActionCost.action) {
          attackActionAttacksRemaining = 0;
          pactWeaponAttacksRemaining = 0;
          beastMultiattackRemaining = {};
        }
        usedCombatActions.remove(cost);
      }
    });
    publishSession();
  }

  void endCombat() {
    vexTargets.clear();
    studiedAttackTargets.clear();
    armedStudiedAttackTarget = null;
    pendingStudiedAttack = null;
    targetMasteryEffects.clear();
    proneTargetAttack = null;
    armedLitTarget = null;
    armedVexTarget = null;
    pendingPreciseHunterTarget = null;
    hordeBreakerUsedThisTurn = false;
    colossusSlayerUsedThisTurn = false;
    superiorHunterPreyUsedThisTurn = false;
    frenzyUsedThisTurn = false;
    brutalStrike = BrutalStrikeState.available;
    hurlThroughHellUsedThisTurn = false;
    pactFamiliarAttackUsedThisTurn = false;
    levelledSpellCastThisTurn = false;
    concentrationStartedThisTurn = false;
    quickenedSpellUsedThisTurn = false;
    apotheosisUsedThisTurn = false;
    apotheosisArmed = false;
    attackRollMadeThisTurn = false;
    recklessAttackArmed = false;
    var ended = characterState.endRage().endSuperiorHunterDefense();
    const turnEffects = {
      recklessAttackCondition,
      dodgingCondition,
      dashingCondition,
      disengagingCondition,
      naturesSanctuaryCondition,
      steadyAimCondition,
      smiteOfProtectionCondition,
      shieldSpellCondition,
      hasteLethargyCondition,
    };
    if (ended.activeConditions.any(turnEffects.contains)) {
      ended = ended.copyWith(
        activeConditions: {...ended.activeConditions}..removeAll(turnEffects),
      );
    }
    if (!identical(ended, characterState)) updateCharacterState(ended);
    pendingAttackSlot = null;
    pendingCriticalActionKey = null;
    setState(() {
      currentMode = CharacterMode.exploration;
      combatRound = 1;
      combatInitiative = null;
      peerlessSkillRoll = null;
      darkLuckRoll = null;
      usedCombatActions.clear();
      hasteActionSpent = false;
      resetTurnMovement();
      actionSurge = null;
      wildResurgenceUsedThisTurn = false;
      primalStrikeUsedThisTurn = false;
      eldritchSmiteUsedThisTurn = false;
      lifedrinkerUsedThisTurn = false;
      divineStrikeUsedThisTurn = false;
      pendingClericVitalitySpellId = null;
      cleaveUsedThisTurn = false;
      nickUsedThisTurn = false;
      lightAttackWeaponId = null;
      sneakAttackUsedThisTurn = false;
      savageAttackerUsedThisTurn = false;
      tavernBrawlerPushUsedThisTurn = false;
      stunningStrikeUsedThisTurn = false;
      flurryAttacksRemaining = 0;
      steadyAimAttackPending = false;
      attackActionAttacksRemaining = 0;
      pactWeaponAttacksRemaining = 0;
      beastMultiattackRemaining = {};
      selfRestorationUsedThisTurn = false;
      fleetStepUsedThisTurn = false;
      stepOfWindUsedThisTurn = false;
      readiedAction = null;
      readiedEffect = null;
    });
    recordSessionEvent(SessionEventType.combat, 'Combat ended');
  }

  void openSessionTimeline() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SessionTimeline(events: timeline, onClear: clearSessionTimeline),
      ),
    );
  }

  Future<void> clearSessionTimeline() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Session Timeline?'),
        content: const Text(
          'Remove this character\'s recorded session history? This cannot be '
          'undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-clear-session-timeline'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear Timeline'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => timeline = []);
    publishSession();
    if (mounted) Navigator.pop(context);
  }

  void selectDestination(int index) {
    setState(() {
      currentMode = switch (index) {
        0 => CharacterMode.exploration,
        1 => CharacterMode.spellbook,
        2 => CharacterMode.profile,
        _ => CharacterMode.exploration,
      };
    });
  }

  int get selectedDestinationIndex => switch (currentMode) {
    CharacterMode.exploration => 0,
    CharacterMode.spellbook => 1,
    CharacterMode.profile => 2,
    CharacterMode.combat => 0,
  };

  Future<void> showBeginCombatPrompt() async {
    final begin = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '⚔ Begin Combat?',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filled(
                    onPressed: () {
                      Navigator.pop(context, true);
                    },
                    style: IconButton.styleFrom(backgroundColor: Colors.green),
                    tooltip: 'Begin Combat',
                    icon: const Icon(Icons.check),
                  ),

                  const SizedBox(width: 24),

                  IconButton.filled(
                    onPressed: () {
                      Navigator.pop(context, false);
                    },
                    style: IconButton.styleFrom(backgroundColor: Colors.red),
                    tooltip: 'Cancel',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (begin == true) {
      beginCombat();
    }
  }

  Future<void> requestExitCharacter() async {
    if (exitPromptVisible) {
      return;
    }

    exitPromptVisible = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Exit Character?'),
          content: const Text(
            'Return to the Character Vault? Your character is saved '
            'automatically.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Exit'),
            ),
          ],
        );
      },
    );
    exitPromptVisible = false;

    if (!mounted || shouldExit != true) {
      return;
    }

    setState(() {
      allowExit = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  // ------------------------------------------------------------
  // MODE VIEWS
  // ------------------------------------------------------------

  WildShapeForm? get activeWildShape {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    return form != null &&
            wildShapeFormAvailableAt(form, character.levelInClass('Druid'))
        ? form
        : null;
  }

  int? get activeFormFixedDamage {
    final form = activeWildShape;
    final fixed = form?.fixedDamage;
    final attack = form?.combatAttack;
    if (form == null || fixed == null || attack == null) return null;
    return fixed +
        (characterState.isRaging ? character.rageDamageBonusFor(attack) : 0);
  }

  Character get characterForPhysicalChecks {
    final form = activeWildShape;
    final aura =
        character.levelInClass('Paladin') >= 6 && characterState.canConcentrate
        ? character.abilityModifierFor(Ability.charisma).clamp(1, 999)
        : 0;
    final base = character.copyWith(
      savingThrowBonus: aura,
      dexteritySavingThrowBonus: hasSmiteOfProtectionCover ? 2 : 0,
      innateSorceryActive: innateSorceryActive,
    );
    if (form == null) return base;
    return base.copyWith(
      skillModifierMinimums: form.skillModifiers,
      saveModifierMinimums: form.saveModifiers,
      abilityScores: {
        ...character.abilityScores,
        Ability.strength: form.strength,
        Ability.dexterity: form.dexterity,
        Ability.constitution: form.constitution,
      },
    );
  }

  bool eligibleForShillelagh(Weapon weapon) =>
      weapon.isMelee &&
      const {
        'club',
        'quarterstaff',
      }.contains(WeaponMastery.weaponType(weapon.name));

  Iterable<Weapon> get heldWeaponEntries sync* {
    final bond = characterState.pactWeaponBond;
    final pactWeapon = bond == null ? null : resolvePactWeapon(character, bond);
    for (final weapon in character.weapons) {
      yield weapon.id == pactWeapon?.id ? pactWeapon! : weapon;
    }
    if (pactWeapon != null && bond!.ownedWeaponId == null) yield pactWeapon;
  }

  ShillelaghWeapon? get activeShillelaghWeapon =>
      characterState.hasTimedCondition(shillelaghCondition)
      ? characterState.shillelaghWeapon
      : null;

  Future<void> castShillelagh(
    Spell spell, {
    required String? scrollName,
    required bool useFreeCast,
  }) async {
    final eligible = heldWeaponEntries.where(eligibleForShillelagh).toList();
    if (eligible.isEmpty || activeWildShape != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a Club or Quarterstaff you are holding.'),
        ),
      );
      return;
    }
    final ability = spell.castingAbility ?? Ability.wisdom;
    final selection = await showDialog<ShillelaghWeapon>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Shillelagh · Held weapon'),
        children: [
          for (final weapon in eligible) ...[
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (
                weaponId: weapon.id,
                ability: ability,
              )),
              child: Text('${weapon.name} · Use ${ability.label}'),
            ),
            if (weapon.attackAbility != ability)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, (
                  weaponId: weapon.id,
                  ability: weapon.attackAbility,
                )),
                child: Text(
                  '${weapon.name} · Keep ${weapon.attackAbility.label}',
                ),
              ),
          ],
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        selection == null ||
        activeWildShape != null ||
        !heldWeaponEntries.any(
          (weapon) =>
              weapon.id == selection.weaponId && eligibleForShillelagh(weapon),
        ) ||
        !canSpendSpellAction(spell, fromScroll: scrollName != null)) {
      return;
    }
    if (scrollName != null && !spendInventoryItem(scrollName)) return;
    if (useFreeCast && !spendFreeCast(spell)) return;
    trackSpellAction(spell);
    updateCharacterState(
      characterState.copyWith(
        shillelaghWeapon: selection,
        activeConditions: {
          ...characterState.activeConditions,
          shillelaghCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          shillelaghCondition: extendingSpell(spell) ? 20 : 10,
        },
      ),
    );
    final weapon = eligible.firstWhere(
      (weapon) => weapon.id == selection.weaponId,
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Shillelagh · ${weapon.name}',
      detail: 'Use ${selection.ability.label} while holding the imbued weapon.',
    );
  }

  void releaseShillelagh() {
    if (activeShillelaghWeapon == null) return;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(shillelaghCondition),
        conditionTurns: {...characterState.conditionTurns}
          ..remove(shillelaghCondition),
      ),
    );
    recordSessionEvent(SessionEventType.combat, 'Shillelagh ended');
  }

  Future<String?> chooseMagicWeaponTarget() => showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Magic Weapon · Touch a weapon'),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
          child: Text('Confirm the weapon is nonmagical and within reach.'),
        ),
        if (activeWildShape == null)
          for (final weapon in character.weapons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon.id),
              child: Text(weapon.name),
            ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, ''),
          child: const Text('Another weapon · Track at the table'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  void applyMagicWeaponCast(Spell spell, String weaponId, int tier) {
    final target = character.weapons
        .where((weapon) => weapon.id == weaponId)
        .firstOrNull;
    final active = {...characterState.activeConditions}
      ..remove(magicWeaponCondition);
    final turns = {...characterState.conditionTurns}
      ..remove(magicWeaponCondition);
    final bonus = tier >= 6
        ? 3
        : tier >= 3
        ? 2
        : 1;
    if (target != null) {
      active.add(magicWeaponCondition);
      turns[magicWeaponCondition] = extendingSpell(spell) ? 1200 : 600;
    }
    updateCharacterState(
      characterState.copyWith(
        activeConditions: active,
        conditionTurns: turns,
        magicWeapon: target == null
            ? null
            : (weaponId: target.id, bonus: bonus),
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Magic Weapon cast',
      detail: target == null
          ? 'Apply +$bonus to the confirmed weapon’s attack and damage rolls at the table.'
          : '${target.name} gains +$bonus to its attack and damage rolls.',
    );
  }

  Weapon applyMagicWeapon(Weapon weapon, MagicWeaponBonus? effect) {
    if (effect == null || effect.weaponId != weapon.id) return weapon;
    String? increased(String? original) =>
        DiceExpression.tryParse(
          original ?? '',
        )?.withModifierBonus(effect.bonus).notation ??
        original;
    return weapon.withAttackProfile(
      ability: weapon.attackAbility,
      attackModifier: weapon.attackModifier + effect.bonus,
      damageFormula: increased(weapon.damageFormula),
      versatileDamageFormula: increased(weapon.versatileDamageFormula),
      damageType: weapon.damageType,
    );
  }

  Weapon applyShillelagh(Weapon weapon, ShillelaghWeapon? imbued) {
    if (imbued == null ||
        weapon.id != imbued.weaponId ||
        !eligibleForShillelagh(weapon)) {
      return weapon;
    }
    final oldAbility = character.abilityModifierFor(weapon.attackAbility);
    final adjustment =
        character.abilityModifierFor(imbued.ability) - oldAbility;
    final (count, sides) = switch (character.level) {
      >= 17 => (2, 6),
      >= 11 => (1, 12),
      >= 5 => (1, 10),
      _ => (1, 8),
    };
    String upgraded(String? original) => DiceExpression(
      diceCount: count,
      dieSides: sides,
      modifier:
          (DiceExpression.tryParse(original ?? '')?.modifier ?? oldAbility) +
          adjustment,
    ).notation;
    return weapon.withAttackProfile(
      ability: imbued.ability,
      attackModifier: weapon.attackModifier + adjustment,
      damageFormula: upgraded(weapon.damageFormula ?? weapon.damage),
      versatileDamageFormula: weapon.versatileDamageFormula == null
          ? null
          : upgraded(weapon.versatileDamageFormula),
      damageType: weapon.damageType ?? 'Bludgeoning',
    );
  }

  Character get characterInCombat {
    final form = activeWildShape;
    final physical = characterForPhysicalChecks;
    if (form != null) return physical.copyWith(weapons: form.combatAttacks);
    final imbued = activeShillelaghWeapon;
    final magic = characterState.hasTimedCondition(magicWeaponCondition)
        ? characterState.magicWeapon
        : null;
    if (imbued != null || magic != null) {
      return physical.copyWith(
        weapons: [
          for (final weapon in heldWeaponEntries)
            applyMagicWeapon(applyShillelagh(weapon, imbued), magic),
        ],
      );
    }
    final bond = characterState.pactWeaponBond;
    final weapon = bond == null ? null : resolvePactWeapon(character, bond);
    if (weapon == null) return physical;
    return physical.copyWith(
      weapons: [
        for (final carried in physical.weapons)
          if (carried.id == weapon.id) weapon else carried,
        if (bond!.ownedWeaponId == null) weapon,
      ],
    );
  }

  Widget buildExplorationMode() {
    final tireless = resourceWithId(tirelessResourceId);
    final wholeness = character.resources
        .where((resource) => resource.id == wholenessOfBodyResourceId)
        .firstOrNull;
    return ExplorationModeView(
      character: characterForPhysicalChecks,
      characterState: characterState,
      formArmourClass: activeWildShape?.armourClass,
      walkingSpeed: recordedWalkingSpeed,
      matchingClimbAndSwim: usesRovingSpeeds,
      formReferenceCard: buildWildShapeReferenceCard(),
      companionCards: buildCompanionCards(),
      onCharacterStateChanged: updateCharacterState,
      onDamageTaken: promptConcentrationAfterDamage,
      adjustIncomingDamage: adjustIncomingDamage,
      resolveDamage: resolveDamageSurvival,
      inventory: inventory,
      onManagePurse: managePurse,
      onBeginCombat: showBeginCombatPrompt,
      onRecordFall: recordFall,
      onTireless: tireless == null ? null : () => useTireless(tireless),
      tirelessAvailable:
          tireless != null &&
          characterState.canConcentrate &&
          remainingUses(tireless) > 0,
      onMemorizeSpell: character.levelInClass('Wizard') >= 5
          ? useMemorizeSpell
          : null,
      onMagicalCunning: character.levelInClass('Warlock') >= 2
          ? useMagicalCunning
          : null,
      onDarkLuck: hasDarkOnesOwnLuck ? useDarkOnesOwnLuck : null,
      darkLuckAvailable: darkLuckAvailable,
      onFiendishResilience: character.hasFiendishResilience
          ? chooseFiendishResilience
          : null,
      onDarkOnesBlessing: hasDarkOnesBlessing ? useDarkOnesBlessing : null,
      darkOnesBlessingAvailable: darkOnesBlessingAvailable,
      onSlotToSorceryPoints: character.levelInClass('Sorcerer') >= 2
          ? convertSlotToSorceryPoints
          : null,
      slotToSorceryPointsAvailable: slotToSorceryPointsAvailable,
      onInnateSorcery: character.levelInClass('Sorcerer') >= 1
          ? toggleInnateSorcery
          : null,
      innateSorceryAvailable: innateSorceryAvailable,
      onElementalAffinity: character.hasElementalAffinity
          ? chooseElementalAffinity
          : null,
      onDraconicHp: character.hasDraconicResilience ? reviewDraconicHp : null,
      onDraconicDefense:
          character.hasDraconicResilience && activeWildShape == null
          ? useDraconicDefense
          : null,
      onDragonWings: character.hasDragonWings ? toggleDragonWings : null,
      dragonWingsAvailable: dragonWingsAvailable,
      onRestoreDragonWings: character.hasDragonWings
          ? restoreDragonWings
          : null,
      restoreDragonWingsAvailable: restoreDragonWingsAvailable,
      onCreateFontSlot: character.levelInClass('Sorcerer') >= 2
          ? createFontOfMagicSlot
          : null,
      createFontSlotAvailable: fontSlotCreationChoices.isNotEmpty,
      onRestoreHurlThroughHell: hasHurlThroughHell
          ? restoreHurlThroughHell
          : null,
      restoreHurlThroughHellAvailable: restoreHurlThroughHellAvailable,
      magicalCunningAvailable: magicalCunningAvailable,
      onBarbarianDefense:
          character.levelInClass('Barbarian') >= 1 && activeWildShape == null
          ? useBarbarianDefense
          : null,
      onBardicInspiration: character.levelInClass('Bard') >= 1
          ? grantBardicInspiration
          : null,
      bardicInspirationAvailable: bardicInspirationAvailable,
      onPeerlessSkill: hasPeerlessSkill ? usePeerlessSkill : null,
      peerlessSkillAvailable: peerlessSkillAvailable,
      onArcaneRecovery: character.levelInClass('Wizard') > 0
          ? useArcaneRecovery
          : null,
      onMonkDefense:
          character.levelInClass('Monk') >= 1 && activeWildShape == null
          ? useMonkDefense
          : null,
      onWholenessOfBody: wholeness == null
          ? null
          : () => useWholenessOfBody(wholeness),
      onAddItemFromLibrary: addInventoryItemFromLibrary,
      onCreateCustomItem: showNewItemForm,
      onRestockItem: showRestockItems,
      onConsumeItem: useInventoryConsumable,
      onEditItem: editItem,
      onSkillTap: handleSkillTap,
      onRestSelected: takeRest,
      onAddJournalEntry: addJournalEntry,
      onJournalEntryTap: showJournalEntry,
      onJournalEntryLongPress: manageJournalEntry,
    );
  }

  void adjustFormHitPoints(int amount) {
    final hp = formHitPoints;
    if (hp == null ||
        activeWildShape?.name != hp.formName ||
        !characterState.canConcentrate ||
        (amount != -1 && amount != 1)) {
      return;
    }
    final next = hp.adjust(amount);
    if (next.current == hp.current) return;
    setState(() => formHitPoints = next);
    recordSessionEvent(
      SessionEventType.combat,
      '${hp.formName} Form HP changed',
      detail:
          '${hp.current} → ${next.current}/${hp.maximum}. Character HP and temporary HP unchanged.',
    );
  }

  Future<void> trackFormHitPoints() async {
    final form = activeWildShape;
    final maximum = form?.reference?.hitPoints;
    if (form == null || maximum == null || formHitPoints != null) return;
    var entered = '$maximum';
    final current = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) {
          final value = int.tryParse(entered);
          final valid = value != null && value >= 0 && value <= maximum;
          return AlertDialog(
            title: Text('Track ${form.name} HP'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No form HP was saved. Enter its current HP, from 0 to the stat-block maximum of $maximum. Character HP and temporary HP are separate.',
                ),
                TextFormField(
                  key: const ValueKey('form-hp-current'),
                  initialValue: '$maximum',
                  decoration: InputDecoration(
                    labelText: 'Current form HP',
                    hintText: '$maximum',
                    errorText: valid
                        ? null
                        : 'Enter a whole number from 0 to $maximum',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (text) => refresh(() => entered = text),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(context, value) : null,
                child: const Text('Track HP'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted ||
        current == null ||
        formHitPoints != null ||
        activeWildShape?.name != form.name ||
        !characterState.canConcentrate) {
      return;
    }
    setState(
      () => formHitPoints = FormHitPoints(
        formName: form.name,
        maximum: maximum,
        current: current,
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} Form HP tracking started',
      detail:
          '$current/$maximum. Character HP and temporary HP unchanged; no action or Wild Shape use spent.',
    );
  }

  Future<void> editFormHpMaximum() async {
    final hp = formHitPoints;
    if (hp == null ||
        activeWildShape?.name != hp.formName ||
        !characterState.canConcentrate) {
      return;
    }
    final maximum = await showDialog<int>(
      context: context,
      builder: (context) => FormHpMaximumDialog(initial: hp),
    );
    if (!mounted ||
        maximum == null ||
        maximum < 1 ||
        maximum > FormHitPoints.limit ||
        formHitPoints != hp ||
        activeWildShape?.name != hp.formName ||
        !characterState.canConcentrate ||
        maximum == hp.maximum) {
      return;
    }
    final next = hp.resize(maximum);
    setState(() => formHitPoints = next);
    recordSessionEvent(
      SessionEventType.combat,
      '${hp.formName} Form HP maximum changed',
      detail:
          '${hp.current}/${hp.maximum} → ${next.current}/${next.maximum}. Missing form HP preserved down to zero; character HP and temporary HP unchanged.',
    );
  }

  void showFormConditions() {
    final form = activeWildShape;
    if (form == null || !characterState.canConcentrate) return;
    var lastSaved = formConditionsState;
    showDialog<void>(
      context: context,
      builder: (context) => ConditionsDialog(
        title: '${form.name} form conditions',
        guidance:
            'Changes save immediately on this form only. Resolve their effects at the table; character conditions are separate.',
        activeConditions: lastSaved?.conditions ?? {},
        onChanged: (selected) {
          if (!mounted ||
              activeWildShape?.name != form.name ||
              !characterState.canConcentrate ||
              formConditionsState != lastSaved ||
              setEquals(lastSaved?.conditions ?? {}, selected)) {
            return;
          }
          final next = FormConditionState(
            formName: form.name,
            conditions: selected,
          );
          setState(() => formConditionsState = next);
          lastSaved = next;
          recordSessionEvent(
            SessionEventType.condition,
            '${form.name} Form conditions changed',
            detail: selected.isEmpty
                ? 'No recorded form conditions. Character conditions unchanged.'
                : '${(selected.toList()..sort()).join(', ')}. Character conditions unchanged; resolve form effects at the table.',
          );
        },
      ),
    );
  }

  Future<void> editFormProfile() async {
    final form = activeWildShape;
    if (form == null || !characterState.canConcentrate) return;
    final saved = formProfile;
    final generation = formInstanceGeneration;
    final defaults = FormProfile(
      formName: form.name,
      displayName: form.name,
      size: form.reference?.size ?? 'Unknown',
      creatureType: form.reference?.creatureType ?? 'Beast',
      senses: form.senses,
    );
    final initial = saved ?? defaults;
    final next = await showDialog<FormProfile>(
      context: context,
      builder: (context) => FormProfileDialog(initial: initial),
    );
    if (!mounted ||
        next == null ||
        generation != formInstanceGeneration ||
        saved != formProfile ||
        activeWildShape?.name != form.name ||
        !characterState.canConcentrate ||
        next.sameValues(initial)) {
      return;
    }
    setState(() => formProfile = next.sameValues(defaults) ? null : next);
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} description changed',
      detail: 'Saved descriptive details for ${next.displayName}.',
    );
  }

  static const pactFamiliarId = SrdFamiliar.pactId;

  bool get hasPactInvestment => knownWarlockInvocations(
    character,
  ).contains(WarlockInvocation.investmentOfTheChainMaster);

  Future<PactFamiliarMovement?> choosePactFamiliarMovement() =>
      showDialog<PactFamiliarMovement>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Invest your Pact familiar'),
          children: [
            for (final movement in PactFamiliarMovement.values)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, movement),
                child: Text('${movement.label} 40 ft.'),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

  SrdFamiliar? get pactFamiliar => srdFamiliars
      .where((familiar) => familiar.id == pactFamiliarId)
      .firstOrNull;

  bool get hasPactOfTheChain => knownWarlockInvocations(
    character,
  ).contains(WarlockInvocation.pactOfTheChain);

  Future<void> summonPactFamiliar(Spell spell) async {
    bool canSummon() =>
        hasPactOfTheChain &&
        (pactFamiliar != null ||
            srdFamiliars.length < SrdFamiliar.maximumCards);
    if (!canSummon()) return;
    final form = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Find Familiar · Pact of the Chain'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm an eligible space and the consumed components at the table. Summon with a Magic action and no spell slot, replacing your tracked Pact familiar.',
            ),
          ),
          for (final name in srdFamiliarForms)
            SimpleDialogOption(
              key: ValueKey('summon-pact-familiar-$name'),
              onPressed: () => Navigator.pop(context, name),
              child: Text(name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        form == null ||
        !canSummon() ||
        !canSpendSpellAction(spell)) {
      return;
    }
    final needsInvestment = hasPactInvestment;
    final movement = needsInvestment
        ? await choosePactFamiliarMovement()
        : null;
    if (!mounted ||
        !canSummon() ||
        needsInvestment != hasPactInvestment ||
        (needsInvestment && movement == null) ||
        !canSpendSpellAction(spell)) {
      return;
    }
    final existing = pactFamiliar;
    final familiar =
        existing != null &&
            existing.formName == form &&
            existing.hitPoints.current > 0
        ? existing
        : SrdFamiliar.create(pactFamiliarId, form);
    setState(() {
      srdFamiliars = [
        for (final old in srdFamiliars)
          if (old.id != pactFamiliarId) old,
        familiar.withPactMovement(movement),
      ];
    });
    trackSpellAction(spell);
    recordSessionEvent(
      SessionEventType.combat,
      'Pact of the Chain · $form summoned',
      detail:
          'Magic action · No spell slot spent · Components confirmed.'
          '${movement == null ? '' : ' Investment: ${movement.label} 40 ft.'}',
    );
  }

  bool get canUsePactFamiliarAttack {
    final familiar = pactFamiliar;
    return currentMode == CharacterMode.combat &&
        hasPactOfTheChain &&
        !pactFamiliarAttackUsedThisTurn &&
        canUseAttackAction &&
        familiar != null &&
        familiar.hitPoints.current > 0 &&
        !familiar.conditions.any(
          const {
            'Incapacitated',
            'Paralyzed',
            'Petrified',
            'Stunned',
            'Unconscious',
          }.contains,
        );
  }

  Future<void> usePactFamiliarAttack() async {
    if (!canUsePactFamiliarAttack) return;
    final familiar = pactFamiliar!;
    final round = combatRound;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pact familiar attack'),
        content: Text(
          'Confirm this is your turn and ${familiar.displayName} has its Reaction available. Replace one of your Attack action attacks with one attack by your familiar. Resolve the target, roll and familiar Reaction at the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace one attack'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        combatRound != round ||
        pactFamiliar != familiar ||
        !canUsePactFamiliarAttack) {
      return;
    }
    pactFamiliarAttackUsedThisTurn = true;
    spendAttackActionAttack();
    recordSessionEvent(
      SessionEventType.combat,
      'Pact of the Chain · Familiar attack',
      detail:
          '${familiar.displayName} uses its Reaction · One owner attack replaced.',
    );
  }

  Future<void> addSrdFamiliar() async {
    if (srdFamiliars.length >= SrdFamiliar.maximumCards) return;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('SRD familiars'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Record an existing familiar. Confirm eligibility for special forms, and resolve summoning and its costs at the table.',
            ),
          ),
          for (final name in srdFamiliarForms)
            SimpleDialogOption(
              key: ValueKey('add-familiar-$name'),
              onPressed: () => Navigator.pop(context, name),
              child: Text(
                '$name\nHP ${srdFamiliarReference(name)!.hitPoints} · AC ${srdFamiliarReference(name)!.armourClass} · ${srdFamiliarReference(name)!.speed}',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        name == null ||
        !srdFamiliarForms.contains(name) ||
        srdFamiliars.length >= SrdFamiliar.maximumCards) {
      return;
    }
    var sequence = 0;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    var id = 'familiar-$stamp-$sequence';
    while (srdFamiliars.any((f) => f.id == id)) {
      sequence++;
      id = 'familiar-$stamp-$sequence';
    }
    final familiar = SrdFamiliar.create(id, name);
    setState(() => srdFamiliars = [...srdFamiliars, familiar]);
    recordSessionEvent(
      SessionEventType.combat,
      '$name familiar recorded',
      detail:
          'Manual familiar card; summoning and costs are resolved at the table.',
    );
  }

  void adjustFamiliarHp(SrdFamiliar familiar, int amount) {
    if (!srdFamiliars.contains(familiar)) return;
    final hp = familiar.hitPoints.adjust(amount);
    if (hp.current == familiar.hitPoints.current) return;
    final next = familiar.withHp(hp);
    setState(
      () => srdFamiliars = [
        for (final old in srdFamiliars)
          if (old == familiar) next else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.health,
      '${familiar.formName} familiar HP ${hp.current}/${hp.maximum}',
    );
  }

  void showFamiliarConditions(SrdFamiliar familiar) {
    var lastSaved = familiar;
    showDialog<void>(
      context: context,
      builder: (context) => ConditionsDialog(
        title: '${familiar.formName} familiar conditions',
        guidance:
            'Changes save immediately on this familiar only. Resolve effects at the table; character and Wild Shape conditions are separate.',
        activeConditions: familiar.conditions,
        onChanged: (selected) {
          if (!mounted ||
              !srdFamiliars.contains(lastSaved) ||
              setEquals(lastSaved.conditions, selected)) {
            return;
          }
          final next = lastSaved.withConditions(selected);
          setState(
            () => srdFamiliars = [
              for (final old in srdFamiliars)
                if (old == lastSaved) next else old,
            ],
          );
          lastSaved = next;
          recordSessionEvent(
            SessionEventType.condition,
            '${familiar.formName} familiar conditions changed',
            detail: selected.isEmpty
                ? 'None recorded.'
                : (selected.toList()..sort()).join(', '),
          );
        },
      ),
    );
  }

  Future<void> removeSrdFamiliar(SrdFamiliar familiar) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${familiar.displayName}?'),
        scrollable: true,
        content: const Text(
          'This removes its live Hit Points and conditions from this character.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || remove != true || !srdFamiliars.contains(familiar)) return;
    setState(
      () => srdFamiliars = srdFamiliars.where((f) => f != familiar).toList(),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${familiar.formName} familiar removed',
    );
  }

  Future<void> addOtherworldlySteed() async {
    if (otherworldlySteeds.length >= OtherworldlySteed.maximumCards) return;
    final choice = await showDialog<SteedChoice>(
      context: context,
      builder: (_) => const OtherworldlySteedDialog(),
    );
    if (!mounted ||
        choice == null ||
        otherworldlySteeds.length >= OtherworldlySteed.maximumCards) {
      return;
    }
    final stamp = DateTime.now().microsecondsSinceEpoch;
    var sequence = 0;
    var id = 'steed-$stamp-$sequence';
    while (otherworldlySteeds.any((s) => s.id == id)) {
      id = 'steed-$stamp-${++sequence}';
    }
    final steed = OtherworldlySteed.create(
      id,
      choice.slotLevel,
      choice.creatureType,
    );
    setState(() => otherworldlySteeds = [...otherworldlySteeds, steed]);
    recordSessionEvent(
      SessionEventType.combat,
      '${steed.name} recorded',
      detail:
          'Manual companion card; summoning and costs are resolved at the table.',
    );
  }

  void adjustSteedHp(OtherworldlySteed steed, int amount) {
    if (!otherworldlySteeds.contains(steed)) return;
    final hp = steed.hitPoints.adjust(amount);
    if (hp.current == steed.hitPoints.current) return;
    final next = steed.withHp(hp);
    setState(
      () => otherworldlySteeds = [
        for (final old in otherworldlySteeds)
          if (old == steed) next else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.health,
      '${steed.name} steed HP ${hp.current}/${hp.maximum}',
    );
  }

  void showSteedConditions(OtherworldlySteed steed) {
    var lastSaved = steed;
    showDialog<void>(
      context: context,
      builder: (context) => ConditionsDialog(
        title: '${steed.creatureType.label} steed conditions',
        guidance:
            'Changes save immediately on this steed only. Resolve effects at the table; character and Wild Shape conditions are separate.',
        activeConditions: steed.conditions,
        onChanged: (selected) {
          if (!mounted ||
              !otherworldlySteeds.contains(lastSaved) ||
              setEquals(lastSaved.conditions, selected)) {
            return;
          }
          final next = lastSaved.withConditions(selected);
          setState(
            () => otherworldlySteeds = [
              for (final old in otherworldlySteeds)
                if (old == lastSaved) next else old,
            ],
          );
          lastSaved = next;
          recordSessionEvent(
            SessionEventType.condition,
            '${steed.name} steed conditions changed',
            detail: selected.isEmpty
                ? 'None recorded.'
                : (selected.toList()..sort()).join(', '),
          );
        },
      ),
    );
  }

  Future<void> removeOtherworldlySteed(OtherworldlySteed steed) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${steed.displayName}?'),
        scrollable: true,
        content: const Text(
          'This removes its live Hit Points and conditions from this character.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || remove != true || !otherworldlySteeds.contains(steed)) {
      return;
    }
    setState(
      () => otherworldlySteeds = otherworldlySteeds
          .where((f) => f != steed)
          .toList(),
    );
    recordSessionEvent(SessionEventType.combat, '${steed.name} steed removed');
  }

  Future<void> editFamiliarHpMaximum(SrdFamiliar familiar) async {
    if (!srdFamiliars.contains(familiar)) return;
    final maximum = await showDialog<int>(
      context: context,
      builder: (_) => FormHpMaximumDialog(
        initial: familiar.hitPoints,
        recordLabel: 'familiar',
      ),
    );
    if (!mounted ||
        maximum == null ||
        maximum < 1 ||
        maximum > FormHitPoints.limit ||
        !srdFamiliars.contains(familiar) ||
        maximum == familiar.hitPoints.maximum) {
      return;
    }
    final hp = familiar.hitPoints.resize(maximum);
    final next = familiar.withHp(hp);
    setState(
      () => srdFamiliars = [
        for (final old in srdFamiliars)
          if (old == familiar) next else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.health,
      '${familiar.formName} familiar HP maximum changed',
      detail:
          '${familiar.hitPoints.current}/${familiar.hitPoints.maximum} → ${hp.current}/${hp.maximum}. Missing HP preserved; other creatures and reference statistics unchanged.',
    );
  }

  Future<void> editSteedHpMaximum(OtherworldlySteed steed) async {
    if (!otherworldlySteeds.contains(steed)) return;
    final maximum = await showDialog<int>(
      context: context,
      builder: (_) =>
          FormHpMaximumDialog(initial: steed.hitPoints, recordLabel: 'steed'),
    );
    if (!mounted ||
        maximum == null ||
        maximum < 1 ||
        maximum > FormHitPoints.limit ||
        !otherworldlySteeds.contains(steed) ||
        maximum == steed.hitPoints.maximum) {
      return;
    }
    final hp = steed.hitPoints.resize(maximum);
    final next = steed.withHp(hp);
    setState(
      () => otherworldlySteeds = [
        for (final old in otherworldlySteeds)
          if (old == steed) next else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.health,
      '${steed.name} steed HP maximum changed',
      detail:
          '${steed.hitPoints.current}/${steed.hitPoints.maximum} → ${hp.current}/${hp.maximum}. Missing HP preserved; other creatures and reference statistics unchanged.',
    );
  }

  Future<void> editFamiliarProfile(SrdFamiliar familiar) async {
    if (!srdFamiliars.contains(familiar)) return;
    final initial = familiar.effectiveProfile;
    final next = await showDialog<FormProfile>(
      context: context,
      builder: (_) =>
          FormProfileDialog(initial: initial, recordLabel: 'familiar'),
    );
    if (!mounted ||
        next == null ||
        !srdFamiliars.contains(familiar) ||
        next.formName != familiar.formName ||
        next.sameValues(initial)) {
      return;
    }
    final updated = familiar.withProfile(
      next.sameValues(familiar.defaultProfile) ? null : next,
    );
    setState(
      () => srdFamiliars = [
        for (final old in srdFamiliars)
          if (old == familiar) updated else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${familiar.formName} description changed',
      detail: 'Saved descriptive details for ${next.displayName}.',
    );
  }

  Future<void> editSteedProfile(OtherworldlySteed steed) async {
    if (!otherworldlySteeds.contains(steed)) return;
    final initial = steed.effectiveProfile;
    final next = await showDialog<FormProfile>(
      context: context,
      builder: (_) => FormProfileDialog(initial: initial, recordLabel: 'steed'),
    );
    if (!mounted ||
        next == null ||
        !otherworldlySteeds.contains(steed) ||
        next.formName != steed.name ||
        next.sameValues(initial)) {
      return;
    }
    final updated = steed.withProfile(
      next.sameValues(steed.defaultProfile) ? null : next,
    );
    setState(
      () => otherworldlySteeds = [
        for (final old in otherworldlySteeds)
          if (old == steed) updated else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${steed.name} description changed',
      detail: 'Saved descriptive details for ${next.displayName}.',
    );
  }

  Future<void> editFamiliarCardStats(SrdFamiliar familiar) async {
    if (!srdFamiliars.contains(familiar)) return;
    final initial = familiar.effectiveCardStats;
    final next = await showDialog<FormCardStats>(
      context: context,
      builder: (_) =>
          FormCardStatsDialog(initial: initial, recordLabel: 'familiar'),
    );
    if (!mounted ||
        next == null ||
        !srdFamiliars.contains(familiar) ||
        next.formName != familiar.formName ||
        next.sameValues(initial)) {
      return;
    }
    final updated = familiar.withCardStats(
      next.sameValues(familiar.defaultCardStats) ? null : next,
    );
    setState(
      () => srdFamiliars = [
        for (final old in srdFamiliars)
          if (old == familiar) updated else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${familiar.formName} card values changed',
      detail:
          'Manual card AC/movement updated; owner and creature reference rules unchanged.',
    );
  }

  Future<void> editSteedCardStats(OtherworldlySteed steed) async {
    if (!otherworldlySteeds.contains(steed)) return;
    final initial = steed.effectiveCardStats;
    final next = await showDialog<FormCardStats>(
      context: context,
      builder: (_) =>
          FormCardStatsDialog(initial: initial, recordLabel: 'steed'),
    );
    if (!mounted ||
        next == null ||
        !otherworldlySteeds.contains(steed) ||
        next.formName != steed.name ||
        next.sameValues(initial)) {
      return;
    }
    final updated = steed.withCardStats(
      next.sameValues(steed.defaultCardStats) ? null : next,
    );
    setState(
      () => otherworldlySteeds = [
        for (final old in otherworldlySteeds)
          if (old == steed) updated else old,
      ],
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${steed.name} card values changed',
      detail:
          'Manual card AC/movement updated; owner and creature reference rules unchanged.',
    );
  }

  bool isInvestedFamiliar(SrdFamiliar familiar) =>
      hasPactInvestment &&
      familiar == pactFamiliar &&
      familiar.pactMovement != null &&
      familiar.hitPoints.current > 0;

  bool canCommandPactFamiliar(SrdFamiliar familiar) =>
      isInvestedFamiliar(familiar) &&
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      !usedCombatActions.contains(CombatActionCost.bonusAction) &&
      !familiar.conditions.any(
        const {
          'Incapacitated',
          'Paralyzed',
          'Petrified',
          'Stunned',
          'Unconscious',
        }.contains,
      );

  bool canProtectPactFamiliar(SrdFamiliar familiar) =>
      isInvestedFamiliar(familiar) &&
      currentMode == CharacterMode.combat &&
      characterState.canConcentrate &&
      !usedCombatActions.contains(CombatActionCost.reaction);

  int get pactFamiliarSaveDc =>
      8 +
      character.proficiencyBonus +
      character.abilityModifierFor(Ability.charisma);

  Widget? buildPactInvestment(SrdFamiliar familiar) {
    final movement = familiar.pactMovement;
    if (!hasPactInvestment || familiar != pactFamiliar || movement == null) {
      return null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Investment · ${movement.label} 40 ft. · Familiar save DC $pactFamiliarSaveDc',
        ),
        const Text(
          'Use your Warlock spell save DC. Bludgeoning, Piercing or Slashing damage can become Necrotic or Radiant.',
        ),
        if (currentMode == CharacterMode.combat)
          Wrap(
            children: [
              TextButton(
                onPressed: canCommandPactFamiliar(familiar)
                    ? () => commandPactFamiliar(familiar)
                    : null,
                child: const Text('Command familiar · Bonus Action'),
              ),
              TextButton(
                onPressed: isInvestedFamiliar(familiar)
                    ? () => resolvePactFamiliarDamage(familiar)
                    : null,
                child: const Text('Resolve familiar damage'),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> commandPactFamiliar(SrdFamiliar familiar) async {
    if (!canCommandPactFamiliar(familiar)) return;
    final round = combatRound;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Command familiar'),
        content: Text(
          'Spend a Bonus Action to command ${familiar.displayName} to take its Attack action. '
          'Resolve attack rolls, target and damage at the table. If a saving throw is required, use DC $pactFamiliarSaveDc. '
          'You can replace its Bludgeoning, Piercing or Slashing damage with Necrotic or Radiant.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm command'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        round != combatRound ||
        !canCommandPactFamiliar(familiar)) {
      return;
    }
    setState(() => usedCombatActions.add(CombatActionCost.bonusAction));
    recordSessionEvent(
      SessionEventType.combat,
      'Investment · Familiar commanded',
      detail:
          '${familiar.displayName} takes its Attack action. Owner Bonus Action spent.',
    );
  }

  Future<void> resolvePactFamiliarDamage(SrdFamiliar familiar) async {
    if (!isInvestedFamiliar(familiar) || currentMode != CharacterMode.combat) {
      return;
    }
    final round = combatRound;
    final damage = await showDialog<int>(
      context: context,
      builder: (_) => const StatEditDialog(
        title: 'Familiar damage before Investment Resistance',
        initialValue: 1,
      ),
    );
    if (!mounted ||
        damage == null ||
        round != combatRound ||
        !isInvestedFamiliar(familiar) ||
        currentMode != CharacterMode.combat) {
      return;
    }
    final protect = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${familiar.displayName} · $damage damage'),
        content: const Text(
          'Apply the entered damage or spend your Reaction to halve it, rounded down. '
          'Confirm this damage is eligible for a reduction and Resistance has not already been applied.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Apply damage'),
          ),
          if (canProtectPactFamiliar(familiar))
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Use Reaction · ${damage ~/ 2} damage'),
            ),
        ],
      ),
    );
    if (!mounted ||
        protect == null ||
        round != combatRound ||
        !isInvestedFamiliar(familiar) ||
        currentMode != CharacterMode.combat ||
        (protect && !canProtectPactFamiliar(familiar))) {
      return;
    }
    final applied = protect ? damage ~/ 2 : damage;
    if (protect) {
      setState(() => usedCombatActions.add(CombatActionCost.reaction));
    }
    adjustFamiliarHp(familiar, -applied);
    if (protect) {
      recordSessionEvent(
        SessionEventType.health,
        'Investment · Familiar protected',
        detail:
            '${familiar.displayName} took $applied of $damage damage. Owner Reaction spent.',
      );
    }
  }

  Widget buildCompanionCards() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SrdFamiliarsSection(
        familiars: srdFamiliars,
        pactInvestment: buildPactInvestment,
        onAdd: addSrdFamiliar,
        onAdjustHp: adjustFamiliarHp,
        onConditions: showFamiliarConditions,
        onRemove: removeSrdFamiliar,
        onEditMaximum: editFamiliarHpMaximum,
        onEditProfile: editFamiliarProfile,
        onEditCardStats: editFamiliarCardStats,
      ),
      if (currentMode == CharacterMode.combat &&
          hasPactOfTheChain &&
          pactFamiliar != null)
        OutlinedButton(
          onPressed: canUsePactFamiliarAttack ? usePactFamiliarAttack : null,
          child: const Text('Pact familiar · Replace one attack'),
        ),
      OtherworldlySteedsSection(
        steeds: otherworldlySteeds,
        onAdd: addOtherworldlySteed,
        onAdjustHp: adjustSteedHp,
        onConditions: showSteedConditions,
        onRemove: removeOtherworldlySteed,
        onEditMaximum: editSteedHpMaximum,
        onEditProfile: editSteedProfile,
        onEditCardStats: editSteedCardStats,
      ),
    ],
  );

  Future<void> editFormCardStats() async {
    final form = activeWildShape;
    if (form == null || !characterState.canConcentrate) return;
    final walking = int.tryParse(
      RegExp(r'^(\d+) ft').firstMatch(form.speed)?.group(1) ?? '',
    );
    if (walking == null) return;
    final saved = formCardStats;
    final generation = formInstanceGeneration;
    final defaults = FormCardStats.fromReference(form);
    final initial = saved?.withReferenceMovement(defaults) ?? defaults;
    final next = await showDialog<FormCardStats>(
      context: context,
      builder: (context) => FormCardStatsDialog(initial: initial),
    );
    if (!mounted ||
        next == null ||
        saved != formCardStats ||
        generation != formInstanceGeneration ||
        activeWildShape?.name != form.name ||
        !characterState.canConcentrate ||
        next.sameValues(initial)) {
      return;
    }
    setState(() => formCardStats = next.sameValues(defaults) ? null : next);
    recordSessionEvent(
      SessionEventType.combat,
      '${form.name} card values changed',
      detail:
          'Form card AC ${next.armourClass}, walking speed ${next.walkingSpeed} ft., '
          'flying ${next.flyingSpeed == null ? 'None' : '${next.flyingSpeed} ft.'}, '
          'swimming ${next.swimmingSpeed == null ? 'None' : '${next.swimmingSpeed} ft.'}.',
    );
  }

  Widget? buildWildShapeReferenceCard() {
    final form = activeWildShape;
    return form == null
        ? null
        : WildShapeReferenceCard(
            form: form,
            onDetails: showWildShapeForm,
            profile: formProfile,
            onEditProfile: editFormProfile,
            cardStats: formCardStats,
            onEditCardStats: RegExp(r'^\d+ ft').hasMatch(form.speed)
                ? editFormCardStats
                : null,
            hitPoints: formHitPoints,
            onAdjustHp: adjustFormHitPoints,
            onTrackHp: form.reference == null ? null : trackFormHitPoints,
            conditions: formConditionsState,
            onConditions: showFormConditions,
            onEditMaximum: formHitPoints == null ? null : editFormHpMaximum,
          );
  }

  Widget buildCombatMode() {
    return CombatModeView(
      character: characterInCombat,
      onPactBlade: hasPactOfTheBlade(character) ? managePactBlade : null,
      onMasteryTargets: targetMasteryEffects.isEmpty
          ? null
          : showMasteryTargets,
      beastRechargeStatus: activeBeastRechargeStatus,
      attackActionStatus:
          'Attack action: ${attackActionAttacksRemaining > 0
              ? '$attackActionAttacksRemaining attacks remaining'
              : canUseNonMagicAction
              ? 'available'
              : 'spent'} · ${character.attacksPerAction} per action'
          '${pactWeaponAttacksRemaining == 0 ? '' : ' · $pactWeaponAttacksRemaining pact-only remaining'}',
      characterState: characterState,
      formArmourClass: activeWildShape?.armourClass,
      armourClassBonus: hasSmiteOfProtectionCover ? 2 : 0,
      walkingSpeed: recordedWalkingSpeed,
      matchingClimbAndSwim: usesRovingSpeeds,
      formReferenceCard: buildWildShapeReferenceCard(),
      companionCards: buildCompanionCards(),
      formFixedDamage: activeFormFixedDamage,
      formDamageFormula: activeWildShape?.damageParts.isNotEmpty == true
          ? activeWildShape!.damageParts.indexed
                .map((entry) {
                  final (index, part) = entry;
                  final bonus = index == 0 && characterState.isRaging
                      ? character.rageDamageBonusFor(
                          activeWildShape!.combatAttack!,
                        )
                      : 0;
                  return part.formula == null
                      ? '${part.fixedDamage! + bonus}'
                      : DiceExpression.tryParse(
                          part.formula!,
                        )!.withModifierBonus(bonus).notation;
                })
                .join(' + ')
          : null,
      onCharacterStateChanged: updateCharacterState,
      onDamageTaken: promptConcentrationAfterDamage,
      adjustIncomingDamage: adjustIncomingDamage,
      resolveDamage: resolveDamageSurvival,
      onResolveSearingSmite: characterState.searingSmites.isEmpty
          ? null
          : resolveSearingSmiteTurn,
      onHurlFlame: activeProducedFlame == null ? null : hurlProducedFlame,
      hurlFlameAvailable: canHurlFlame,
      onHurlThroughHell: hasHurlThroughHell ? useHurlThroughHell : null,
      hurlThroughHellAvailable: hurlThroughHellAvailable,
      onActionTap: handleActionTap,
      onActionDetails: showActionDetails,
      onAttackRoll: rollAttack,
      onUnarmedStrike: activeWildShape == null ? useUnarmedStrike : null,
      onBattleMedic: character.origin?.hasFeat('healer') == true
          ? () => useHealersKit()
          : null,
      onCuttingWords: hasCuttingWords ? useCuttingWords : null,
      onDarkLuck: hasDarkOnesOwnLuck ? useDarkOnesOwnLuck : null,
      darkLuckAvailable: darkLuckAvailable,
      onDarkOnesBlessing: hasDarkOnesBlessing ? useDarkOnesBlessing : null,
      darkOnesBlessingAvailable: darkOnesBlessingAvailable,
      onSlotToSorceryPoints: character.levelInClass('Sorcerer') >= 2
          ? convertSlotToSorceryPoints
          : null,
      slotToSorceryPointsAvailable: slotToSorceryPointsAvailable,
      onInnateSorcery: character.levelInClass('Sorcerer') >= 1
          ? toggleInnateSorcery
          : null,
      innateSorceryAvailable: innateSorceryAvailable,
      onElementalAffinity: character.hasElementalAffinity
          ? chooseElementalAffinity
          : null,
      onDraconicHp: character.hasDraconicResilience ? reviewDraconicHp : null,
      onDraconicDefense:
          character.hasDraconicResilience && activeWildShape == null
          ? useDraconicDefense
          : null,
      onDragonWings: character.hasDragonWings ? toggleDragonWings : null,
      dragonWingsAvailable: dragonWingsAvailable,
      onRestoreDragonWings: character.hasDragonWings
          ? restoreDragonWings
          : null,
      restoreDragonWingsAvailable: restoreDragonWingsAvailable,
      onCreateFontSlot: character.levelInClass('Sorcerer') >= 2
          ? createFontOfMagicSlot
          : null,
      createFontSlotAvailable: fontSlotCreationChoices.isNotEmpty,
      onRestoreHurlThroughHell: hasHurlThroughHell
          ? restoreHurlThroughHell
          : null,
      restoreHurlThroughHellAvailable: restoreHurlThroughHellAvailable,
      onRecklessAttack: character.levelInClass('Barbarian') >= 2
          ? declareRecklessAttack
          : null,
      recklessAttackAvailable: canDeclareRecklessAttack,
      recklessAttackArmed: recklessAttackArmed,
      onBrutalStrike: character.levelInClass('Barbarian') >= 9
          ? toggleBrutalStrike
          : null,
      brutalStrikeAvailable: canPrepareBrutalStrike,
      brutalStrike: brutalStrike,
      onRetaliation: hasRetaliation ? useRetaliation : null,
      retaliationAvailable: canRetaliate,
      onIntimidatingPresence: hasIntimidatingPresence
          ? useIntimidatingPresence
          : null,
      intimidatingPresenceAvailable: intimidatingPresenceAvailable,
      onBarbarianDefense:
          character.levelInClass('Barbarian') >= 1 && activeWildShape == null
          ? useBarbarianDefense
          : null,
      onPeerlessSkill: hasPeerlessSkill ? usePeerlessSkill : null,
      peerlessSkillAvailable: peerlessSkillAvailable,
      onBardicInspiration: character.levelInClass('Bard') >= 1
          ? grantBardicInspiration
          : null,
      bardicInspirationAvailable: bardicInspirationAvailable,
      onCountercharm: character.levelInClass('Bard') >= 7
          ? useCountercharm
          : null,
      cuttingWordsAvailable: character.resources.any(
        (resource) =>
            resource.id == bardicInspirationResourceId &&
            remainingUses(resource) > 0,
      ),
      onFleetStep:
          character.levelInClass('Monk') >= 11 &&
              character.subclasses['Monk'] == 'Warrior of the Open Hand'
          ? () => useMonkMovement(asFleetStep: true)
          : null,
      canUseFleetStep: canUseFleetStep,
      onSuperiorDefense: character.levelInClass('Monk') >= 18
          ? useSuperiorDefense
          : null,
      onMonkDefense:
          character.levelInClass('Monk') >= 1 && activeWildShape == null
          ? useMonkDefense
          : null,
      onStunningStrike: character.levelInClass('Monk') >= 5
          ? useStunningStrike
          : null,
      stunningStrikeUsedThisTurn: stunningStrikeUsedThisTurn,
      flurryAttacksRemaining: flurryAttacksRemaining,
      canStartFlurry: character.resources.any(
        (resource) =>
            resource.id == focusResourceId && remainingUses(resource) > 0,
      ),
      onFlurry: activeWildShape == null && character.levelInClass('Monk') >= 2
          ? useFlurry
          : null,
      onMonkMovement: character.levelInClass('Monk') >= 2
          ? useMonkMovement
          : null,
      onBonusUnarmedStrike:
          activeWildShape == null && character.martialArtsDieSides > 0
          ? () => useUnarmedStrike(asBonusAction: true)
          : null,
      ammunitionLabel: ammunitionLabel,
      onDamageRoll: rollDamage,
      onDeathSaveRoll: rollDeathSave,
      combatRound: combatRound,
      usedCombatActions: usedCombatActions,
      movementCard: TurnMovementCard(
        speed: recordedWalkingSpeed,
        dashSpeed: selfGaseous ? gaseousFlySpeed : null,
        movement: turnMovement,
        alternateSpeeds: alternateMovementSpeeds,
        actor: movementActorLabel,
        blockedBy: speedBlockingCondition,
        onEditSpent: editMovementSpent,
        onRecordFall: selfGaseous ? null : recordFall,
        standCost: !selfGaseous && movementActorConditions.contains('Prone')
            ? standUpMovementCost
            : null,
        onStand: canStandUp ? standUp : null,
        onRecordMovement:
            movementSegmentAllowances.values.any(
              (allowance) => allowance.remaining > 0,
            )
            ? recordMovementSegment
            : null,
        jumpActive: characterState.hasTimedCondition(jumpSpellCondition),
        onSpellJump: canUseSpellJump ? useSpellJump : null,
        treeStrideActive: treeStrideActive,
        onTreeStride: canUseTreeStride ? useTreeStride : null,
        waterWalkActive: characterState.hasTimedCondition(waterWalkCondition),
        onWaterWalkCrossing: canCrossWaterWalkSurface
            ? crossWaterWalkSurface
            : null,
        onEdit: speedBlockingCondition == null && !selfGaseous
            ? editTurnWalkingSpeed
            : null,
        onDash:
            speedBlockingCondition == null &&
                characterState.canConcentrate &&
                canUseNonMagicAction
            ? () => chooseCombatAction(preset: 'Dash')
            : null,
        onSpellDash: hasExpeditiousRetreat
            ? () => chooseCombatAction(
                preset: 'Dash',
                asBonusAction: true,
                retreatDash: true,
              )
            : null,
        spellDashAvailable:
            speedBlockingCondition == null &&
            characterState.canConcentrate &&
            !usedCombatActions.contains(CombatActionCost.bonusAction),
      ),
      actionSurge: actionSurge,
      onActionSurgeSpent: () {
        setState(() => actionSurge = ActionSurgeState.spent);
        publishSession();
      },
      onCombatActionChanged: setCombatActionUsed,
      onNextTurn: advanceCombatTurn,
      onReviewRageArmour: character.levelInClass('Barbarian') > 0
          ? reviewMovementArmour
          : null,
      onRageEnemySave: characterState.isRaging && !hasPersistentRage
          ? recordRageEnemySave
          : null,
      onExtendRage: characterState.isRaging && !hasPersistentRage
          ? extendRageWithBonusAction
          : null,
      onEndRage: characterState.isRaging
          ? () => updateCharacterState(characterState.endRage())
          : null,
      readiedAction: readiedAction,
      onChooseCombatAction: chooseCombatAction,
      onChooseHasteAction: characterState.hasSelfHasteFor(character)
          ? chooseHasteAction
          : null,
      onLightExtraAttack: lightExtraWeapons.isEmpty
          ? null
          : useLightExtraAttack,
      onTacticalMaster: tacticalMasterWeapons.isEmpty
          ? null
          : useTacticalMaster,
      onRecordStudiedMiss: canStudyAttacks && pendingStudiedAttack != null
          ? recordStudiedMiss
          : null,
      onChooseStudiedTarget: canStudyAttacks && studiedAttackTargets.isNotEmpty
          ? () => chooseAttackAdvantageTarget(studied: true)
          : null,
      armedStudiedAttackTarget: armedStudiedAttackTarget,
      hasteActionSpent: hasteActionSpent,
      sneakAttackUsedThisTurn: sneakAttackUsedThisTurn,
      savageAttackerUsedThisTurn: savageAttackerUsedThisTurn,
      tavernBrawlerPushUsedThisTurn: tavernBrawlerPushUsedThisTurn,
      onNewSneakAttackTurn: confirmNewSneakAttackTurn,
      onSteadyAim: character.levelInClass('Rogue') >= 3 ? useSteadyAim : null,
      onSelfRestoration:
          character.levelInClass('Monk') >= 10 && !selfRestorationUsedThisTurn
          ? useSelfRestoration
          : null,
      onFastHands: hasFastHands
          ? () => chooseCombatAction(asBonusAction: true, fastHands: true)
          : null,
      onCunningAction: character.levelInClass('Rogue') >= 2 || hasNimbleEscape
          ? () => chooseCombatAction(asBonusAction: true)
          : null,
      cunningActionLabel: character.levelInClass('Rogue') >= 2
          ? 'Cunning Action'
          : 'Nimble Escape',
      onBubbleDash: activeWildShape?.bubbleDash != null ? useBubbleDash : null,
      onBeastSwallow: activeWildShape?.swallow != null
          ? () => useBeastSwallow()
          : null,
      onBeastSwallowAcid: activeWildShape?.swallow != null
          ? () => useBeastSwallow(resolveAcid: true)
          : null,
      beastSwallowAvailable: canUseNonMagicAction && !hasSwallowedTarget,
      beastSwallowAcidAvailable: canResolveSwallowAcid,
      beastSwallowStatus: activeWildShape?.swallow != null
          ? swallowTrackingStatus
          : null,
      onClearBeastSwallow: hasSwallowedTarget ? clearSwallowedTarget : null,
      onTrackExistingSwallow:
          activeWildShape?.swallow != null && beastSwallowState == null
          ? trackExistingSwallowedTarget
          : null,
      onResolveFrogSwallow:
          activeWildShape?.swallow?.acidOnNextTurnOnly == true &&
              hasSwallowedTarget &&
              beastSwallowState?.acidResolved == true
          ? () => resolveFrogSwallowOutcome()
          : null,
      onBeastRampage: activeWildShape?.rampage == true ? useBeastRampage : null,
      beastRampageAvailable: canUseBeastRampage,
      beastRampageUsed: usedBeastDailyAbilities.contains(
        activeWildShape?.rampageKey,
      ),
      onBeastInkCloud: activeWildShape?.inkCloud != null
          ? useBeastInkCloud
          : null,
      beastInkCloudAvailable: canUseBeastInkCloud,
      beastInkCloudUsed: usedBeastDailyAbilities.contains(
        activeWildShape?.inkCloudKey,
      ),
      bubbleDashLabel:
          activeWildShape?.bubbleDash == BeastBubbleDash.actionFullSpeed
          ? 'Bubble Dash · Action'
          : 'Bubble Dash',
      bubbleDashAvailable:
          activeWildShape?.bubbleDash == BeastBubbleDash.actionFullSpeed
          ? canUseNonMagicAction
          : !usedCombatActions.contains(CombatActionCost.bonusAction),
      onBeastMultiattack: activeWildShape?.multiattack.isNotEmpty == true
          ? startBeastMultiattack
          : null,
      beastMultiattackAvailable:
          canUseNonMagicAction && pendingBeastMultiattack.isEmpty,
      beastMultiattackCount: pendingBeastMultiattack.values.fold(
        0,
        (a, b) => a + b,
      ),
      beastMultiattackDetails: pendingBeastMultiattack.isEmpty
          ? null
          : activeWildShape!.describeAttacks(pendingBeastMultiattack),
      onBeastSaveAction: activeWildShape?.saveAction != null
          ? useBeastSaveAction
          : null,
      beastSaveActionLabel: activeWildShape?.saveAction?.name,
      beastSaveActionAvailable:
          canUseNonMagicAction &&
          !expendedBeastAttacks.contains(beastSaveEffectKey),
      onBeastMultiattackSave:
          pendingBeastMultiattack.isNotEmpty &&
              activeWildShape?.saveAction?.replacesMultiattackAttackId != null
          ? () => useBeastSaveAction(replaceMultiattackAttack: true)
          : null,
      beastMultiattackSaveAvailable: canReplaceBeastMultiattackAttack,
      onTriggerReadiedAction: triggerReadiedAction,
      onTriggerReadiedTacticalAttack:
          hasTacticalMaster &&
              characterInCombat.weapons.any(
                (weapon) =>
                    weapon.actionKey == readiedEffect && weapon.mastery != null,
              )
          ? () => triggerReadiedAction(tactical: true)
          : null,
      combatInitiative: combatInitiative,
      onInitiativeRecorded: recordCombatInitiative,
      beforeInitiativeRecord: hasDarkOnesOwnLuck
          ? adjustInitiativeWithDarkLuck
          : null,
      rollD20: diceRoller.rollD20,
      onInitiativeRollStarted: () => setState(() {
        tacticalMindCheck = null;
        peerlessSkillRoll = null;
        darkLuckRoll = null;
        strokeOfLuckRoll = null;
        strokeOfLuckAttackKey = null;
      }),
      onTogglePinned: togglePinnedAction,
      onSavingThrowTap: handleSavingThrowTap,
      extraAttackBonusFor: sacredWeaponAttackBonus,
      onResourceSpend: spendResource,
      onResourceManage: adjustResource,
    );
  }

  Widget buildSpellbookMode() {
    return SpellbookModeView(
      character: characterForPhysicalChecks,
      characterState: characterState,
      onSpellTap: handleActionTap,
      onManageSpell: manageSpell,
      onAddFromLibrary: addSpellFromLibrary,
      onCreateCustom: createCustomSpell,
    );
  }

  Future<void> chooseTwoWeaponFighting() async {
    final options = character.twoWeaponFightingOptions;
    if (options.isEmpty || character.hasTwoWeaponFighting) return;
    final chosenClass = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Two-Weapon Fighting'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose the class granting this Fighting Style. The Light '
              'property’s extra attack keeps the weapon’s normal ability '
              'modifier to damage, including when you use Nick.',
            ),
          ),
          for (final name in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, name),
              child: Text(name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        chosenClass == null ||
        character.hasTwoWeaponFighting ||
        !character.twoWeaponFightingOptions.contains(chosenClass)) {
      return;
    }
    final updated = character.copyWith(twoWeaponFightingClass: chosenClass);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Fighting Style · Two-Weapon Fighting',
      detail: chosenClass,
    );
  }

  Future<void> chooseArcheryStyle() async {
    if (character.levelInClass('Ranger') < 2 ||
        character.druidicWarriorCantrips.isNotEmpty) {
      return;
    }
    if (character.hasRangerArchery) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Archery · Fighting Style active'),
          content: const Text(
            'Ranged weapon attack rolls gain +2 once. Base weapon '
            'numbers are unchanged; keep this bonus out of their editor values. '
            'Damage, Melee weapons and spell attacks are unchanged. Other '
            'Fighting Styles and style replacements remain manual.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    final selected = await showDialog<bool>(
      context: context,
      builder: (_) => const RangerArcheryDialog(),
    );
    if (!mounted ||
        selected != true ||
        character.levelInClass('Ranger') < 2 ||
        character.druidicWarriorCantrips.isNotEmpty) {
      return;
    }
    final updated = withBuiltInSpellGrants(
      chooseRangerArchery(character, confirmedBaseModifiers: true),
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    publishSession();
    recordSessionEvent(
      SessionEventType.condition,
      'Ranger Fighting Style · Archery',
      detail:
          'Confirmed base modifiers exclude Archery. +2 applies once to Ranged weapon attack rolls; no action or resource cost.',
    );
  }

  Future<void> chooseDruidicWarriorCantrips() async {
    if (character.levelInClass('Ranger') < 2 || character.rangerArchery) return;
    final names = await showDialog<Set<String>>(
      context: context,
      builder: (_) => WarriorCantripsDialog(
        style: 'Druidic Warrior',
        characterClass: 'Ranger',
        sourceClass: 'Druid',
        castingAbility: 'Wisdom',
        options: druidicWarriorOptions,
        current: character.druidicWarriorCantrips,
        existing: hasDruidicWarrior(character),
        replacementsRemaining:
            characterState.druidicWarriorReplacementsRemaining,
      ),
    );
    if (!mounted ||
        names == null ||
        character.levelInClass('Ranger') < 2 ||
        character.rangerArchery) {
      return;
    }
    final replacing =
        hasDruidicWarrior(character) &&
        !setEquals(names, character.druidicWarriorCantrips);
    final chosen = chooseDruidicWarrior(
      character,
      names,
      confirmedStyle: true,
      replacementAvailable: characterState.druidicWarriorReplacementAvailable,
    );
    final expected = names.map(druidicWarriorSpellId).toSet();
    final removed = character.spells
        .where(
          (s) =>
              s.id.startsWith(druidicWarriorSpellPrefix) &&
              !expected.contains(s.id),
        )
        .toList();
    final pins = {...characterState.pinnedActionKeys}
      ..removeAll(removed.map((s) => s.actionKey));
    pins.addAll(names.map((n) => druidicWarriorSpell(n).actionKey));
    final updated = withBuiltInSpellGrants(
      chosen.copyWith(initiallyPinnedActionKeys: pins),
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    updateCharacterState(
      characterState.copyWith(
        druidicWarriorReplacementsRemaining:
            characterState.druidicWarriorReplacementsRemaining -
            (replacing ? 1 : 0),
        pinnedActionKeys: pins,
        clearConcentration: removed.any(
          (s) => s.id == characterState.concentrationSpellId,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Druidic Warrior cantrips saved',
      detail: names.join(', '),
    );
  }

  Future<void> chooseBlessedWarriorCantrips() async {
    if (character.levelInClass('Paladin') < 2) return;
    final startingCharacter = character;
    final names = await showDialog<Set<String>>(
      context: context,
      builder: (_) => WarriorCantripsDialog(
        style: 'Blessed Warrior',
        characterClass: 'Paladin',
        sourceClass: 'Cleric',
        castingAbility: 'Charisma',
        options: blessedWarriorOptions,
        current: character.blessedWarriorCantrips,
        existing: hasBlessedWarrior(character),
        replacementsRemaining: blessedWarriorReplacements(character),
      ),
    );
    if (!mounted || names == null || !identical(character, startingCharacter)) {
      return;
    }
    final chosen = chooseBlessedWarrior(character, names);
    if (identical(chosen, character)) return;
    final grants = chosen.spells.where(
      (spell) => spell.id.startsWith(blessedWarriorSpellPrefix),
    );
    final kept = grants.map((spell) => spell.id).toSet();
    final removed = character.spells.where(
      (spell) =>
          spell.id.startsWith(blessedWarriorSpellPrefix) &&
          !kept.contains(spell.id),
    );
    final pins = {...characterState.pinnedActionKeys}
      ..removeAll(removed.map((spell) => spell.actionKey))
      ..addAll(grants.map((spell) => spell.actionKey));
    final updated = chosen.copyWith(initiallyPinnedActionKeys: pins);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    updateCharacterState(
      characterState.copyWith(
        pinnedActionKeys: pins,
        clearConcentration: removed.any(
          (spell) => spell.id == characterState.concentrationSpellId,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Blessed Warrior cantrips saved',
      detail: names.join(', '),
    );
  }

  Future<void> chooseHunterDefense() async {
    if (!character.hasDefensiveTactics) return;
    final allowed =
        character.hunterDefense == null ||
        characterState.hunterDefenseChoiceAvailable;
    final option = await showDialog<HunterDefense>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Defensive Tactics'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose one initial option, or replace it after a completed Short or Long Rest. Review any manually recorded defensive feature on an older character. Opportunity Attack eligibility, attackers and enemy roll modes are resolved at the table.',
            ),
          ),
          for (final option in HunterDefense.values)
            SimpleDialogOption(
              onPressed: allowed ? () => Navigator.pop(context, option) : null,
              child: Text(option.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        option == null ||
        !character.hasDefensiveTactics ||
        !(character.hunterDefense == null ||
            characterState.hunterDefenseChoiceAvailable)) {
      return;
    }
    setState(
      () => character = withBuiltInSpellGrants(
        character.copyWith(hunterDefense: option),
      ),
    );
    widget.onCharacterChanged(character);
    updateCharacterState(
      characterState.endHunterMultiattackDefense().copyWith(
        hunterDefenseChoiceAvailable: false,
      ),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Defensive Tactics chosen',
      detail: option.label,
    );
  }

  Future<void> recordHunterIncomingHit() async {
    bool eligible() =>
        character.hasDefensiveTactics &&
        character.hunterDefense == HunterDefense.multiattackDefense &&
        currentMode == CharacterMode.combat;
    if (!eligible()) return;
    var target = '';
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Multiattack Defense · Record hit'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Confirm this creature hit you with an attack roll on the current creature’s turn. It need not deal damage. Its other attack rolls against you on this same turn have Disadvantage. Record a reminder without spending an Action, Reaction, resource or die. Confirm the attacker and roll mode at the table; clear it when this turn ends.',
              ),
              TextField(
                key: const ValueKey('hunter-multiattack-target'),
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Creature that hit you',
                ),
                onChanged: (v) => update(() => target = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: target.trim().isEmpty
                  ? null
                  : () => Navigator.pop(context, target.trim()),
              child: const Text('Attack hit · Record creature'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null || !eligible()) return;
    updateCharacterState(characterState.recordHunterDefenseTarget(selected));
    recordSessionEvent(
      SessionEventType.condition,
      'Multiattack Defense',
      detail:
          '$selected: other attacks against you have Disadvantage until this turn ends. No action or resource spent.',
    );
  }

  Future<void> chooseHunterPrey() async {
    if (!character.hasHunterSubclass) return;
    final allowed =
        character.hunterPrey == null ||
        characterState.hunterPreyChoiceAvailable;
    final option = await showDialog<HunterPrey>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Hunter’s Prey'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose an initial option or replace it after a completed Short or Long Rest. On an older save, review existing manual Hunter features before choosing. Colossus Slayer confirms an injured-target hit. Horde Breaker confirms an eligible second target after a tracked own-turn weapon attack.',
            ),
          ),
          for (final option in HunterPrey.values)
            SimpleDialogOption(
              onPressed: allowed ? () => Navigator.pop(context, option) : null,
              child: Text(option.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        option == null ||
        !character.hasHunterSubclass ||
        !(character.hunterPrey == null ||
            characterState.hunterPreyChoiceAvailable)) {
      return;
    }
    setState(
      () => character = withBuiltInSpellGrants(
        character.copyWith(hunterPrey: option),
      ),
    );
    widget.onCharacterChanged(character);
    updateCharacterState(
      characterState.copyWith(hunterPreyChoiceAvailable: false),
    );
    recordSessionEvent(
      SessionEventType.condition,
      'Hunter’s Prey chosen',
      detail: option.label,
    );
  }

  Future<void> chooseRangerTraining() async {
    final milestone = pendingRangerTraining(character);
    if (milestone == null) return;
    final choices = await showDialog<(Set<String>, Set<String>)>(
      context: context,
      builder: (_) =>
          RangerTrainingDialog(character: character, milestone: milestone),
    );
    if (!mounted ||
        choices == null ||
        pendingRangerTraining(character) != milestone) {
      return;
    }
    final updated = applyRangerTraining(
      character,
      milestone,
      choices.$1,
      choices.$2,
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Ranger training chosen',
      detail: 'Ranger $milestone · Expertise and language choices saved.',
    );
  }

  int? get pendingBardExpertise {
    for (final milestone in [2, 9]) {
      if (character.levelInClass('Bard') >= milestone &&
          !character.features.any(
            (feature) =>
                feature.id == 'whetstone:class:bard-expertise:$milestone',
          )) {
        return milestone;
      }
    }
    return null;
  }

  Future<void> chooseRogueLanguage() async {
    if (!pendingRogueLanguage(character)) return;
    final options = rogueLanguageOptions
        .where((language) => !character.knownLanguages.contains(language))
        .toList();
    final language = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Thieves’ Cant · Choose a language'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose one additional language. Thieves’ Cant is already known from your Rogue class. On an older save, review any previously applied manual language grant before choosing again.',
            ),
          ),
          if (options.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No new language is available in this catalog. Your grant remains unused.',
              ),
            ),
          for (final option in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Text(option),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        language == null ||
        !pendingRogueLanguage(character) ||
        !rogueLanguageOptions.contains(language) ||
        character.knownLanguages.contains(language)) {
      return;
    }
    final updated = applyRogueLanguage(character, language);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Rogue language chosen',
      detail: language,
    );
  }

  int? get pendingRogueExpertise {
    for (final milestone in [1, 6]) {
      if (character.levelInClass('Rogue') >= milestone &&
          !character.features.any(
            (feature) =>
                feature.id == 'whetstone:class:rogue-expertise:$milestone',
          )) {
        return milestone;
      }
    }
    return null;
  }

  bool get pendingLoreProficiencies =>
      character.levelInClass('Bard') >= 3 &&
      character.subclasses['Bard'] == 'College of Lore' &&
      !character.features.any(
        (feature) => feature.id == 'whetstone:class:lore-proficiencies',
      );

  Future<void> chooseClassExpertise({
    bool loreBonus = false,
    bool rogue = false,
  }) async {
    final milestone = loreBonus
        ? (pendingLoreProficiencies ? 3 : null)
        : rogue
        ? pendingRogueExpertise
        : pendingBardExpertise;
    if (milestone == null) return;
    final className = rogue ? 'Rogue' : 'Bard';
    final count = loreBonus ? 3 : 2;
    final eligible = loreBonus
        ? SkillProficiency.none
        : SkillProficiency.proficient;
    final granted = loreBonus
        ? SkillProficiency.proficient
        : SkillProficiency.expertise;
    final title = loreBonus
        ? 'Lore Bard · Bonus Proficiencies'
        : '$className Expertise · Level $milestone';
    final confirm = loreBonus
        ? 'Confirm three proficiencies'
        : 'Confirm two Expertise skills';
    final skills = standardSkills
        .where((skill) => character.proficiencyFor(skill) == eligible)
        .toList();
    final selected = <String>{};
    final choices = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                loreBonus
                    ? 'Choose three skills in which you have no proficiency. Existing proficiency and Expertise are preserved. If an older save already includes this grant, review its proficiencies before making another choice.'
                    : 'Choose two skills in which you already have proficiency. Existing Expertise does not stack. If an older save already includes this grant, review its proficiencies before making another choice.',
              ),
              if (skills.length < count)
                Text(
                  loreBonus
                      ? 'Three eligible untrained skills are required. Review your skill proficiencies first.'
                      : 'Two eligible proficient skills are required. Review your skill proficiencies first.',
                ),
              for (final skill in skills)
                CheckboxListTile(
                  title: Text(skill.name),
                  value: selected.contains(skill.id),
                  onChanged:
                      !selected.contains(skill.id) && selected.length == count
                      ? null
                      : (value) => update(() {
                          if (value == true) {
                            selected.add(skill.id);
                          } else {
                            selected.remove(skill.id);
                          }
                        }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected.length == count
                  ? () => Navigator.pop(context, {...selected})
                  : null,
              child: Text(confirm),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        choices == null ||
        choices.length != count ||
        (loreBonus
            ? !pendingLoreProficiencies
            : (rogue ? pendingRogueExpertise : pendingBardExpertise) !=
                  milestone) ||
        !choices.every(
          (id) =>
              character.proficiencyFor(
                standardSkills.singleWhere((skill) => skill.id == id),
              ) ==
              eligible,
        )) {
      return;
    }
    final names = standardSkills
        .where((skill) => choices.contains(skill.id))
        .map((skill) => skill.name)
        .join(', ');
    final updated = character.copyWith(
      skillProficiencies: {
        ...character.skillProficiencies,
        for (final id in choices) id: granted,
      },
      features: [
        ...character.features,
        Feature(
          id: loreBonus
              ? 'whetstone:class:lore-proficiencies'
              : 'whetstone:class:${className.toLowerCase()}-expertise:$milestone',
          name: title,
          summary:
              '${loreBonus ? 'Proficiency' : 'Expertise'} applied to $names. The skill proficiencies have already been updated.',
        ),
      ],
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      loreBonus
          ? 'Lore Bard proficiencies chosen'
          : '$className Expertise chosen',
      detail: 'Level $milestone · $names',
    );
  }

  bool get pendingPrimalKnowledge =>
      character.levelInClass('Barbarian') >= 3 &&
      !character.features.any(
        (feature) => feature.id == 'whetstone:class:primal-knowledge-skill',
      );

  Future<void> choosePrimalKnowledgeSkill() async {
    if (!pendingPrimalKnowledge) return;
    final skills = standardSkills
        .where(
          (skill) =>
              BuiltInClass.barbarian.allowsSkill(skill.id) &&
              character.proficiencyFor(skill) == SkillProficiency.none,
        )
        .toList();
    final selected = await showDialog<Skill>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Primal Knowledge · Choose proficiency'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose one new skill proficiency from the Barbarian list. Existing proficiency and Expertise are preserved. If an older save already includes this grant, review its proficiencies before making another choice.',
            ),
          ),
          if (skills.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No eligible untrained skills remain. Review your proficiencies first.',
              ),
            ),
          for (final skill in skills)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, skill),
              child: Text(skill.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        selected == null ||
        !pendingPrimalKnowledge ||
        !BuiltInClass.barbarian.allowsSkill(selected.id) ||
        character.proficiencyFor(selected) != SkillProficiency.none) {
      return;
    }
    final updated = character.copyWith(
      skillProficiencies: {
        ...character.skillProficiencies,
        selected.id: SkillProficiency.proficient,
      },
      features: [
        ...character.features,
        Feature(
          id: 'whetstone:class:primal-knowledge-skill',
          name: 'Primal Knowledge · Skill proficiency',
          summary:
              '${selected.name} proficiency has already been applied. While raging, Primal Knowledge also allows Strength checks with Acrobatics, Intimidation, Perception, Stealth and Survival.',
        ),
      ],
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Primal Knowledge proficiency chosen',
      detail: selected.name,
    );
  }

  Future<void> chooseScholar() async {
    bool canChoose() =>
        mounted &&
        character.levelInClass('Wizard') >= 2 &&
        !character.features.any(
          (feature) =>
              feature.id == 'whetstone:class:scholar' ||
              feature.name.trim().toLowerCase() == 'scholar',
        );
    if (!canChoose()) return;
    const eligibleIds = {
      'arcana',
      'history',
      'investigation',
      'medicine',
      'nature',
      'religion',
    };
    final skills = standardSkills
        .where(
          (skill) =>
              eligibleIds.contains(skill.id) &&
              character.proficiencyFor(skill) == SkillProficiency.proficient,
        )
        .toList();
    final selected = await showDialog<Skill>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Scholar · Choose Expertise'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choose one listed skill in which you already have proficiency. Scholar grants Expertise; it does not grant a new skill proficiency.',
            ),
          ),
          if (skills.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No eligible proficient skill without Expertise. Review your skill proficiencies before choosing.',
              ),
            ),
          for (final skill in skills)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, skill),
              child: Text('Expertise · ${skill.name}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selected == null ||
        !canChoose() ||
        character.proficiencyFor(selected) != SkillProficiency.proficient) {
      return;
    }
    final updated = character.copyWith(
      skillProficiencies: {
        ...character.skillProficiencies,
        selected.id: SkillProficiency.expertise,
      },
      features: [
        ...character.features,
        Feature(
          id: 'whetstone:class:scholar',
          name: 'Scholar',
          summary:
              'Expertise in ${selected.name}. The skill proficiency has already been updated.',
        ),
      ],
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Scholar chosen',
      detail: 'Expertise in ${selected.name}.',
    );
  }

  Future<void> chooseMetamagic() async {
    final capacity = Metamagic.capacity(character.levelInClass('Sorcerer'));
    if (capacity == 0) return;
    final chosen = {...character.metamagicOptions};
    final result = await showDialog<Set<Metamagic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('Known Metamagic'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Choose up to $capacity options. Recovery corrections are allowed here; confirm level-up replacements at the table.',
                  ),
                  for (final option in Metamagic.values)
                    CheckboxListTile(
                      key: ValueKey('metamagic-${option.name}'),
                      title: Text(option.label),
                      subtitle: Text(
                        '${option.pointCost} Sorcery Points · ${option.usageHint}',
                      ),
                      value: chosen.contains(option),
                      onChanged:
                          chosen.contains(option) || chosen.length < capacity
                          ? (value) => updateDialog(() {
                              if (value == true) {
                                chosen.add(option);
                              } else {
                                chosen.remove(option);
                              }
                            })
                          : null,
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
              onPressed: chosen.length <= capacity
                  ? () => Navigator.pop(context, chosen)
                  : null,
              child: const Text('Save Metamagic'),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        result == null ||
        result.length >
            Metamagic.capacity(character.levelInClass('Sorcerer'))) {
      return;
    }
    setState(() => character = character.copyWith(metamagicOptions: result));
    widget.onCharacterChanged(character);
    publishSession();
  }

  bool get pendingElementalFury =>
      character.levelInClass('Druid') >= 7 && character.elementalFury == null;

  Future<void> chooseElementalFury() async {
    if (!pendingElementalFury) return;
    final choice = await showDialog<ElementalFury>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose Elemental Fury'),
        children: [
          for (final option in ElementalFury.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(switch (option) {
                      ElementalFury.potentSpellcasting =>
                        'Add Wisdom to Druid cantrip damage.',
                      ElementalFury.primalStrike =>
                        'Add elemental damage to an eligible weapon or Beast hit once per turn.',
                    }),
                  ],
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || !pendingElementalFury) return;
    final updated = character.copyWith(elementalFury: choice);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Elemental Fury chosen',
      detail: choice.label,
    );
  }

  bool get pendingBlessedStrikes =>
      character.levelInClass('Cleric') >= 7 && character.blessedStrikes == null;

  Future<void> chooseBlessedStrikes() async {
    if (!pendingBlessedStrikes) return;
    final choice = await showDialog<BlessedStrikes>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose Blessed Strikes'),
        children: [
          for (final option in BlessedStrikes.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(option.guidance),
                  ],
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || !pendingBlessedStrikes) return;
    final updated = character.copyWith(blessedStrikes: choice);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    recordSessionEvent(
      SessionEventType.condition,
      'Blessed Strikes chosen',
      detail: choice.label,
    );
  }

  Future<void> reviewMovementArmour() async {
    final hasMovementFeature = character.hasRoving || character.hasFastMovement;
    final hasRage = character.levelInClass('Barbarian') > 0;
    final feature = hasMovementFeature
        ? character.movementArmourFeature
        : 'Rage';
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$feature · Armor'),
        content: Text(
          'Confirm which armor you are wearing. '
          '${hasMovementFeature ? '$feature increases Speed while you wear no Heavy armor. ' : ''}'
          '${hasRage ? 'Wearing Heavy armor prevents Rage and ends an active Rage.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Heavy armor'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('No Heavy armor'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !(hasMovementFeature || hasRage) ||
        (choice == character.rovingWithoutHeavyArmour &&
            character.heavyArmourConfirmed == !choice &&
            (choice || !character.monkUnarmoredConfirmed))) {
      return;
    }
    final updated = character.copyWith(
      rovingWithoutHeavyArmour: choice,
      heavyArmourConfirmed: !choice,
      monkUnarmoredConfirmed: choice && character.monkUnarmoredConfirmed,
    );
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
    if (!choice && characterState.isRaging) {
      updateCharacterState(characterState.endRage());
    }
    recordSessionEvent(
      SessionEventType.condition,
      '$feature armor reviewed',
      detail: choice ? 'No Heavy armor' : 'Heavy armor',
    );
  }

  Future<void> editBiography() async {
    final draft = {...character.biography.values};
    final result = await showDialog<CharacterBiography>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Biography'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in BiographyField.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  key: ValueKey('biography-${field.name}'),
                  initialValue: draft[field] ?? '',
                  decoration: InputDecoration(labelText: field.label),
                  textCapitalization: field.multiline
                      ? TextCapitalization.sentences
                      : TextCapitalization.none,
                  minLines: field.multiline ? 2 : 1,
                  maxLines: field.multiline ? 5 : 1,
                  onChanged: (value) {
                    final text = value.trim();
                    if (text.isEmpty) {
                      draft.remove(field);
                    } else {
                      draft[field] = text;
                    }
                  },
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              CharacterBiography(Map.unmodifiable(draft)),
            ),
            child: const Text('Save Biography'),
          ),
        ],
      ),
    );
    if (!mounted ||
        result == null ||
        mapEquals(result.values, character.biography.values)) {
      return;
    }
    final updated = character.copyWith(biography: result);
    setState(() => character = updated);
    widget.onCharacterChanged(updated);
  }

  Widget buildProfileMode() {
    return ProfileModeView(
      character: character,
      characterState: characterState,
      onEditWalkingSpeed: editBaseWalkingSpeed,
      onEditBiography: editBiography,
      giftOfTheDepthsSwimSpeed: activeWildShape == null && hasGiftOfTheDepths
          ? movementReferenceSpeed
          : null,
      onTwoWeaponFighting: character.twoWeaponFightingOptions.isEmpty
          ? null
          : chooseTwoWeaponFighting,
      onBlessedWarrior:
          character.levelInClass('Paladin') >= 2 &&
              !(character.hasTwoWeaponFighting &&
                  character.twoWeaponFightingClass == 'Paladin')
          ? chooseBlessedWarriorCantrips
          : null,
      onHunterPrey: character.hasHunterSubclass ? chooseHunterPrey : null,
      onHunterDefense: character.hasDefensiveTactics
          ? chooseHunterDefense
          : null,
      onDruidicWarrior:
          character.levelInClass('Ranger') >= 2 &&
              !character.rangerArchery &&
              !(character.hasTwoWeaponFighting &&
                  character.twoWeaponFightingClass == 'Ranger')
          ? chooseDruidicWarriorCantrips
          : null,
      onRangerArchery:
          character.levelInClass('Ranger') >= 2 &&
              character.druidicWarriorCantrips.isEmpty &&
              !(character.hasTwoWeaponFighting &&
                  character.twoWeaponFightingClass == 'Ranger')
          ? chooseArcheryStyle
          : null,
      onWeaponMastery: hasOpenWeaponMastery ? chooseStartingMastery : null,
      onElementalFury: pendingElementalFury ? chooseElementalFury : null,
      onBlessedStrikes: pendingBlessedStrikes ? chooseBlessedStrikes : null,
      onWizardMastery: canChooseWizardMastery ? chooseWizardMastery : null,
      onWizardSignature: canChooseWizardSignature
          ? chooseWizardSignature
          : null,
      onMysticArcanum: pendingMysticArcanumTier == null
          ? null
          : chooseMysticArcanum,
      onWarlockInvocation: availableWarlockInvocations(character).isEmpty
          ? null
          : chooseWarlockInvocation,
      onReplaceWarlockInvocation:
          warlockInvocationReplacements(character) > 0 &&
              warlockInvocationAlternatives(character).isNotEmpty
          ? changeWarlockInvocation
          : null,
      onEpicBoon: availableEpicBoons(character).isEmpty ? null : chooseEpicBoon,
      onBoonOfFate: canUseBoonOfFate ? useBoonOfFate : null,
      onStrokeOfLuck: canUseStrokeOfLuck ? useStrokeOfLuck : null,
      onMovementArmour:
          character.hasRoving ||
              character.hasFastMovement ||
              character.levelInClass('Barbarian') > 0
          ? reviewMovementArmour
          : null,
      onRangerTraining: pendingRangerTraining(character) == null
          ? null
          : chooseRangerTraining,
      onMetamagic: Metamagic.capacity(character.levelInClass('Sorcerer')) > 0
          ? chooseMetamagic
          : null,
      onFeatureTap: handleActionTap,
      onManageFeature: manageFeature,
      onAddFeature: addFeature,
      onPrimalKnowledge: pendingPrimalKnowledge
          ? choosePrimalKnowledgeSkill
          : null,
      onLoreProficiencies: pendingLoreProficiencies
          ? () => chooseClassExpertise(loreBonus: true)
          : null,
      onBardExpertise: pendingBardExpertise == null
          ? null
          : chooseClassExpertise,
      onRogueExpertise: pendingRogueExpertise == null
          ? null
          : () => chooseClassExpertise(rogue: true),
      onRogueLanguage: pendingRogueLanguage(character)
          ? chooseRogueLanguage
          : null,
      onScholar:
          character.levelInClass('Wizard') >= 2 &&
              !character.features.any(
                (feature) =>
                    feature.id == 'whetstone:class:scholar' ||
                    feature.name.trim().toLowerCase() == 'scholar',
              )
          ? chooseScholar
          : null,
      onAdvanceCharacter: advanceCharacter,
      onAbilityLongPress: handleAbilityLongPress,
      onExitCharacter: requestExitCharacter,
    );
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  List<Widget> fitToolbar(List<Widget> actions) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 600 || actions.isEmpty) return actions;
    return [
      SizedBox(
        width: width * 0.6,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(mainAxisSize: MainAxisSize.min, children: actions),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: allowExit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          requestExitCharacter();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,

          title: Text(switch (currentMode) {
            CharacterMode.exploration => character.name,
            CharacterMode.combat => 'Combat',
            CharacterMode.spellbook => 'Spellbook',
            CharacterMode.profile => 'Profile',
          }),

          actions: fitToolbar([
            if (currentMode == CharacterMode.combat && vexTargets.isNotEmpty)
              IconButton(
                tooltip: armedVexTarget == null
                    ? 'Vex · Confirm next attack target'
                    : 'Vex · Next attack: $armedVexTarget · Tap to clear',
                icon: Icon(
                  armedVexTarget == null ? Icons.adjust : Icons.track_changes,
                ),
                onPressed: chooseAttackAdvantageTarget,
              ),
            if (eligiblePreciseHunterTarget != null)
              IconButton(
                key: const ValueKey('precise-hunter'),
                tooltip: preciseHunterArmed
                    ? 'Precise Hunter · Next attack: $pendingPreciseHunterTarget · Tap to clear'
                    : 'Precise Hunter · Confirm next attack target',
                icon: Icon(
                  preciseHunterArmed ? Icons.gps_fixed : Icons.gps_not_fixed,
                ),
                onPressed: confirmPreciseHunter,
              ),
            if (character.hasDefensiveTactics &&
                character.hunterDefense == HunterDefense.multiattackDefense &&
                currentMode == CharacterMode.combat)
              IconButton(
                key: const ValueKey('hunter-multiattack-defense'),
                tooltip: 'Multiattack Defense · Record incoming hit',
                icon: const Icon(Icons.shield_outlined),
                onPressed: recordHunterIncomingHit,
              ),
            if (character.hasHunterSubclass &&
                (colossusSlayerUsedThisTurn ||
                    superiorHunterPreyUsedThisTurn ||
                    characterState.hunterSuperiorDefenseMarkers.isNotEmpty ||
                    characterState.hunterDefenseMarkers.isNotEmpty))
              IconButton(
                key: const ValueKey('hunter-another-turn'),
                tooltip: 'Hunter · Another creature’s turn',
                icon: const Icon(Icons.update),
                onPressed: confirmNewSneakAttackTurn,
              ),
            if (character.hasHunterSubclass &&
                character.levelInClass('Ranger') >= 15)
              IconButton(
                key: const ValueKey('superior-hunter-defense'),
                tooltip: 'Superior Hunter’s Defense',
                icon: const Icon(Icons.shield_outlined),
                onPressed:
                    canUseSuperiorHunterDefense ||
                        characterState.hunterSuperiorDefenseMarkers.isNotEmpty
                    ? useSuperiorHunterDefense
                    : null,
              ),
            if (character.levelInClass('Ranger') >= 14)
              IconButton(
                key: const ValueKey('natures-veil'),
                tooltip: 'Nature’s Veil',
                onPressed: useNaturesVeil,
                icon: Icon(
                  characterState.activeConditions.contains(naturesVeilCondition)
                      ? Icons.visibility_off
                      : Icons.visibility_off_outlined,
                ),
              ),
            if (hasDivineStrike)
              IconButton(
                tooltip: 'Divine Strike',
                icon: const Icon(Icons.auto_awesome),
                onPressed: canUseDivineStrike ? useDivineStrike : null,
              ),
            if (character.levelInClass('Druid') < 2 &&
                characterState.hasTimedCondition(freedomOfMovementCondition) &&
                characterState.activeConditions.any(
                  const {'Grappled', 'Restrained'}.contains,
                ))
              IconButton(
                tooltip: 'Escape nonmagical restraints',
                onPressed: escapeWithFreedomOfMovement,
                icon: const Icon(Icons.link_off),
              ),
            if (character.levelInClass('Druid') >= 2)
              PopupMenuButton<String>(
                tooltip: 'Druid features',
                icon: const Icon(Icons.eco_outlined),
                onSelected: (choice) {
                  switch (choice) {
                    case 'companion':
                      summonWildCompanion();
                    case 'dismiss':
                      updateCharacterState(
                        characterState.copyWith(clearWildCompanion: true),
                      );
                    case 'lands-aid':
                      useLandsAid();
                    case 'land':
                      chooseDruidLand();
                    case 'sanctuary':
                      useNaturesSanctuary();
                    case 'move-sanctuary':
                      moveNaturesSanctuary();
                    case 'shape-pool':
                      if (wildShapePool case final pool?) adjustResource(pool);
                    case 'known-forms':
                      manageKnownWildShapeForms();
                    case 'shape-form':
                      showWildShapeForm();
                    case 'shape-time':
                      advanceWildShapeTime();
                    case 'freedom-escape':
                      escapeWithFreedomOfMovement();
                    case 'nature-magician':
                      useNatureMagician();
                    case 'primal-strike':
                      usePrimalStrike();
                  }
                },
                itemBuilder: (context) => [
                  if (characterState.activeConditions.contains(
                        freedomOfMovementCondition,
                      ) &&
                      characterState.activeConditions.any(
                        const {'Grappled', 'Restrained'}.contains,
                      ))
                    const PopupMenuItem(
                      value: 'freedom-escape',
                      child: Text('Escape nonmagical restraints'),
                    ),
                  if (characterState.activeConditions.contains(
                    naturesSanctuaryCondition,
                  ))
                    PopupMenuItem(
                      value: 'move-sanctuary',
                      enabled: canMoveNaturesSanctuary,
                      child: const Text('Move Nature’s Sanctuary'),
                    ),
                  const PopupMenuItem(
                    value: 'companion',
                    child: Text('Wild Companion'),
                  ),
                  if (characterState.wildCompanion case final familiar?)
                    PopupMenuItem(
                      value: 'dismiss',
                      child: Text('Dismiss $familiar'),
                    ),
                  if (landDruidLevel >= 3)
                    const PopupMenuItem(
                      value: 'lands-aid',
                      child: Text('Land’s Aid'),
                    ),
                  if (landDruidLevel >= 3 && characterState.druidLand == null)
                    const PopupMenuItem(
                      value: 'land',
                      child: Text('Choose terrain'),
                    ),
                  if (landDruidLevel >= 14 && characterState.druidLand != null)
                    const PopupMenuItem(
                      value: 'sanctuary',
                      child: Text('Nature’s Sanctuary'),
                    ),
                  if (wildShapePool != null)
                    const PopupMenuItem(
                      value: 'shape-pool',
                      child: Text('Manage Wild Shape'),
                    ),
                  const PopupMenuItem(
                    value: 'known-forms',
                    child: Text('Manage known forms'),
                  ),
                  if (characterState.wildShapeForm != null)
                    const PopupMenuItem(
                      value: 'shape-form',
                      child: Text('View Wild Shape form'),
                    ),
                  if (characterState.wildShapeForm != null)
                    PopupMenuItem(
                      value: 'shape-time',
                      child: Text(
                        characterState.wildShapeTurnsRemaining == null
                            ? 'Set remaining Wild Shape time'
                            : 'Advance Wild Shape time',
                      ),
                    ),
                  if (canUseNatureMagician)
                    const PopupMenuItem(
                      value: 'nature-magician',
                      child: Text('Nature Magician'),
                    ),
                  if (canUsePrimalStrike)
                    const PopupMenuItem(
                      value: 'primal-strike',
                      child: Text('Primal Strike'),
                    ),
                ],
              ),
            if (characterState.wildShapeForm case final form?)
              IconButton(
                tooltip: 'Wild Shape: $form · Revert',
                icon: const Icon(Icons.pets),
                onPressed: revertWildShape,
              )
            else if (character.resources
                    .where((resource) => resource.id == wildShapeResourceId)
                    .firstOrNull
                case final wildShape?)
              IconButton(
                tooltip: 'Wild Shape',
                icon: const Icon(Icons.pets_outlined),
                onPressed: () => spendResource(wildShape),
              ),
            if (activeConcentrationSpell case final spell?)
              IconButton(
                tooltip: 'Concentration: ${spell.name}',
                icon: const Icon(Icons.center_focus_strong),
                onPressed: () => showConcentration(spell),
              ),
            if (character.origin?.speciesId == 'goliath' &&
                resourceWithId('${originGrantPrefix}giant-ancestry') != null)
              IconButton(
                key: const ValueKey('giant-ancestry'),
                tooltip: 'Giant Ancestry',
                icon: const Icon(Icons.landscape),
                onPressed: useGiantAncestry,
              ),
            if (character.origin?.speciesId == 'dragonborn' &&
                resourceWithId('${originGrantPrefix}breath') != null)
              IconButton(
                key: const ValueKey('dragonborn-breath'),
                tooltip: 'Breath Weapon',
                icon: const Icon(Icons.air),
                onPressed: useDragonbornBreath,
              ),
            for (final trait in originTimedTraits.where(
              (t) => t.availableTo(character),
            ))
              IconButton(
                key: ValueKey('origin-trait-${trait.resource}'),
                tooltip: trait.condition,
                icon: Icon(
                  trait.species == 'dwarf'
                      ? Icons.terrain
                      : trait.species == 'goliath'
                      ? Icons.height
                      : Icons.flight,
                ),
                onPressed: () => useOriginTimedTrait(trait),
              ),
            if (character.origin?.speciesId == 'orc' &&
                resourceWithId('${originGrantPrefix}adrenaline') != null)
              IconButton(
                key: const ValueKey('adrenaline-rush'),
                tooltip: 'Adrenaline Rush',
                icon: const Icon(Icons.directions_run),
                onPressed: () => useAdrenalineRush(
                  resourceWithId('${originGrantPrefix}adrenaline')!,
                ),
              ),
            if (character.origin?.hasFeat('lucky') == true && luckPool != null)
              IconButton(
                key: const ValueKey('lucky-menu'),
                tooltip: luckyAdvantageArmed
                    ? 'Lucky · Next D20 armed'
                    : 'Lucky',
                icon: Icon(
                  luckyAdvantageArmed
                      ? Icons.auto_awesome
                      : Icons.auto_awesome_outlined,
                ),
                onPressed: showLucky,
              ),
            PopupMenuButton<D20Mode>(
              tooltip: 'Next d20 roll: ${nextRollMode.label}',
              icon: Icon(
                nextRollMode == D20Mode.normal
                    ? Icons.casino_outlined
                    : Icons.casino,
              ),
              initialValue: nextRollMode,
              onSelected: (mode) => setState(() => nextRollMode = mode),
              itemBuilder: (context) => [
                for (final mode in D20Mode.values)
                  PopupMenuItem(value: mode, child: Text(mode.label)),
              ],
            ),
            IconButton(
              key: const ValueKey('open-session-timeline'),
              tooltip: 'Session Timeline',
              onPressed: openSessionTimeline,
              icon: const Icon(Icons.history),
            ),
            if (currentMode == CharacterMode.combat)
              TextButton(onPressed: endCombat, child: const Text('End Combat')),
          ]),
        ),

        body: Stack(
          children: [
            Positioned.fill(
              child: switch (currentMode) {
                CharacterMode.exploration => buildExplorationMode(),
                CharacterMode.combat => buildCombatMode(),
                CharacterMode.spellbook => buildSpellbookMode(),
                CharacterMode.profile => buildProfileMode(),
              },
            ),
            Positioned(
              top: 8,
              right: 8,
              child: RollNoticeStack(notices: rollNotices),
            ),
          ],
        ),
        bottomNavigationBar: currentMode == CharacterMode.combat
            ? null
            : NavigationBar(
                selectedIndex: selectedDestinationIndex,
                onDestinationSelected: selectDestination,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.explore_outlined),
                    selectedIcon: Icon(Icons.explore),
                    label: 'Explore',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book),
                    label: 'Spellbook',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
      ),
    );
  }
}
