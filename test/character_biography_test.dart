import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_biography.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;

void main() {
  testWidgets(
    'Profile biography preserves multiline text and supports clearing',
    (tester) async {
      var character = seedCharacters.first;
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: CharacterSession.fromCharacter(character),
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Profile'));
      final biography = find.byKey(const ValueKey('character-biography'));
      await tap(tester, biography);
      final pronouns = find.byKey(const ValueKey('biography-pronouns'));
      final backstory = find.byKey(const ValueKey('biography-backstory'));
      await tester.enterText(pronouns, 'they/them');
      await tester.ensureVisible(backstory);
      await tester.enterText(backstory, 'First line.\nSecond line.');
      await tap(tester, find.text('Save Biography'));
      expect(find.text('they/them'), findsOneWidget);
      final reopened = Character.fromJson(character.toJson());
      expect(
        reopened.biography.valueOf(BiographyField.backstory),
        'First line.\nSecond line.',
      );

      await tap(tester, biography);
      await tester.enterText(pronouns, '');
      await tap(tester, find.text('Cancel'));
      expect(character.biography.valueOf(BiographyField.pronouns), 'they/them');
      await tap(tester, biography);
      await tester.enterText(pronouns, '');
      await tap(tester, find.text('Save Biography'));
      expect(character.biography.valueOf(BiographyField.pronouns), isEmpty);
      expect(
        character.biography.valueOf(BiographyField.backstory),
        'First line.\nSecond line.',
      );
    },
  );
}
