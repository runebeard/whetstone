import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'quick_warlock_progression_test.dart' as warlock;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final atWill in [false, true]) {
    testWidgets(
      'Speak with Dead tracks questions and ten-day cooldown, atWill=$atWill',
      (tester) async {
        final invocation = WarlockInvocation.whispersOfTheGrave;
        final base = atWill
            ? warlock.buildWarlock(7)
            : seedCharacters.first.copyWith(
                characterClass: 'Wizard',
                level: 5,
                resources: fullCasterSlots(5),
              );
        final eligible = atWill
            ? base.copyWith(features: [...base.features, invocation.feature])
            : base;
        final spell = atWill
            ? warlockInvocationSpells(
                eligible,
              ).singleWhere((s) => s.name == 'Speak with Dead')
            : beta5ReferenceSpell(
                'Speak with Dead',
                id: 'speak-dead',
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
        await tester.enterText(find.byType(TextField), 'Gatekeeper');
        await helpers.tap(tester, find.text('Confirm eligible corpse'));
        if (!atWill) {
          await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
        }
        if (atWill) {
          expect(session.characterState.resourceValues, resources);
        } else {
          expect(session.characterState.resourceValues[spellSlotId(3)], 1);
        }
        await helpers.tap(tester, find.byTooltip('Corpse conversations'));
        await helpers.tap(tester, find.text('Gatekeeper · 5 questions'));
        await tester.enterText(find.byType(TextField), 'What opened the gate?');
        await helpers.tap(tester, find.text('Record question'));
        expect(
          session.timeline.first.detail,
          contains('What opened the gate?'),
        );
        final restored = CharacterSession.fromJson(session.toJson());
        await lucky.show(tester, character, restored, dice, (s) => session = s);
        await helpers.tap(tester, find.byTooltip('Corpse conversations'));
        expect(find.text('Gatekeeper · 4 questions'), findsOneWidget);
        await helpers.tap(tester, find.text('Close'));
        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text(atWill ? 'Cast at Will' : 'Cast'));
        await tester.enterText(find.byType(TextField), 'gatekeeper');
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Confirm eligible corpse'),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(tester, find.text('Cancel'));
        final rested = RestPlan.forCharacter(
          type: RestType.shortRest,
          character: character,
          currentState: session.characterState,
        ).updatedState;
        expect(rested.activeCorpseConversations, isEmpty);
        expect(rested.recentCorpseTargets, hasLength(1));
      },
    );
  }
}
