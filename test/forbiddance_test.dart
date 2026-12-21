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
  testWidgets(
    'Forbiddance ritual tracks ward details and rolls confirmed trigger damage',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Forbiddance',
        id: 'forbiddance',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 11,
        spells: [spell],
        resources: fullCasterSlots(11),
      );
      var session = lucky.sessionFor(character);
      final dice = SequenceDiceRoller([1, 2, 3, 4, 5]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast as Ritual'));
      await tester.enterText(find.byType(TextField).first, 'Vault');
      await helpers.tap(
        tester,
        find.widgetWithText(CheckboxListTile, 'Undead'),
      );
      await helpers.tap(tester, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(tester, find.text('Necrotic').last);
      await tester.enterText(find.byType(TextField).last, 'Lantern');
      await helpers.tap(tester, find.text('Confirm ward'));
      final state = CharacterSession.fromJson(session.toJson()).characterState;
      final ward = state.activeForbiddances.single;
      expect(ward, contains('Necrotic · Vault · Undead · Password: Lantern'));
      expect(state.conditionTurns[ward], 14400);
      expect(state.resourceValues[spellSlotId(6)], 1);
      final rested = RestPlan.forCharacter(
        type: RestType.longRest,
        character: character,
        currentState: state,
      ).updatedState;
      expect(rested.conditionTurns[ward], 9600);
      await helpers.tap(tester, find.byTooltip('Area wards'));
      await helpers.tap(tester, find.text('Resolve damage · $ward'));
      await helpers.tap(tester, find.text('Ineligible or password spoken'));
      expect(dice.index, 0);
      await helpers.tap(tester, find.byTooltip('Area wards'));
      await helpers.tap(tester, find.text('Resolve damage · $ward'));
      await helpers.tap(tester, find.text('Roll 5d10'));
      expect(dice.index, 5);
      expect(session.timeline.first.title, 'Forbiddance Damage: 15');
      expect(session.timeline.first.detail, contains('Necrotic'));
      expect(session.characterState.conditionTurns[ward], 14400);
    },
  );
}
