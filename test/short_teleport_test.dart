import 'package:flutter/material.dart';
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
  for (final (name, level, maximum, blocked) in [
    ('Misty Step', 2, 30, false),
    ('Dimension Door', 4, 500, false),
    ('Dimension Door', 4, 500, true),
  ]) {
    testWidgets(
      '$name validates distance and preserves movement, blocked=$blocked',
      (tester) async {
        final spell = beta5ReferenceSpell(
          name,
          id: 'step',
          castingAbility: Ability.intelligence,
        ).withPrepared(true);
        final character = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 7,
          maxHp: 30,
          currentHp: 30,
          spells: [spell],
          resources: fullCasterSlots(7),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        final dice = SequenceDiceRoller(blocked ? [1, 2, 3, 4] : []);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text(name).first);
        await helpers.tap(tester, find.text('Cast'));
        await tester.enterText(find.byType(TextField).first, 'Bridge');
        await tester.enterText(find.byType(TextField).last, '${maximum + 1}');
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Confirm destination'),
              )
              .onPressed,
          isNull,
        );
        await tester.enterText(find.byType(TextField).last, '$maximum');
        if (name == 'Dimension Door') {
          await helpers.tap(
            tester,
            find.widgetWithText(SwitchListTile, 'Bring a willing companion'),
          );
          if (blocked) {
            await helpers.tap(
              tester,
              find.widgetWithText(
                SwitchListTile,
                'Occupied or completely obstructed landing',
              ),
            );
          }
        }
        await helpers.tap(tester, find.text('Confirm destination'));
        final initial =
            session.characterState.resourceValues[spellSlotId(level)]!;
        await helpers.tap(
          tester,
          find.text('Level $level · $initial remaining'),
        );
        expect(
          session.characterState.resourceValues[spellSlotId(level)],
          initial - 1,
        );
        expect(session.usedCombatActions, {
          level == 2 ? CombatActionCost.bonusAction : CombatActionCost.action,
        });
        expect(session.turnMovement?.spentFeet ?? 0, 0);
        expect(session.characterState.currentHp, blocked ? 20 : 30);
        expect(
          session.timeline.any(
            (event) => event.title.contains(
              blocked ? 'Dimension Door · Failed' : '$name · Teleported',
            ),
          ),
          isTrue,
        );
        expect(dice.index, blocked ? 4 : 0);
      },
    );
  }
}
