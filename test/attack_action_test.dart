import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final withStyle in [false, true]) {
    testWidgets(
      'Light extra attack can apply Vex using one Bonus Action and one bolt style=$withStyle',
      (tester) async {
        final original = seedCharacters.first;
        final chosen = original.copyWith(
          characterClass: 'Ranger',
          level: withStyle ? 6 : 5,
          additionalClassLevels: withStyle ? {'Fighter': 1} : {},
          rangerArchery: true,
          twoWeaponFightingClass: withStyle ? 'Fighter' : null,
          abilityScores: {...original.abilityScores, Ability.dexterity: 16},
          weapons: const [
            Weapon(
              id: 'light-dagger',
              name: 'Dagger',
              attackModifier: 6,
              damage: '1d4 + 3',
              damageFormula: '1d4+3',
            ),
            Weapon(
              id: 'light-crossbow',
              name: 'Hand Crossbow',
              attackModifier: 6,
              damage: '1d6 + 3',
              damageFormula: '1d6+3',
              ammunitionName: 'Bolt',
              mastery: WeaponMastery.vex,
            ),
          ],
        );
        final character = Character.fromJson(chosen.toJson());
        expect(character.hasTwoWeaponFighting, withStyle);
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(character),
          inventory: const [
            InventoryItem(
              name: 'Bolt',
              quantity: 1,
              weightPerItem: 0,
              category: ItemCategory.consumable,
            ),
          ],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([10, 12, 4, 11]);
        var generation = 0;
        Future<void> show() async {
          await tester.pumpWidget(
            MaterialApp(
              home: CharacterOverview(
                key: ValueKey(generation++),
                character: character,
                initialSession: session,
                onSessionChanged: (value) => session = value,
                onCharacterChanged: (_) {},
                diceRoller: dice,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        final extra = find.widgetWithText(
          OutlinedButton,
          'Light weapon · Bonus Action attack',
        );
        final dagger = find.byKey(
          const ValueKey('attack-attacks-weapon:light-dagger'),
        );
        await show();
        expect(extra, findsNothing);
        await helpers.tap(tester, dagger);
        expect(session.attackActionAttacksRemaining, 1);
        expect(session.lightAttackWeaponId, 'light-dagger');

        session = CharacterSession.fromJson(session.toJson());
        await show();
        await helpers.tap(tester, extra);
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.inventory.single.quantity, 1);
        expect(session.usedCombatActions, {CombatActionCost.action});
        await helpers.tap(tester, extra);
        await helpers.tap(
          tester,
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text('Hand Crossbow'),
          ),
        );
        expect(
          session.timeline.first.title,
          'Hand Crossbow Light weapon Attack: 20',
        );
        await helpers.tap(tester, find.text('Hit · Roll Light weapon Damage'));
        expect(
          session.timeline.first.title,
          'Hand Crossbow Light weapon Damage: ${withStyle ? 7 : 4}',
        );
        expect(session.vexTargets, isEmpty);
        await helpers.tap(tester, find.text('Hit and dealt damage'));
        await tester.enterText(find.byType(TextField), 'Gatekeeper');
        await helpers.tap(tester, find.text('Save target'));
        expect(session.vexTargets, {'Gatekeeper': session.combatRound + 1});
        expect(session.inventory.single.quantity, 0);
        expect(session.attackActionAttacksRemaining, 1);
        expect(session.usedCombatActions, {
          CombatActionCost.action,
          CombatActionCost.bonusAction,
        });
        expect(session.nickUsedThisTurn, isTrue);
        expect(extra, findsNothing);

        await helpers.tap(tester, find.text('Next Turn'));
        expect(session.lightAttackWeaponId, isNull);
        await helpers.tap(tester, dagger);
        await helpers.tap(tester, extra);
        await helpers.tap(
          tester,
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text('Hand Crossbow'),
          ),
        );
        expect(dice.index, 4);
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(session.nickUsedThisTurn, isFalse);
      },
    );
  }

  testWidgets('Two-Weapon Fighting uses an available class style choice', (
    tester,
  ) async {
    var character = seedCharacters.first.copyWith(
      characterClass: 'Ranger',
      level: 3,
      additionalClassLevels: {'Fighter': 1},
      rangerArchery: true,
    );
    final session = CharacterSession.fromCharacter(character);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onSessionChanged: (_) {},
          onCharacterChanged: (value) => character = value,
        ),
      ),
    );
    await helpers.tap(tester, find.text('Profile'));
    final choose = find.text('Choose Two-Weapon Fighting');
    await helpers.tap(tester, choose);
    final dialog = find.byType(SimpleDialog);
    expect(
      find.descendant(of: dialog, matching: find.text('Ranger')),
      findsNothing,
    );
    await helpers.tap(
      tester,
      find.descendant(of: dialog, matching: find.text('Cancel')),
    );
    expect(character.hasTwoWeaponFighting, isFalse);
    await helpers.tap(tester, choose);
    await helpers.tap(
      tester,
      find.descendant(of: dialog, matching: find.text('Fighter')),
    );
    expect(find.text('Two-Weapon Fighting · Fighter'), findsOneWidget);
    expect(character.hasRangerArchery, isTrue);
    expect(character.hasTwoWeaponFighting, isTrue);
    expect(
      character.copyWith(additionalClassLevels: {}).hasTwoWeaponFighting,
      isFalse,
    );
  });

  test('Extra Attack uses individual class levels and does not stack', () {
    final base = seedCharacters.first;
    for (final name in ['Barbarian', 'Monk', 'Paladin', 'Ranger']) {
      expect(base.copyWith(characterClass: name, level: 4).attacksPerAction, 1);
      expect(base.copyWith(characterClass: name, level: 5).attacksPerAction, 2);
    }
    expect(
      base.copyWith(characterClass: 'Wizard', level: 20).attacksPerAction,
      1,
    );
    expect(
      base
          .copyWith(
            characterClass: 'Fighter',
            level: 10,
            additionalClassLevels: {'Paladin': 5},
          )
          .attacksPerAction,
      2,
    );
    expect(
      base
          .copyWith(
            characterClass: 'Fighter',
            level: 8,
            additionalClassLevels: {'Paladin': 4},
          )
          .attacksPerAction,
      1,
    );
    expect(
      base
          .copyWith(
            characterClass: 'Fighter',
            level: 16,
            additionalClassLevels: {'Paladin': 5},
          )
          .attacksPerAction,
      3,
    );
  });

  testWidgets(
    'a readied Reaction does not spend or grant Attack action attacks',
    (tester) async {
      final fighter = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(fighter),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        attackActionAttacksRemaining: 1,
        readiedAction: 'When the enemy approaches',
        readiedEffect: 'weapon:quarterstaff',
      );
      final dice = SequenceDiceRoller([10, 11]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: fighter,
            initialSession: session,
            onSessionChanged: (value) => session = value,
            onCharacterChanged: (_) {},
            diceRoller: dice,
          ),
        ),
      );
      await tester.ensureVisible(find.text('Trigger'));
      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(session.attackActionAttacksRemaining, 1);
      expect(dice.index, 1);
      final attack = find.byKey(
        const ValueKey('attack-attacks-weapon:quarterstaff'),
      );
      await tester.ensureVisible(attack);
      await tester.tap(attack);
      await tester.pumpAndSettle();
      expect(session.attackActionAttacksRemaining, 0);
      expect(dice.index, 2);
    },
  );

  testWidgets(
    'damage-only and missing ammunition preserve the Action and Surge',
    (tester) async {
      final fighter = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
        weapons: const [
          Weapon(
            id: 'bow',
            name: 'Bow',
            attackModifier: 5,
            damage: '1d6 + 3',
            damageFormula: '1d6 + 3',
            ammunitionName: 'Arrows',
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(fighter),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        actionSurge: ActionSurgeState.available,
      );
      final dice = SequenceDiceRoller([4]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: fighter,
            initialSession: session,
            onSessionChanged: (value) => session = value,
            onCharacterChanged: (_) {},
            diceRoller: dice,
          ),
        ),
      );
      final damage = find.byKey(const ValueKey('damage-attacks-weapon:bow'));
      await tester.ensureVisible(damage);
      await tester.tap(damage);
      await tester.pumpAndSettle();
      expect(session.timeline.first.title, 'Bow Damage: 7');
      final attack = find.byKey(const ValueKey('attack-attacks-weapon:bow'));
      await tester.ensureVisible(attack);
      await tester.tap(attack);
      await tester.pumpAndSettle();
      expect(session.usedCombatActions, isEmpty);
      expect(session.actionSurge, ActionSurgeState.available);
      expect(session.attackActionAttacksRemaining, 0);
      expect(dice.index, 1);
      expect(find.text('No Arrows remaining.'), findsOneWidget);
    },
  );

  for (final (level, attacks, surge) in [
    (1, 1, false),
    (5, 2, false),
    (11, 3, false),
    (20, 4, false),
    (5, 4, true),
  ]) {
    testWidgets('Fighter $level permits $attacks attacks with surge=$surge', (
      tester,
    ) async {
      final fighter = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: level,
        weapons: const [
          Weapon(
            id: 'staff',
            name: 'Quarterstaff',
            attackModifier: 5,
            damage: '1d6 + 3',
            damageFormula: '1d6 + 3',
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(fighter),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        actionSurge: surge ? ActionSurgeState.available : null,
      );
      final roller = SequenceDiceRoller(List.filled(attacks + 2, 10));
      Widget app() => MaterialApp(
        home: CharacterOverview(
          character: fighter,
          initialSession: session,
          onSessionChanged: (value) => session = value,
          onCharacterChanged: (_) {},
          diceRoller: roller,
        ),
      );
      await tester.pumpWidget(app());
      final attack = find.byKey(const ValueKey('attack-attacks-weapon:staff'));
      for (var i = 0; i < attacks; i++) {
        await tester.ensureVisible(attack);
        await tester.tap(attack);
        await tester.pumpAndSettle();
        expect(
          session.attackActionAttacksRemaining,
          (attacks - i - 1) % fighter.attacksPerAction,
        );
        if (i == 0) {
          session = CharacterSession.fromJson(session.toJson());
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
          await tester.pumpWidget(app());
          await tester.pumpAndSettle();
        }
      }
      expect(session.usedCombatActions, contains(CombatActionCost.action));
      if (surge) expect(session.actionSurge, ActionSurgeState.spent);
      final count = session.timeline
          .where((e) => e.title.startsWith('Quarterstaff Attack'))
          .length;
      expect(count, attacks);
      await tester.ensureVisible(attack);
      await tester.tap(attack);
      await tester.pumpAndSettle();
      expect(
        session.timeline
            .where((e) => e.title.startsWith('Quarterstaff Attack'))
            .length,
        count,
      );
      final next = find.text('Next Turn');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(session.attackActionAttacksRemaining, 0);
      await tester.ensureVisible(attack);
      await tester.tap(attack);
      await tester.pumpAndSettle();
      expect(
        session.attackActionAttacksRemaining,
        fighter.attacksPerAction - 1,
      );
    });
  }
}
