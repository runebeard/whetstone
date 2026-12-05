import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_ranger_five_test.dart' as ranger;

void main() {
  testWidgets(
    'Long Rest offers exactly one Ranger replacement and preserves other spells and pins',
    (tester) async {
      var character = ranger.build(5);
      final previous = character.spells.singleWhere(
        (s) => s.name == 'Spike Growth',
      );
      final mark = character.spells.singleWhere(isHuntersMark);
      character = character.copyWith(
        initiallyPinnedActionKeys: {previous.actionKey, mark.actionKey},
      );
      final initial = CharacterSession.fromCharacter(character);
      final rush = character.resources.singleWhere(
        (r) => r.name == 'Adrenaline Rush',
      );
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          resourceValues: {
            ...initial.characterState.resourceValues,
            rush.id: 1,
          },
        ),
        inventory: initial.inventory,
        archivedInventory: initial.archivedInventory,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      Future<void> rest(String type) async {
        await helpers.tap(tester, find.text(type));
        await helpers.tap(tester, find.text('Take $type'));
      }

      await rest('Short Rest');
      expect(find.text('Replace a prepared Ranger spell'), findsNothing);
      await rest('Long Rest');
      await helpers.tap(tester, find.text('Keep current Ranger spells'));
      expect(character.spells.any((s) => s.id == previous.id), isTrue);
      await rest('Long Rest');
      final dialog = find.byType(SimpleDialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Hunter’s Mark')),
        findsNothing,
      );
      await helpers.tap(
        tester,
        find.descendant(of: dialog, matching: find.text('Spike Growth')),
      );
      final replacement = find.descendant(
        of: dialog,
        matching: find.text('Silence'),
      );
      await tester.scrollUntilVisible(
        replacement,
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, replacement);
      expect(dialog, findsNothing);
      final updated = character.spells.singleWhere((s) => s.name == 'Silence');
      expect(updated.level, 2);
      expect(updated.prepared, isTrue);
      expect(updated.ritual, isTrue);
      expect(character.spells.any((s) => s.id == previous.id), isFalse);
      expect(character.spells.singleWhere(isHuntersMark).id, mark.id);
      expect(session.characterState.pinnedActionKeys, {
        updated.actionKey,
        mark.actionKey,
      });
      final pool = character.resources.singleWhere(
        (r) => spellSlotLevel(r) == 2,
      );
      expect(session.characterState.resourceValues[pool.id], 2);
    },
  );
}
