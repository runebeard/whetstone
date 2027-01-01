import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ability.dart';
import '../models/check_roll.dart';
import '../models/character.dart';
import '../models/character_action.dart';
import '../models/character_resource.dart';
import '../models/character_session.dart';
import '../models/character_state.dart';
import '../models/epic_boon.dart';
import '../models/spell.dart';
import '../widgets/action_card.dart';
import '../widgets/combat_summary.dart';
import '../widgets/combat_action_card.dart';
import '../widgets/saving_throw_grid.dart';
import '../widgets/resource_grid.dart';

class CombatModeView extends StatelessWidget {
  final Character character;
  final CharacterState characterState;
  final int? formArmourClass;
  final int armourClassBonus;
  final int magicItemArmourClassBonus;
  final bool magicItemInitiativeAdvantage;
  final int? walkingSpeed;
  final bool matchingClimbAndSwim;
  final bool matchingClimb;
  final int? itemSwimSpeed;
  final Widget? formReferenceCard;
  final Widget? companionCards;
  final int? formFixedDamage;
  final String? formDamageFormula;
  final String? attackActionStatus;
  final VoidCallback? onPactBlade;
  final VoidCallback? onMasteryTargets;
  final String? beastRechargeStatus;
  final VoidCallback? onBeastInkCloud;
  final bool beastInkCloudAvailable;
  final bool beastInkCloudUsed;
  final VoidCallback? onBeastRampage;
  final bool beastRampageAvailable;
  final bool beastRampageUsed;
  final VoidCallback? onBeastSwallow;
  final VoidCallback? onBeastSwallowAcid;
  final bool beastSwallowAvailable;
  final bool beastSwallowAcidAvailable;
  final String? beastSwallowStatus;
  final VoidCallback? onClearBeastSwallow;
  final VoidCallback? onTrackExistingSwallow;
  final VoidCallback? onResolveFrogSwallow;
  final VoidCallback? onBeastMultiattack;
  final bool beastMultiattackAvailable;
  final int beastMultiattackCount;
  final String? beastMultiattackDetails;
  final ValueChanged<CharacterState> onCharacterStateChanged;
  final ValueChanged<int>? onDamageTaken;
  final FutureOr<CharacterState> Function(CharacterState, int)? resolveDamage;
  final Future<int?> Function(int, IncomingDamageType)? adjustIncomingDamage;
  final ValueChanged<CharacterAction> onActionTap;
  final ValueChanged<CharacterAction> onActionDetails;
  final ValueChanged<CharacterAction> onAttackRoll;
  final VoidCallback? onUnarmedStrike;
  final VoidCallback? onBattleMedic;
  final VoidCallback? onQuiveringPalm;
  final String? quiveringPalmTarget;
  final VoidCallback? onFlurry;
  final int flurryAttacksRemaining;
  final bool canStartFlurry;
  final VoidCallback? onMonkMovement;
  final VoidCallback? onBonusUnarmedStrike;
  final String? Function(CharacterAction)? ammunitionLabel;
  final ValueChanged<CharacterAction> onDamageRoll;
  final VoidCallback? onDeathSaveRoll;
  final int combatRound;
  final bool thiefReflexesTurn;
  final int timeStopTurnsRemaining;
  final bool timeStopPending;
  final VoidCallback? onEndTimeStop;
  final int? combatInitiative;
  final ValueChanged<int>? onInitiativeRecorded;
  final Future<int?> Function(CheckRoll)? beforeInitiativeRecord;
  final int Function()? rollD20;
  final VoidCallback? onInitiativeRollStarted;
  final Set<CombatActionCost> usedCombatActions;
  final bool castingSlotSpentThisTurn;
  final ActionSurgeState? actionSurge;
  final VoidCallback? onActionSurgeSpent;
  final void Function(CombatActionCost, bool)? onCombatActionChanged;
  final VoidCallback? onNextTurn;
  final VoidCallback? onEndRage;
  final VoidCallback? onExtendRage;
  final VoidCallback? onRageEnemySave;
  final VoidCallback? onReviewRageArmour;
  final String? readiedAction;
  final Widget? movementCard;
  final VoidCallback? onChooseCombatAction;
  final VoidCallback? onChooseHasteAction;
  final VoidCallback? onLightExtraAttack;
  final VoidCallback? onTacticalMaster;
  final VoidCallback? onRecordStudiedMiss;
  final VoidCallback? onChooseStudiedTarget;
  final String? armedStudiedAttackTarget;
  final bool hasteActionSpent;
  final VoidCallback? onCunningAction;
  final String cunningActionLabel;
  final VoidCallback? onBubbleDash;
  final bool? bubbleDashAvailable;
  final String bubbleDashLabel;
  final VoidCallback? onBeastSaveAction;
  final String? beastSaveActionLabel;
  final bool beastSaveActionAvailable;
  final VoidCallback? onBeastMultiattackSave;
  final bool beastMultiattackSaveAvailable;
  final VoidCallback? onCuttingWords;
  final VoidCallback? onCountercharm;
  final VoidCallback? onBardicInspiration;
  final VoidCallback? onPeerlessSkill;
  final bool peerlessSkillAvailable;
  final bool bardicInspirationAvailable;
  final bool cuttingWordsAvailable;
  final VoidCallback? onFastHands;
  final VoidCallback? onSteadyAim;
  final VoidCallback? onSelfRestoration;
  final VoidCallback? onMonkDefense;
  final VoidCallback? onBarbarianDefense;
  final VoidCallback? onDraconicDefense;
  final VoidCallback? onDraconicHp;
  final VoidCallback? onElementalAffinity;
  final VoidCallback? onIntimidatingPresence;
  final VoidCallback? onRetaliation;
  final VoidCallback? onRecklessAttack;
  final VoidCallback? onDarkOnesBlessing;
  final VoidCallback? onSlotToSorceryPoints;
  final VoidCallback? onInnateSorcery;
  final VoidCallback? onDragonWings;
  final bool dragonWingsAvailable;
  final VoidCallback? onRestoreDragonWings;
  final bool restoreDragonWingsAvailable;
  final bool innateSorceryAvailable;
  final VoidCallback? onCreateFontSlot;
  final bool createFontSlotAvailable;
  final bool slotToSorceryPointsAvailable;
  final VoidCallback? onHurlThroughHell;
  final VoidCallback? onHurlFlame;
  final VoidCallback? onResolveSearingSmite;
  final bool hurlFlameAvailable;
  final bool hurlThroughHellAvailable;
  final VoidCallback? onRestoreHurlThroughHell;
  final bool restoreHurlThroughHellAvailable;
  final VoidCallback? onDarkLuck;
  final bool darkLuckAvailable;
  final bool darkOnesBlessingAvailable;
  final bool recklessAttackAvailable;
  final bool recklessAttackArmed;
  final VoidCallback? onBrutalStrike;
  final bool brutalStrikeAvailable;
  final BrutalStrikeState brutalStrike;
  final bool retaliationAvailable;
  final bool intimidatingPresenceAvailable;
  final VoidCallback? onSuperiorDefense;
  final VoidCallback? onFleetStep;
  final bool canUseFleetStep;
  final bool fleetStepUsedThisTurn;
  final bool stepOfWindUsedThisTurn;
  final VoidCallback? onStunningStrike;
  final bool stunningStrikeUsedThisTurn;
  final bool sneakAttackUsedThisTurn;
  final bool savageAttackerUsedThisTurn;
  final bool tavernBrawlerPushUsedThisTurn;
  final bool punchAndGrabUsedThisTurn;
  final bool grapplerAttackArmed;
  final VoidCallback? onGrapplerAttack;
  final VoidCallback? onNewSneakAttackTurn;
  final VoidCallback? onTriggerReadiedAction;
  final VoidCallback? onTriggerReadiedTacticalAttack;
  final ValueChanged<CharacterAction> onTogglePinned;
  final int Function(CharacterAction)? extraAttackBonusFor;
  final ValueChanged<SavingThrowCheck> onSavingThrowTap;
  final ValueChanged<CharacterResource> onResourceSpend;
  final ValueChanged<CharacterResource> onResourceManage;

  const CombatModeView({
    super.key,
    required this.character,
    required this.characterState,
    this.formArmourClass,
    this.armourClassBonus = 0,
    this.magicItemArmourClassBonus = 0,
    this.magicItemInitiativeAdvantage = false,
    this.walkingSpeed,
    this.matchingClimbAndSwim = false,
    this.matchingClimb = false,
    this.itemSwimSpeed,
    this.formReferenceCard,
    this.companionCards,
    this.formFixedDamage,
    this.formDamageFormula,
    this.attackActionStatus,
    this.onPactBlade,
    this.onMasteryTargets,
    this.beastRechargeStatus,
    this.onBeastInkCloud,
    this.beastInkCloudAvailable = false,
    this.beastInkCloudUsed = false,
    this.onBeastRampage,
    this.beastRampageAvailable = false,
    this.beastRampageUsed = false,
    this.onBeastSwallow,
    this.onBeastSwallowAcid,
    this.beastSwallowAvailable = false,
    this.beastSwallowAcidAvailable = true,
    this.beastSwallowStatus,
    this.onClearBeastSwallow,
    this.onTrackExistingSwallow,
    this.onResolveFrogSwallow,
    this.onBeastMultiattack,
    this.beastMultiattackAvailable = false,
    this.beastMultiattackCount = 0,
    this.beastMultiattackDetails,
    required this.onCharacterStateChanged,
    this.onDamageTaken,
    this.resolveDamage,
    this.adjustIncomingDamage,
    required this.onActionTap,
    required this.onActionDetails,
    required this.onAttackRoll,
    this.onUnarmedStrike,
    this.onBattleMedic,
    this.onQuiveringPalm,
    this.quiveringPalmTarget,
    this.onFlurry,
    this.flurryAttacksRemaining = 0,
    this.canStartFlurry = false,
    this.onMonkMovement,
    this.onBonusUnarmedStrike,
    this.ammunitionLabel,
    required this.onDamageRoll,
    this.onDeathSaveRoll,
    this.combatRound = 1,
    this.thiefReflexesTurn = false,
    this.castingSlotSpentThisTurn = false,
    this.timeStopTurnsRemaining = 0,
    this.timeStopPending = false,
    this.onEndTimeStop,
    this.combatInitiative,
    this.onInitiativeRecorded,
    this.beforeInitiativeRecord,
    this.rollD20,
    this.onInitiativeRollStarted,
    this.usedCombatActions = const {},
    this.actionSurge,
    this.onActionSurgeSpent,
    this.onCombatActionChanged,
    this.onNextTurn,
    this.onEndRage,
    this.onExtendRage,
    this.onRageEnemySave,
    this.onReviewRageArmour,
    this.readiedAction,
    this.movementCard,
    this.onChooseCombatAction,
    this.onChooseHasteAction,
    this.onLightExtraAttack,
    this.onTacticalMaster,
    this.onRecordStudiedMiss,
    this.onChooseStudiedTarget,
    this.armedStudiedAttackTarget,
    this.hasteActionSpent = false,
    this.onCunningAction,
    this.cunningActionLabel = 'Cunning Action',
    this.onBubbleDash,
    this.bubbleDashAvailable,
    this.bubbleDashLabel = 'Bubble Dash',
    this.onBeastSaveAction,
    this.beastSaveActionLabel,
    this.beastSaveActionAvailable = false,
    this.onBeastMultiattackSave,
    this.beastMultiattackSaveAvailable = false,
    this.onCuttingWords,
    this.onCountercharm,
    this.onBardicInspiration,
    this.onPeerlessSkill,
    this.peerlessSkillAvailable = false,
    this.bardicInspirationAvailable = false,
    this.cuttingWordsAvailable = true,
    this.onFastHands,
    this.onSteadyAim,
    this.onSelfRestoration,
    this.onMonkDefense,
    this.onBarbarianDefense,
    this.onDraconicDefense,
    this.onDraconicHp,
    this.onElementalAffinity,
    this.onIntimidatingPresence,
    this.onRetaliation,
    this.onRecklessAttack,
    this.onDarkOnesBlessing,
    this.onSlotToSorceryPoints,
    this.onInnateSorcery,
    this.onDragonWings,
    this.dragonWingsAvailable = false,
    this.onRestoreDragonWings,
    this.restoreDragonWingsAvailable = false,
    this.innateSorceryAvailable = false,
    this.onCreateFontSlot,
    this.createFontSlotAvailable = false,
    this.slotToSorceryPointsAvailable = false,
    this.onHurlThroughHell,
    this.onHurlFlame,
    this.onResolveSearingSmite,
    this.hurlFlameAvailable = false,
    this.hurlThroughHellAvailable = false,
    this.onRestoreHurlThroughHell,
    this.restoreHurlThroughHellAvailable = false,
    this.onDarkLuck,
    this.darkLuckAvailable = false,
    this.darkOnesBlessingAvailable = false,
    this.recklessAttackAvailable = false,
    this.recklessAttackArmed = false,
    this.onBrutalStrike,
    this.brutalStrikeAvailable = false,
    this.brutalStrike = BrutalStrikeState.available,
    this.retaliationAvailable = false,
    this.intimidatingPresenceAvailable = false,
    this.onSuperiorDefense,
    this.onFleetStep,
    this.canUseFleetStep = false,
    this.fleetStepUsedThisTurn = false,
    this.stepOfWindUsedThisTurn = false,
    this.onStunningStrike,
    this.stunningStrikeUsedThisTurn = false,
    this.sneakAttackUsedThisTurn = false,
    this.savageAttackerUsedThisTurn = false,
    this.tavernBrawlerPushUsedThisTurn = false,
    this.punchAndGrabUsedThisTurn = false,
    this.grapplerAttackArmed = false,
    this.onGrapplerAttack,
    this.onNewSneakAttackTurn,
    this.onTriggerReadiedAction,
    this.onTriggerReadiedTacticalAttack,
    required this.onTogglePinned,
    this.extraAttackBonusFor,
    required this.onSavingThrowTap,
    required this.onResourceSpend,
    required this.onResourceManage,
  });

  bool isPinned(CharacterAction action) {
    return characterState.pinnedActionKeys.contains(action.actionKey);
  }

  Widget buildActionSection(
    String title,
    List<CharacterAction> actions, {
    bool showRollControls = false,
  }) {
    if (actions.isEmpty && (title != 'Attacks' || onUnarmedStrike == null)) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        if (title == 'Attacks' && onUnarmedStrike != null)
          OutlinedButton(
            onPressed: onUnarmedStrike,
            child: const Text('Unarmed Strike'),
          ),
        if (title == 'Attacks' && onGrapplerAttack != null) ...[
          FilterChip(
            label: const Text(
              'Grappler · Next attack against a creature I grapple',
            ),
            selected: grapplerAttackArmed,
            onSelected: (_) => onGrapplerAttack!(),
          ),
          Text(
            punchAndGrabUsedThisTurn
                ? 'Punch and Grab used this turn'
                : 'Punch and Grab available on an Attack-action hit',
          ),
          const Text(
            'Fast Wrestler · No extra movement cost to move a grappled creature your size or smaller.',
          ),
        ],
        if (title == 'Attacks' && onFleetStep != null)
          OutlinedButton(
            onPressed: canUseFleetStep ? onFleetStep : null,
            child: const Text('Fleet Step · Follow Bonus Action'),
          ),
        if (title == 'Attacks' && onSuperiorDefense != null)
          OutlinedButton(
            onPressed: onSuperiorDefense,
            child: const Text('Superior Defense · Start of turn'),
          ),
        if (title == 'Attacks' && onMonkDefense != null)
          OutlinedButton(
            onPressed: onMonkDefense,
            child: const Text('Monk · Unarmored defense and movement'),
          ),
        if (title == 'Attacks' && onSelfRestoration != null)
          OutlinedButton(
            onPressed: onSelfRestoration,
            child: const Text('Self-Restoration · End of turn'),
          ),
        if (title == 'Attacks' && onStunningStrike != null)
          OutlinedButton(
            onPressed:
                stunningStrikeUsedThisTurn || !characterState.canConcentrate
                ? null
                : onStunningStrike,
            child: Text(
              stunningStrikeUsedThisTurn
                  ? 'Stunning Strike · used this turn'
                  : 'Stunning Strike · Confirm eligible hit',
            ),
          ),
        if (title == 'Attacks' && onBonusUnarmedStrike != null)
          OutlinedButton(
            onPressed:
                !characterState.canConcentrate ||
                    usedCombatActions.contains(CombatActionCost.bonusAction)
                ? null
                : onBonusUnarmedStrike,
            child: const Text('Martial Arts · Bonus Unarmed Strike'),
          ),
        if (title == 'Attacks' && onQuiveringPalm != null)
          OutlinedButton(
            key: const ValueKey('quivering-palm'),
            onPressed: onQuiveringPalm,
            child: Text(
              quiveringPalmTarget == null
                  ? 'Quivering Palm · 4 Focus'
                  : 'Quivering Palm · $quiveringPalmTarget · Vibrations primed',
            ),
          ),
        if (title == 'Attacks' && onFlurry != null)
          OutlinedButton(
            onPressed:
                !characterState.canConcentrate ||
                    (flurryAttacksRemaining == 0 &&
                        (!canStartFlurry ||
                            usedCombatActions.contains(
                              CombatActionCost.bonusAction,
                            )))
                ? null
                : onFlurry,
            child: Text(
              flurryAttacksRemaining > 0
                  ? 'Flurry of Blows · $flurryAttacksRemaining strikes remaining'
                  : 'Flurry of Blows (1 Focus)',
            ),
          ),
        if (title == 'Attacks' && onMonkMovement != null)
          OutlinedButton(
            onPressed:
                !characterState.canConcentrate ||
                    usedCombatActions.contains(CombatActionCost.bonusAction)
                ? null
                : onMonkMovement,
            child: const Text('Monk’s Focus · Movement and defense'),
          ),
        if (title == 'Attacks' && onPactBlade != null)
          OutlinedButton(
            onPressed: onPactBlade,
            child: const Text('Pact weapon'),
          ),
        if (title == 'Attacks' && onMasteryTargets != null)
          OutlinedButton(
            onPressed: onMasteryTargets,
            child: const Text('Mastery targets'),
          ),
        if (title == 'Attacks' && attackActionStatus != null)
          Text(attackActionStatus!),
        if (title == 'Attacks' && beastRechargeStatus != null)
          Text(beastRechargeStatus!),
        const SizedBox(height: 8),
        for (final action in actions)
          if (showRollControls &&
              !(action is Spell && action.isProduceFlame) &&
              (character.attackModifierFor(action) != null ||
                  action.damageFormula != null))
            CombatActionCard(
              action: action,
              controlKeyPrefix: title.toLowerCase().replaceAll(' ', '-'),
              isPinned: isPinned(action),
              onDetails: () => onActionDetails(action),
              attackModifier: switch (character.attackModifierFor(action)) {
                final base? => base + (extraAttackBonusFor?.call(action) ?? 0),
                null => null,
              },
              ammunitionLabel: ammunitionLabel?.call(action),
              fixedDamage: action.id.startsWith('wild-shape-')
                  ? formFixedDamage
                  : null,
              damageFormula:
                  (action.id.startsWith('wild-shape-')
                      ? formDamageFormula
                      : null) ??
                  character.damageFormulaFor(
                    action,
                    raging: characterState.isRaging,
                  ),
              onAttack: character.attackModifierFor(action) == null
                  ? null
                  : () => onAttackRoll(action),
              onDamage: action.damageFormula == null
                  ? null
                  : () => onDamageRoll(action),
              onLongPress: action.type == CharacterActionType.spell
                  ? () => onTogglePinned(action)
                  : null,
            )
          else
            ActionCard(
              action: action,
              isPinned: isPinned(action),
              onTap: () => onActionTap(action),
              onLongPress: () => onTogglePinned(action),
            ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pinnedSpells = character.spells.where(
      (spell) => spell.isAvailableInCombat && isPinned(spell),
    );
    final attacks = <CharacterAction>[...character.weapons, ...pinnedSpells];
    final pinnedFeatures = <CharacterAction>[
      ...character.features.where(isPinned),
    ]..sort((left, right) => left.name.compareTo(right.name));
    final preparedSpells = <CharacterAction>[
      ...character.spells.where((spell) => !spell.isCantrip && spell.prepared),
    ]..sort((left, right) => left.name.compareTo(right.name));

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CombatSummary(
            characterState: characterState,
            formArmourClass: formArmourClass,
            magicArmourClass: characterState.mageArmorClassFor(character),
            armourClassBonus:
                armourClassBonus +
                magicItemArmourClassBonus +
                characterState.concentrationArmourBonusFor(character),
            conditionProtections: (state) =>
                state.conditionProtectionsFor(character),
            magicMovementWard: character.magicItemFreeAction
                ? 'Ring of Free Action'
                : characterState.hasEffectiveTimedSpellCondition(
                    freedomOfMovementCondition,
                  )
                ? 'Freedom of Movement'
                : null,
            magicItemWebImmunity: character.magicItemWebImmunity,
            walkingSpeed: walkingSpeed,
            matchingClimbAndSwim: matchingClimbAndSwim,
            matchingClimb: matchingClimb,
            itemSwimSpeed: itemSwimSpeed,
            needsTypedDamage:
                character.magicItemPoisonImmunity ||
                character.magicItemColdReduction ||
                characterState.resistanceCantripTypeFor(character) != null,
            additionalResistances: characterState.classResistancesFor(
              character,
            ),
            onChanged: onCharacterStateChanged,
            onDamageTaken: onDamageTaken,
            resolveDamage: resolveDamage,
            adjustIncomingDamage: adjustIncomingDamage,
            onDeathSaveRoll: onDeathSaveRoll,
            onInitiativeRecorded: onInitiativeRecorded,
            beforeInitiativeRecord: beforeInitiativeRecord,
            rollD20: rollD20,
            onInitiativeRollStarted: onInitiativeRollStarted,
            initiativeBonus: character.magicItemAbilityCheckBonus,
            initiativeMode:
                character.levelInClass('Barbarian') >= 7 ||
                    magicItemInitiativeAdvantage ||
                    character.championLevel >= 3 ||
                    characterState.hasSelfInvisibilityFor(character) ||
                    characterState.hasNightSpiritInvisibilityFor(character) ||
                    characterState.hideStealthDc != null ||
                    characterState.hasEffectiveTimedSpellCondition(
                      foresightCondition,
                    ) ||
                    characterState.enhancedAbilityFor(character) ==
                        Ability.dexterity
                ? D20Mode.advantage
                : D20Mode.normal,
          ),
          ?formReferenceCard,
          for (final guidance in characterState.timedSpellGuidance)
            Text(guidance),
          if (character.level >= 19 &&
              character.epicBoon == EpicBoon.truesight &&
              !characterState.hasEffectiveTimedSpellCondition(
                trueSeeingCondition,
              ))
            const Text('Boon of Truesight · 60 ft.'),
          if (characterState.hasNightSpiritShadowFor(character))
            const Text('Night Spirit · Resistance except Psychic and Radiant.'),
          if (characterState.hasNightSpiritInvisibilityFor(character))
            const Text('Night Spirit · Invisible until your next action.'),
          if (character.level >= 19 &&
              character.epicBoon == EpicBoon.irresistibleOffense)
            const Text(
              'Irresistible Offense · Bludgeoning, Piercing and Slashing damage ignores Resistance.',
            ),
          if (characterState.hasEffectiveTimedSpellCondition(
            darkvisionSpellCondition,
          ))
            const Text('Darkvision spell · 150 ft.'),
          if (characterState.hasEffectiveTimedSpellCondition(
            featherFallCondition,
          ))
            const Text('Feather Fall · Descend up to 60 ft. per round.'),
          if (characterState.hasTimedCondition(seeInvisibilityCondition))
            const Text(
              'See Invisibility · See invisible creatures and objects.',
            ),
          if (character.savingThrowBonus > 0)
            Text(
              'Aura of Protection +${character.savingThrowBonus} to saves · ${character.levelInClass('Paladin') >= 18 ? 30 : 10}-foot Emanation. Track allies at the table.',
            ),
          for (final MapEntry(key: condition, value: aura)
              in characterState.paladinConditionAurasFor(character).entries)
            Text(
              '$aura · Suppresses $condition for you and allies in the aura.',
            ),
          if (character.levelInClass('Ranger') >= 18)
            const Text(
              'Feral Senses · Blindsight 30 ft. Confirm targets and cover at the table.',
            ),
          if (characterState.elusiveActiveFor(character))
            const Text(
              'Elusive · Attack rolls against you cannot have Advantage.',
              key: ValueKey('rogue-elusive'),
            ),
          if (characterState.hasSelfHeroismFor(character))
            const Text('Heroism · Immune to Frightened while concentrating.'),
          if (armourClassBonus > 0)
            const Text(
              'Smite of Protection · Half Cover (+2 AC and Dexterity saves) until your next turn. Confirm allies in the aura at the table.',
            ),
          if (magicItemArmourClassBonus != 0 ||
              character.magicItemSavingThrowBonus != 0 ||
              character.magicItemSpellAttackBonus != 0 ||
              character.magicItemSpellSaveDcBonus != 0)
            Text(
              [
                'Magic item bonuses',
                if (magicItemArmourClassBonus != 0)
                  'AC $magicItemArmourClassBonus',
                if (character.magicItemSavingThrowBonus != 0)
                  'Saves ${character.magicItemSavingThrowBonus}',
                if (character.magicItemSpellAttackBonus != 0)
                  'Spell attacks ${character.magicItemSpellAttackBonus}',
                if (character.magicItemSpellSaveDcBonus != 0)
                  'Spell save DC ${character.magicItemSpellSaveDcBonus}',
              ].join(' · '),
            ),
          const SizedBox(height: 20),
          if (onNextTurn != null) ...[
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  thiefReflexesTurn
                      ? 'Round $combatRound · Second turn'
                      : 'Round $combatRound',
                ),
                if (timeStopTurnsRemaining > 0) ...[
                  Text(
                    timeStopPending
                        ? 'Time Stop · $timeStopTurnsRemaining extra turns pending'
                        : 'Time Stop · $timeStopTurnsRemaining extra turns remaining',
                  ),
                  TextButton(
                    onPressed: onEndTimeStop,
                    child: const Text('End Time Stop'),
                  ),
                ],
                if (combatInitiative case final initiative?)
                  Text('Initiative $initiative'),
                OutlinedButton(
                  onPressed: onNextTurn,
                  child: const Text('Next Turn'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final cost in CombatActionCost.values)
                  FilterChip(
                    label: Text(cost.label),
                    selected: usedCombatActions.contains(cost),
                    onSelected: (used) =>
                        onCombatActionChanged?.call(cost, used),
                  ),
                if (actionSurge != null)
                  FilterChip(
                    label: const Text('Action Surge action'),
                    selected: actionSurge == ActionSurgeState.spent,
                    onSelected: actionSurge == ActionSurgeState.available
                        ? (_) => onActionSurgeSpent?.call()
                        : null,
                  ),
              ],
            ),
            if (castingSlotSpentThisTurn)
              const Text(
                'Spell slot spent this turn. Cantrips and free casts still follow their action costs.',
              ),
            const SizedBox(height: 16),
          ],
          ?movementCard,
          if (characterState.windWalkCloud && onChooseHasteAction != null)
            OutlinedButton(
              onPressed: hasteActionSpent ? null : onChooseHasteAction,
              child: const Text('Haste · Dash'),
            ),
          if (!characterState.windWalkCloud) ...[
            if (onExtendRage != null)
              OutlinedButton(
                onPressed:
                    usedCombatActions.contains(CombatActionCost.bonusAction)
                    ? null
                    : onExtendRage,
                child: const Text('Extend Rage'),
              ),
            if (onReviewRageArmour != null)
              TextButton(
                onPressed: onReviewRageArmour,
                child: const Text('Rage · Review armor'),
              ),
            if (onRageEnemySave != null)
              OutlinedButton(
                onPressed: onRageEnemySave,
                child: const Text('Record enemy save'),
              ),
            if (onEndRage != null)
              OutlinedButton(
                onPressed: onEndRage,
                child: const Text('End Rage'),
              ),
            if (onChooseCombatAction != null)
              OutlinedButton(
                onPressed:
                    usedCombatActions.contains(CombatActionCost.action) &&
                        actionSurge != ActionSurgeState.available
                    ? null
                    : onChooseCombatAction,
                child: const Text('Use an Action'),
              ),
            if (onChooseHasteAction != null)
              OutlinedButton(
                onPressed: hasteActionSpent ? null : onChooseHasteAction,
                child: const Text('Use Haste action'),
              ),
            if (onLightExtraAttack != null)
              OutlinedButton(
                onPressed: onLightExtraAttack,
                child: const Text('Light weapon · Bonus Action attack'),
              ),
            if (onTacticalMaster != null)
              OutlinedButton(
                onPressed: onTacticalMaster,
                child: const Text('Tactical Master'),
              ),
            if (onRecordStudiedMiss != null)
              OutlinedButton(
                onPressed: onRecordStudiedMiss,
                child: const Text('Studied Attacks · Record miss'),
              ),
            if (onChooseStudiedTarget != null)
              OutlinedButton(
                onPressed: onChooseStudiedTarget,
                child: Text(
                  armedStudiedAttackTarget == null
                      ? 'Studied Attacks · Choose target'
                      : 'Studied Attacks · Clear $armedStudiedAttackTarget',
                ),
              ),
            if (onBeastMultiattack != null) ...[
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate && beastMultiattackAvailable
                    ? onBeastMultiattack
                    : null,
                child: const Text('Multiattack · Action'),
              ),
              Text(
                'Beast Multiattack: $beastMultiattackCount attacks remaining',
              ),
              if (beastMultiattackDetails != null)
                Text(beastMultiattackDetails!),
            ],
            if (character.hasOriginFeat('tavernBrawler'))
              Text(
                'Tavern Brawler Push: ${tavernBrawlerPushUsedThisTurn ? 'unavailable this turn' : 'available after your Attack-action hit deals damage'}',
              ),
            if (character.hasOriginFeat('healer'))
              OutlinedButton(
                onPressed: onBattleMedic,
                child: const Text('Healer · Battle Medic'),
              ),
            if (character.sneakAttackDice > 0) ...[
              Text(
                'Sneak Attack: ${character.sneakAttackDice}d6 · ${sneakAttackUsedThisTurn ? 'used this turn' : 'available after an eligible hit'}',
              ),
              if ((sneakAttackUsedThisTurn ||
                      beastMultiattackCount > 0 ||
                      savageAttackerUsedThisTurn ||
                      stunningStrikeUsedThisTurn ||
                      characterState.activeConditions.contains(
                        steadyAimCondition,
                      )) &&
                  onNewSneakAttackTurn != null)
                OutlinedButton(
                  onPressed: onNewSneakAttackTurn,
                  child: const Text('Track another creature’s turn'),
                ),
            ],
            if (character.sneakAttackDice == 0 &&
                (stunningStrikeUsedThisTurn ||
                    savageAttackerUsedThisTurn ||
                    beastMultiattackCount > 0) &&
                onNewSneakAttackTurn != null)
              OutlinedButton(
                onPressed: onNewSneakAttackTurn,
                child: const Text('Track another creature’s turn'),
              ),
            if (onCunningAction != null)
              OutlinedButton(
                onPressed:
                    !characterState.canConcentrate ||
                        usedCombatActions.contains(CombatActionCost.bonusAction)
                    ? null
                    : onCunningAction,
                child: Text(cunningActionLabel),
              ),
            if (onBubbleDash != null)
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate &&
                        (bubbleDashAvailable ??
                            !usedCombatActions.contains(
                              CombatActionCost.bonusAction,
                            ))
                    ? onBubbleDash
                    : null,
                child: Text(bubbleDashLabel),
              ),
            if (onBeastSaveAction != null)
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate && beastSaveActionAvailable
                    ? onBeastSaveAction
                    : null,
                child: Text(
                  '${beastSaveActionLabel ?? 'Beast ability'} · Action',
                ),
              ),
            if (onBeastSwallow != null) ...[
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate && beastSwallowAvailable
                    ? onBeastSwallow
                    : null,
                child: const Text('Swallow · Action'),
              ),
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate && beastSwallowAcidAvailable
                    ? onBeastSwallowAcid
                    : null,
                child: const Text('Roll Swallow Acid · End of turn'),
              ),
              if (beastSwallowStatus != null) Text(beastSwallowStatus!),
              if (onClearBeastSwallow != null)
                TextButton(
                  onPressed: onClearBeastSwallow,
                  child: const Text('Target left · Clear Swallow'),
                ),
              if (onTrackExistingSwallow != null)
                TextButton(
                  onPressed: onTrackExistingSwallow,
                  child: const Text('Track an existing swallowed target'),
                ),
              if (onResolveFrogSwallow != null)
                TextButton(
                  onPressed: onResolveFrogSwallow,
                  child: const Text('Resolve Frog Swallow outcome'),
                ),
            ],
            if (onBeastRampage != null) ...[
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate && beastRampageAvailable
                    ? onBeastRampage
                    : null,
                child: const Text('Rampage · Bonus Action'),
              ),
              Text(
                'Rampage: ${beastRampageUsed ? 'used' : 'available'} · 1/Day',
              ),
            ],
            if (onBeastInkCloud != null) ...[
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate && beastInkCloudAvailable
                    ? onBeastInkCloud
                    : null,
                child: const Text('Ink Cloud · Reaction'),
              ),
              Text(
                'Ink Cloud: ${beastInkCloudUsed ? 'used' : 'available'} · 1/Day',
              ),
            ],
            if (onBeastMultiattackSave != null)
              OutlinedButton(
                onPressed:
                    characterState.canConcentrate &&
                        beastMultiattackSaveAvailable
                    ? onBeastMultiattackSave
                    : null,
                child: Text(
                  '${beastSaveActionLabel ?? 'Beast ability'} · Replace one Multiattack attack',
                ),
              ),
            if (onCuttingWords != null)
              OutlinedButton(
                onPressed:
                    !cuttingWordsAvailable ||
                        !characterState.canConcentrate ||
                        usedCombatActions.contains(CombatActionCost.reaction)
                    ? null
                    : onCuttingWords,
                child: const Text('Cutting Words · Reaction'),
              ),
            if (onBardicInspiration != null)
              OutlinedButton(
                onPressed: bardicInspirationAvailable
                    ? onBardicInspiration
                    : null,
                child: const Text('Bardic Inspiration · Bonus Action'),
              ),
            if (onCountercharm != null)
              OutlinedButton(
                onPressed:
                    !characterState.canConcentrate ||
                        usedCombatActions.contains(CombatActionCost.reaction)
                    ? null
                    : onCountercharm,
                child: const Text('Countercharm · Reaction'),
              ),
            if (onBarbarianDefense != null)
              OutlinedButton(
                onPressed: onBarbarianDefense,
                child: const Text('Barbarian · Unarmored Defense'),
              ),
            if (onIntimidatingPresence != null)
              OutlinedButton(
                onPressed: intimidatingPresenceAvailable
                    ? onIntimidatingPresence
                    : null,
                child: const Text('Intimidating Presence'),
              ),
            if (onRetaliation != null)
              OutlinedButton(
                onPressed: retaliationAvailable ? onRetaliation : null,
                child: const Text('Retaliation · Reaction'),
              ),
            if (onDarkOnesBlessing != null)
              OutlinedButton(
                onPressed: darkOnesBlessingAvailable
                    ? onDarkOnesBlessing
                    : null,
                child: const Text('Dark One’s Blessing'),
              ),
            if (onElementalAffinity != null)
              OutlinedButton(
                onPressed: onElementalAffinity,
                child: Text(
                  'Elemental Affinity · ${character.elementalAffinity?.label ?? 'Choose damage type'}',
                ),
              ),
            if (onDraconicHp != null)
              OutlinedButton(
                onPressed: onDraconicHp,
                child: const Text('Draconic Resilience · HP'),
              ),
            if (onDraconicDefense != null)
              OutlinedButton(
                onPressed: onDraconicDefense,
                child: const Text('Draconic Resilience · Unarmored AC'),
              ),
            if (onDragonWings != null)
              OutlinedButton(
                onPressed: dragonWingsAvailable ? onDragonWings : null,
                child: Text(
                  characterState.activeConditions.contains(dragonWingsCondition)
                      ? 'Dismiss Dragon Wings'
                      : 'Dragon Wings',
                ),
              ),
            if (onRestoreDragonWings != null)
              OutlinedButton(
                onPressed: restoreDragonWingsAvailable
                    ? onRestoreDragonWings
                    : null,
                child: const Text('Dragon Wings · Restore use'),
              ),
            if (characterState.activeConditions.contains(dragonWingsCondition))
              Text(
                'Dragon Wings · Fly Speed 60 feet · ${characterState.conditionTurns[dragonWingsCondition] ?? 0} turns remaining',
              ),
            if (onInnateSorcery != null)
              OutlinedButton(
                onPressed: innateSorceryAvailable ? onInnateSorcery : null,
                child: Text(
                  character.innateSorceryActive
                      ? 'End Innate Sorcery'
                      : 'Innate Sorcery',
                ),
              ),
            if (character.innateSorceryActive)
              Text(
                'Innate Sorcery · ${characterState.conditionTurns[innateSorceryCondition] ?? 0} turns remaining',
              ),
            if (onSlotToSorceryPoints != null)
              OutlinedButton(
                onPressed: slotToSorceryPointsAvailable
                    ? onSlotToSorceryPoints
                    : null,
                child: const Text('Font of Magic · Slot to points'),
              ),
            if (onCreateFontSlot != null)
              OutlinedButton(
                onPressed: createFontSlotAvailable ? onCreateFontSlot : null,
                child: const Text('Font of Magic · Create slot'),
              ),
            if (onResolveSearingSmite != null)
              OutlinedButton(
                onPressed: onResolveSearingSmite,
                child: const Text('Searing Smite targets'),
              ),
            if (onHurlFlame != null)
              OutlinedButton(
                onPressed: hurlFlameAvailable ? onHurlFlame : null,
                child: const Text('Hurl flame'),
              ),
            if (onHurlThroughHell != null)
              OutlinedButton(
                onPressed: hurlThroughHellAvailable ? onHurlThroughHell : null,
                child: const Text('Hurl Through Hell · Confirm hit'),
              ),
            if (onRestoreHurlThroughHell != null)
              OutlinedButton(
                onPressed: restoreHurlThroughHellAvailable
                    ? onRestoreHurlThroughHell
                    : null,
                child: const Text('Hurl Through Hell · Restore use'),
              ),
            if (onDarkLuck != null)
              OutlinedButton(
                onPressed: darkLuckAvailable ? onDarkLuck : null,
                child: const Text('Dark One’s Own Luck · Last check or save'),
              ),
            if (characterState.fiendishResistance != null)
              Text(
                'Fiendish Resilience: ${characterState.fiendishResistance!.label} Resistance',
              ),
            if (onRecklessAttack != null)
              OutlinedButton(
                onPressed: recklessAttackAvailable ? onRecklessAttack : null,
                child: Text(
                  recklessAttackArmed
                      ? 'Reckless Attack prepared · Cancel'
                      : 'Reckless Attack · First attack',
                ),
              ),
            if (onBrutalStrike != null)
              OutlinedButton(
                onPressed: brutalStrikeAvailable ? onBrutalStrike : null,
                child: Text(switch (brutalStrike) {
                  BrutalStrikeState.available => 'Brutal Strike · Prepare',
                  BrutalStrikeState.armed => 'Brutal Strike prepared · Cancel',
                  BrutalStrikeState.spent => 'Brutal Strike used this turn',
                }),
              ),
            if (onPeerlessSkill != null)
              OutlinedButton(
                onPressed: peerlessSkillAvailable ? onPeerlessSkill : null,
                child: const Text('Peerless Skill · Last check or attack'),
              ),
            if (onSteadyAim != null)
              OutlinedButton(
                onPressed:
                    !characterState.canConcentrate ||
                        usedCombatActions.contains(CombatActionCost.bonusAction)
                    ? null
                    : onSteadyAim,
                child: const Text('Steady Aim'),
              ),
            if (characterState.activeConditions.contains(steadyAimCondition))
              const Text('Steady Aim · Speed 0 until this turn ends'),
            if (onFastHands != null)
              OutlinedButton(
                onPressed:
                    !characterState.canConcentrate ||
                        usedCombatActions.contains(CombatActionCost.bonusAction)
                    ? null
                    : onFastHands,
                child: const Text('Fast Hands'),
              ),
            if (readiedAction case final plan?)
              ListTile(
                title: const Text('Readied Action'),
                subtitle: Text(plan),
                trailing: TextButton(
                  onPressed:
                      usedCombatActions.contains(CombatActionCost.reaction)
                      ? null
                      : onTriggerReadiedAction,
                  child: const Text('Trigger'),
                ),
              ),
            if (onTriggerReadiedTacticalAttack != null)
              OutlinedButton(
                onPressed: usedCombatActions.contains(CombatActionCost.reaction)
                    ? null
                    : onTriggerReadiedTacticalAttack,
                child: const Text('Tactical Master · Trigger'),
              ),
            buildActionSection('Attacks', attacks, showRollControls: true),
            buildActionSection('Actions', pinnedFeatures),
            buildActionSection(
              'Prepared Spells',
              preparedSpells,
              showRollControls: true,
            ),
            if (character.resources.isNotEmpty) ...[
              const Text(
                'Resources',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ResourceGrid(
                character: character,
                characterState: characterState,
                onResourceSpend: onResourceSpend,
                onResourceManage: onResourceManage,
              ),
              const SizedBox(height: 20),
            ],
          ],
          const Text(
            'Saving Throws',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SavingThrowGrid(
            character: character,
            onSavingThrowTap: onSavingThrowTap,
          ),
          if (!characterState.windWalkCloud) ?companionCards,
        ],
      ),
    );
  }
}
