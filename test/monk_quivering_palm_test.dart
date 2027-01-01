import 'package:whetstone/models/built_in_class.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'support/sequence_dice_roller.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  for (final (tier, subclass, unlocked) in [
    (16, 'Warrior of the Open Hand', false),
    (17, 'Other', false),
    (17, 'Warrior of the Open Hand', true),
  ]) {
    final monk = seedCharacters.first.copyWith(
      characterClass: 'Monk',
      level: 20,
      additionalClassLevels: {'Fighter': 20 - tier},
      subclasses: {'Monk': subclass},
      resources: BuiltInClass.monk.classResources(
        tier,
        charismaModifier: 0,
        subclass: subclass,
      ),
      weapons: [],
    );
    test('Quivering Palm gate: Monk $tier · $subclass', () {
      expect(monk.hasQuiveringPalm, unlocked);
      expect(
        CharacterSession.fromJson({
          ...CharacterSession.fromCharacter(monk).toJson(),
          'quiveringPalmTarget': 123,
        }).quiveringPalmTarget,
        isNull,
      );
    });
    if (!unlocked) continue;
    for (final outcome in [
      'Successful save',
      'Failed save',
      'End Vibrations Harmlessly',
      'Spent action',
      'Action Surge',
      'Insufficient Focus',
    ]) {
      testWidgets('Quivering Palm · $outcome', (tester) async {
        final low = outcome == 'Insufficient Focus';
        final spent = outcome == 'Spent action';
        final surge = outcome == 'Action Surge';
        final dice = SequenceDiceRoller([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(
            monk,
          ).copyWith(resourceValues: {focusResourceId: low ? 3 : 4}),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          actionSurge: surge ? ActionSurgeState.available : null,
          usedCombatActions: {if (spent || surge) CombatActionCost.action},
        );
        final hp = session.characterState.currentHp;
        final button = find.byKey(const ValueKey('quivering-palm'));
        Future<void> load() async {
          await tester.pumpWidget(
            MaterialApp(
              home: CharacterOverview(
                key: UniqueKey(),
                character: monk,
                initialSession: session,
                onSessionChanged: (s) => session = s,
                onCharacterChanged: (_) {},
                diceRoller: dice,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await load();
        await tap(tester, button);
        if (low) {
          expect(session.characterState.resourceValues[focusResourceId], 3);
          expect(session.quiveringPalmTarget, isNull);
          expect(find.textContaining('requires 4 Focus'), findsOneWidget);
          return;
        }
        await tap(tester, find.text('Cancel'));
        expect(session.characterState.resourceValues[focusResourceId], 4);
        await tap(tester, button);
        await tester.enterText(find.byType(TextField).last, 'Ogre');
        await tap(tester, find.text('Confirm hit · Spend 4 Focus'));
        expect(session.characterState.resourceValues[focusResourceId], 0);
        expect(
          session.usedCombatActions.contains(CombatActionCost.action),
          spent || surge,
        );
        session = CharacterSession.fromJson(session.toJson());
        expect(session.quiveringPalmTarget, 'Ogre');
        await load();
        await tap(tester, button);
        expect(find.textContaining('Ogre · DC'), findsOneWidget);
        await tap(tester, find.text('Cancel'));
        expect(session.quiveringPalmTarget, 'Ogre');
        await tap(tester, button);
        if (spent) {
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Failed save'),
                )
                .onPressed,
            isNull,
          );
          await tap(tester, find.text('End Vibrations Harmlessly'));
        } else {
          await tap(tester, find.text(surge ? 'Failed save' : outcome));
        }
        final dealt = outcome.endsWith('save') || surge;
        if (surge) expect(session.actionSurge, ActionSurgeState.spent);
        expect(session.quiveringPalmTarget, isNull);
        expect(
          session.usedCombatActions.contains(CombatActionCost.action),
          spent || dealt,
        );
        expect(session.characterState.currentHp, hp);
        expect(session.characterState.resourceValues[focusResourceId], 0);
        expect(dice.index, dealt ? 10 : 0);
        if (dealt) {
          expect(
            session.timeline.first.title,
            'Quivering Palm Damage: ${outcome == 'Successful save' ? 27 : 55}',
          );
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
