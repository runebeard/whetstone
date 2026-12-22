import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'quick_warlock_progression_test.dart' as warlock;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final atWill in [false, true]) {
    testWidgets(
      'Arcane Eye tracks its position and one Bonus Action, atWill=$atWill',
      (tester) async {
        final invocation = WarlockInvocation.visionsOfDistantRealms;
        final base = atWill
            ? warlock.buildWarlock(9)
            : seedCharacters.first.copyWith(
                characterClass: 'Wizard',
                level: 7,
                resources: fullCasterSlots(7),
              );
        final eligible = atWill
            ? base.copyWith(features: [...base.features, invocation.feature])
            : base;
        final spell = atWill
            ? warlockInvocationSpells(
                eligible,
              ).singleWhere((s) => s.name == 'Arcane Eye')
            : beta5ReferenceSpell(
                'Arcane Eye',
                id: 'eye',
                castingAbility: Ability.intelligence,
              ).withPrepared(true);
        final character = eligible.copyWith(
          spells: [spell],
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        final resources = {...session.characterState.resourceValues};
        final dice = SequenceDiceRoller([]);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text(atWill ? 'Cast at Will' : 'Cast'));
        await tester.enterText(find.byType(TextField), 'Gate');
        await helpers.tap(tester, find.text('Confirm placement'));
        if (!atWill) {
          await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
        }
        expect(session.characterState.concentrationTarget, 'Eye · Gate');
        expect(session.characterState.concentrationTurnsRemaining, 600);
        if (atWill) {
          expect(session.characterState.resourceValues, resources);
        } else {
          expect(session.characterState.resourceValues[spellSlotId(4)], 0);
        }
        await helpers.tap(tester, find.byTooltip('Concentration: Arcane Eye'));
        await helpers.tap(tester, find.text('Move Arcane Eye · Bonus Action'));
        await tester.enterText(find.byType(TextField).first, '31');
        await tester.enterText(find.byType(TextField).last, 'Stairs');
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Confirm move'),
              )
              .onPressed,
          isNull,
        );
        await tester.enterText(find.byType(TextField).first, '15');
        await helpers.tap(tester, find.text('Confirm move'));
        expect(session.characterState.concentrationTarget, 'Eye · Stairs');
        expect(
          session.usedCombatActions,
          contains(CombatActionCost.bonusAction),
        );
        final restored = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, restored, dice, (s) => session = s);
        await helpers.tap(tester, find.byTooltip('Concentration: Arcane Eye'));
        expect(
          tester
              .widget<TextButton>(
                find.widgetWithText(
                  TextButton,
                  'Move Arcane Eye · Bonus Action',
                ),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(tester, find.text('Close'));
        await helpers.tap(tester, find.text('Next Turn'));
        expect(session.characterState.concentrationTurnsRemaining, 599);
        await helpers.tap(tester, find.byTooltip('Concentration: Arcane Eye'));
        expect(
          tester
              .widget<TextButton>(
                find.widgetWithText(
                  TextButton,
                  'Move Arcane Eye · Bonus Action',
                ),
              )
              .onPressed,
          isNotNull,
        );
        await helpers.tap(tester, find.text('End Concentration'));
        expect(session.characterState.concentrationSpellId, isNull);
      },
    );
  }
}
