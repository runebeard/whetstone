import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final permanent in [false, true]) {
    testWidgets(
      'Private Sanctum applies chosen area protection, permanent=$permanent',
      (tester) async {
        final spell = beta5ReferenceSpell(
          'Private Sanctum',
          id: 'sanctum',
          castingAbility: Ability.intelligence,
        ).withPrepared(true);
        final character = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 9,
          spells: [spell],
          resources: fullCasterSlots(9),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        final dice = SequenceDiceRoller([]);
        await lucky.show(tester, character, session, dice, (s) => session = s);
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
        await tester.enterText(find.byType(TextField).first, 'Library');
        await tester.enterText(find.byType(TextField).last, '150');
        await helpers.tap(
          tester,
          find.widgetWithText(CheckboxListTile, 'Sound blocked'),
        );
        await helpers.tap(
          tester,
          find.widgetWithText(CheckboxListTile, 'Teleportation blocked'),
        );
        if (permanent) {
          await helpers.tap(
            tester,
            find.widgetWithText(SwitchListTile, 'Permanent ward'),
          );
        }
        await helpers.tap(tester, find.text('Confirm ward'));
        expect(find.text('Level 4 · 3 remaining'), findsNothing);
        await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
        final state = CharacterSession.fromJson(
          session.toJson(),
        ).characterState;
        final ward = state.activePrivateSanctums.single;
        expect(
          ward,
          contains(
            'Library · 150-ft. cube · Sound blocked, Teleportation blocked',
          ),
        );
        expect(state.conditionTurns[ward], permanent ? null : 14400);
        expect(state.concentrationSpellId, isNull);
        expect(state.resourceValues[spellSlotId(5)], 0);
        final rested = RestPlan.forCharacter(
          type: RestType.longRest,
          character: character,
          currentState: state,
        ).updatedState;
        expect(rested.activePrivateSanctums, contains(ward));
        expect(rested.conditionTurns[ward], permanent ? null : 9600);
        await helpers.tap(tester, find.byTooltip('Area wards'));
        await helpers.tap(tester, find.text(ward));
        expect(session.characterState.activePrivateSanctums, isEmpty);
      },
    );
  }
}
