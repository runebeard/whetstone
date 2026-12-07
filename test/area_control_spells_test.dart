import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  for (final (name, save, effect) in [
    ('Entangle', Ability.strength, 'Restrained'),
    ('Faerie Fire', Ability.dexterity, 'Invisible'),
  ]) {
    testWidgets('$name prompts for the correct target save', (tester) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'area-control',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      expect(spell.savingThrowAbility, save);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 3,
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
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
      final dc = character.spellSaveDc(spell);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('DC $dc ${save.label} saving throw.'),
        ),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Failed save'));
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.activeConditions, isEmpty);
      expect(session.timeline.first.detail, contains('Failed save · DC $dc'));
      expect(session.timeline.first.detail, contains(effect));
    });
  }
}
