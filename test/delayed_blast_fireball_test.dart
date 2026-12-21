import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Delayed Blast Fireball',
    id: 'bead',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 15,
    spells: [spell],
    resources: fullCasterSlots(15),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  test(
    'Accumulation survives portable state, and ending clears the managed dice',
    () {
      final state = CharacterState.fromCharacter(character).copyWith(
        concentrationSpellId: spell.id,
        concentrationTurnsRemaining: 3,
        delayedBlastDice: 12,
      );
      final charged = CharacterState.fromJson(
        state.toJson(),
      ).advanceConcentrationTurn();
      expect(charged.delayedBlastDice, 13);
      expect(charged.advanceConcentrationTurn().delayedBlastDice, 14);
      expect(
        charged
            .advanceConcentrationTurn()
            .advanceConcentrationTurn()
            .delayedBlastDice,
        isNull,
      );
      expect(
        charged.copyWith(clearConcentration: true).delayedBlastDice,
        isNull,
      );
    },
  );

  testWidgets(
    'An upcast bead charges without rolling and detonates once after reload',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller(List.filled(14, 2));
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Delayed Blast Fireball').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[spellSlotId(8)], 1);
      expect(dice.index, 0);
      await helpers.tap(tester, find.text('Delayed Blast Fireball').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).last, 'Hall');
      await helpers.tap(tester, find.text('Place bead'));
      await helpers.tap(tester, find.text('Level 8 · 1 remaining'));
      expect(session.characterState.delayedBlastDice, 13);
      expect(session.characterState.concentrationTarget, 'Hall');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(dice.index, 0);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.characterState.delayedBlastDice, 14);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Delayed Blast Fireball'),
      );
      await helpers.tap(tester, find.text('Detonate bead'));
      expect(dice.index, 14);
      expect(session.characterState.delayedBlastDice, isNull);
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.resourceValues[spellSlotId(8)], 0);
      expect(
        session.timeline.where(
          (event) => event.title.contains('Detonation: 28'),
        ),
        hasLength(1),
      );
    },
  );

  testWidgets(
    'A bead automatically explodes once when its final turn elapses',
    (tester) async {
      final state = CharacterState.fromCharacter(character).copyWith(
        concentrationSpellId: spell.id,
        concentrationTurnsRemaining: 1,
        delayedBlastDice: 20,
        concentrationTarget: 'Bridge',
      );
      var session = CharacterSession(
        characterState: state,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller(List.filled(20, 2));
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.delayedBlastDice, isNull);
      expect(dice.index, 20);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(dice.index, 20);
      expect(
        session.timeline.where(
          (event) => event.title.contains('Detonation: 40'),
        ),
        hasLength(1),
      );
    },
  );
}
