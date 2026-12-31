import 'ability.dart';
import 'built_in_class.dart';
import 'character.dart';
import 'check_roll.dart';
import 'character_resource.dart';
import 'character_state.dart';
import 'petrification_progress.dart';
import 'spell_slots.dart';
import 'spell.dart';

enum RestType {
  shortRest('Short Rest'),
  longRest('Long Rest');

  final String label;

  const RestType(this.label);
}

class RestPlan {
  final RestType type;
  final CharacterState updatedState;
  final List<String> changes;

  const RestPlan({
    required this.type,
    required this.updatedState,
    required this.changes,
  });

  bool get hasChanges => changes.isNotEmpty;

  int sorcerousRestorationAmount(Character character) {
    final level = character.levelInClass('Sorcerer');
    if (type != RestType.shortRest || level < 5) return 0;
    final points = character.resources
        .where((r) => r.id == sorceryPointsResourceId)
        .firstOrNull;
    final use = character.resources
        .where((r) => r.id == sorcerousRestorationResourceId)
        .firstOrNull;
    if (points == null ||
        use == null ||
        (updatedState.resourceValues[use.id] ?? use.initialValue) < 1) {
      return 0;
    }
    final current =
        updatedState.resourceValues[points.id] ?? points.initialValue;
    return (points.maximum - current).clamp(0, level ~/ 2);
  }

  RestPlan recoverSorceryPoints(Character character) {
    final amount = sorcerousRestorationAmount(character);
    if (amount == 0) return this;
    final points = character.resources.singleWhere(
      (r) => r.id == sorceryPointsResourceId,
    );
    final use = character.resources.singleWhere(
      (r) => r.id == sorcerousRestorationResourceId,
    );
    final current =
        updatedState.resourceValues[points.id] ?? points.initialValue;
    return RestPlan(
      type: type,
      updatedState: updatedState.copyWith(
        resourceValues: {
          ...updatedState.resourceValues,
          points.id: current + amount,
          use.id: (updatedState.resourceValues[use.id] ?? use.initialValue) - 1,
        },
      ),
      changes: [
        ...changes,
        'Sorcerous Restoration: $current → ${current + amount} Sorcery Points · One use spent',
      ],
    );
  }

  static int hitDieFor(Character character) =>
      BuiltInClass.named(character.characterClass)?.hitDie ?? 8;

  static int availableHitDice(Character character, CharacterState state) =>
      availableHitDiceBySize(character, state).values.fold(0, (a, b) => a + b);

  static Map<int, int> totalHitDiceBySize(Character character) {
    if (!character.tracksHitDice) return const {};
    final primaryDie = hitDieFor(character);
    final totals = <int, int>{primaryDie: character.level};
    for (final entry in character.additionalClassLevels.entries) {
      final extra = BuiltInClass.named(entry.key);
      if (extra == null || entry.value <= 0) continue;
      totals.update(primaryDie, (count) => count - entry.value);
      totals.update(
        extra.hitDie,
        (count) => count + entry.value,
        ifAbsent: () => entry.value,
      );
    }
    return totals;
  }

  static Map<int, int> availableHitDiceBySize(
    Character character,
    CharacterState state,
  ) {
    final primaryDie = hitDieFor(character);
    final totals = totalHitDiceBySize(character);
    return {
      for (final entry in totals.entries)
        entry.key:
            (entry.value -
                    (state.hitDiceSpentBySize[entry.key] ?? 0) -
                    (entry.key == primaryDie ? state.legacyHitDiceSpent : 0))
                .clamp(0, entry.value < 0 ? 0 : entry.value),
    };
  }

  RestPlan spendHitDice({
    required Character character,
    int count = 0,
    Map<int, int>? countsBySize,
    required DiceRoller roller,
  }) {
    if (type != RestType.shortRest ||
        updatedState.exhaustionLevel >= 6 ||
        updatedState.currentHp <= 0 ||
        updatedState.currentHp >= updatedState.maxHp) {
      return this;
    }
    final constitution = character.abilityModifierFor(Ability.constitution);
    final primaryDie = hitDieFor(character);
    final requested = countsBySize ?? {primaryDie: count};
    final available = availableHitDiceBySize(character, updatedState);
    final spent = {...updatedState.hitDiceSpentBySize};
    var hp = updatedState.currentHp;
    final descriptions = <String>[];
    for (final entry in requested.entries) {
      final sides = entry.key;
      final limit = entry.value.clamp(0, available[sides] ?? 0);
      final rolls = <int>[];
      while (rolls.length < limit && hp < updatedState.maxHp) {
        final roll =
            updatedState.hasEffectiveTimedSpellCondition(
              potionVitalityCondition,
            )
            ? sides
            : roller.rollDie(sides);
        rolls.add(roll);
        hp +=
            ((roll + constitution) *
                    (character.magicItemDoubleHitDiceHealing ? 2 : 1))
                .clamp(0, updatedState.maxHp - hp);
      }
      if (rolls.isEmpty) continue;
      spent.update(
        sides,
        (count) => count + rolls.length,
        ifAbsent: () => rolls.length,
      );
      descriptions.add('${rolls.length}d$sides rolled: ${rolls.join(', ')}');
    }
    if (descriptions.isEmpty) return this;
    if (updatedState.legacyHitDiceSpent > 0) {
      final legacy = updatedState.legacyHitDiceSpent;
      spent.update(
        primaryDie,
        (count) => count + legacy,
        ifAbsent: () => legacy,
      );
    }
    return RestPlan(
      type: type,
      updatedState: updatedState.copyWith(
        currentHp: hp,
        hitDiceSpent: 0,
        hitDiceSpentBySize: spent,
      ),
      changes: [
        ...changes,
        'Hit points: ${updatedState.currentHp} → $hp '
            '(${descriptions.join(' · ')})',
      ],
    );
  }

  factory RestPlan.forCharacter({
    required RestType type,
    required Character character,
    required CharacterState currentState,
    int? durationTurns,
  }) {
    if (currentState.exhaustionLevel >= 6) {
      return RestPlan(
        type: type,
        updatedState: currentState,
        changes: const [],
      );
    }
    final changes = <String>[];
    final elapsedTurns =
        durationTurns ??
        (type == RestType.shortRest
            ? 600
            : character.origin?.speciesId == 'elf'
            ? 2400
            : 4800);
    final lightsBefore = currentState.spellLights;
    currentState = currentState.advanceSpellLights(elapsedTurns);
    for (final light in lightsBefore) {
      if (light.turns <= elapsedTurns) changes.add('Ended ${light.label}');
    }
    final feastBefore = currentState.feastBonus;
    currentState = currentState.advanceFeastTime(elapsedTurns);
    if (currentState.feastBonus != feastBefore) {
      changes.add(
        'Heroes’ Feast bonus: +$feastBefore → +${currentState.feastBonus} HP',
      );
    }
    final aidBefore = currentState.aidBonus;
    currentState = currentState.advanceAidTime(elapsedTurns);
    if (currentState.aidBonus != aidBefore) {
      changes.add('Aid bonus: +$aidBefore → +${currentState.aidBonus} HP');
    }
    final interventionRests = type == RestType.longRest
        ? (currentState.divineInterventionRestsRemaining - 1).clamp(0, 8)
        : currentState.divineInterventionRestsRemaining;
    if (interventionRests != currentState.divineInterventionRestsRemaining) {
      changes.add(
        'Divine Intervention: $interventionRests Long Rests remaining',
      );
    }
    final exhaustion =
        type == RestType.longRest || character.levelInClass('Ranger') >= 10
        ? (currentState.exhaustionLevel - 1).clamp(0, 6)
        : currentState.exhaustionLevel;
    if (exhaustion != currentState.exhaustionLevel) {
      changes.add('Exhaustion: ${currentState.exhaustionLevel} → $exhaustion');
    }
    final resourceValues = {...currentState.resourceValues};
    final restConditions = {...currentState.activeConditions}
      ..removeAll({
        dashingCondition,
        dodgingCondition,
        disengagingCondition,
        divineSenseCondition,
        sacredWeaponCondition,
        smiteOfProtectionCondition,
        shieldSpellCondition,
        holyNimbusCondition,
        ragingCondition,
        recklessAttackCondition,
        steadyAimCondition,
        superiorDefenseCondition,
        innateSorceryCondition,
        dragonWingsCondition,
        dragonCompanionCondition,
        stonecunningCondition,
        draconicFlightCondition,
        largeFormCondition,
        naturesVeilCondition,
        broomLightLoadCondition,
        broomHeavyLoadCondition,
      });
    restConditions.removeWhere(
      (c) =>
          c.startsWith(hunterMultiattackDefensePrefix) ||
          c.startsWith(hunterSuperiorDefensePrefix),
    );
    final concentrating = currentState.activeConcentrationSpellFor(character);
    final isMark =
        concentrating != null &&
        Spell.normalizedName(concentrating.name) == "hunter's mark";
    final concentrationTurns = concentrating == null
        ? null
        : currentState.concentrationTurnsRemaining;
    final concentrationRemaining = concentrationTurns == null
        ? null
        : (concentrationTurns - elapsedTurns).clamp(0, concentrationTurns);
    final endConcentration =
        concentrationRemaining == 0 ||
        (isMark &&
            type == RestType.longRest &&
            character.origin?.speciesId != 'elf');
    if (concentrating != null &&
        (endConcentration || concentrationRemaining != null)) {
      final name = isMark ? 'Hunter’s Mark' : concentrating.name;
      changes.add(
        endConcentration
            ? '$name concentration ended'
            : '$name: $concentrationRemaining six-second turns remain after rest',
      );
      if (endConcentration &&
          concentrating.isFleshToStone &&
          PetrificationProgress.fromLabel(
                currentState.concentrationTarget,
              )?.petrified ==
              true) {
        changes.add(
          '${currentState.concentrationAffectedTargets.join(', ')} remains Petrified until Greater Restoration or similar magic ends the condition.',
        );
      }
    }
    final wardTurns = currentState.conditionTurns[deathWardCondition];
    final wardRemaining = wardTurns == null ? null : wardTurns - elapsedTurns;
    if ((wardRemaining != null && wardRemaining <= 0) ||
        (wardTurns == null && type == RestType.longRest)) {
      restConditions.remove(deathWardCondition);
    }
    final timedSpellTurns = {
      for (final effect in [
        longstriderCondition,
        darkvisionSpellCondition,
        seeInvisibilityCondition,
        featherFallCondition,
        hasteLethargyCondition,
        jumpSpellCondition,
        waterBreathingCondition,
        waterWalkCondition,
        poisonProtectionCondition,
        mageArmorCondition,
        mirrorImageCondition,
        ?currentState.activeSanctuary,
        ?currentState.activeWardingBond,
        foresightCondition,
        glibnessCondition,
        nondetectionCondition,
        passwallCondition,
        ropeTrickCondition,
        ...currentState.activeMagicCircles,
        ...currentState.activeForcecages,
        ...currentState.activeCorpseConversations.map((entry) => entry.key),
        boonPeerlessAimUsedCondition,
        boonBlinkStepsReadyCondition,
        potionHeroismCondition,
        potionHeroismTemporaryHpCondition,
        ...utilityPotionConditions,
        potionThoughtsReadThisTurn,
        poisonPotionCondition,
        enemyDetectionWandCondition,
        bootsSpeedCondition,
        gemSeeingCondition,
        wingedBootsCondition,
        insectStaffCloudCondition,
        if (currentState.hasTimedCondition(poisonPotionCondition) &&
            currentState.conditionTurns[poisonPotionCondition] ==
                currentState.conditionTurns['Poisoned'])
          'Poisoned',
        metalShellCondition,
        ...currentState.activeConditions.where(
          (condition) => condition.startsWith(potionResistancePrefix),
        ),
        wandWonderShrinkCondition,
        ...currentState.recentCorpseTargets,
        ...currentState.activeForbiddances.where(
          currentState.conditionTurns.containsKey,
        ),
        ...currentState.activePrivateSanctums.where(
          currentState.conditionTurns.containsKey,
        ),
        telepathicBondCondition,
        etherealnessCondition,
        windWalkCondition,
        windWalkReturningCondition,
        windWalkTransformingCondition,
        windWalkDescentCondition,
        if (currentState.windWalkShiftCondition case final shift?
            when currentState.conditionTurns['Stunned'] ==
                currentState.conditionTurns[shift])
          'Stunned',
        mindBlankCondition,
        trueSeeingCondition,
        comprehendLanguagesCondition,
        tonguesCondition,
        speakWithAnimalsCondition,
        speakWithPlantsCondition,
        ?currentState.activeDisguiseSelf,
        blinkCondition,
        blinkRolledCondition,
        blinkEtherealCondition,
        warmFireShieldCondition,
        chillFireShieldCondition,
        resistanceCantripUsedCondition,
        produceFlameCondition,
        shillelaghCondition,
        magicWeaponCondition,
        barkskinCondition,
        freedomOfMovementCondition,
        regenerateCondition,
      ])
        if (restConditions.contains(effect))
          effect: (currentState.conditionTurns[effect] ?? 0) - elapsedTurns,
    };
    for (final entry in timedSpellTurns.entries) {
      if (entry.value <= 0) restConditions.remove(entry.key);
    }
    final ended = currentState.activeConditions.difference(restConditions);
    if (ended.isNotEmpty) changes.add('Ended ${ended.join(', ')}');

    for (final resource in character.resources) {
      if (resource.id == divineInterventionResourceId &&
          interventionRests > 0) {
        resourceValues[resource.id] = 0;
        continue;
      }
      final currentValue = resourceValues[resource.id] ?? resource.initialValue;
      final int recovered;
      if (_recovers(resource.rechargePeriod, type)) {
        recovered = resource.maximum;
      } else if (type == RestType.shortRest &&
          (resource.id == rageResourceId ||
              resource.id == wildShapeResourceId ||
              resource.id == secondWindResourceId ||
              resource.id == clericChannelDivinityId ||
              resource.id == paladinChannelDivinityId)) {
        recovered = (currentValue + 1).clamp(0, resource.maximum);
      } else {
        continue;
      }
      if (currentValue < recovered) {
        changes.add('${resource.name}: $currentValue → $recovered');
        resourceValues[resource.id] = recovered;
      }
    }

    var currentHp = currentState.currentHp;
    var temporaryHp = currentState.temporaryHp;
    var deathSaveSuccesses = currentState.deathSaveSuccesses;
    var deathSaveFailures = currentState.deathSaveFailures;
    if (currentState.hasTimedCondition(regenerateCondition) &&
        currentState.deathSaveFailures < 3 &&
        currentHp < currentState.maxHp) {
      final elapsed = (currentState.conditionTurns[regenerateCondition]! - 1)
          .clamp(0, elapsedTurns);
      final healing = elapsed.clamp(0, currentState.maxHp - currentHp);
      currentHp += healing;
      if (healing > 0) {
        deathSaveSuccesses = 0;
        deathSaveFailures = 0;
        changes.add('Regenerate restored $healing HP during the rest');
      }
    }

    final hitDiceSpent = currentState.hitDiceSpent;
    if (currentState.relentlessRageAttempts > 0) {
      changes.add('Relentless Rage save DC reset to 10');
    }
    if (type == RestType.longRest) {
      for (var level = 1; level <= 5; level++) {
        final removed = resourceValues.remove(fontOfMagicSlotId(level));
        if (removed != null && removed > 0) {
          changes.add(
            'Font of Magic: $removed created level $level slots expired',
          );
        }
      }
      if (currentState.naturalRecoveryUsed) {
        changes.add('Natural Recovery restored');
      }
      if (currentState.naturalRecoveryCastUsed) {
        changes.add('Natural Recovery free cast restored');
      }
      if (resourceValues.remove(wildResurgenceSlot.id) != null) {
        changes.add('Wild Resurgence slot creation restored');
      }
      for (final slot in natureMagicianSlots) {
        if (resourceValues.remove(slot.id) != null) {
          changes.add('Nature Magician restored');
        }
      }
      if (currentState.wildShapeForm != null) changes.add('Wild Shape ended');
      if (currentState.wildCompanion != null) {
        changes.add('Wild Companion dismissed');
      }
      if (currentState.persistentRageRecoveryUsed) {
        changes.add('Persistent Rage recovery restored');
      }
      if (hitDiceSpent > 0) {
        changes.add('Recovered $hitDiceSpent Hit Dice');
      }
      if (currentHp < currentState.maxHp) {
        changes.add('Hit points: $currentHp → ${currentState.maxHp}');
        currentHp = currentState.maxHp;
      }
      if (temporaryHp > 0) {
        changes.add('Temporary hit points: $temporaryHp → 0');
        temporaryHp = 0;
      }
      if (deathSaveSuccesses > 0 || deathSaveFailures > 0) {
        changes.add('Death saves cleared');
        deathSaveSuccesses = 0;
        deathSaveFailures = 0;
      }
    }

    if (type == RestType.shortRest && character.levelInClass('Wizard') >= 5) {
      changes.add('Memorize Spell available');
    }
    if (character.hasFiendishResilience) {
      changes.add('Fiendish Resilience choice available');
    }
    return RestPlan(
      type: type,
      updatedState: currentState.endDragonCompanion().copyWith(
        prayerHealingReceived: type == RestType.longRest
            ? false
            : currentState.prayerHealingReceived,
        bootsSpeedTurnsAvailable: type == RestType.longRest ? 100 : null,
        searingSmites: const [],
        clearConcentration: endConcentration,
        concentrationTurnsRemaining: concentrationRemaining,
        exhaustionLevel: exhaustion,
        divineInterventionRestsRemaining: interventionRests,
        fiendishResilienceAvailable: character.hasFiendishResilience,
        clearFiendishResistance: !character.hasFiendishResilience,
        memorizeSpellAvailable:
            type == RestType.shortRest && character.levelInClass('Wizard') >= 5,
        hunterPreyChoiceAvailable: character.hasHunterSubclass,
        hunterDefenseChoiceAvailable: character.hasDefensiveTactics,
        activeConditions: restConditions,
        conditionTurns: {
          ...currentState.conditionTurns,
          if (wardRemaining != null && wardRemaining > 0)
            deathWardCondition: wardRemaining,
          for (final entry in timedSpellTurns.entries)
            if (entry.value > 0) entry.key: entry.value,
        },
        currentHp: currentHp,
        hitDiceSpent: type == RestType.longRest
            ? 0
            : currentState.legacyHitDiceSpent,
        hitDiceSpentBySize: type == RestType.longRest
            ? const {}
            : currentState.hitDiceSpentBySize,
        relentlessRageAttempts: 0,
        persistentRageRecoveryUsed:
            type == RestType.shortRest &&
            currentState.persistentRageRecoveryUsed,
        temporaryHp: temporaryHp,
        clearWildShape: type == RestType.longRest,
        clearWildCompanion: type == RestType.longRest,
        naturalRecoveryUsed:
            type == RestType.shortRest && currentState.naturalRecoveryUsed,
        naturalRecoveryCastUsed:
            type == RestType.shortRest && currentState.naturalRecoveryCastUsed,
        deathSaveSuccesses: deathSaveSuccesses,
        deathSaveFailures: deathSaveFailures,
        resourceValues: resourceValues,
      ),
      changes: changes,
    );
  }

  static bool _recovers(RechargePeriod rechargePeriod, RestType restType) {
    return switch ((rechargePeriod, restType)) {
      (RechargePeriod.shortRest, _) => true,
      (RechargePeriod.longRest, RestType.longRest) => true,
      _ => false,
    };
  }
}
