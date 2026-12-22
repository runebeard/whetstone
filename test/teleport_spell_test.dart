import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/teleportation_outcome.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Teleport',
    id: 'teleport',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 13,
    maxHp: 30,
    currentHp: 30,
    spells: [spell],
    resources: fullCasterSlots(13),
    initiallyPinnedActionKeys: {spell.actionKey},
  );
  testWidgets(
    'Teleport mishap applies Force damage then rerolls the journey without another slot',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 1, 2, 3, 20, 4, 5, 7]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField), 'Library');
      await helpers.tap(tester, find.text('Confirm destination'));
      await helpers.tap(tester, find.text('Level 7 · 1 remaining'));
      expect(session.characterState.currentHp, 24);
      expect(session.characterState.resourceValues[spellSlotId(7)], 0);
      await helpers.tap(tester, find.text('Continue journey'));
      expect(session.timeline.first.title, 'Teleport · Off target');
      expect(session.timeline.first.detail, contains('9 miles north'));
      expect(session.characterState.resourceValues[spellSlotId(7)], 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.turnMovement?.spentFeet ?? 0, 0);
      expect(dice.index, 8);
    },
  );

  testWidgets('A linked object guarantees arrival without a random outcome', (
    tester,
  ) async {
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await tester.enterText(find.byType(TextField), 'Library');
    await helpers.tap(
      tester,
      find.byType(DropdownButtonFormField<TeleportFamiliarity>),
    );
    await helpers.tap(tester, find.text('Linked object').last);
    await helpers.tap(tester, find.text('Confirm destination'));
    await helpers.tap(tester, find.text('Level 7 · 1 remaining'));
    expect(session.timeline.first.title, 'Teleport · On target');
    expect(session.timeline.first.detail, contains('Library'));
    expect(dice.index, 0);
  });
}
