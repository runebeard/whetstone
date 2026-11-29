import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/origin_timed_traits.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/widgets/dialogue_action_button.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'ending Dragonborn Flight preserves independent Sorcerer Dragon Wings',
    (tester) async {
      final c = withOriginGrants(
        origins
            .baseline(
              origins.makeOrigin(
                species: 'dragonborn',
                characterClass: 'Sorcerer',
                choices: {'lineage': 'Red'},
              ),
            )
            .copyWith(level: 14, subclasses: {'Sorcerer': 'Draconic Sorcery'}),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {draconicFlightCondition, dragonWingsCondition},
          conditionTurns: {
            draconicFlightCondition: 100,
            dragonWingsCondition: 600,
          },
          resourceValues: {'${originGrantPrefix}flight': 0},
        ),
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('origin-trait-flight')),
      );
      await helpers.tap(tester, find.text('Advance minutes'));
      await helpers.tap(tester, find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(s.characterState.conditionTurns[draconicFlightCondition], 100);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('origin-trait-flight')),
      );
      await helpers.tap(tester, find.text('End Draconic Flight'));
      expect(s.characterState.activeConditions, contains(dragonWingsCondition));
      expect(s.characterState.conditionTurns[dragonWingsCondition], 600);
      expect(
        s.characterState.activeConditions,
        isNot(contains(draconicFlightCondition)),
      );
      expect(s.characterState.resourceValues['${originGrantPrefix}flight'], 0);
      expect(tester.takeException(), isNull);
    },
  );

  for (final trait in originTimedTraits) {
    final c = withOriginGrants(
      origins
          .baseline(
            origins.makeOrigin(
              species: trait.species,
              choices: {'lineage': 'Red'},
            ),
          )
          .copyWith(level: 5),
    );
    for (final combat in [false, true]) {
      testWidgets(
        '${trait.condition} combat=$combat tracks use, timer, reload and free ending',
        (tester) async {
          var s = lucky.sessionFor(c, combat: combat);
          final dice = SequenceDiceRoller([]);
          await lucky.show(tester, c, s, dice, (value) => s = value);
          final control = find.byKey(
            ValueKey('origin-trait-${trait.resource}'),
          );
          await helpers.tap(tester, control);
          await helpers.tap(tester, find.text('Close'));
          expect(s.usedCombatActions, isEmpty);
          expect(s.characterState.activeConditions, isEmpty);
          await helpers.tap(tester, control);
          await helpers.tap(tester, find.text('Activate ${trait.condition}'));
          final pool = c.resources.singleWhere((r) => r.id == trait.resourceId);
          expect(s.characterState.resourceValues[pool.id], pool.maximum - 1);
          expect(s.characterState.conditionTurns[trait.condition], 100);
          expect(
            s.usedCombatActions,
            combat ? {CombatActionCost.bonusAction} : isEmpty,
          );
          s = CharacterSession.fromJson(s.toJson());
          await lucky.show(tester, c, s, dice, (value) => s = value);
          if (combat) {
            await helpers.tap(tester, find.text('Next Turn'));
            expect(s.characterState.conditionTurns[trait.condition], 99);
            // Leaving combat retains the 10-minute trait.
            await helpers.tap(tester, find.text('End Combat'));
            expect(
              s.characterState.activeConditions,
              contains(trait.condition),
            );
          }
          await helpers.tap(tester, control);
          await helpers.tap(tester, find.text('Advance minutes'));
          await tester.enterText(find.byType(TextField), '3');
          await helpers.tap(tester, find.byType(DialogueActionButton));
          expect(
            s.characterState.conditionTurns[trait.condition],
            combat ? 69 : 70,
          );
          await helpers.tap(tester, control);
          await helpers.tap(tester, find.text('End ${trait.condition}'));
          expect(
            s.characterState.activeConditions,
            isNot(contains(trait.condition)),
          );
          expect(
            s.characterState.conditionTurns.containsKey(trait.condition),
            isFalse,
          );
          expect(s.characterState.resourceValues[pool.id], pool.maximum - 1);
          expect(s.usedCombatActions, isEmpty);
          expect(dice.index, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('${trait.condition} elapsed time expires without a refund', (
      tester,
    ) async {
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {trait.condition},
          conditionTurns: {trait.condition: 15},
          resourceValues: {trait.resourceId: 0},
        ),
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      final control = find.byKey(ValueKey('origin-trait-${trait.resource}'));
      await helpers.tap(tester, control);
      await helpers.tap(tester, find.text('Advance minutes'));
      await tester.enterText(find.byType(TextField), '2');
      await helpers.tap(tester, find.byType(DialogueActionButton));
      expect(
        s.characterState.activeConditions,
        isNot(contains(trait.condition)),
      );
      expect(s.characterState.resourceValues[trait.resourceId], 0);
      await helpers.tap(tester, control);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Activate ${trait.condition}'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Close'));
      expect(tester.takeException(), isNull);
    });

    for (final type in RestType.values) {
      test(
        '${trait.condition} ends on ${type.label} without altering unrelated conditions',
        () {
          final before = CharacterState.fromCharacter(c).copyWith(
            activeConditions: {trait.condition, 'Poisoned'},
            conditionTurns: {trait.condition: 100},
            resourceValues: {trait.resourceId: 0},
          );
          final plan = RestPlan.forCharacter(
            type: type,
            character: c,
            currentState: before,
          );
          expect(plan.updatedState.activeConditions, {'Poisoned'});
          expect(
            plan.updatedState.conditionTurns.containsKey(trait.condition),
            isFalse,
          );
          expect(
            plan.updatedState.resourceValues[trait.resourceId],
            type == RestType.longRest
                ? c.resources
                      .singleWhere((r) => r.id == trait.resourceId)
                      .maximum
                : 0,
          );
        },
      );
    }

    for (final blocked in ['Stunned', 'Bonus Action']) {
      testWidgets('${trait.condition} cannot activate with $blocked', (
        tester,
      ) async {
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(
            c,
          ).copyWith(activeConditions: {if (blocked == 'Stunned') 'Stunned'}),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: {
            if (blocked == 'Bonus Action') CombatActionCost.bonusAction,
          },
        );
        await lucky.show(
          tester,
          c,
          s,
          SequenceDiceRoller([]),
          (value) => s = value,
        );
        await helpers.tap(
          tester,
          find.byKey(ValueKey('origin-trait-${trait.resource}')),
        );
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(
                  FilledButton,
                  'Activate ${trait.condition}',
                ),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(tester, find.text('Close'));
        expect(
          s.characterState.activeConditions,
          isNot(contains(trait.condition)),
        );
      });
    }
  }

  testWidgets(
    'Flight ends on incapacitation and stale ineligible flight is removed on reload',
    (tester) async {
      final c = withOriginGrants(
        origins
            .baseline(
              origins.makeOrigin(
                species: 'dragonborn',
                choices: {'lineage': 'Red'},
              ),
            )
            .copyWith(level: 5),
      );
      final active = CharacterState.fromCharacter(c).copyWith(
        activeConditions: {draconicFlightCondition},
        conditionTurns: {draconicFlightCondition: 100},
        resourceValues: {'${originGrantPrefix}flight': 0},
      );
      final stunned = active.copyWith(
        activeConditions: {draconicFlightCondition, 'Stunned'},
      );
      final normalized = normalizeOriginTimedTraits(c, stunned);
      expect(normalized.activeConditions, {'Stunned'});
      expect(
        normalized.conditionTurns.containsKey(draconicFlightCondition),
        isFalse,
      );
      expect(normalized.resourceValues['${originGrantPrefix}flight'], 0);
      final lowLevel = withOriginGrants(c.copyWith(level: 4));
      var s = CharacterSession(
        characterState: active,
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(
        tester,
        lowLevel,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      expect(find.byKey(const ValueKey('origin-trait-flight')), findsNothing);
      expect(s.characterState.activeConditions, isEmpty);
      expect(s.characterState.conditionTurns, isEmpty);
    },
  );
}
