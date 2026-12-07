import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'barbarian_frenzy_test.dart' show blade, tap;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final level in [9, 17]) {
    testWidgets('Brutal Strike at Barbarian $level gives up Advantage once', (
      tester,
    ) async {
      final character = seedCharacters.first.copyWith(
        characterClass: 'Barbarian',
        level: level,
        weapons: [blade],
        initiallyPinnedActionKeys: {blade.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([
        if (level == 17) ...[20, 2, 3, 4, 5] else ...[14, 6],
        7,
        8,
      ]);
      Widget app(int generation) => MaterialApp(
        home: CharacterOverview(
          key: ValueKey(generation),
          character: character,
          initialSession: session,
          diceRoller: dice,
          onCharacterChanged: (_) {},
          onSessionChanged: (value) => session = value,
        ),
      );
      await tester.pumpWidget(app(0));
      await tester.pumpAndSettle();

      final prepare = find.text('Brutal Strike · Prepare');
      final prepareButton = find.ancestor(
        of: prepare,
        matching: find.byType(OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(prepareButton).onPressed, isNull);
      await tap(tester, find.text('Reckless Attack · First attack'));
      await tap(tester, find.text('Prepare first attack'));
      await tap(tester, prepare);
      expect(session.brutalStrike, BrutalStrikeState.armed);

      session = CharacterSession.fromJson(session.toJson());
      await tester.pumpWidget(app(1));
      await tester.pumpAndSettle();
      expect(find.text('Brutal Strike prepared · Cancel'), findsOneWidget);
      final attack = find.byKey(ValueKey('attack-attacks-${blade.actionKey}'));
      await tap(tester, attack);
      expect(dice.index, 1);
      expect(session.brutalStrike, BrutalStrikeState.spent);
      expect(
        session.characterState.activeConditions,
        contains(recklessAttackCondition),
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.attackActionAttacksRemaining, 1);
      expect(
        session.timeline.any(
          (event) => event.detail?.contains('Advantage forgone') == true,
        ),
        isTrue,
      );

      await tap(tester, find.text('Hamstring Blow'));
      if (level == 17) {
        await tap(tester, find.text('Sundering Blow'));
      } else {
        expect(find.text('Sundering Blow'), findsNothing);
      }
      await tap(tester, find.text('Apply Brutal Strike'));
      expect(dice.index, level == 17 ? 5 : 2);
      expect(
        session.timeline.first.title,
        'Brutal Strike Damage: ${level == 17 ? 14 : 6}',
      );
      expect(session.timeline.first.detail, contains('Hamstring Blow'));
      expect(session.timeline.first.detail, contains('slashing'));
      if (level == 17) {
        expect(session.timeline.first.detail, contains('Sundering Blow'));
      }

      await tap(tester, attack);
      expect(dice.index, level == 17 ? 7 : 4);
      expect(session.brutalStrike, BrutalStrikeState.spent);
      expect(session.attackActionAttacksRemaining, 0);
      await tap(tester, find.text('Next Turn'));
      expect(session.brutalStrike, BrutalStrikeState.available);
    });
  }

  testWidgets(
    'Disadvantage leaves Brutal Strike prepared for a later unarmed hit',
    (tester) async {
      final character = seedCharacters.first.copyWith(
        characterClass: 'Barbarian',
        level: 9,
        weapons: [],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          activeConditions: {recklessAttackCondition},
          conditionTurns: {recklessAttackCondition: 1},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        brutalStrike: BrutalStrikeState.armed,
        attackRollMadeThisTurn: true,
      );
      final dice = SequenceDiceRoller([8, 18, 6]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> strike() async {
        await tap(
          tester,
          find.widgetWithText(OutlinedButton, 'Unarmed Strike'),
        );
        await tap(tester, find.text('Damage').last);
      }

      await tap(tester, find.byTooltip('Next d20 roll: Normal'));
      await tap(tester, find.text('Disadvantage'));
      await strike();
      await tap(tester, find.text('Miss'));
      expect(session.brutalStrike, BrutalStrikeState.armed);
      expect(dice.index, 1);

      await strike();
      await tap(tester, find.text('Hit · Apply unarmed damage'));
      await tap(tester, find.text('Forceful Blow'));
      await tap(tester, find.text('Apply Brutal Strike'));
      expect(session.brutalStrike, BrutalStrikeState.spent);
      expect(session.timeline.first.title, 'Brutal Strike Damage: 6');
      expect(session.timeline.first.detail, contains('bludgeoning'));
      expect(session.timeline.first.detail, contains('Forceful Blow'));
      expect(dice.index, 3);
    },
  );
}
