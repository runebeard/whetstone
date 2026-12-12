import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'support/sequence_dice_roller.dart';

void main() {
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
