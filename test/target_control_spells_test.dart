import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:flutter/material.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (name, tier, slotLabel, save, control, diceValues, expected) in [
    (
      'Bane',
      2,
      'Level 2 · 3 remaining',
      Ability.charisma,
      'Roll target Bane penalty',
      [3],
      'Bane · Penalty −3',
    ),
    (
      'Slow',
      3,
      'Level 3 · 3 remaining',
      Ability.wisdom,
      'Check target Somatic spell',
      [1],
      'Slow · Spell fails',
    ),
    (
      'Confusion',
      4,
      'Level 4 · 1 remaining',
      Ability.wisdom,
      'Roll target behavior',
      [1, 4],
      'Confusion · Behavior 1',
    ),
    (
      'Compulsion',
      4,
      'Level 4 · 1 remaining',
      Ability.wisdom,
      'Designate direction · Bonus Action',
      <int>[],
      'Compulsion · West',
    ),
  ]) {
    testWidgets(
      '$name tracks a named failed-save target and resolves its later effect',
      (tester) async {
        final spell = beta5ReferenceSpell(
          name,
          id: 'control',
          castingAbility: Ability.charisma,
        ).withPrepared(true);
        final character = seedCharacters.first.copyWith(
          characterClass: 'Bard',
          level: 7,
          spells: [spell],
          resources: fullCasterSlots(7),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        final dice = SequenceDiceRoller(diceValues);
        expect(spell.areaControlSave, save);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text(name).first);
        await helpers.tap(tester, find.text('Cast'));
        await helpers.tap(tester, find.text(slotLabel));
        await tester.enterText(find.byType(TextField).first, 'Guard');
        await helpers.tap(tester, find.text('Failed save'));
        await helpers.tap(tester, find.text('Done'));
        expect(session.characterState.concentrationAffectedTargets, {'Guard'});
        expect(session.characterState.concentrationTurnsRemaining, 10);
        expect(
          session.characterState.resourceValues[spellSlotId(tier)],
          tier == 4 ? 0 : 2,
        );
        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, saved, dice, (s) => session = s);
        final concentration = find.byTooltip('Concentration: $name');
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text(control));
        await helpers.tap(
          tester,
          find.text(name == 'Compulsion' ? 'West' : 'Guard'),
        );
        expect(session.timeline.first.title, expected);
        expect(dice.index, diceValues.length);
        expect(session.usedCombatActions, {
          CombatActionCost.action,
          if (name == 'Compulsion') CombatActionCost.bonusAction,
        });
        await helpers.tap(tester, concentration);
        if (name == 'Bane') {
          await helpers.tap(
            tester,
            find.text('Confirm effect ended on target'),
          );
          await helpers.tap(tester, find.text('Guard'));
        } else {
          await helpers.tap(
            tester,
            find.text(
              name == 'Compulsion'
                  ? 'Record save after movement'
                  : 'Record end-of-turn save',
            ),
          );
          await helpers.tap(tester, find.text('Guard · Save succeeded'));
        }
        expect(session.characterState.concentrationSpellId, isNull);
      },
    );
  }
}
