import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_ranger_five_test.dart' as ranger;

void main() {
  testWidgets('Fast Movement follows the saved armor choice at Barbarian 5', (
    tester,
  ) async {
    var c = seedCharacters.first.copyWith(
      characterClass: 'Barbarian',
      level: 5,
      walkingSpeedOverride: 35,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: c,
          initialSession: CharacterSession.fromCharacter(c),
          onCharacterChanged: (value) => c = value,
          onSessionChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Walking Speed: 35 ft.'), findsOneWidget);
    await helpers.tap(tester, find.text('Profile'));
    await quick.scrollTap(tester, find.text('Fast Movement · Review armor'));
    await helpers.tap(tester, find.text('No Heavy armor'));
    expect(Character.fromJson(c.toJson()).fastMovementSpeedBonus, 10);
    expect(
      c.copyWith(additionalClassLevels: {'Fighter': 1}).fastMovementSpeedBonus,
      0,
    );
    await helpers.tap(tester, find.text('Explore'));
    expect(find.text('Walking Speed: 45 ft.'), findsOneWidget);
    expect(find.textContaining('Climb and Swim Speeds:'), findsNothing);
    await helpers.tap(tester, find.text('Profile'));
    await quick.scrollTap(tester, find.text('Fast Movement · No Heavy armor'));
    await helpers.tap(tester, find.text('Heavy armor'));
    await helpers.tap(tester, find.text('Explore'));
    expect(find.text('Walking Speed: 35 ft.'), findsOneWidget);
  });

  testWidgets(
    'Wild Shape uses the Beast speeds separately from the owner’s Roving',
    (tester) async {
      final c = ranger
          .build(6)
          .copyWith(
            level: 8,
            additionalClassLevels: {'Druid': 2},
            rovingWithoutHeavyArmour: true,
          );
      final initial = CharacterSession.fromCharacter(c);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: CharacterSession(
              characterState: initial.characterState.copyWith(
                wildShapeForm: 'Wolf',
              ),
              inventory: initial.inventory,
              archivedInventory: initial.archivedInventory,
            ),
            onCharacterChanged: (_) {},
            onSessionChanged: (_) {},
          ),
        ),
      );
      final walking = tester.widget<Text>(
        find.byKey(const ValueKey('walking-speed')),
      );
      expect(walking.data, 'Walking Speed: 40 ft.');
      expect(find.textContaining('Climb and Swim Speeds:'), findsNothing);
    },
  );
  testWidgets(
    'Roving takes armor confirmation, respects exhaustion and keeps equal climb and swim speeds',
    (tester) async {
      var c = ranger.build(6);
      final initial = CharacterSession.fromCharacter(c);
      final session = CharacterSession(
        characterState: initial.characterState.copyWith(exhaustionLevel: 1),
        inventory: initial.inventory,
        archivedInventory: initial.archivedInventory,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (value) => c = value,
            onSessionChanged: (_) {},
          ),
        ),
      );
      final ordinary = find.text('Walking Speed: 25 ft.');
      expect(ordinary, findsOneWidget);
      expect(find.text('Climb and Swim Speeds: 25 ft.'), findsOneWidget);
      await helpers.tap(tester, find.text('Profile'));
      await quick.scrollTap(tester, find.text('Roving · Review armor'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.rovingWithoutHeavyArmour, isFalse);
      await quick.scrollTap(tester, find.text('Roving · Review armor'));
      await helpers.tap(tester, find.text('No Heavy armor'));
      expect(Character.fromJson(c.toJson()).rovingWithoutHeavyArmour, isTrue);
      await helpers.tap(tester, find.text('Explore'));
      expect(find.text('Walking Speed: 35 ft.'), findsOneWidget);
      expect(find.text('Climb and Swim Speeds: 35 ft.'), findsOneWidget);
      await helpers.tap(tester, find.text('Profile'));
      await quick.scrollTap(tester, find.text('Roving · No Heavy armor'));
      await helpers.tap(tester, find.text('Heavy armor'));
      await helpers.tap(tester, find.text('Explore'));
      expect(ordinary, findsOneWidget);
      expect(c.origin!.speed, 30);
    },
  );
  test(
    'Roving bonus checks Ranger class level independently of total level',
    () {
      final c = ranger.build(6).copyWith(rovingWithoutHeavyArmour: true);
      expect(c.rovingSpeedBonus, 10);
      expect(
        c.copyWith(additionalClassLevels: {'Fighter': 1}).rovingSpeedBonus,
        0,
      );
      expect(c.copyWith(rovingWithoutHeavyArmour: false).rovingSpeedBonus, 0);
    },
  );
}
