import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Hallow retains distinct ward and resistance targets until dispelled',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Hallow',
        id: 'hallow',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 9,
        spells: [spell],
        resources: fullCasterSlots(9),
      );
      var session = lucky.sessionFor(character);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).first, 'Temple');
      await tester.enterText(find.byType(TextField).last, '40');
      await helpers.tap(tester, find.widgetWithText(FilterChip, 'Fiend').first);
      await helpers.tap(tester, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(tester, find.text('Resistance').last);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('hallow-extra-Humanoid')),
      );
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<IncomingDamageType>),
      );
      await helpers.tap(tester, find.text('Necrotic').last);
      await helpers.tap(tester, find.text('Confirm ward'));
      await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
      final state = CharacterSession.fromJson(session.toJson()).characterState;
      final ward = state.activeHallows.single;
      expect(
        ward,
        contains(
          'Temple · 40-ft. radius · Barred: Fiend · Resistance (Necrotic) · Affects: Humanoid',
        ),
      );
      expect(state.resourceValues[spellSlotId(5)], 0);
      expect(state.conditionTurns[ward], isNull);
      final rested = RestPlan.forCharacter(
        type: RestType.longRest,
        character: character,
        currentState: state,
      ).updatedState;
      expect(rested.activeHallows, contains(ward));
      await helpers.tap(tester, find.byTooltip('Area wards'));
      await helpers.tap(tester, find.text(ward));
      expect(session.characterState.activeHallows, isEmpty);
    },
  );
}
