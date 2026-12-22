import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (reaction, confirms, failed) in [
    (false, true, false),
    (false, true, true),
    (false, false, false),
    (true, false, true),
    (true, true, false),
  ]) {
    testWidgets(
      'Beast save extends Rage only for a confirmed enemy save on own turn, reaction=$reaction confirm=$confirms failed=$failed',
      (tester) async {
        final character = tiger
            .druid(3)
            .copyWith(additionalClassLevels: {'Barbarian': 1});
        final state = beasts
            .formSession(character, 'Constrictor Snake')
            .characterState
            .copyWith(
              activeConditions: {ragingCondition},
              conditionTurns: {ragingCondition: 1},
              rageTurnsElapsed: 5,
            );
        var session = CharacterSession(
          characterState: state,
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: reaction ? {CombatActionCost.action} : {},
          readiedAction: reaction ? 'Constrict when approached' : null,
          readiedEffect: reaction
              ? 'beast-save:wild-shape-constrictor-snake:Constrict'
              : null,
        );
        final dice = SequenceDiceRoller(failed ? [1, 2, 3] : []);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        final trigger = reaction
            ? find.text('Trigger')
            : find.widgetWithText(OutlinedButton, 'Constrict · Action');
        await helpers.tap(tester, trigger);
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.characterState.conditionTurns[ragingCondition], 1);
        expect(
          session.usedCombatActions,
          reaction ? {CombatActionCost.action} : isEmpty,
        );
        await helpers.tap(tester, trigger);
        if (confirms) {
          await helpers.tap(
            tester,
            find.widgetWithText(CheckboxListTile, 'Enemy saves on my turn'),
          );
        }
        await helpers.tap(
          tester,
          find.text(
            failed
                ? 'Eligible target · Save failed'
                : 'Eligible target · Save succeeded',
          ),
        );
        expect(
          session.characterState.conditionTurns[ragingCondition],
          confirms ? 2 : 1,
        );
        expect(session.characterState.rageTurnsElapsed, 5);
        expect(
          session.usedCombatActions,
          reaction
              ? {CombatActionCost.action, CombatActionCost.reaction}
              : {CombatActionCost.action},
        );
        expect(
          session.usedCombatActions,
          isNot(contains(CombatActionCost.bonusAction)),
        );
        expect(dice.index, failed ? 3 : 0);
        if (confirms) {
          expect(
            session.timeline.first.detail,
            contains('Rage extended by enemy save'),
          );
        }
      },
    );
  }
}
