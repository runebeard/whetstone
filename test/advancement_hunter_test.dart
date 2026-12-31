import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_prey_test.dart' as prey;
import 'hunter_defense_test.dart' as defense;

void main() {
  testWidgets(
    'Hunter takes both initial choices in advancement and cannot replace them on the next level',
    (tester) async {
      var hero = prey.hunter(prey: null).copyWith(level: 6);
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (v) => hero = v,
            onSessionChanged: (s) => session = s,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> open(String level) async {
        if (level == '7') {
          await helpers.tap(tester, find.text('Profile'));
        }
        await helpers.tap(tester, find.text('Advance Character'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          level,
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }

      await open('7');
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-prey-hordeBreaker')),
      );
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-defense-multiattackDefense')),
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final read = Character.fromJson(hero.toJson());
      expect(read.hunterPrey, HunterPrey.hordeBreaker);
      expect(read.hunterDefense, HunterDefense.multiattackDefense);
      expect(session.characterState.hunterPreyChoiceAvailable, isFalse);
      expect(session.characterState.hunterDefenseChoiceAvailable, isFalse);
      await open('8');
      await quick.scrollTap(
        tester,
        find.textContaining('Horde Breaker · Change'),
      );
      expect(find.textContaining('Horde Breaker · Change'), findsOneWidget);
      expect(
        find.textContaining('Multiattack Defense · Change'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('advancement-prey-colossusSlayer')),
        findsNothing,
      );
    },
  );
  testWidgets(
    'Ranger level correction removes ineligible defense but keeps prey',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: defense.hunter()),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved!.hunterPrey, HunterPrey.hordeBreaker);
      expect(saved!.hunterDefense, isNull);
    },
  );
}
