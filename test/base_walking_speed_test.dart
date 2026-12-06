import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;

void main() {
  testWidgets('Profile edits base Speed separately from Exhaustion and reset', (
    tester,
  ) async {
    var character = seedCharacters.first;
    final initial = CharacterSession.fromCharacter(character);
    final session = CharacterSession(
      characterState: initial.characterState.copyWith(exhaustionLevel: 2),
      inventory: initial.inventory,
      archivedInventory: [],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Walking Speed: 20 ft.'), findsOneWidget);
    await tap(tester, find.text('Profile'));
    final edit = find.byKey(const ValueKey('base-walking-speed'));
    await tap(tester, edit);
    final field = find.byKey(const ValueKey('turn-walking-speed'));
    await tester.enterText(field, '40');
    await tap(tester, find.text('Save Speed'));
    expect(character.walkingSpeedOverride, 40);
    expect(Character.fromJson(character.toJson()).baseWalkingSpeed, 40);
    await tap(tester, find.text('Explore'));
    expect(find.text('Walking Speed: 30 ft.'), findsOneWidget);
    await tap(tester, find.text('Profile'));
    await tap(tester, edit);
    await tap(tester, find.text('Use default Speed'));
    expect(character.walkingSpeedOverride, isNull);
    await tap(tester, find.text('Explore'));
    expect(find.text('Walking Speed: 20 ft.'), findsOneWidget);
  });
}
