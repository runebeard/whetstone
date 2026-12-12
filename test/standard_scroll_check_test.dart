import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (name, level, aboveTier) in [
    ('Fly', 1, true),
    ('Detect Magic', 1, false),
  ]) {
    testWidgets('known Wizard scroll $name determines the ability check', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'test-scroll',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: level,
        spells: [spell],
        resources: fullCasterSlots(level),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(
          character,
        ).copyWith(resourceValues: {spellSlotId(1): 0}),
        inventory: [
          InventoryItem(
            name: 'Spell Scroll: $name',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([1]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Spellbook'));
      await tester.ensureVisible(find.text(name));
      await tester.longPress(find.text(name));
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Cast from Scroll'));
      if (aboveTier) {
        expect(find.textContaining('DC 13 Intelligence check'), findsOneWidget);
        expect(find.text('Cast from Scroll'), findsNothing);
        expect(find.text('Check already passed'), findsOneWidget);
        await helpers.tap(tester, find.text('Roll Ability Check'));
        expect(dice.index, 1);
        expect(session.characterState.concentrationSpellId, isNull);
      } else {
        expect(
          find.textContaining('within your casting level'),
          findsOneWidget,
        );
        expect(find.text('Roll Ability Check'), findsNothing);
        expect(find.text('Failed check'), findsNothing);
        await helpers.tap(tester, find.text('Cast from Scroll'));
        expect(dice.index, 0);
        expect(session.characterState.concentrationSpellId, spell.id);
      }
      expect(session.inventory.single.quantity, 0);
      expect(session.characterState.resourceValues[spellSlotId(1)], 0);
    });
  }

  testWidgets(
    'Inventory scroll uses the chosen spell and only spends on casting',
    (tester) async {
      final detect = beta5ReferenceSpell(
        'Detect Magic',
        id: 'detect',
      ).withPrepared(true);
      final shield = beta5ReferenceSpell(
        'Shield',
        id: 'shield',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 1,
        spells: [detect, shield],
        resources: fullCasterSlots(1),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: const [
          InventoryItem(
            name: 'Spell Scroll (Level 1)',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
          InventoryItem(
            name: 'Spell Scroll: Unknown Spell',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Spell Scroll: Unknown Spell'));
      expect(session.inventory.last.quantity, 1);
      expect(find.textContaining('to the Spellbook first'), findsOneWidget);
      await helpers.tap(tester, find.text('Spell Scroll (Level 1)'));
      expect(
        find.text('Choose the spell written on the scroll'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.inventory.first.quantity, 1);
      await helpers.tap(tester, find.text('Spell Scroll (Level 1)'));
      await helpers.tap(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Detect Magic'),
        ),
      );
      await helpers.tap(tester, find.text('Cast from Scroll'));
      expect(session.inventory.first.quantity, 0);
      expect(session.characterState.concentrationSpellId, detect.id);
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
    },
  );
}
