import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Time Stop',
    id: 'time-stop',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 17,
    walkingSpeedOverride: 30,
    spells: [spell],
    resources: fullCasterSlots(17),
    initiallyPinnedActionKeys: {spell.actionKey},
  );
  for (final early in [false, true]) {
    testWidgets(
      'Time Stop refreshes own turns without advancing normal rounds, early=$early',
      (tester) async {
        var session = lucky.sessionFor(character, combat: true);
        final dice = SequenceDiceRoller([2]);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
        await helpers.tap(tester, find.text('Level 9 · 1 remaining'));
        expect(session.characterState.resourceValues[spellSlotId(9)], 0);
        expect(session.timeStopTurnsRemaining, 3);
        expect(session.timeStopPending, isTrue);
        expect(session.usedCombatActions, contains(CombatActionCost.action));
        expect(find.text('Round 1'), findsOneWidget);
        await helpers.tap(tester, find.text('Next Turn'));
        expect(session.timeStopTurnsRemaining, 3);
        expect(session.timeStopPending, isFalse);
        expect(session.timeStopExtraTurns, 1);
        expect(session.usedCombatActions, isEmpty);
        expect(find.text('Round 1'), findsOneWidget);
        await helpers.tap(tester, find.text('Dash +30 ft.'));
        expect(session.usedCombatActions, contains(CombatActionCost.action));
        final restored = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, restored, dice, (s) => session = s);
        expect(find.text('Round 1'), findsOneWidget);
        expect(session.timeStopTurnsRemaining, 3);
        if (early) {
          await helpers.tap(tester, find.text('End Time Stop'));
          await helpers.tap(tester, find.text('Keep Time Stop'));
          expect(session.timeStopTurnsRemaining, 3);
          await helpers.tap(tester, find.text('End Time Stop'));
          await helpers.tap(tester, find.text('Affected another'));
          expect(session.timeStopTurnsRemaining, 0);
          expect(session.timeStopExtraTurns, 1);
        } else {
          for (final remaining in [2, 1]) {
            await helpers.tap(tester, find.text('Next Turn'));
            expect(session.usedCombatActions, isEmpty);
            expect(session.turnMovement?.spentFeet ?? 0, 0);
            expect(session.timeStopTurnsRemaining, remaining);
            expect(find.text('Round 1'), findsOneWidget);
          }
        }
        await helpers.tap(tester, find.text('Next Turn'));
        expect(find.text('Round 2'), findsOneWidget);
        expect(session.timeStopTurnsRemaining, 0);
        expect(session.timeStopExtraTurns, early ? 1 : 3);
        expect(dice.index, 1);
        expect(session.characterState.concentrationSpellId, isNull);
      },
    );
  }

  testWidgets('Time Stop outside combat begins tracking its first extra turn', (
    tester,
  ) async {
    var session = lucky.sessionFor(character);
    await lucky.show(
      tester,
      character,
      session,
      SequenceDiceRoller([1]),
      (s) => session = s,
    );
    await helpers.tap(tester, find.text('Spellbook'));
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 9 · 1 remaining'));
    expect(session.isInCombat, isTrue);
    expect(session.timeStopTurnsRemaining, 2);
    expect(session.timeStopPending, isFalse);
    expect(session.usedCombatActions, isEmpty);
    expect(find.text('Round 1'), findsOneWidget);
  });
}
