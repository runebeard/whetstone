import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/turn_movement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final character = seedCharacters.first.copyWith(
    characterClass: 'Rogue',
    level: 17,
    subclasses: {'Rogue': 'Thief'},
  );

  for (final take in [true, false]) {
    testWidgets(
      'Thief Reflexes can be ${take ? 'taken' : 'skipped'} in the first round',
      (tester) async {
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(character),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          combatInitiative: 18,
          turnMovement: const TurnMovement(spentFeet: 12),
          usedCombatActions: {CombatActionCost.action},
          sneakAttackUsedThisTurn: true,
        );
        await lucky.show(
          tester,
          character,
          session,
          SequenceDiceRoller([]),
          (s) => session = s,
        );
        await helpers.tap(tester, find.text('Next Turn'));
        expect(find.text("Thief's Reflexes"), findsOneWidget);
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.combatRound, 1);
        expect(session.usedCombatActions, {CombatActionCost.action});
        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(
          tester,
          find.text(take ? 'Take second turn' : 'Skip second turn'),
        );
        expect(session.combatRound, 2);
        expect(session.thiefReflexesUsed, take);
        expect(session.usedCombatActions, isEmpty);
        expect(session.sneakAttackUsedThisTurn, isFalse);
        expect(session.turnMovement?.spentFeet ?? 0, 0);
        expect(
          find.text(take ? 'Round 1 · Second turn' : 'Round 2'),
          findsOneWidget,
        );
        expect(
          find.text(take ? 'Initiative 8' : 'Initiative 18'),
          findsOneWidget,
        );
        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(
          tester,
          character,
          saved,
          SequenceDiceRoller([]),
          (s) => session = s,
        );
        expect(
          find.text(take ? 'Initiative 8' : 'Initiative 18'),
          findsOneWidget,
        );
        await helpers.tap(tester, find.text('Next Turn'));
        expect(find.text(take ? 'Round 2' : 'Round 3'), findsOneWidget);
        expect(find.text('Initiative 18'), findsOneWidget);
        expect(find.text("Thief's Reflexes"), findsNothing);
      },
    );
  }
}
