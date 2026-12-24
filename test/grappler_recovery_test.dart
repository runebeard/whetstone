import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/feature.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_level_three_test.dart' as quick;
import 'quick_create_test.dart' as flow;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (strength, dexterity, message) in [
    (12, 12, 'Grappler requires Strength or Dexterity 13'),
    (20, 20, 'Strength and Dexterity have both reached'),
    (13, 19, ''),
  ]) {
    testWidgets(
      'Grappler advancement gates and save STR $strength DEX $dexterity',
      (tester) async {
        final fighter = quick.third(BuiltInClass.fighter);
        final before = fighter.copyWith(
          abilityScores: {
            ...fighter.abilityScores,
            Ability.strength: strength,
            Ability.dexterity: dexterity,
          },
        );
        Character? result;
        await routes.open(
          tester,
          CharacterAdvancement(character: before),
          (value) => result = value,
        );
        final feat = find.byKey(const ValueKey('advancement-grappler'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          '4',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await flow.scrollTap(tester, feat);
        if (message.isNotEmpty) {
          expect(find.textContaining(message), findsOneWidget);
          expect(result, isNull);
          return;
        }
        await helpers.tap(tester, find.text('Cancel'));
        await helpers.tap(tester, feat);
        await helpers.tap(tester, find.text('Dexterity +1 · 19 → 20'));
        expect(find.text('Grappler · One improvement used'), findsOneWidget);
        await helpers.tap(tester, find.text('Clear ability increases'));
        expect(find.text('Grappler · One improvement used'), findsNothing);
        await helpers.tap(tester, feat);
        await helpers.tap(tester, find.text('Dexterity +1 · 19 → 20'));
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        final saved = result!;
        final restored = PortableCharacterDocument.decode(
          PortableCharacterDocument(
            character: saved,
            session: CharacterSession.fromCharacter(saved),
          ).encode(),
        ).character;
        expect(restored.hasGrappler, isTrue);
        expect(restored.scoreFor(Ability.dexterity), 20);
        expect(restored.scoreFor(Ability.strength), 13);
        expect(restored.initiativeModifier, before.initiativeModifier + 1);
        expect(restored.currentHp, before.currentHp);
        await routes.open(
          tester,
          CharacterAdvancement(character: restored),
          (_) {},
        );
        expect(feat, findsNothing);
      },
    );
  }

  for (final response in [
    'Save failed',
    'Save succeeded',
    'Resolve later',
    'Skip',
  ]) {
    testWidgets('Punch and Grab · $response keeps the remaining attacks', (
      tester,
    ) async {
      final fighter = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
        subclasses: {},
        weapons: [],
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.strength: 16,
        },
        features: const [
          Feature(
            id: Character.grapplerFeatureId,
            name: 'Grappler',
            summary: 'Grappler',
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(fighter),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3, 15, 12, 12]);
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              key: UniqueKey(),
              character: fighter,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (next) => session = next,
              diceRoller: dice,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> hit() async {
        await helpers.tap(
          tester,
          find.widgetWithText(OutlinedButton, 'Unarmed Strike'),
        );
        await helpers.tap(tester, find.text('Damage').last);
        await helpers.tap(tester, find.text('Hit · Apply unarmed damage'));
      }

      await open();
      await helpers.tap(
        tester,
        find.text('Grappler · Next attack against a creature I grapple'),
      );
      await hit();
      expect(dice.index, 2);
      expect(find.text('Apply Punch and Grab'), findsOneWidget);
      if (response == 'Skip') {
        await helpers.tap(tester, find.text('Skip'));
      } else {
        await helpers.tap(tester, find.text('Apply Punch and Grab'));
        expect(
          find.textContaining('DC 14 Strength or Dexterity'),
          findsOneWidget,
        );
        await helpers.tap(tester, find.text(response));
      }
      expect(session.punchAndGrabUsedThisTurn, response != 'Skip');
      expect(session.attackActionAttacksRemaining, 1);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(
        session.characterState.activeConditions,
        isNot(contains('Grappled')),
      );
      session = CharacterSession.fromJson(session.toJson());
      await open();
      await hit();
      expect(dice.index, 3);
      expect(session.attackActionAttacksRemaining, 0);
      if (response == 'Skip') {
        await helpers.tap(tester, find.text('Apply Punch and Grab'));
        await helpers.tap(tester, find.text('Resolve later'));
      } else {
        expect(find.text('Apply Punch and Grab'), findsNothing);
      }
      expect(session.punchAndGrabUsedThisTurn, isTrue);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.punchAndGrabUsedThisTurn, isFalse);
      await hit();
      expect(find.text('Apply Punch and Grab'), findsOneWidget);
      await helpers.tap(tester, find.text('Skip'));
    });
  }
}
