import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'ranger_training_test.dart' as training;
import 'support/sequence_dice_roller.dart';

const blade = Weapon(
  id: 'hunter-blade',
  name: 'Hunter blade',
  attackModifier: 4,
  damage: '1d6',
  damageFormula: '1d6',
  damageType: 'slashing',
);
Character hunter({HunterPrey? prey = HunterPrey.colossusSlayer}) =>
    withBuiltInSpellGrants(
      marks.ranger(3).copyWith(hunterPrey: prey, weapons: [blade]),
    );
Future<void> damage(WidgetTester tester) => helpers.tap(
  tester,
  find.byKey(ValueKey('damage-attacks-${blade.actionKey}')),
);
Future<void> apply(WidgetTester tester) =>
    helpers.tap(tester, find.text('Missing HP · Apply Colossus Slayer'));

void main() {
  testWidgets(
    'Hunter choice and damage confirmation remain usable at phone width and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var c = marks.ranger(3).copyWith(weapons: [blade]);
      var s = lucky.sessionFor(c);
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Hunter’s Prey · Choose option'));
      await helpers.tap(tester, find.text('Colossus Slayer'));
      s = lucky.sessionFor(c, combat: true);
      await lucky.show(tester, c, s, SequenceDiceRoller([2, 4]), (v) => s = v);
      await damage(tester);
      await apply(tester);
      expect(s.colossusSlayerUsedThisTurn, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('detailed edits preserve the Hunter choice', (tester) async {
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
    expect(result!.hunterPrey, HunterPrey.colossusSlayer);
    expect(result!.hasHunterSubclass, isTrue);
  });
  test(
    'Hunter choice and flags round-trip and obey subclass and Ranger level gates',
    () {
      final c = hunter();
      expect(c.hasHunterSubclass, isTrue);
      expect(
        Character.fromJson(c.toJson()).hunterPrey,
        HunterPrey.colossusSlayer,
      );
      expect(c.copyWith(name: 'Renamed').hunterPrey, c.hunterPrey);
      expect(c.copyWith(level: 2).hasHunterSubclass, isFalse);
      expect(
        c.copyWith(subclasses: {'Ranger': 'Other'}).hasHunterSubclass,
        isFalse,
      );
      expect(
        c
            .copyWith(level: 20, additionalClassLevels: {'Fighter': 18})
            .hasHunterSubclass,
        isFalse,
      );
      final session = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(hunterPreyChoiceAvailable: true),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        colossusSlayerUsedThisTurn: true,
      );
      final reopened = CharacterSession.fromJson(session.toJson());
      expect(reopened.colossusSlayerUsedThisTurn, isTrue);
      expect(reopened.characterState.hunterPreyChoiceAvailable, isTrue);
      expect(
        Character.fromJson(c.toJson()..remove('hunterPrey')).hunterPrey,
        isNull,
      );
    },
  );
  test(
    'both completed rests unlock one Hunter choice without changing the saved option',
    () {
      final c = hunter();
      for (final type in RestType.values) {
        final result = RestPlan.forCharacter(
          type: type,
          character: c,
          currentState: CharacterState.fromCharacter(c),
        ).updatedState;
        expect(result.hunterPreyChoiceAvailable, isTrue);
      }
      final other = c.copyWith(subclasses: {'Ranger': 'Other'});
      expect(
        RestPlan.forCharacter(
          type: RestType.shortRest,
          character: other,
          currentState: CharacterState.fromCharacter(other),
        ).updatedState.hunterPreyChoiceAvailable,
        isFalse,
      );
      expect(c.hunterPrey, HunterPrey.colossusSlayer);
    },
  );
  testWidgets(
    'initial selection can cancel, locks after confirmation and may change once after rest',
    (tester) async {
      var c = marks.ranger(3);
      var s = lucky.sessionFor(c);
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Hunter’s Prey · Choose option'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.hunterPrey, isNull);
      await helpers.tap(tester, find.text('Hunter’s Prey · Choose option'));
      await helpers.tap(tester, find.text('Colossus Slayer'));
      expect(c.hunterPrey, HunterPrey.colossusSlayer);
      expect(s.characterState.hunterPreyChoiceAvailable, isFalse);
      await helpers.tap(
        tester,
        find.widgetWithText(OutlinedButton, 'Hunter’s Prey · Colossus Slayer'),
      );
      expect(
        tester
            .widget<SimpleDialogOption>(
              find.ancestor(
                of: find.text('Horde Breaker'),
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
        find.widgetWithText(OutlinedButton, 'Hunter’s Prey · Colossus Slayer'),
      );
      await helpers.tap(tester, find.text('Horde Breaker'));
      expect(c.hunterPrey, HunterPrey.hordeBreaker);
      expect(s.characterState.hunterPreyChoiceAvailable, isFalse);
    },
  );
  for (final critical in [false, true]) {
    testWidgets(
      'confirmed Colossus Slayer critical=$critical adds only its dice and persists once-per-turn usage',
      (tester) async {
        final c = hunter();
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller(
          critical ? [20, 2, 3, 4, 5, 2, 3] : [3, 4, 3],
        );
        await lucky.show(tester, c, s, dice, (v) => s = v);
        if (critical) {
          await helpers.tap(
            tester,
            find.byKey(ValueKey('attack-attacks-${blade.actionKey}')),
          );
        }
        final beforeActions = {...s.usedCombatActions};
        final beforeAttacks = s.attackActionAttacksRemaining;
        await damage(tester);
        await apply(tester);
        expect(s.colossusSlayerUsedThisTurn, isTrue);
        expect(s.usedCombatActions, beforeActions);
        expect(s.attackActionAttacksRemaining, beforeAttacks);
        expect(
          s.timeline.first.title,
          critical
              ? 'Colossus Slayer Critical Damage: 9'
              : 'Colossus Slayer Damage: 4',
        );
        expect(s.timeline.first.detail, contains('slashing'));
        expect(dice.index, critical ? 5 : 2);
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await damage(tester);
        expect(find.text('Missing HP · Apply Colossus Slayer'), findsNothing);
        expect(s.colossusSlayerUsedThisTurn, isTrue);
        await helpers.tap(tester, find.text('Next Turn'));
        expect(s.colossusSlayerUsedThisTurn, isFalse);
      },
    );
  }
  testWidgets(
    'skipping an unconfirmed or full-HP target preserves the extra die and grant',
    (tester) async {
      final c = hunter();
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([3, 2, 7]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await damage(tester);
      await helpers.tap(tester, find.text('Skip'));
      expect(dice.index, 1);
      expect(s.colossusSlayerUsedThisTurn, isFalse);
      await damage(tester);
      await apply(tester);
      expect(dice.index, 3);
      expect(s.colossusSlayerUsedThisTurn, isTrue);
    },
  );
  testWidgets(
    'confirmed different-creature turn refreshes Colossus Slayer without restoring action budgets',
    (tester) async {
      final c = hunter();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        colossusSlayerUsedThisTurn: true,
        usedCombatActions: {CombatActionCost.action, CombatActionCost.reaction},
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hunter-another-turn')),
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.colossusSlayerUsedThisTurn, isTrue);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hunter-another-turn')),
      );
      await helpers.tap(tester, find.text('Different turn confirmed'));
      expect(s.colossusSlayerUsedThisTurn, isFalse);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
    },
  );
  testWidgets('Horde Breaker choice does not trigger Colossus Slayer damage', (
    tester,
  ) async {
    final c = hunter(prey: HunterPrey.hordeBreaker);
    var s = lucky.sessionFor(c, combat: true);
    final dice = SequenceDiceRoller([3]);
    await lucky.show(tester, c, s, dice, (v) => s = v);
    await damage(tester);
    expect(find.text('Missing HP · Apply Colossus Slayer'), findsNothing);
    expect(s.colossusSlayerUsedThisTurn, isFalse);
    expect(dice.index, 1);
  });
}
