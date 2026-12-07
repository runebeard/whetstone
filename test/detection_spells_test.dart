import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  for (final name in [
    'Detect Magic',
    'Detect Evil and Good',
    'Detect Poison and Disease',
  ]) {
    testWidgets('$name tracks duration and its concentration controls', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'test-detection',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 3,
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
        resources: fullCasterSlots(3),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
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
      await helpers.tap(tester, find.text(name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
      final concentration = find.byTooltip('Concentration: $name');
      await helpers.tap(tester, concentration);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('thin sheet of lead'),
        ),
        findsOneWidget,
      );
      final aura = find.text('Inspect visible aura');
      if (name != 'Detect Magic') {
        expect(aura, findsNothing);
        await helpers.tap(tester, find.text('End Concentration'));
        expect(session.characterState.concentrationSpellId, isNull);
        return;
      }
      final auraButton = find.ancestor(
        of: aura,
        matching: find.byType(TextButton),
      );
      expect(tester.widget<TextButton>(auraButton).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, aura);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, aura);
      await helpers.tap(tester, find.text('Confirm Magic action'));
      expect(session.timeline.first.title, 'Detect Magic · Aura inspected');
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.concentrationTurnsRemaining, 99);
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
    });
  }
}
