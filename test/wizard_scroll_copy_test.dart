import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/currency_purse.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (die, payFromPurse) in [(19, true), (1, false)]) {
    testWidgets(
      'Wizard scroll copying roll $die and tracked payment $payFromPurse',
      (tester) async {
        var c = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 1,
          spells: [],
          resources: fullCasterSlots(1),
        );
        const name = 'Spell Scroll: Detect Magic';
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [
            const InventoryItem(
              name: name,
              quantity: 1,
              weightPerItem: 0,
              category: ItemCategory.consumable,
            ),
            const InventoryItem(
              name: 'Spell Scroll: Fly',
              quantity: 1,
              weightPerItem: 0,
              category: ItemCategory.consumable,
            ),
            CoinDenomination.platinum.item(6),
          ],
          archivedInventory: [],
        );
        final dice = SequenceDiceRoller([die]);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: c,
              initialSession: session,
              diceRoller: dice,
              onCharacterChanged: (value) => c = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tap(tester, find.text('Spell Scroll: Fly'));
        expect(find.text('Copy into Spellbook'), findsNothing);
        await tap(tester, find.text('Cancel'));

        Future<void> startCopy() async {
          await tap(tester, find.text(name));
          await tap(tester, find.text('Copy into Spellbook'));
          expect(find.textContaining('2 hours and 50 GP'), findsOneWidget);
        }

        await startCopy();
        await tap(tester, find.text('Cancel'));
        expect(
          session.inventory.firstWhere((item) => item.name == name).quantity,
          1,
        );
        expect(
          CurrencyPurse.fromInventory(session.inventory).goldValue,
          '60.00 GP',
        );
        expect(dice.index, 0);
        await startCopy();
        await tap(
          tester,
          find.text(
            payFromPurse
                ? 'Pay 50 GP · Roll Arcana'
                : 'Materials paid at table · Roll Arcana',
          ),
        );
        expect(
          session.inventory.firstWhere((item) => item.name == name).quantity,
          0,
        );
        expect(session.characterState.resourceValues[spellSlotId(1)], 2);
        expect(
          CurrencyPurse.fromInventory(session.inventory).goldValue,
          payFromPurse ? '10.00 GP' : '60.00 GP',
        );
        if (die == 19) {
          expect(c.spells.single.name, 'Detect Magic');
          expect(c.spells.single.prepared, isFalse);
        } else {
          expect(c.spells, isEmpty);
        }
        expect(dice.index, 1);
      },
    );
  }
}
