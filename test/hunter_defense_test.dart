import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_prey_test.dart' as prey;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_training_test.dart' as training;
import 'support/sequence_dice_roller.dart';

Character hunter() => withBuiltInSpellGrants(
  prey
      .hunter(prey: HunterPrey.hordeBreaker)
      .copyWith(level: 7, hunterDefense: HunterDefense.multiattackDefense),
);
Future<void> record(WidgetTester tester, String name) async {
  await helpers.tap(
    tester,
    find.byKey(const ValueKey('hunter-multiattack-defense')),
  );
  await tester.enterText(
    find.byKey(const ValueKey('hunter-multiattack-target')),
    name,
  );
  await helpers.tap(tester, find.text('Attack hit · Record creature'));
}

void main() {
  test(
    'Defensive Tactics choice uses Hunter Ranger seven and survives copies and older-document defaults',
    () {
      final c = hunter();
      expect(c.hasDefensiveTactics, isTrue);
      expect(c.copyWith(level: 6).hasDefensiveTactics, isFalse);
      expect(
        c.copyWith(subclasses: {'Ranger': 'Other'}).hasDefensiveTactics,
        isFalse,
      );
      expect(
        c
            .copyWith(level: 20, additionalClassLevels: {'Fighter': 14})
            .hasDefensiveTactics,
        isFalse,
      );
      expect(
        Character.fromJson(c.toJson()).hunterDefense,
        HunterDefense.multiattackDefense,
      );
      expect(c.copyWith(name: 'Renamed').hunterDefense, c.hunterDefense);
      expect(
        Character.fromJson(c.toJson()..remove('hunterDefense')).hunterDefense,
        isNull,
      );
    },
  );
  test(
    'completed rests unlock replacement and clear only the current-turn reminders',
    () {
      final c = hunter();
      final state = CharacterState.fromCharacter(c)
          .copyWith(activeConditions: {'Poisoned'})
          .recordHunterDefenseTarget('Ogre');
      for (final type in RestType.values) {
        final rested = RestPlan.forCharacter(
          type: type,
          character: c,
          currentState: state,
        ).updatedState;
        expect(rested.hunterDefenseChoiceAvailable, isTrue);
        expect(rested.hunterDefenseMarkers, isEmpty);
        expect(rested.activeConditions, contains('Poisoned'));
      }
      final other = c.copyWith(level: 6);
      expect(
        RestPlan.forCharacter(
          type: RestType.shortRest,
          character: other,
          currentState: state,
        ).updatedState.hunterDefenseChoiceAvailable,
        isFalse,
      );
    },
  );
  test('reminders deduplicate names and expire in the common turn tracker', () {
    final state = CharacterState.fromCharacter(hunter())
        .recordHunterDefenseTarget('Ogre')
        .recordHunterDefenseTarget(' ogre ')
        .recordHunterDefenseTarget('Goblin');
    expect(state.hunterDefenseMarkers.length, 2);
    expect(state.advanceConditionTurn().hunterDefenseMarkers, isEmpty);
    expect(() => state.recordHunterDefenseTarget(' '), throwsArgumentError);
    expect(
      () => state.recordHunterDefenseTarget('x' * 101),
      throwsArgumentError,
    );
    expect(
      CharacterState.fromJson(state.toJson()).hunterDefenseMarkers,
      state.hunterDefenseMarkers,
    );
  });
  test(
    'normalization removes invalid levels, options and missing durations but retains an active passive defense at zero HP',
    () {
      final c = hunter();
      final state = CharacterState.fromCharacter(c)
          .copyWith(activeConditions: {'Poisoned'})
          .recordHunterDefenseTarget('Ogre');
      for (final invalid in [
        c.copyWith(level: 6),
        c.copyWith(hunterDefense: HunterDefense.escapeTheHorde),
        c.copyWith(subclasses: {'Ranger': 'Other'}),
      ]) {
        final result = normalizeRangerEffects(invalid, state);
        expect(result.hunterDefenseMarkers, isEmpty);
        expect(result.activeConditions, {'Poisoned'});
      }
      expect(
        normalizeRangerEffects(
          c,
          state.copyWith(conditionTurns: {}),
        ).hunterDefenseMarkers,
        isEmpty,
      );
      expect(
        normalizeRangerEffects(
          c,
          state.copyWith(currentHp: 0),
        ).hunterDefenseMarkers,
        isNotEmpty,
      );
    },
  );
  testWidgets(
    'choice can cancel, locks after saving and may change after a rest',
    (tester) async {
      var c = withBuiltInSpellGrants(prey.hunter().copyWith(level: 7));
      var s = lucky.sessionFor(c);
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Defensive Tactics · Choose option'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.hunterDefense, isNull);
      await helpers.tap(tester, find.text('Defensive Tactics · Choose option'));
      await helpers.tap(tester, find.text('Multiattack Defense'));
      expect(c.hunterDefense, HunterDefense.multiattackDefense);
      expect(s.characterState.hunterDefenseChoiceAvailable, isFalse);
      await helpers.tap(
        tester,
        find.widgetWithText(
          OutlinedButton,
          'Defensive Tactics · Multiattack Defense',
        ),
      );
      expect(
        tester
            .widget<SimpleDialogOption>(
              find.ancestor(
                of: find.text('Escape the Horde'),
                matching: find.byType(SimpleDialogOption),
              ),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Cancel'));
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: s.characterState,
      ).updatedState;
      s = CharacterSession(
        characterState: rested,
        inventory: [],
        archivedInventory: [],
      );
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(
        tester,
        find.widgetWithText(
          OutlinedButton,
          'Defensive Tactics · Multiattack Defense',
        ),
      );
      await helpers.tap(tester, find.text('Escape the Horde'));
      expect(c.hunterDefense, HunterDefense.escapeTheHorde);
      expect(s.characterState.hunterDefenseChoiceAvailable, isFalse);
    },
  );
  testWidgets(
    'recording a confirmed hit needs a name and spends no HP, action, resource or dice',
    (tester) async {
      final c = hunter();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(currentHp: 8),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action, CombatActionCost.reaction},
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      final resources = {...s.characterState.resourceValues};
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hunter-multiattack-defense')),
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Attack hit · Record creature'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.hunterDefenseMarkers, isEmpty);
      await record(tester, 'Ogre');
      expect(s.characterState.hunterDefenseMarkers, {
        '${hunterMultiattackDefensePrefix}Ogre',
      });
      expect(s.characterState.currentHp, 8);
      expect(s.characterState.resourceValues, resources);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(dice.index, 0);
    },
  );
  testWidgets('reload preserves reminders and Next Turn expires them', (
    tester,
  ) async {
    final c = hunter();
    var s = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
    await record(tester, 'Ogre');
    s = CharacterSession.fromJson(s.toJson());
    await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
    expect(s.characterState.hunterDefenseMarkers, isNotEmpty);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(s.characterState.hunterDefenseMarkers, isEmpty);
  });
  testWidgets(
    'confirmed different creature turn clears reminders without refreshing Horde Breaker or budgets',
    (tester) async {
      final c = hunter();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).recordHunterDefenseTarget('Ogre'),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        hordeBreakerUsedThisTurn: true,
        usedCombatActions: {CombatActionCost.action, CombatActionCost.reaction},
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hunter-another-turn')),
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.hunterDefenseMarkers, isNotEmpty);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hunter-another-turn')),
      );
      await helpers.tap(tester, find.text('Different turn confirmed'));
      expect(s.characterState.hunterDefenseMarkers, isEmpty);
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
    },
  );
  testWidgets(
    'Multiattack Defense confirmation fits phone width and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = hunter();
      var s = lucky.sessionFor(c, combat: true);
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await record(tester, 'Ogre');
      expect(s.characterState.hunterDefenseMarkers, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('detailed editing preserves the defensive choice', (
    tester,
  ) async {
    final c = hunter();
    Character? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              child: const Text('Open'),
              onPressed: () async {
                result = await Navigator.push<Character>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CharacterEditor(character: c),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await helpers.tap(tester, find.text('Open'));
    for (var step = 0; step < 8; step++) {
      await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$step')));
    }
    await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
    expect(result!.hunterDefense, HunterDefense.multiattackDefense);
    expect(result!.hasDefensiveTactics, isTrue);
  });
}
