import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final foresight = beta5ReferenceSpell(
    'Foresight',
    id: 'foresight',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 17,
    spells: [foresight],
    initiallyPinnedActionKeys: {foresight.actionKey},
    resources: [
      ...fullCasterSlots(17).where((slot) => slot.id != spellSlotId(9)),
      CharacterResource(
        id: spellSlotId(9),
        name: 'Level 9 Spell Slots',
        maximum: 2,
        initialValue: 2,
        rechargePeriod: RechargePeriod.longRest,
      ),
    ],
  );

  test(
    'Foresight duration survives reload, counts through turns and expires on rest',
    () {
      final state = CharacterState.fromCharacter(character).copyWith(
        activeConditions: {foresightCondition},
        conditionTurns: {foresightCondition: 4800},
      );
      final saved = CharacterState.fromJson(
        state.toJson(),
      ).advanceConditionTurn();
      expect(saved.conditionTurns[foresightCondition], 4799);
      final short = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: saved,
      ).updatedState;
      expect(short.conditionTurns[foresightCondition], 4199);
      final long = RestPlan.forCharacter(
        type: RestType.longRest,
        character: character,
        currentState: short,
      ).updatedState;
      expect(long.hasTimedCondition(foresightCondition), isFalse);
    },
  );

  testWidgets(
    'Foresight grants D20 Advantage, cancels Disadvantage, and ends on recasting for another creature',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([4, 18, 3, 16, 9, 10]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Foresight').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 9 · 2 remaining'));
      expect(
        session.characterState.hasTimedCondition(foresightCondition),
        isTrue,
      );
      expect(session.characterState.conditionTurns[foresightCondition], 4800);
      expect(session.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.text('⚡ Init'));
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('initiative-die-result')))
            .data,
        '18',
      );
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.byTooltip('Strength saving throw'));
      expect(dice.index, 4);
      await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(tester, find.text('Disadvantage'));
      await helpers.tap(tester, find.byTooltip('Strength saving throw'));
      expect(dice.index, 5);
      await helpers.tap(tester, find.text('Next Turn'));
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      expect(session.characterState.conditionTurns[foresightCondition], 4799);
      await helpers.tap(tester, find.text('Foresight').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Another creature'));
      await helpers.tap(tester, find.text('Level 9 · 1 remaining'));
      expect(
        session.characterState.hasTimedCondition(foresightCondition),
        isFalse,
      );
      expect(session.characterState.resourceValues[spellSlotId(9)], 0);
      await helpers.tap(tester, find.byTooltip('Strength saving throw'));
      expect(dice.index, 6);
    },
  );
}
