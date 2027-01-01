import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/widgets/character_card.dart';

void main() {
  testWidgets('small Vault card shows the actual tiers with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final hero = Character(
      id: 'review-class-split',
      name: 'Tier test',
      characterClass: 'Sorcerer',
      level: 8,
      additionalClassLevels: {'Warlock': 2},
      currentHp: 32,
      maxHp: 53,
      armourClass: 16,
      initiativeModifier: 2,
      status: 'Exploring',
    );
    final restored = Character.fromJson(hero.toJson());
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.6),
          ),
          child: Scaffold(
            body: ListView(
              children: [
                CharacterCard(
                  character: restored,
                  session: CharacterSession.fromCharacter(restored),
                  onTap: () {},
                  onLongPress: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Level 8 · Sorcerer 6 / Warlock 2'), findsOneWidget);
    expect(find.text('Level 8 Sorcerer'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(
      restored.copyWith(additionalClassLevels: {}).levelAndClasses,
      'Level 8 Sorcerer',
    );
  });
  testWidgets('shows live activity, stats, conditions, and warnings', (
    tester,
  ) async {
    var tapped = false;
    final character = Character(
      name: 'Kael',
      characterClass: 'Fighter',
      level: 4,
      currentHp: 20,
      maxHp: 20,
      armourClass: 15,
      initiativeModifier: -1,
      status: 'Exploring',
      resources: const [
        CharacterResource(
          id: 'resource',
          name: 'Resource',
          maximum: 2,
          initialValue: 2,
          rechargePeriod: RechargePeriod.shortRest,
        ),
      ],
    );
    const session = CharacterSession(
      characterState: CharacterState(
        currentHp: 4,
        maxHp: 20,
        temporaryHp: 3,
        armourClass: 17,
        initiativeModifier: -1,
        deathSaveSuccesses: 0,
        deathSaveFailures: 0,
        activeConditions: {'Poisoned'},
        pinnedActionKeys: {},
        resourceValues: {'resource': 0},
      ),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CharacterCard(
            character: character,
            session: session,
            onTap: () => tapped = true,
            onLongPress: () {},
          ),
        ),
      ),
    );

    expect(find.text('In Combat'), findsOneWidget);
    expect(find.text('HP 4 / 20'), findsOneWidget);
    expect(find.text('AC 17'), findsOneWidget);
    expect(find.text('Init -1'), findsOneWidget);
    expect(find.text('3 temporary HP'), findsOneWidget);
    expect(find.text('Poisoned'), findsOneWidget);
    expect(find.text('1 depleted resource'), findsOneWidget);

    await tester.tap(find.byType(CharacterCard));
    expect(tapped, isTrue);
  });
}
