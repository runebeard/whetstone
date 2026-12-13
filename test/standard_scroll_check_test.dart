import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (wizard, bard) in [(3, 3), (5, 1)]) {
    testWidgets(
      'Multiclass scroll uses eligible individual class tiers $wizard/$bard',
      (tester) async {
        final base = seedCharacters.first;
        final character = base.copyWith(
          characterClass: 'Wizard',
          level: wizard + bard,
          additionalClassLevels: {'Bard': bard},
          abilityScores: {
            ...base.abilityScores,
            Ability.intelligence: 10,
            Ability.charisma: 18,
          },
          spells: [],
          resources: fullCasterSlots(wizard + bard),
        );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(character),
          inventory: const [
            InventoryItem(
              name: 'Spell Scroll: Dispel Magic',
              quantity: 1,
              weightPerItem: 0,
              category: ItemCategory.consumable,
            ),
          ],
          archivedInventory: [],
        );
        final dice = SequenceDiceRoller([10, 12]);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
              diceRoller: dice,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final scroll = find.text('Spell Scroll: Dispel Magic');
        await helpers.tap(tester, scroll);
        if (wizard == 3) {
          expect(find.textContaining('DC 13 check'), findsOneWidget);
          await helpers.tap(tester, find.text('Roll Ability Check'));
          await helpers.tap(tester, find.text('Cancel'));
          expect(session.inventory.single.quantity, 1);
          expect(dice.index, 0);
          await helpers.tap(tester, scroll);
          await helpers.tap(tester, find.text('Roll Ability Check'));
          expect(find.text('Wizard · Intelligence'), findsOneWidget);
          await helpers.tap(tester, find.text('Bard · Charisma'));
          expect(dice.index, 1);
          expect(
            session.timeline.any(
              (event) => event.title == 'Dispel Magic Scroll Check: 14',
            ),
            isTrue,
          );
        } else {
          expect(
            find.textContaining('Wizard list and within your casting level'),
            findsOneWidget,
          );
          expect(find.text('Roll Ability Check'), findsNothing);
          await helpers.tap(tester, find.text('Cast from Scroll'));
          expect(dice.index, 0);
        }
        await tester.enterText(find.byType(TextField), wizard == 3 ? '6' : '3');
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Confirm spell levels'));
        expect(
          session.timeline.first.detail,
          contains(wizard == 3 ? 'DC 16 · Spell ends' : 'ends automatically'),
        );
        expect(dice.index, wizard == 3 ? 2 : 0);
        expect(session.inventory.single.quantity, 0);
        expect(session.characterState.resourceValues[spellSlotId(3)], 3);
      },
    );
  }

  testWidgets(
    'generic level scroll can select a class spell outside the Spellbook',
    (tester) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 1,
        spells: [],
        resources: fullCasterSlots(1),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: const [
          InventoryItem(
            name: 'Spell Scroll (Level 1)',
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
            character: c,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Spell Scroll (Level 1)'));
      expect(find.text('Choose the scroll spell'), findsOneWidget);
      final search = find.byKey(const ValueKey('reference-spell-search'));
      await tester.enterText(search, 'Cure Wounds');
      await tester.pumpAndSettle();
      expect(find.text('0 spells'), findsOneWidget);
      await tester.enterText(search, 'Fly');
      await tester.pumpAndSettle();
      expect(find.text('0 spells'), findsOneWidget);
      await tester.enterText(search, 'Detect Magic');
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.widgetWithText(ListTile, 'Detect Magic'));
      await helpers.tap(tester, find.text('Use this scroll spell'));
      await helpers.tap(tester, find.text('Cast from Scroll'));
      expect(session.inventory.single.quantity, 0);
      expect(
        session.characterState.activeConcentrationSpellFor(c)?.name,
        'Detect Magic',
      );
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
    },
  );

  testWidgets(
    'a named scroll can cast an eligible spell outside the Spellbook',
    (tester) async {
      var character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 1,
        spells: [],
        resources: fullCasterSlots(1),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [
          for (final name in [
            'Spell Scroll (Detect Magic)',
            'Spell Scroll: Fly',
            'Cure Wounds Spell Scroll',
          ])
            InventoryItem(
              name: name,
              quantity: 1,
              weightPerItem: 0,
              category: ItemCategory.consumable,
            ),
        ],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([1]);
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: character,
              initialSession: session,
              diceRoller: dice,
              onCharacterChanged: (value) => character = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open();
      await helpers.tap(tester, find.text('Cure Wounds Spell Scroll'));
      expect(session.inventory.last.quantity, 1);
      expect(find.text('Cast Cure Wounds from a scroll?'), findsNothing);
      await helpers.tap(tester, find.text('Spell Scroll: Fly'));
      expect(find.textContaining('DC 13 Intelligence check'), findsOneWidget);
      await helpers.tap(tester, find.text('Roll Ability Check'));
      expect(session.inventory[1].quantity, 0);
      expect(session.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.text('Spell Scroll (Detect Magic)'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.inventory[0].quantity, 1);
      await helpers.tap(tester, find.text('Spell Scroll (Detect Magic)'));
      expect(find.textContaining('within your casting level'), findsOneWidget);
      await helpers.tap(tester, find.text('Cast from Scroll'));
      expect(session.inventory[0].quantity, 0);
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
      expect(character.spells, isEmpty);
      expect(session.characterState.concentrationTurnsRemaining, 100);

      session = CharacterSession.fromJson(session.toJson());
      await open();
      expect(find.byTooltip('Concentration: Detect Magic'), findsOneWidget);
      final rest = RestPlan.forCharacter(
        character: character,
        currentState: session.characterState,
        type: RestType.shortRest,
      );
      expect(rest.updatedState.concentrationSpellId, isNull);
    },
  );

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
