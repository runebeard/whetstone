import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/character_state.dart';
import '../models/check_roll.dart';
import 'ac_box.dart';
import 'conditions_box.dart';
import 'conditions_dialog.dart';
import 'death_save_box.dart';
import 'hp_box.dart';
import 'initiative_box.dart';
import 'initiative_roll_dialog.dart';
import 'stat_edit_dialog.dart';

class CombatSummary extends StatefulWidget {
  final CharacterState characterState;
  final IncomingDamageType? additionalResistance;
  final Set<IncomingDamageType> additionalResistances;
  final bool needsTypedDamage;
  final int? formArmourClass;
  final int? magicArmourClass;
  final int armourClassBonus;
  final Map<String, String> Function(CharacterState)? conditionProtections;
  final String? magicMovementWard;
  final bool magicItemWebImmunity;
  final int? walkingSpeed;
  final bool matchingClimbAndSwim;
  final bool matchingClimb;
  final int? itemSwimSpeed;
  final ValueChanged<CharacterState> onChanged;
  final ValueChanged<int>? onDamageTaken;
  final FutureOr<CharacterState> Function(CharacterState, int)? resolveDamage;
  final Future<int?> Function(int, IncomingDamageType)? adjustIncomingDamage;
  final int Function()? rollD20;
  final VoidCallback? onInitiativeRollStarted;
  final D20Mode initiativeMode;
  final int initiativeBonus;

  final VoidCallback? onDeathSaveRoll;
  final ValueChanged<int>? onInitiativeRecorded;
  final Future<int?> Function(CheckRoll)? beforeInitiativeRecord;

  const CombatSummary({
    this.onDeathSaveRoll,
    this.onInitiativeRecorded,
    this.beforeInitiativeRecord,
    super.key,
    required this.characterState,
    this.additionalResistance,
    this.additionalResistances = const {},
    this.needsTypedDamage = false,
    this.formArmourClass,
    this.magicArmourClass,
    this.armourClassBonus = 0,
    this.conditionProtections,
    this.magicMovementWard,
    this.magicItemWebImmunity = false,
    this.walkingSpeed,
    this.matchingClimbAndSwim = false,
    this.matchingClimb = false,
    this.itemSwimSpeed,
    required this.onChanged,
    this.onDamageTaken,
    this.resolveDamage,
    this.adjustIncomingDamage,
    this.rollD20,
    this.onInitiativeRollStarted,
    this.initiativeMode = D20Mode.normal,
    this.initiativeBonus = 0,
  });

  @override
  State<CombatSummary> createState() => _CombatSummaryState();
}

class _CombatSummaryState extends State<CombatSummary> {
  final Random random = Random();

  CharacterState get characterState => widget.characterState;

  void changeHp(int newHp) {
    widget.onChanged(
      characterState.copyWith(currentHp: newHp.clamp(0, characterState.maxHp)),
    );
  }

  void addSuccess() {
    if (characterState.deathSaveSuccesses < 3) {
      widget.onChanged(
        characterState.copyWith(
          deathSaveSuccesses: characterState.deathSaveSuccesses + 1,
        ),
      );
    }
  }

  void addFailure() {
    if (characterState.deathSaveFailures < 3) {
      widget.onChanged(
        characterState.copyWith(
          deathSaveFailures: characterState.deathSaveFailures + 1,
        ),
      );
    }
  }

  void removeDeathSaveSuccess() {
    if (characterState.deathSaveSuccesses > 0) {
      widget.onChanged(
        characterState.copyWith(
          deathSaveSuccesses: characterState.deathSaveSuccesses - 1,
        ),
      );
    }
  }

  void removeDeathSaveFailure() {
    if (characterState.deathSaveFailures > 0) {
      widget.onChanged(
        characterState.copyWith(
          deathSaveFailures: characterState.deathSaveFailures - 1,
        ),
      );
    }
  }

  Future<void> applyDamage(
    int damage,
    IncomingDamageType type, {
    bool critical = false,
  }) async {
    var amount = damage;
    final adjust = widget.adjustIncomingDamage;
    if (adjust != null) {
      final adjusted = await adjust(damage, type);
      if (!mounted || adjusted == null) return;
      amount = adjusted;
    }
    final applied = characterState.damageAfterResistance(
      amount,
      type,
      additionalResistance: widget.additionalResistance,
      additionalResistances: widget.additionalResistances,
    );
    if (applied <= 0) return;
    final damaged = characterState.takeDamage(applied, critical: critical);
    final resolved =
        await (widget.resolveDamage?.call(damaged, applied) ?? damaged);
    if (!mounted) return;
    widget.onChanged(resolved);
    widget.onDamageTaken?.call(applied);
  }

  void applyHealing(int healing) {
    if (healing <= 0) return;

    final currentHp = (characterState.currentHp + healing).clamp(
      0,
      characterState.maxHp,
    );

    widget.onChanged(
      characterState.copyWith(
        currentHp: currentHp,
        deathSaveSuccesses: currentHp > 0
            ? 0
            : characterState.deathSaveSuccesses,
        deathSaveFailures: currentHp > 0 ? 0 : characterState.deathSaveFailures,
      ),
    );
  }

  void applyTemporaryHp(int newTemporaryHp) {
    if (newTemporaryHp <= characterState.temporaryHp) return;

    widget.onChanged(characterState.copyWith(temporaryHp: newTemporaryHp));
  }

  void changeMaxHp(int newMaxHp) {
    if (newMaxHp <= characterState.maximumHpBonus) {
      return;
    }

    widget.onChanged(
      characterState.copyWith(
        maxHp: newMaxHp,
        currentHp: characterState.currentHp.clamp(0, newMaxHp),
      ),
    );
  }

  Future<void> editMaxHp(BuildContext context) async {
    final newMaxHp = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        initialValue: characterState.baseMaxHp,
        title: characterState.maximumHpBonus > 0
            ? 'Base maximum HP · Temporary bonuses tracked separately'
            : null,
      ),
    );

    if (newMaxHp != null) {
      changeMaxHp(newMaxHp + characterState.maximumHpBonus);
    }
  }

  Future<void> editArmourClass(BuildContext context) async {
    if (widget.magicArmourClass != null) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Mage Armor'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'shield'),
              child: const Text('Wielding a Shield · +2 AC'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'no-shield'),
              child: const Text('No Shield'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'end'),
              child: const Text('End Mage Armor'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || choice == null || widget.magicArmourClass == null) {
        return;
      }
      if (choice == 'end') {
        widget.onChanged(
          characterState.copyWith(
            activeConditions: {...characterState.activeConditions}
              ..remove(mageArmorCondition),
          ),
        );
      } else if (characterState.mageArmorShieldWielded !=
          (choice == 'shield')) {
        widget.onChanged(
          characterState.copyWith(mageArmorShieldWielded: choice == 'shield'),
        );
      }
      return;
    }
    final newArmourClass = await showDialog<int>(
      context: context,
      builder: (context) =>
          StatEditDialog(initialValue: characterState.armourClass),
    );

    if (newArmourClass != null) {
      widget.onChanged(characterState.copyWith(armourClass: newArmourClass));
    }
  }

  Future<void> editInitiativeModifier(BuildContext context) async {
    final newInitiativeModifier = await showDialog<int>(
      context: context,
      builder: (context) => StatEditDialog(
        initialValue: characterState.initiativeModifier,
        allowNegative: true,
        allowZero: true,
      ),
    );

    if (newInitiativeModifier != null) {
      widget.onChanged(
        characterState.copyWith(initiativeModifier: newInitiativeModifier),
      );
    }
  }

  int rollD20() => widget.rollD20?.call() ?? random.nextInt(20) + 1;

  Future<void> showInitiativeRoll(BuildContext context) async {
    widget.onInitiativeRollStarted?.call();
    final initiative = await showDialog<int>(
      context: context,
      builder: (context) => InitiativeRollDialog(
        beforeRecord: widget.beforeInitiativeRecord,
        initiativeModifier:
            characterState.initiativeModifier -
            characterState.exhaustionPenalty +
            widget.initiativeBonus,
        rollD20: rollD20,
        canRecord: widget.onInitiativeRecorded != null,
        initialMode: widget.initiativeMode,
      ),
    );
    if (mounted && initiative != null) {
      widget.onInitiativeRecorded?.call(initiative);
    }
  }

  Future<void> editConditions(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (context) => ConditionsDialog(
        activeConditions: characterState.activeConditions,
        magicMovementWard: widget.magicMovementWard,
        webWard: widget.magicItemWebImmunity,
        protectedConditions: (conditions) =>
            widget.conditionProtections?.call(
              characterState.copyWith(activeConditions: conditions),
            ) ??
            const {},
        exhaustionLevel: characterState.exhaustionLevel,
        onExhaustionChanged: (level) {
          widget.onChanged(characterState.copyWith(exhaustionLevel: level));
        },
        conditionTurns: characterState.conditionTurns,
        onTimersChanged: (timers) {
          widget.onChanged(characterState.copyWith(conditionTurns: timers));
        },
        onChanged: (conditions) {
          widget.onChanged(
            characterState.copyWith(activeConditions: conditions),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final protections =
        widget.conditionProtections?.call(characterState) ??
        const <String, String>{};
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Combat Summary',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: HpBox(
                    currentHp: characterState.currentHp,
                    maxHp: characterState.maxHp,
                    temporaryHp: characterState.temporaryHp,
                    showDamageType:
                        characterState.hasTimedCondition(mindBlankCondition) ||
                        characterState.hasTimedCondition(metalShellCondition) ||
                        characterState.windWalkCloud ||
                        characterState.activeConditions.contains(
                          superiorDefenseCondition,
                        ) ||
                        widget.needsTypedDamage ||
                        characterState.isRaging ||
                        characterState.hasPoisonProtection ||
                        characterState.fiendishResistance != null ||
                        widget.additionalResistance != null ||
                        widget.additionalResistances.isNotEmpty,
                    onDamage: applyDamage,
                    onCriticalDamage: (damage, type) =>
                        applyDamage(damage, type, critical: true),
                    onHealing: applyHealing,
                    onTemporaryHp: applyTemporaryHp,
                    onLongPress: () {
                      editMaxHp(context);
                    },
                  ),
                ),
                Expanded(
                  child: AcBox(
                    armourClass: characterState.armourClassWithSpellEffects(
                      (widget.magicArmourClass ??
                              widget.formArmourClass ??
                              characterState.armourClass) +
                          widget.armourClassBonus,
                    ),
                    onLongPress:
                        widget.magicArmourClass != null ||
                            widget.formArmourClass == null
                        ? () => editArmourClass(context)
                        : null,
                  ),
                ),
                Expanded(
                  child: InitiativeBox(
                    initiativeModifier:
                        characterState.initiativeModifier +
                        widget.initiativeBonus,
                    onTap: () => showInitiativeRoll(context),
                    onLongPress: () => editInitiativeModifier(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.walkingSpeed case final speed?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Walking Speed: $speed ft.',
                      key: const ValueKey('walking-speed'),
                    ),
                    if (widget.matchingClimbAndSwim &&
                        widget.itemSwimSpeed == null)
                      Text('Climb and Swim Speeds: $speed ft.')
                    else ...[
                      if (widget.matchingClimb || widget.matchingClimbAndSwim)
                        Text('Climb Speed: $speed ft.'),
                      if (widget.itemSwimSpeed case final swim?)
                        Text('Swim Speed: $swim ft.')
                      else if (characterState.hasTimedCondition(
                        freedomOfMovementCondition,
                      ))
                        Text('Swim Speed: $speed ft.'),
                    ],
                  ],
                ),
              ),
            SizedBox(
              height:
                  (MediaQuery.sizeOf(context).width < 500 ? 220 : 150) *
                  max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: DeathSaveBox(
                      successes: characterState.deathSaveSuccesses,
                      failures: characterState.deathSaveFailures,
                      isActive: characterState.currentHp == 0,
                      onRoll: characterState.canRollDeathSave
                          ? widget.onDeathSaveRoll
                          : null,
                      onSuccessTap: addSuccess,
                      onFailureTap: addFailure,
                      onSuccessLongPress: removeDeathSaveSuccess,
                      onFailureLongPress: removeDeathSaveFailure,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ConditionsBox(
                      exhaustionLevel: characterState.exhaustionLevel,
                      activeConditions: {
                        for (final condition in characterState.activeConditions)
                          protections.containsKey(condition)
                              ? '$condition (suppressed)'
                              : condition,
                      },
                      onTap: () => editConditions(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
