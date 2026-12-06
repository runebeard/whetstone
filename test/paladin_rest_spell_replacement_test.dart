import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_paladin_progression_test.dart' show buildPaladin;

void main() {
  testWidgets('Long Rest swaps one prepared Paladin spell and keeps grants', (
    tester,
  ) async {
    var character = chooseBlessedWarrior(buildPaladin(5), {
      'Guidance',
      'Sacred Flame',
    });
    final prepared = paladinPreparedChoices(character);
    final previous = prepared.first;
    final grants = character.spells.where((spell) => spell.isPaladinGrant);
    final replacementName = paladinAdvancementSpellOptions(
      character,
      character.spells,
    ).first;
    final kept = grants.map((spell) => spell.id).toSet();
    final smite = grants.singleWhere((spell) => spell.id == divineSmiteSpellId);
    character = character.copyWith(
      initiallyPinnedActionKeys: {previous.actionKey, smite.actionKey},
    );
    final initial = CharacterSession.fromCharacter(character);
    var session = CharacterSession(
      characterState: initial.characterState.copyWith(
        resourceValues: {
          ...initial.characterState.resourceValues,
          paladinChannelDivinityId: 1,
        },
      ),
      inventory: initial.inventory,
      archivedInventory: [],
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
    await tester.pumpAndSettle();
    Future<void> rest(String type) async {
      await tap(tester, find.text(type));
      await tap(tester, find.text('Take $type'));
    }

    await rest('Short Rest');
    final dialog = find.byType(SimpleDialog);
    expect(find.text('Replace a prepared Paladin spell'), findsNothing);
    await rest('Long Rest');
    await tap(tester, find.text('Keep current Paladin spells'));
    expect(character.spells.any((spell) => spell.id == previous.id), isTrue);

    await rest('Long Rest');
    expect(find.text('Replace a prepared Paladin spell'), findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.text('Divine Smite')),
      findsNothing,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Guidance')),
      findsNothing,
    );
    await tap(
      tester,
      find.descendant(of: dialog, matching: find.text(previous.name)),
    );
    await tap(
      tester,
      find.descendant(of: dialog, matching: find.text(replacementName)),
    );
    expect(dialog, findsNothing);
    final replacement = character.spells.singleWhere(
      (spell) => spell.name == replacementName,
    );
    expect(replacement.prepared, isTrue);
    expect(replacement.castingAbility, Ability.charisma);
    expect(character.spells.any((spell) => spell.id == previous.id), isFalse);
    expect(paladinPreparedChoices(character).length, prepared.length);
    expect(
      character.spells
          .where((spell) => spell.isPaladinGrant)
          .map((spell) => spell.id)
          .toSet(),
      kept,
    );
    expect(session.characterState.pinnedActionKeys, {
      replacement.actionKey,
      smite.actionKey,
    });
    expect(session.characterState.resourceValues[spellSlotId(2)], 2);
    expect(session.characterState.resourceValues[divineSmiteFreeCastId], 1);
  });
}
