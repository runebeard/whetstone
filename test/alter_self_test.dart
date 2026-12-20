import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/alter_self.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  test('all transformation choices preserve their casting ability', () {
    for (final form in AlterSelfForm.values) {
      for (final ability in [
        Ability.intelligence,
        Ability.wisdom,
        Ability.charisma,
      ]) {
        expect(AlterSelfForm.fromTarget(form.target(ability)), (form, ability));
      }
    }
    expect(AlterSelfForm.fromTarget('Self'), isNull);
  });

  testWidgets(
    'Alter Self switches from aquatic adaptation to spellcasting natural weapons',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Alter Self',
        id: 'alter',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final base = seedCharacters.first;
      final character = base.copyWith(
        characterClass: 'Sorcerer',
        level: 5,
        abilityScores: {...base.abilityScores, Ability.charisma: 18},
        spells: [spell],
        resources: fullCasterSlots(5),
        weapons: [],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([20, 4, 6]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Aquatic Adaptation'));
      await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(
        session.characterState.concentrationTarget,
        'Self · Aquatic Adaptation · Charisma',
      );
      expect(
        find.text('Swimming remaining: 30 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      final concentration = find.byTooltip('Concentration: Alter Self');
      await helpers.tap(tester, concentration);
      final change = find.widgetWithText(
        TextButton,
        'Change transformation · Magic action',
      );
      expect(tester.widget<TextButton>(change).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, change);
      await helpers.tap(tester, find.text('Claws'));
      expect(
        session.characterState.concentrationTarget,
        'Self · Claws · Charisma',
      );
      expect(session.characterState.concentrationTurnsRemaining, 599);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(find.textContaining('Swimming remaining:'), findsNothing);
      expect(session.usedCombatActions, {CombatActionCost.action});
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      final unarmed = find.widgetWithText(OutlinedButton, 'Unarmed Strike');
      await helpers.tap(tester, unarmed);
      await helpers.tap(tester, find.text('Damage · Claws'));
      expect(
        session.timeline.first.title,
        'Unarmed Strike Attack: ${24 + character.proficiencyBonus}',
      );
      await helpers.tap(tester, find.text('Hit · Apply unarmed damage'));
      expect(session.timeline.first.title, 'Unarmed Strike Damage: 14');
      expect(session.timeline.first.detail, contains('slashing'));
      expect(dice.index, 3);
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('End Concentration'));
      expect(session.characterState.concentrationTarget, isNull);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, unarmed);
      expect(find.text('Damage · Claws'), findsNothing);
      await helpers.tap(tester, find.text('Cancel'));
    },
  );
}
