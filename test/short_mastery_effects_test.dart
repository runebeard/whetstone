import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (nearby, withVex, diceCount, detail) in [
    (true, false, 2, 'Advantage'),
    (false, false, 2, 'Disadvantage'),
    (false, true, 1, 'Normal'),
  ]) {
    testWidgets('Aim at Prone target nearby=$nearby with Vex=$withVex', (
      tester,
    ) async {
      final character = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
        weapons: const [
          Weapon(
            id: 'test-sword',
            name: 'Sword',
            attackModifier: 5,
            damage: '1d6',
            damageFormula: '1d6',
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterSession.fromCharacter(
          character,
        ).characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        targetMasteryEffects: const {
          'Gatekeeper': {WeaponMastery.topple},
        },
        vexTargets: {if (withVex) 'Gatekeeper': 1},
      );
      final dice = SequenceDiceRoller([7, 13, 11]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await tap(tester, find.widgetWithText(OutlinedButton, 'Mastery targets'));
      await tap(tester, find.text('Aim at Gatekeeper'));
      await tap(
        tester,
        find.text(
          nearby ? 'Within 5 ft. · Advantage' : 'Beyond 5 ft. · Disadvantage',
        ),
      );
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.proneTargetAttack, (
        target: 'Gatekeeper',
        withinFiveFeet: nearby,
      ));
      await lucky.show(tester, character, saved, dice, (s) => session = s);

      final attack = find.byKey(
        const ValueKey('attack-attacks-weapon:test-sword'),
      );
      await tap(tester, attack);
      expect(dice.index, diceCount);
      final expectedRoll = nearby ? 18 : 12;
      expect(session.timeline.first.title, 'Sword Attack: $expectedRoll');
      expect(session.timeline.first.detail, contains('Prone: Gatekeeper'));
      if (diceCount > 1) {
        expect(session.timeline.first.detail, contains(detail));
      }
      expect(session.proneTargetAttack, isNull);
      expect(session.targetMasteryEffects['Gatekeeper'], {
        WeaponMastery.topple,
      });
      await tap(tester, attack);
      expect(dice.index, diceCount + 1);
      expect(session.usedCombatActions, {CombatActionCost.action});
    });
  }

  testWidgets('A named Topple target stays Prone until explicitly cleared', (
    tester,
  ) async {
    final character = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 5,
      weapons: const [
        Weapon(
          id: 'staff',
          name: 'Quarterstaff',
          attackModifier: 5,
          damage: '1d6',
          damageFormula: '1d6',
          mastery: WeaponMastery.topple,
        ),
      ],
    );
    var session = CharacterSession(
      characterState: CharacterSession.fromCharacter(character).characterState,
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
      targetMasteryEffects: const {
        'Gatekeeper': {WeaponMastery.sap, WeaponMastery.slow},
      },
    );
    final dice = SequenceDiceRoller([13]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await tap(
      tester,
      find.byKey(const ValueKey('attack-attacks-weapon:staff')),
    );
    await tap(tester, find.text('Hit and force save'));
    await tester.enterText(find.byType(TextField), 'gatekeeper');
    await tap(tester, find.text('Save failed · Prone'));
    expect(session.targetMasteryEffects, {
      'Gatekeeper': {
        WeaponMastery.sap,
        WeaponMastery.slow,
        WeaponMastery.topple,
      },
    });

    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await tap(tester, find.text('Next Turn'));
    expect(session.targetMasteryEffects, {
      'Gatekeeper': {WeaponMastery.topple},
    });
    final targets = find.widgetWithText(OutlinedButton, 'Mastery targets');
    await tap(tester, targets);
    expect(find.text('Topple · Prone'), findsOneWidget);
    await tap(tester, find.text('Clear Prone for Gatekeeper'));
    await tap(tester, find.text('Cancel'));
    expect(session.targetMasteryEffects['Gatekeeper'], {WeaponMastery.topple});
    await tap(tester, targets);
    await tap(tester, find.text('Clear Prone for Gatekeeper'));
    await tap(tester, find.text('Confirm Prone ended'));
    expect(session.targetMasteryEffects, isEmpty);
    expect(session.usedCombatActions, isEmpty);
    expect(dice.index, 1);
  });

  for (final route in ['Ready', 'Haste', 'Retaliation']) {
    testWidgets('Tactical Master on $route preserves its own action budget', (
      tester,
    ) async {
      final haste = beta5ReferenceSpell('Haste', id: 'tactical-haste');
      final retaliating = route == 'Retaliation';
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: retaliating ? 19 : 9,
        additionalClassLevels: retaliating ? {'Barbarian': 10} : {},
        subclasses: retaliating ? {'Barbarian': 'Path of the Berserker'} : {},
        spells: [haste],
        weapons: const [
          Weapon(
            id: 'mace',
            name: 'Mace',
            attackModifier: 6,
            damage: '1d6',
            damageFormula: '1d6',
            mastery: WeaponMastery.sap,
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterSession.fromCharacter(c).characterState
            .copyWith(
              concentrationSpellId: route == 'Haste' ? haste.id : null,
              concentrationTarget: route == 'Haste' ? 'Self' : null,
              concentrationTurnsRemaining: route == 'Haste' ? 10 : null,
            ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        readiedAction: route == 'Ready' ? 'When the gate opens' : null,
        readiedEffect: route == 'Ready' ? 'weapon:mace' : null,
      );
      final dice = SequenceDiceRoller([12]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      Future<void> open() async {
        await tap(
          tester,
          find.text(switch (route) {
            'Ready' => 'Tactical Master · Trigger',
            'Haste' => 'Use Haste action',
            _ => 'Retaliation · Reaction',
          }),
        );
        if (route != 'Ready') {
          await tap(
            tester,
            find.descendant(
              of: find.byType(SimpleDialog),
              matching: find.text('Tactical Master · Mace'),
            ),
          );
        }
      }

      await open();
      await tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.hasteActionSpent, isFalse);
      if (route == 'Ready') {
        expect(session.readiedAction, 'When the gate opens');
      }

      await open();
      await tap(tester, find.text('Push'));
      await tap(tester, find.text('Attack hit'));
      expect(session.timeline.first.title, 'Mace · Push');
      expect(dice.index, 1);
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        if (route != 'Haste') CombatActionCost.reaction,
      });
      expect(session.hasteActionSpent, route == 'Haste');
      expect(session.attackActionAttacksRemaining, 0);
      expect(session.readiedAction, isNull);
    });
  }

  for (final fighterLevel in [8, 9]) {
    testWidgets('Tactical Master uses Fighter class level $fighterLevel', (
      tester,
    ) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: fighterLevel + 1,
        additionalClassLevels: {'Rogue': 1},
        weapons: const [
          Weapon(
            id: 'mace',
            name: 'Mace',
            attackModifier: 6,
            damage: '1d6',
            damageFormula: '1d6',
            mastery: WeaponMastery.sap,
          ),
          Weapon(
            id: 'club',
            name: 'Club',
            attackModifier: 6,
            damage: '1d4',
            damageFormula: '1d4',
          ),
        ],
      );
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([12, 19, 14]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      final feature = find.widgetWithText(OutlinedButton, 'Tactical Master');
      if (fighterLevel == 8) {
        expect(feature, findsNothing);
        return;
      }

      await tap(tester, feature);
      expect(find.text('Tactical Master · Mace'), findsOneWidget);
      final dialog = find.byType(SimpleDialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Sap')),
        findsNothing,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('Push')),
        findsOneWidget,
      );
      await tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      expect(session.usedCombatActions, isEmpty);

      await tap(tester, feature);
      await tap(
        tester,
        find.descendant(of: dialog, matching: find.text('Slow')),
      );
      expect(find.text('Mace · Slow'), findsOneWidget);
      await tap(tester, find.text('Hit and dealt damage'));
      await tester.enterText(find.byType(TextField), 'Gatekeeper');
      await tap(tester, find.text('Save target'));
      expect(session.attackActionAttacksRemaining, 1);
      expect(session.targetMasteryEffects, {
        'Gatekeeper': {WeaponMastery.slow},
      });

      await tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:mace')),
      );
      expect(find.text('Mace · Sap'), findsOneWidget);
      await tap(tester, find.text('Attack hit'));
      await tester.enterText(find.byType(TextField), 'Gatekeeper');
      await tap(tester, find.text('Save target'));
      expect(dice.index, 2);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.attackActionAttacksRemaining, 0);
      expect(feature, findsNothing);
      expect(session.targetMasteryEffects, {
        'Gatekeeper': {WeaponMastery.slow, WeaponMastery.sap},
      });

      await tap(tester, find.text('Next Turn'));
      await tap(tester, feature);
      await tap(
        tester,
        find.descendant(of: dialog, matching: find.text('Push')),
      );
      await tap(tester, find.text('Attack hit'));
      expect(session.timeline.first.title, 'Mace · Push');
      expect(session.attackActionAttacksRemaining, 1);
      expect(session.targetMasteryEffects, isEmpty);
    });
  }

  testWidgets(
    'Sap and Slow share named targets, survive reload and expire on your next turn',
    (tester) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 11,
        weapons: const [
          Weapon(
            id: 'mace',
            name: 'Mace',
            attackModifier: 4,
            damage: '1d6',
            damageFormula: '1d6',
            mastery: WeaponMastery.sap,
          ),
          Weapon(
            id: 'club',
            name: 'Club',
            attackModifier: 4,
            damage: '1d4',
            damageFormula: '1d4',
            mastery: WeaponMastery.slow,
          ),
        ],
      );
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([12, 12, 12]);
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: c,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
              diceRoller: dice,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> attack(String weapon, String confirm, String target) async {
        await tap(
          tester,
          find.byKey(ValueKey('attack-attacks-weapon:$weapon')),
        );
        await tap(tester, find.text(confirm));
        await tester.enterText(find.byType(TextField), target);
        await tap(tester, find.text('Save target'));
      }

      await open();
      await attack('mace', 'Attack hit', 'Gatekeeper');
      await attack('club', 'Hit and dealt damage', 'gatekeeper');
      await attack('club', 'Hit and dealt damage', 'Gatekeeper');
      expect(session.targetMasteryEffects, {
        'Gatekeeper': {WeaponMastery.sap, WeaponMastery.slow},
      });
      expect(session.usedCombatActions, {CombatActionCost.action});
      session = CharacterSession.fromJson(session.toJson());
      await open();

      final mastery = find.widgetWithText(OutlinedButton, 'Mastery targets');
      await tap(tester, mastery);
      expect(find.text('Slow · Speed reduced by 10 ft.'), findsOneWidget);
      await tap(tester, find.text('Record Gatekeeper attack'));
      await tap(tester, find.text('Cancel'));
      expect(session.targetMasteryEffects['Gatekeeper'], {
        WeaponMastery.sap,
        WeaponMastery.slow,
      });
      await tap(tester, mastery);
      await tap(tester, find.text('Record Gatekeeper attack'));
      await tap(tester, find.text('Confirm attack'));
      expect(session.targetMasteryEffects['Gatekeeper'], {WeaponMastery.slow});
      expect(dice.index, 3);
      await tap(tester, find.text('Next Turn'));
      expect(session.targetMasteryEffects, isEmpty);
      expect(mastery, findsNothing);
    },
  );
}
