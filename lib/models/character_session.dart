import 'character.dart';
import 'character_state.dart';
import 'inventory_item.dart';
import 'session_event.dart';
import 'beast_swallow_state.dart';
import 'form_hit_points.dart';
import 'form_condition_state.dart';
import 'form_profile.dart';
import 'form_card_stats.dart';
import 'turn_movement.dart';
import 'weapon.dart';
import 'srd_familiar.dart';
import 'otherworldly_steed.dart';
import '../content/wild_shape_forms.dart';

enum CombatActionCost {
  action('Action'),
  bonusAction('Bonus Action'),
  reaction('Reaction');

  const CombatActionCost(this.label);
  final String label;
}

enum ActionSurgeState { available, spent }

enum BrutalStrikeState { available, armed, spent }

typedef ProneTargetAttack = ({String target, bool withinFiveFeet});
typedef PendingToppleSave = ({String weapon, int dc, String target});

class CharacterSession {
  final CharacterState characterState;
  final List<InventoryItem> inventory;
  final List<InventoryItem> archivedInventory;
  final bool isInCombat;
  final bool luckyAdvantageArmed;
  static const maximumVexTargets = 24;
  final Map<String, int> vexTargets;
  final Map<String, int> guidingBoltTargets;
  final String? armedGuidingBoltTarget;
  final Map<String, Set<WeaponMastery>> targetMasteryEffects;
  final List<PendingToppleSave> pendingToppleSaves;
  static const maximumPendingToppleSaves = 24;
  final String? armedVexTarget;
  final ProneTargetAttack? proneTargetAttack;
  final String? armedLitTarget;
  final Map<String, int> studiedAttackTargets;
  final String? armedStudiedAttackTarget;
  final int combatRound;
  final bool thiefReflexesUsed;
  final int timeStopTurnsRemaining;
  final bool timeStopPending;
  final int timeStopExtraTurns;
  final int? combatInitiative;
  final String? readiedAction;
  final String? readiedEffect;
  final TurnMovement? turnMovement;
  final Set<CombatActionCost> usedCombatActions;
  final bool hasteActionSpent;
  final ActionSurgeState? actionSurge;
  final bool wildResurgenceUsedThisTurn;
  final bool primalStrikeUsedThisTurn;
  final bool eldritchSmiteUsedThisTurn;
  final bool lifedrinkerUsedThisTurn;
  final bool divineStrikeUsedThisTurn;
  final String? pendingClericVitalitySpellId;
  final bool cleaveUsedThisTurn;
  final bool nickUsedThisTurn;
  final String? lightAttackWeaponId;
  final bool sneakAttackUsedThisTurn;
  final bool savageAttackerUsedThisTurn;
  final bool tavernBrawlerPushUsedThisTurn;
  final bool punchAndGrabUsedThisTurn;
  final bool steadyAimAttackPending;
  final bool selfRestorationUsedThisTurn;
  final bool stunningStrikeUsedThisTurn;
  final bool fleetStepUsedThisTurn;
  final bool stepOfWindUsedThisTurn;
  final bool attackRollMadeThisTurn;
  final bool recklessAttackArmed;
  final BrutalStrikeState brutalStrike;
  final bool frenzyUsedThisTurn;
  final bool colossusSlayerUsedThisTurn;
  final bool superiorHunterPreyUsedThisTurn;
  final bool hordeBreakerUsedThisTurn;
  final bool hurlThroughHellUsedThisTurn;
  final bool pactFamiliarAttackUsedThisTurn;
  final bool levelledSpellCastThisTurn;
  final bool castingSlotSpentThisTurn;
  final bool concentrationStartedThisTurn;
  final bool callLightningStorm;
  final bool quickenedSpellUsedThisTurn;
  final bool apotheosisUsedThisTurn;
  final bool apotheosisArmed;
  final int flurryAttacksRemaining;
  final int attackActionAttacksRemaining;
  final int pactWeaponAttacksRemaining;
  final Map<String, int> beastMultiattackRemaining;
  final bool beastMultiattackSaveUsed;
  // Retain the session key while supporting weapon and save-action recharge.
  final Set<String> expendedBeastAttacks;
  final Set<String> usedBeastDailyAbilities;
  final BeastSwallowState? beastSwallow;
  final FormHitPoints? formHitPoints;
  final FormConditionState? formConditions;
  final FormProfile? formProfile;
  final FormCardStats? formCardStats;
  final List<SrdFamiliar> srdFamiliars;
  final List<OtherworldlySteed> otherworldlySteeds;
  final List<SessionEvent> timeline;
  final String? quiveringPalmTarget;
  final bool overchannelArmed;
  final int overchannelBacklashes;
  final Set<String> empoweredEvocationUsedSpellIds;
  final Set<String> elementalAffinityUsedSpellIds;

  const CharacterSession({
    required this.characterState,
    required this.inventory,
    required this.archivedInventory,
    this.isInCombat = false,
    this.luckyAdvantageArmed = false,
    this.vexTargets = const {},
    this.guidingBoltTargets = const {},
    this.armedGuidingBoltTarget,
    this.targetMasteryEffects = const {},
    this.pendingToppleSaves = const [],
    this.armedVexTarget,
    this.proneTargetAttack,
    this.armedLitTarget,
    this.studiedAttackTargets = const {},
    this.armedStudiedAttackTarget,
    this.combatRound = 1,
    this.thiefReflexesUsed = false,
    this.timeStopTurnsRemaining = 0,
    this.timeStopPending = false,
    this.timeStopExtraTurns = 0,
    this.combatInitiative,
    this.readiedAction,
    this.readiedEffect,
    this.turnMovement,
    this.usedCombatActions = const {},
    this.hasteActionSpent = false,
    this.actionSurge,
    this.wildResurgenceUsedThisTurn = false,
    this.primalStrikeUsedThisTurn = false,
    this.eldritchSmiteUsedThisTurn = false,
    this.lifedrinkerUsedThisTurn = false,
    this.divineStrikeUsedThisTurn = false,
    this.pendingClericVitalitySpellId,
    this.cleaveUsedThisTurn = false,
    this.nickUsedThisTurn = false,
    this.lightAttackWeaponId,
    this.sneakAttackUsedThisTurn = false,
    this.savageAttackerUsedThisTurn = false,
    this.tavernBrawlerPushUsedThisTurn = false,
    this.punchAndGrabUsedThisTurn = false,
    this.steadyAimAttackPending = false,
    this.selfRestorationUsedThisTurn = false,
    this.stunningStrikeUsedThisTurn = false,
    this.fleetStepUsedThisTurn = false,
    this.stepOfWindUsedThisTurn = false,
    this.attackRollMadeThisTurn = false,
    this.recklessAttackArmed = false,
    this.brutalStrike = BrutalStrikeState.available,
    this.frenzyUsedThisTurn = false,
    this.colossusSlayerUsedThisTurn = false,
    this.superiorHunterPreyUsedThisTurn = false,
    this.hordeBreakerUsedThisTurn = false,
    this.hurlThroughHellUsedThisTurn = false,
    this.pactFamiliarAttackUsedThisTurn = false,
    this.levelledSpellCastThisTurn = false,
    this.castingSlotSpentThisTurn = false,
    this.concentrationStartedThisTurn = false,
    this.callLightningStorm = false,
    this.quickenedSpellUsedThisTurn = false,
    this.apotheosisUsedThisTurn = false,
    this.apotheosisArmed = false,
    this.flurryAttacksRemaining = 0,
    this.attackActionAttacksRemaining = 0,
    this.pactWeaponAttacksRemaining = 0,
    this.beastMultiattackRemaining = const {},
    this.beastMultiattackSaveUsed = false,
    this.expendedBeastAttacks = const {},
    this.usedBeastDailyAbilities = const {},
    this.beastSwallow,
    this.formHitPoints,
    this.formConditions,
    this.formProfile,
    this.formCardStats,
    this.srdFamiliars = const [],
    this.otherworldlySteeds = const [],
    this.timeline = const [],
    this.quiveringPalmTarget,
    this.overchannelArmed = false,
    this.overchannelBacklashes = 0,
    this.empoweredEvocationUsedSpellIds = const {},
    this.elementalAffinityUsedSpellIds = const {},
  });

  factory CharacterSession.fromCharacter(Character character) {
    return CharacterSession(
      characterState: CharacterState.fromCharacter(character),
      inventory: [...character.initialInventory],
      archivedInventory: const [],
      isInCombat: false,
    );
  }

  Map<String, int> validBeastMultiattackFor(Character character) =>
      validBeastMultiattack(
        remaining: beastMultiattackRemaining,
        formName: characterState.wildShapeForm,
        druidLevel: character.levelInClass('Druid'),
        inCombat: isInCombat,
        canAct: characterState.canConcentrate,
        actionPaid:
            usedCombatActions.contains(CombatActionCost.action) ||
            actionSurge == ActionSurgeState.spent,
        formTurnsRemaining: characterState.wildShapeTurnsRemaining,
      );

  bool validBeastMultiattackSaveUsedFor(Character character) =>
      beastMultiattackSaveUsed &&
      validBeastMultiattackFor(character).isNotEmpty &&
      wildShapeFormNamed(
            characterState.wildShapeForm ?? '',
          )?.saveAction?.replacesMultiattackAttackId !=
          null;

  Set<String> validExpendedBeastAttacksFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (form == null ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid'))) {
      return {};
    }
    return {
      for (final id in expendedBeastAttacks)
        if (form.rechargeAbilities.containsKey(id)) id,
    };
  }

  Set<String> validUsedBeastDailyAbilitiesFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (form == null ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid'))) {
      return {};
    }
    return usedBeastDailyAbilities.intersection(form.dailyAbilityKeys);
  }

  BeastSwallowState? validBeastSwallowFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (beastSwallow == null ||
        form?.swallow == null ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form!, character.levelInClass('Druid'))) {
      return null;
    }
    if (beastSwallow!.formName != form.name ||
        (!form.swallow!.acidOnNextTurnOnly &&
            beastSwallow!.turnsUntilAcid > 0)) {
      return BeastSwallowState(formName: form.name);
    }
    return beastSwallow;
  }

  FormCardStats? validFormCardStatsFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (formCardStats == null ||
        form == null ||
        formCardStats!.formName != form.name ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid'))) {
      return null;
    }
    return formCardStats;
  }

  FormProfile? validFormProfileFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (formProfile == null ||
        form == null ||
        formProfile!.formName != form.name ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid'))) {
      return null;
    }
    return formProfile;
  }

  FormConditionState? validFormConditionsFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (formConditions == null ||
        form == null ||
        formConditions!.formName != form.name ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid'))) {
      return null;
    }
    return formConditions;
  }

  FormHitPoints? validFormHitPointsFor(Character character) {
    final form = wildShapeFormNamed(characterState.wildShapeForm ?? '');
    final turns = characterState.wildShapeTurnsRemaining;
    if (formHitPoints == null ||
        form == null ||
        formHitPoints!.formName != form.name ||
        !characterState.canConcentrate ||
        (turns != null && turns <= 0) ||
        !wildShapeFormAvailableAt(form, character.levelInClass('Druid'))) {
      return null;
    }
    return formHitPoints;
  }

  Map<String, Object> toJson() {
    return {
      'characterState': characterState.toJson(),
      'inventory': inventory.map((item) => item.toJson()).toList(),
      'archivedInventory': archivedInventory
          .map((item) => item.toJson())
          .toList(),
      'isInCombat': isInCombat,
      if (otherworldlySteeds.isNotEmpty)
        'otherworldlySteeds': otherworldlySteeds
            .map((s) => s.toJson())
            .toList(),
      if (srdFamiliars.isNotEmpty)
        'srdFamiliars': srdFamiliars.map((f) => f.toJson()).toList(),
      if (characterState.wildShapeForm != null && formCardStats != null)
        'formCardStats': formCardStats!.toJson(),
      if (characterState.wildShapeForm != null && formProfile != null)
        'formProfile': formProfile!.toJson(),
      if (characterState.wildShapeForm != null && formConditions != null)
        'formConditions': formConditions!.toJson(),
      if (characterState.wildShapeForm != null && formHitPoints != null)
        'formHitPoints': formHitPoints!.toJson(),
      if (characterState.wildShapeForm != null && beastSwallow != null)
        'beastSwallow': beastSwallow!.toJson(),
      if (characterState.wildShapeForm != null &&
          expendedBeastAttacks.isNotEmpty)
        'expendedBeastAttacks': expendedBeastAttacks.toList()..sort(),
      if (characterState.wildShapeForm != null &&
          usedBeastDailyAbilities.isNotEmpty)
        'usedBeastDailyAbilities': usedBeastDailyAbilities.toList()..sort(),
      if (luckyAdvantageArmed) 'luckyAdvantageArmed': true,
      'pendingClericVitalitySpellId': ?pendingClericVitalitySpellId,
      if (isInCombat) 'combatRound': combatRound,
      if (isInCombat && thiefReflexesUsed) 'thiefReflexesUsed': true,
      if (isInCombat && timeStopTurnsRemaining > 0)
        'timeStopTurnsRemaining': timeStopTurnsRemaining,
      if (isInCombat && timeStopPending && timeStopTurnsRemaining > 0)
        'timeStopPending': true,
      if (isInCombat && timeStopExtraTurns > 0)
        'timeStopExtraTurns': timeStopExtraTurns,
      if (isInCombat && vexTargets.isNotEmpty) 'vexTargets': vexTargets,
      if (isInCombat && guidingBoltTargets.isNotEmpty)
        'guidingBoltTargets': guidingBoltTargets,
      if (isInCombat && guidingBoltTargets.containsKey(armedGuidingBoltTarget))
        'armedGuidingBoltTarget': ?armedGuidingBoltTarget,
      if (isInCombat && pendingToppleSaves.isNotEmpty)
        'pendingToppleSaves': [
          for (final save in pendingToppleSaves)
            {'weapon': save.weapon, 'dc': save.dc, 'target': save.target},
        ],
      if (isInCombat && targetMasteryEffects.isNotEmpty)
        'targetMasteryEffects': {
          for (final entry in targetMasteryEffects.entries)
            entry.key: [for (final effect in entry.value) effect.name],
        },
      if (isInCombat) 'armedLitTarget': ?armedLitTarget,
      if (proneTargetAttack case final attack? when isInCombat)
        'proneTargetAttack': {
          'target': attack.target,
          'withinFiveFeet': attack.withinFiveFeet,
        },
      if (isInCombat && vexTargets.containsKey(armedVexTarget))
        'armedVexTarget': ?armedVexTarget,
      if (isInCombat && studiedAttackTargets.isNotEmpty)
        'studiedAttackTargets': studiedAttackTargets,
      if (isInCombat &&
          studiedAttackTargets.containsKey(armedStudiedAttackTarget))
        'armedStudiedAttackTarget': ?armedStudiedAttackTarget,
      if (isInCombat) 'actionSurge': ?actionSurge?.name,
      if (isInCombat && wildResurgenceUsedThisTurn)
        'wildResurgenceUsedThisTurn': true,
      if (isInCombat && primalStrikeUsedThisTurn)
        'primalStrikeUsedThisTurn': true,
      if (isInCombat && eldritchSmiteUsedThisTurn)
        'eldritchSmiteUsedThisTurn': true,
      if (isInCombat && lifedrinkerUsedThisTurn)
        'lifedrinkerUsedThisTurn': true,
      if (isInCombat && divineStrikeUsedThisTurn)
        'divineStrikeUsedThisTurn': true,
      if (isInCombat && cleaveUsedThisTurn) 'cleaveUsedThisTurn': true,
      if (isInCombat && nickUsedThisTurn) 'nickUsedThisTurn': true,
      if (isInCombat) 'lightAttackWeaponId': ?lightAttackWeaponId,
      if (isInCombat && sneakAttackUsedThisTurn)
        'sneakAttackUsedThisTurn': true,
      if (isInCombat && savageAttackerUsedThisTurn)
        'savageAttackerUsedThisTurn': true,
      if (isInCombat && tavernBrawlerPushUsedThisTurn)
        'tavernBrawlerPushUsedThisTurn': true,
      if (isInCombat && punchAndGrabUsedThisTurn)
        'punchAndGrabUsedThisTurn': true,
      if (isInCombat && fleetStepUsedThisTurn) 'fleetStepUsedThisTurn': true,
      if (isInCombat && stepOfWindUsedThisTurn) 'stepOfWindUsedThisTurn': true,
      if (isInCombat && attackRollMadeThisTurn) 'attackRollMadeThisTurn': true,
      if (isInCombat && recklessAttackArmed) 'recklessAttackArmed': true,
      if (isInCombat && brutalStrike != BrutalStrikeState.available)
        'brutalStrike': brutalStrike.name,
      if (isInCombat && frenzyUsedThisTurn) 'frenzyUsedThisTurn': true,
      if (isInCombat && colossusSlayerUsedThisTurn)
        'colossusSlayerUsedThisTurn': true,
      if (isInCombat && superiorHunterPreyUsedThisTurn)
        'superiorHunterPreyUsedThisTurn': true,
      if (isInCombat && hordeBreakerUsedThisTurn)
        'hordeBreakerUsedThisTurn': true,
      if (isInCombat && hurlThroughHellUsedThisTurn)
        'hurlThroughHellUsedThisTurn': true,
      if (isInCombat && pactFamiliarAttackUsedThisTurn)
        'pactFamiliarAttackUsedThisTurn': true,
      if (isInCombat && concentrationStartedThisTurn)
        'concentrationStartedThisTurn': true,
      if (callLightningStorm) 'callLightningStorm': true,
      if (isInCombat && levelledSpellCastThisTurn)
        'levelledSpellCastThisTurn': true,
      if (isInCombat && castingSlotSpentThisTurn)
        'castingSlotSpentThisTurn': true,
      if (isInCombat && quickenedSpellUsedThisTurn)
        'quickenedSpellUsedThisTurn': true,
      if (isInCombat && apotheosisUsedThisTurn) 'apotheosisUsedThisTurn': true,
      if (isInCombat && apotheosisArmed) 'apotheosisArmed': true,
      if (isInCombat && stunningStrikeUsedThisTurn)
        'stunningStrikeUsedThisTurn': true,
      if (isInCombat && selfRestorationUsedThisTurn)
        'selfRestorationUsedThisTurn': true,
      if (isInCombat && steadyAimAttackPending) 'steadyAimAttackPending': true,
      if (isInCombat && flurryAttacksRemaining > 0)
        'flurryAttacksRemaining': flurryAttacksRemaining,
      if (isInCombat && attackActionAttacksRemaining > 0)
        'attackActionAttacksRemaining': attackActionAttacksRemaining,
      if (isInCombat && pactWeaponAttacksRemaining > 0)
        'pactWeaponAttacksRemaining': pactWeaponAttacksRemaining,
      if (isInCombat && beastMultiattackRemaining.isNotEmpty)
        'beastMultiattackRemaining': beastMultiattackRemaining,
      if (isInCombat &&
          beastMultiattackRemaining.isNotEmpty &&
          beastMultiattackSaveUsed)
        'beastMultiattackSaveUsed': true,
      if (isInCombat) 'combatInitiative': ?combatInitiative,
      if (isInCombat) 'readiedAction': ?readiedAction,
      if (isInCombat && turnMovement != null && !turnMovement!.isEmpty)
        'turnMovement': turnMovement!.toJson(),
      if (isInCombat && readiedAction != null) 'readiedEffect': ?readiedEffect,
      if (isInCombat && hasteActionSpent) 'hasteActionSpent': true,
      if (isInCombat && usedCombatActions.isNotEmpty)
        'usedCombatActions': usedCombatActions
            .map((cost) => cost.name)
            .toList(),
      'timeline': timeline.map((event) => event.toJson()).toList(),
      'quiveringPalmTarget': ?quiveringPalmTarget,
      if (overchannelArmed) 'overchannelArmed': true,
      if (overchannelBacklashes > 0)
        'overchannelBacklashes': overchannelBacklashes,
      if (empoweredEvocationUsedSpellIds.isNotEmpty)
        'empoweredEvocationUsedSpellIds': empoweredEvocationUsedSpellIds
            .toList(),
      if (elementalAffinityUsedSpellIds.isNotEmpty)
        'elementalAffinityUsedSpellIds': elementalAffinityUsedSpellIds.toList(),
    };
  }

  static bool validVexTarget(Object? label) =>
      label is String &&
      label.isNotEmpty &&
      label.length <= 60 &&
      label.trim() == label &&
      !RegExp(r'[\x00-\x1f\x7f]').hasMatch(label);

  static List<PendingToppleSave> decodePendingToppleSaves(Object? raw) {
    if (raw is! List) return [];
    final saves = <PendingToppleSave>[];
    for (final entry in raw.take(maximumPendingToppleSaves)) {
      if (entry is! Map) continue;
      final weapon = entry['weapon'];
      final dc = entry['dc'];
      final target = entry['target'];
      if (weapon is! String ||
          weapon.trim().isEmpty ||
          weapon.length > 200 ||
          dc is! int ||
          dc < 1 ||
          dc > 99 ||
          target is! String ||
          (target.isNotEmpty && !validVexTarget(target))) {
        continue;
      }
      saves.add((weapon: weapon, dc: dc, target: target));
    }
    return saves;
  }

  static Map<String, Set<WeaponMastery>> decodeTargetMasteryEffects(
    Object? raw,
  ) {
    if (raw is! Map<String, Object?>) return {};
    final effects = <String, Set<WeaponMastery>>{};
    for (final entry in raw.entries.take(24)) {
      final values = entry.value;
      if (!validVexTarget(entry.key) || values is! List<Object?>) continue;
      final known = {
        for (final type in const [
          WeaponMastery.sap,
          WeaponMastery.slow,
          WeaponMastery.topple,
        ])
          if (values.contains(type.name)) type,
      };
      if (known.isNotEmpty) effects[entry.key] = known;
    }
    return effects;
  }

  factory CharacterSession.fromJson(Map<String, Object?> json) {
    final combatRound = ((json['combatRound'] as int?) ?? 1).clamp(1, 999999);
    final timeStopTurns = json['isInCombat'] == true
        ? ((json['timeStopTurnsRemaining'] as int?) ?? 0).clamp(0, 5)
        : 0;
    final extraTurns = json['isInCombat'] == true
        ? ((json['timeStopExtraTurns'] as int?) ?? 0).clamp(0, combatRound - 1)
        : 0;
    Map<String, int> attackTargets(Object? raw) => {
      if (json['isInCombat'] == true &&
          raw is Map &&
          raw.length <= maximumVexTargets)
        for (final entry in raw.entries)
          if (validVexTarget(entry.key) &&
              entry.value is int &&
              (entry.value == combatRound || entry.value == combatRound + 1))
            entry.key as String: entry.value as int,
    };
    final vex = attackTargets(json['vexTargets']);
    final guiding = attackTargets(json['guidingBoltTargets']);
    final studied = attackTargets(json['studiedAttackTargets']);
    final masteryEffects = decodeTargetMasteryEffects(
      json['targetMasteryEffects'],
    );
    final proneAttack = switch (json['proneTargetAttack']) {
      {'target': final String target, 'withinFiveFeet': final bool nearby}
          when json['isInCombat'] == true &&
              masteryEffects[target]?.contains(WeaponMastery.topple) == true =>
        (target: target, withinFiveFeet: nearby),
      _ => null,
    };
    Set<String> beastUses(String key) {
      final raw = json[key];
      if (raw is! List || raw.length > 16 || raw.any((id) => id is! String)) {
        return {};
      }
      return raw.cast<String>().toSet();
    }

    Map<String, int> beastAttacks() {
      final raw = json['beastMultiattackRemaining'];
      if (raw is! Map ||
          raw.length > 6 ||
          raw.entries.any((e) => e.key is! String || e.value is! int)) {
        return const {};
      }
      return {for (final e in raw.entries) e.key as String: e.value as int};
    }

    List<InventoryItem> items(String key) {
      return (json[key] as List<Object?>)
          .map((item) => InventoryItem.fromJson(item as Map<String, Object?>))
          .toList();
    }

    final palm = json['quiveringPalmTarget'];
    return CharacterSession(
      quiveringPalmTarget:
          palm is String && palm.trim().isNotEmpty && palm.length <= 240
          ? palm.trim()
          : null,
      overchannelArmed: json['overchannelArmed'] == true,
      overchannelBacklashes: json['overchannelBacklashes'] is int
          ? (json['overchannelBacklashes'] as int).clamp(0, 100)
          : 0,
      empoweredEvocationUsedSpellIds:
          (json['empoweredEvocationUsedSpellIds'] as List<Object?>? ?? const [])
              .whereType<String>()
              .toSet(),
      elementalAffinityUsedSpellIds:
          (json['elementalAffinityUsedSpellIds'] as List<Object?>? ?? const [])
              .cast<String>()
              .toSet(),
      levelledSpellCastThisTurn:
          json['levelledSpellCastThisTurn'] as bool? ?? false,
      castingSlotSpentThisTurn:
          json['isInCombat'] == true &&
          json['castingSlotSpentThisTurn'] == true,
      concentrationStartedThisTurn:
          (json['concentrationStartedThisTurn'] ??
              json['moonbeamStartedThisTurn']) ==
          true,
      callLightningStorm: json['callLightningStorm'] == true,
      quickenedSpellUsedThisTurn:
          json['quickenedSpellUsedThisTurn'] as bool? ?? false,
      apotheosisUsedThisTurn: json['apotheosisUsedThisTurn'] as bool? ?? false,
      apotheosisArmed: json['apotheosisArmed'] as bool? ?? false,
      characterState: CharacterState.fromJson(
        json['characterState'] as Map<String, Object?>,
      ),
      inventory: items('inventory'),
      archivedInventory: items('archivedInventory'),
      isInCombat: json['isInCombat'] as bool? ?? false,
      luckyAdvantageArmed: json['luckyAdvantageArmed'] as bool? ?? false,
      combatRound: combatRound,
      thiefReflexesUsed:
          combatRound - extraTurns > 1 && json['thiefReflexesUsed'] == true,
      timeStopTurnsRemaining: timeStopTurns,
      timeStopPending: timeStopTurns > 0 && json['timeStopPending'] == true,
      timeStopExtraTurns: extraTurns,
      vexTargets: vex,
      guidingBoltTargets: guiding,
      armedGuidingBoltTarget:
          guiding.containsKey(json['armedGuidingBoltTarget'])
          ? json['armedGuidingBoltTarget'] as String
          : null,
      targetMasteryEffects: masteryEffects,
      pendingToppleSaves: json['isInCombat'] == true
          ? decodePendingToppleSaves(json['pendingToppleSaves'])
          : const [],
      proneTargetAttack: proneAttack,
      armedLitTarget: switch (json['armedLitTarget'] ??
          json['armedShiningSmiteTarget']) {
        final String target
            when json['isInCombat'] == true && validVexTarget(target) =>
          target,
        _ => null,
      },
      armedVexTarget: vex.containsKey(json['armedVexTarget'])
          ? json['armedVexTarget'] as String
          : null,
      studiedAttackTargets: studied,
      armedStudiedAttackTarget:
          studied.containsKey(json['armedStudiedAttackTarget'])
          ? json['armedStudiedAttackTarget'] as String
          : null,
      combatInitiative: json['combatInitiative'] as int?,
      wildResurgenceUsedThisTurn:
          json['wildResurgenceUsedThisTurn'] as bool? ?? false,
      primalStrikeUsedThisTurn:
          json['primalStrikeUsedThisTurn'] as bool? ?? false,
      eldritchSmiteUsedThisTurn:
          json['eldritchSmiteUsedThisTurn'] as bool? ?? false,
      lifedrinkerUsedThisTurn:
          json['lifedrinkerUsedThisTurn'] as bool? ?? false,
      divineStrikeUsedThisTurn:
          json['divineStrikeUsedThisTurn'] as bool? ?? false,
      pendingClericVitalitySpellId:
          json['pendingClericVitalitySpellId'] as String?,
      cleaveUsedThisTurn: json['cleaveUsedThisTurn'] as bool? ?? false,
      nickUsedThisTurn: json['nickUsedThisTurn'] as bool? ?? false,
      lightAttackWeaponId: json['lightAttackWeaponId'] as String?,
      sneakAttackUsedThisTurn:
          json['sneakAttackUsedThisTurn'] as bool? ?? false,
      savageAttackerUsedThisTurn:
          json['savageAttackerUsedThisTurn'] as bool? ?? false,
      tavernBrawlerPushUsedThisTurn:
          json['tavernBrawlerPushUsedThisTurn'] as bool? ?? false,
      punchAndGrabUsedThisTurn:
          json['isInCombat'] == true &&
          json['punchAndGrabUsedThisTurn'] == true,
      steadyAimAttackPending: json['steadyAimAttackPending'] as bool? ?? false,
      fleetStepUsedThisTurn: json['fleetStepUsedThisTurn'] as bool? ?? false,
      stepOfWindUsedThisTurn: json['stepOfWindUsedThisTurn'] as bool? ?? false,
      attackRollMadeThisTurn: json['attackRollMadeThisTurn'] as bool? ?? false,
      recklessAttackArmed: json['recklessAttackArmed'] as bool? ?? false,
      brutalStrike:
          BrutalStrikeState.values
              .where((state) => state.name == json['brutalStrike'])
              .firstOrNull ??
          BrutalStrikeState.available,
      frenzyUsedThisTurn: json['frenzyUsedThisTurn'] as bool? ?? false,
      colossusSlayerUsedThisTurn:
          json['colossusSlayerUsedThisTurn'] as bool? ?? false,
      superiorHunterPreyUsedThisTurn:
          json['superiorHunterPreyUsedThisTurn'] as bool? ?? false,
      hordeBreakerUsedThisTurn:
          json['hordeBreakerUsedThisTurn'] as bool? ?? false,
      hurlThroughHellUsedThisTurn:
          json['hurlThroughHellUsedThisTurn'] as bool? ?? false,
      pactFamiliarAttackUsedThisTurn:
          json['pactFamiliarAttackUsedThisTurn'] as bool? ?? false,
      stunningStrikeUsedThisTurn:
          json['stunningStrikeUsedThisTurn'] as bool? ?? false,
      selfRestorationUsedThisTurn:
          json['selfRestorationUsedThisTurn'] as bool? ?? false,
      flurryAttacksRemaining: ((json['flurryAttacksRemaining'] as int?) ?? 0)
          .clamp(0, 3),
      attackActionAttacksRemaining:
          ((json['attackActionAttacksRemaining'] as int?) ?? 0).clamp(0, 3),
      pactWeaponAttacksRemaining:
          ((json['pactWeaponAttacksRemaining'] as int?) ?? 0).clamp(0, 2),
      beastMultiattackRemaining: beastAttacks(),
      beastMultiattackSaveUsed: json['beastMultiattackSaveUsed'] == true,
      expendedBeastAttacks: beastUses('expendedBeastAttacks'),
      usedBeastDailyAbilities: beastUses('usedBeastDailyAbilities'),
      srdFamiliars: SrdFamiliar.decodeList(json['srdFamiliars']),
      otherworldlySteeds: OtherworldlySteed.decodeList(
        json['otherworldlySteeds'],
      ),
      formCardStats: json['formCardStats'] == null
          ? null
          : FormCardStats.fromJson(json['formCardStats']),
      formProfile: json['formProfile'] == null
          ? null
          : FormProfile.fromJson(json['formProfile']),
      formConditions: json['formConditions'] == null
          ? null
          : FormConditionState.fromJson(json['formConditions']),
      formHitPoints: json['formHitPoints'] == null
          ? null
          : FormHitPoints.fromJson(json['formHitPoints']),
      beastSwallow: json['beastSwallow'] == null
          ? null
          : BeastSwallowState.fromJson(json['beastSwallow']),
      actionSurge: ActionSurgeState.values
          .where((state) => state.name == json['actionSurge'])
          .firstOrNull,
      readiedAction: json['readiedAction'] as String?,
      readiedEffect: json['readiedEffect'] as String?,
      turnMovement: json['isInCombat'] == true && json['turnMovement'] != null
          ? TurnMovement.fromJson(json['turnMovement'])
          : null,
      hasteActionSpent: json['hasteActionSpent'] == true,
      usedCombatActions: {
        for (final cost in CombatActionCost.values)
          if ((json['usedCombatActions'] as List? ?? const []).contains(
            cost.name,
          ))
            cost,
      },
      timeline: ((json['timeline'] as List<Object?>?) ?? const [])
          .map((event) => SessionEvent.fromJson(event as Map<String, Object?>))
          .toList(),
    );
  }
}
