import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  test('restored Rage normalizes old timers, conditions and concentration', () {
    final barbarian = seedCharacters.first.copyWith(
      characterClass: 'Barbarian',
      level: 15,
      subclasses: {'Barbarian': 'Path of the Berserker'},
    );
    final state = CharacterState.fromCharacter(barbarian).copyWith(
      activeConditions: {ragingCondition, 'Incapacitated', 'Frightened'},
      conditionTurns: {'Frightened': 4},
      rageTurnsElapsed: 20,
      concentrationSpellId: 'old-spell',
    );
    final persistent = state.normalizeRageFor(barbarian);
    expect(persistent.activeConditions, {ragingCondition, 'Incapacitated'});
    expect(persistent.conditionTurns, {ragingCondition: 80});
    expect(persistent.concentrationSpellId, isNull);
    expect(
      persistent
          .copyWith(conditionTurns: {ragingCondition: 5})
          .normalizeRageFor(barbarian)
          .conditionTurns[ragingCondition],
      5,
    );
    expect(
      state.normalizeRageFor(barbarian.copyWith(level: 14)).isRaging,
      isFalse,
    );
    expect(
      persistent.copyWith(currentHp: 0).normalizeRageFor(barbarian).isRaging,
      isFalse,
    );
    expect(
      persistent
          .copyWith(activeConditions: {ragingCondition, 'Unconscious'})
          .normalizeRageFor(barbarian)
          .isRaging,
      isFalse,
    );
  });

  testWidgets(
    'declining optional Relentless Rage preserves the DC and rolls no dice',
    (tester) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Barbarian',
        level: 11,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          currentHp: 5,
          activeConditions: {ragingCondition},
          conditionTurns: {ragingCondition: 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '5');
      await helpers.tap(tester, find.text('🗡 Damage'));
      expect(s.characterState.currentHp, 5);
      await helpers.tap(tester, find.text('Decline'));
      expect(s.characterState.currentHp, 0);
      expect(s.characterState.isRaging, isFalse);
      expect(s.characterState.relentlessRageAttempts, 0);
      expect(dice.index, 0);
    },
  );

  testWidgets(
    'Relentless Rage can use Indomitable on a failed Constitution save',
    (tester) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Barbarian',
        level: 20,
        additionalClassLevels: {'Fighter': 9},
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.constitution: 10,
        },
        savingThrowProficiencies: {},
        resources: BuiltInClass.fighter.classResources(9, charismaModifier: 0),
        maxHp: 80,
        currentHp: 5,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {ragingCondition},
          conditionTurns: {ragingCondition: 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 4]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '5');
      await helpers.tap(tester, find.text('🗡 Damage'));
      await helpers.tap(tester, find.text('Roll Relentless Rage save'));
      await helpers.tap(tester, find.text('Reroll Failed Save'));
      expect(s.characterState.currentHp, 22);
      expect(s.characterState.relentlessRageAttempts, 1);
      expect(s.characterState.resourceValues[indomitableResourceId], 0);
      expect(s.characterState.isRaging, isTrue);
      expect(dice.index, 2);
    },
  );
  for (final level in [5, 15]) {
    testWidgets('Heavy armor ends and prevents Rage at level $level', (
      tester,
    ) async {
      var barbarian = seedCharacters.first.copyWith(
        characterClass: 'Barbarian',
        level: level,
        resources: BuiltInClass.barbarian.startingResources(
          charismaModifier: 0,
        ),
        rovingWithoutHeavyArmour: true,
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(barbarian).copyWith(
          activeConditions: {ragingCondition, 'Poisoned'},
          conditionTurns: {ragingCondition: 2, 'Poisoned': 4},
          rageTurnsElapsed: 12,
          resourceValues: {rageResourceId: 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: barbarian,
            initialSession: session,
            onSessionChanged: (value) => session = value,
            onCharacterChanged: (value) => barbarian = value,
          ),
        ),
      );
      Future<void> chooseArmour(String choice) async {
        final review = find.text('Rage · Review armor');
        await tester.ensureVisible(review);
        await tester.tap(review);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(choice),
          ),
        );
        await tester.pumpAndSettle();
      }

      await chooseArmour('Cancel');
      expect(session.characterState.isRaging, isTrue);
      expect(barbarian.fastMovementSpeedBonus, 10);

      await chooseArmour('Heavy armor');
      expect(
        Character.fromJson(barbarian.toJson()).heavyArmourConfirmed,
        isTrue,
      );
      expect(barbarian.fastMovementSpeedBonus, 0);
      expect(session.characterState.activeConditions, {'Poisoned'});
      expect(session.characterState.conditionTurns, {'Poisoned': 4});
      expect(session.characterState.rageTurnsElapsed, 0);
      expect(session.characterState.resourceValues[rageResourceId], 2);
      expect(session.usedCombatActions, isEmpty);

      final resource = find.byKey(
        const ValueKey('resource-whetstone:class:rage-2'),
      );
      await tester.ensureVisible(resource);
      await tester.tap(resource);
      await tester.pumpAndSettle();
      expect(
        find.text('Remove Heavy armor before starting Rage.'),
        findsOneWidget,
      );
      expect(session.characterState.isRaging, isFalse);
      expect(session.characterState.resourceValues[rageResourceId], 2);
      expect(session.usedCombatActions, isEmpty);

      await chooseArmour('No Heavy armor');
      await tester.ensureVisible(resource);
      await tester.tap(resource);
      await tester.pumpAndSettle();
      expect(barbarian.heavyArmourConfirmed, isFalse);
      expect(barbarian.fastMovementSpeedBonus, 10);
      expect(session.characterState.isRaging, isTrue);
      expect(session.characterState.resourceValues[rageResourceId], 1);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    });
  }

  test(
    'Rage extensions preserve its elapsed time and stop after 100 rounds',
    () {
      var state = CharacterState.fromCharacter(seedCharacters.first).copyWith(
        activeConditions: {ragingCondition},
        conditionTurns: {ragingCondition: 2},
      );
      for (var round = 1; round <= 100; round++) {
        state = state
            .copyWith(conditionTurns: {ragingCondition: 2})
            .advanceConditionTurn();
        if (round < 100) {
          expect(state.isRaging, isTrue);
          expect(state.rageTurnsElapsed, round);
        }
        if (round == 50) state = CharacterState.fromJson(state.toJson());
      }
      expect(state.isRaging, isFalse);
      expect(state.rageTurnsElapsed, 0);
      expect(state.conditionTurns, isNot(contains(ragingCondition)));
    },
  );

  test('ending Rage clears elapsed time without removing other conditions', () {
    final state = CharacterState.fromCharacter(seedCharacters.first).copyWith(
      activeConditions: {ragingCondition, 'Poisoned'},
      rageTurnsElapsed: 72,
      conditionTurns: {ragingCondition: 2, 'Poisoned': 4},
    );
    final ended = state.endRage();
    expect(ended.rageTurnsElapsed, 0);
    expect(ended.activeConditions, {'Poisoned'});
    expect(ended.conditionTurns, {'Poisoned': 4});
    expect(ended.toJson().containsKey('rageTurnsElapsed'), isFalse);
  });

  testWidgets(
    'confirmed enemy save extends Rage without spending a Bonus Action',
    (tester) async {
      final barbarian = seedCharacters.first.copyWith(
        characterClass: 'Barbarian',
        level: 5,
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(barbarian).copyWith(
          activeConditions: {ragingCondition},
          conditionTurns: {ragingCondition: 1},
          rageTurnsElapsed: 98,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.bonusAction},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: barbarian,
            initialSession: session,
            onSessionChanged: (value) => session = value,
            onCharacterChanged: (_) {},
          ),
        ),
      );
      final record = find.text('Record enemy save');
      await tester.ensureVisible(record);
      await tester.tap(record);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(session.characterState.conditionTurns[ragingCondition], 1);
      await tester.ensureVisible(record);
      await tester.tap(record);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enemy forced to save'));
      await tester.pumpAndSettle();
      expect(session.characterState.conditionTurns[ragingCondition], 2);
      expect(session.characterState.rageTurnsElapsed, 98);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.timeline.first.title, 'Rage extended by enemy save');
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.text('Next Turn'));
        await tester.tap(find.text('Next Turn'));
        await tester.pumpAndSettle();
      }
      expect(session.characterState.isRaging, isFalse);
      expect(find.text('Record enemy save'), findsNothing);
    },
  );
}
