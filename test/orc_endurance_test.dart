import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'orc_adrenaline_test.dart' as orc;
import 'support/sequence_dice_roller.dart';

Future<void> damage(WidgetTester tester, int amount) async {
  await helpers.tap(tester, find.byType(HpBox));
  await tester.enterText(find.byType(TextField), '$amount');
  await helpers.tap(tester, find.text('🗡 Damage'));
  if (find.text('Apply damage').evaluate().isNotEmpty) {
    await helpers.tap(tester, find.text('Apply damage'));
  }
}

void main() {
  for (final roll in [3, 17]) {
    testWidgets('Relentless Rage resolves before Orc Endurance roll=$roll', (
      tester,
    ) async {
      final c = withOriginGrants(
        origins
            .baseline(
              origins.makeOrigin(species: 'orc', characterClass: 'Barbarian'),
            )
            .copyWith(level: 11),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          currentHp: 3,
          activeConditions: {ragingCondition},
          conditionTurns: {ragingCondition: 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([roll]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await damage(tester, 5);
      await helpers.tap(tester, find.text('Roll Relentless Rage save'));
      if (roll == 3) {
        await helpers.tap(tester, find.text('Use Endurance · Remain at 1 HP'));
        expect(s.characterState.currentHp, 1);
        expect(s.characterState.resourceValues[orc.enduranceId], 0);
      } else {
        expect(find.text('Use Endurance · Remain at 1 HP'), findsNothing);
        expect(s.characterState.currentHp, c.maxHp);
        expect(s.characterState.resourceValues[orc.enduranceId], 1);
      }
      expect(s.characterState.relentlessRageAttempts, 1);
      expect(s.characterState.isRaging, isTrue);
      expect(dice.index, 1);
    });
  }

  for (final combat in [false, true]) {
    testWidgets(
      'Endurance combat=$combat is optional, spends no actions and persists',
      (tester) async {
        final c = withOriginGrants(
          origins.baseline(origins.makeOrigin(species: 'orc')),
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(
            c,
          ).copyWith(currentHp: 4, temporaryHp: 2),
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
          usedCombatActions: combat
              ? {CombatActionCost.action, CombatActionCost.reaction}
              : {},
        );
        final dice = SequenceDiceRoller([]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await damage(tester, 6);
        expect(
          s.characterState.currentHp,
          4,
        ); // No partial commit while choosing.
        await helpers.tap(tester, find.text('Use Endurance · Remain at 1 HP'));
        expect(s.characterState.currentHp, 1);
        expect(s.characterState.temporaryHp, 0);
        expect(s.characterState.resourceValues[orc.enduranceId], 0);
        expect(s.characterState.resourceValues[orc.adrenalineId], 2);
        expect(
          s.usedCombatActions,
          combat
              ? {CombatActionCost.action, CombatActionCost.reaction}
              : isEmpty,
        );
        expect(
          s.timeline.any((e) => e.title == 'Relentless Endurance'),
          isTrue,
        );
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await damage(tester, 1);
        expect(find.text('Use Endurance · Remain at 1 HP'), findsNothing);
        expect(s.characterState.currentHp, 0);
        expect(dice.index, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('declining Endurance applies damage and keeps its use', (
    tester,
  ) async {
    final c = withOriginGrants(
      origins.baseline(origins.makeOrigin(species: 'orc')),
    );
    var s = lucky.sessionFor(c, combat: true);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await damage(tester, 10);
    await helpers.tap(tester, find.text('Take damage normally'));
    expect(s.characterState.currentHp, 0);
    expect(s.characterState.resourceValues[orc.enduranceId], 1);
    expect(s.timeline.where((e) => e.title == 'Relentless Endurance'), isEmpty);
  });

  for (final (hp, temp, amount, ward, shouldOffer) in [
    (
      4,
      2,
      16,
      false,
      false,
    ), // Massive damage, exact threshold after temporary HP.
    (4, 2, 15, false, true),
    (0, 0, 1, false, false), // Already at zero, ordinary death-save failure.
    (4, 0, 2, false, false), // Nonlethal damage.
    (4, 0, 5, true, false), // Death Ward protects without spending Endurance.
  ]) {
    testWidgets(
      'Endurance threshold hp=$hp temp=$temp damage=$amount ward=$ward',
      (tester) async {
        final c = withOriginGrants(
          origins.baseline(origins.makeOrigin(species: 'orc')),
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            currentHp: hp,
            temporaryHp: temp,
            activeConditions: {if (ward) deathWardCondition},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        await lucky.show(
          tester,
          c,
          s,
          SequenceDiceRoller([]),
          (value) => s = value,
        );
        await damage(tester, amount);
        if (shouldOffer) {
          await helpers.tap(
            tester,
            find.text('Use Endurance · Remain at 1 HP'),
          );
          expect(s.characterState.currentHp, 1);
          expect(s.characterState.resourceValues[orc.enduranceId], 0);
        } else {
          expect(find.text('Use Endurance · Remain at 1 HP'), findsNothing);
          expect(s.characterState.resourceValues[orc.enduranceId], 1);
          expect(
            s.characterState.currentHp,
            ward ? 1 : (hp - (amount - temp)).clamp(0, 10),
          );
          if (hp == 0) expect(s.characterState.deathSaveFailures, 1);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final roll in [3, 17]) {
    testWidgets(
      'Endurance retains concentration for the actual damage save roll=$roll',
      (tester) async {
        final c =
            withOriginGrants(
              origins.baseline(origins.makeOrigin(species: 'orc')),
            ).copyWith(
              spells: [
                const Spell(
                  id: 'focus',
                  name: 'Detect Magic',
                  level: 1,
                  prepared: true,
                  concentration: true,
                  summary: 'Tracked focus',
                ),
              ],
            );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            currentHp: 3,
            concentrationSpellId: 'focus',
            concentrationTarget: 'The chamber',
            concentrationTurnsRemaining: 70,
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([roll]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await damage(tester, 5);
        await helpers.tap(tester, find.text('Use Endurance · Remain at 1 HP'));
        expect(s.characterState.currentHp, 1);
        expect(s.characterState.concentrationTarget, 'The chamber');
        expect(s.characterState.concentrationTurnsRemaining, 70);
        expect(find.text('Concentration Save'), findsOneWidget);
        await helpers.tap(tester, find.text('Roll Save'));
        expect(
          s.characterState.concentrationSpellId,
          roll >= 10 ? 'focus' : isNull,
        );
        expect(s.characterState.resourceValues[orc.enduranceId], 0);
        expect(dice.index, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
