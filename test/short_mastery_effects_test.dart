import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'support/sequence_dice_roller.dart';

void main() {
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
