import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Devotion and Courage suppress existing conditions and prevent new ones',
    (tester) async {
      final paladin = seedCharacters.first.copyWith(
        characterClass: 'Paladin',
        level: 10,
        subclasses: {'Paladin': 'Oath of Devotion'},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(paladin).copyWith(
          activeConditions: {'Charmed'},
          conditionTurns: {'Charmed': 4},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: paladin,
            initialSession: session,
            onSessionChanged: (value) => session = value,
            onCharacterChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('• Charmed (suppressed)'), findsOneWidget);
      await tap(tester, find.text('Conditions'));
      final frightened = find.widgetWithText(CheckboxListTile, 'Frightened');
      expect(find.text('Suppressed by Aura of Devotion'), findsOneWidget);
      expect(tester.widget<CheckboxListTile>(frightened).onChanged, isNull);

      final incapacitated = find.widgetWithText(
        CheckboxListTile,
        'Incapacitated',
      );
      final conditionList = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        incapacitated,
        80,
        scrollable: conditionList,
      );
      await tap(tester, incapacitated);
      expect(session.characterState.conditionTurns['Charmed'], 4);
      expect(session.characterState.canConcentrate, isFalse);
      await tester.scrollUntilVisible(
        frightened,
        -80,
        scrollable: conditionList,
      );
      expect(tester.widget<CheckboxListTile>(frightened).onChanged, isNotNull);
      await tap(tester, frightened);
      expect(session.characterState.activeConditions, contains('Frightened'));
      await tester.scrollUntilVisible(
        incapacitated,
        80,
        scrollable: conditionList,
      );
      await tap(tester, incapacitated);
      await tester.scrollUntilVisible(
        frightened,
        -80,
        scrollable: conditionList,
      );
      expect(find.text('Suppressed by Aura of Courage'), findsOneWidget);
      expect(session.characterState.conditionTurns['Charmed'], 4);
      await tap(tester, find.text('Close'));
      expect(find.text('• Frightened (suppressed)'), findsOneWidget);
    },
  );

  test('Courage applies to every Paladin and Devotion requires its oath', () {
    final paladin = seedCharacters.first.copyWith(
      characterClass: 'Paladin',
      level: 10,
      subclasses: {'Paladin': 'Oath of Devotion'},
    );
    final state = CharacterState.fromCharacter(paladin);
    expect(state.paladinConditionAurasFor(paladin.copyWith(level: 7)), {
      'Charmed': 'Aura of Devotion',
    });
    expect(state.paladinConditionAurasFor(paladin.copyWith(subclasses: {})), {
      'Frightened': 'Aura of Courage',
    });
    expect(
      state
          .copyWith(activeConditions: {'Stunned'})
          .paladinConditionAurasFor(paladin),
      isEmpty,
    );
  });

  testWidgets(
    'Aura of Protection applies to concentration saves after damage',
    (tester) async {
      final paladin = seedCharacters.first.copyWith(
        characterClass: 'Paladin',
        level: 6,
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.charisma: 16,
        },
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(
          paladin,
        ).copyWith(concentrationSpellId: 'detect_magic'),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: paladin,
            initialSession: session,
            onSessionChanged: (value) => session = value,
            onCharacterChanged: (_) {},
            diceRoller: SequenceDiceRoller([5]),
          ),
        ),
      );
      await tester.tap(find.text('34 / 42'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '2');
      await tester.tap(find.textContaining('Damage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Roll Save'));
      await tester.pumpAndSettle();
      expect(session.timeline.first.title, 'Concentration Save: 10');
      expect(session.characterState.concentrationSpellId, 'detect_magic');
      expect(find.text('DC 10 · Concentration maintained'), findsOneWidget);
    },
  );

  test('live save bonuses apply after Beast minima and are not serialized', () {
    final character = seedCharacters.first.copyWith(
      abilityScores: {Ability.dexterity: 10},
      savingThrowProficiencies: {},
      saveModifierMinimums: {Ability.dexterity: 4},
      savingThrowBonus: 3,
    );
    expect(character.savingThrowFor(Ability.dexterity).modifier, 7);
    expect(character.copyWith(name: 'Renamed').savingThrowBonus, 3);
    expect(Character.fromJson(character.toJson()).savingThrowBonus, 0);
  });

  for (final (level, charisma, incapacitated, total, radius) in [
    (5, 16, false, 12, 0),
    (6, 16, false, 15, 10),
    (6, 8, false, 13, 10),
    (6, 16, true, 12, 0),
    (18, 16, false, 15, 30),
  ]) {
    testWidgets(
      'Paladin $level CHA $charisma incapacitated=$incapacitated aura',
      (tester) async {
        final paladin = seedCharacters.first.copyWith(
          characterClass: 'Paladin',
          level: level,
          abilityScores: {
            ...seedCharacters.first.abilityScores,
            Ability.charisma: charisma,
          },
        );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(
            paladin,
          ).copyWith(activeConditions: incapacitated ? {'Incapacitated'} : {}),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: paladin,
              initialSession: session,
              onSessionChanged: (value) => session = value,
              onCharacterChanged: (_) {},
              diceRoller: SequenceDiceRoller([10]),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (radius > 0) {
          expect(find.textContaining('$radius-foot Emanation'), findsOneWidget);
        } else {
          expect(find.textContaining('Aura of Protection +'), findsNothing);
        }
        final save = find.byTooltip('Dexterity saving throw');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(session.timeline.first.title, 'Dexterity Save: $total');
      },
    );
  }
}
