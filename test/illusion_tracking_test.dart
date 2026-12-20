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
  final disguise = beta5ReferenceSpell(
    'Disguise Self',
    id: 'disguise',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final image = beta5ReferenceSpell(
    'Silent Image',
    id: 'image',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 5,
    spells: [disguise, image],
    resources: fullCasterSlots(5),
    initiallyPinnedActionKeys: {disguise.actionKey, image.actionKey},
  );

  test('Disguise Self replaces its appearance and expires independently', () {
    final first = CharacterState.fromCharacter(
      character,
    ).withDisguiseSelf('Merchant', turns: 1200);
    final replaced = first.withDisguiseSelf('Guard', turns: 600);
    expect(replaced.activeDisguiseSelf, 'Disguise Self · Guard');
    expect(
      replaced.conditionTurns.containsKey('Disguise Self · Merchant'),
      isFalse,
    );
    expect(
      CharacterState.fromJson(replaced.toJson()).activeDisguiseSelf,
      replaced.activeDisguiseSelf,
    );
    final rested = RestPlan.forCharacter(
      type: RestType.shortRest,
      character: character,
      currentState: replaced,
    );
    expect(rested.updatedState.activeDisguiseSelf, isNull);
    expect(
      character.spellSaveDc(disguise),
      8 +
          character.proficiencyBonus +
          character.abilityModifierFor(Ability.intelligence),
    );
    expect(character.spellSaveDc(image), character.spellSaveDc(disguise));
  });

  testWidgets(
    'Disguise Self and Silent Image coexist, and moving the image costs a Magic action',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Disguise Self').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).first, 'Merchant');
      await helpers.tap(tester, find.text('Confirm illusion'));
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      expect(
        session.characterState.activeDisguiseSelf,
        'Disguise Self · Merchant · Investigation DC ${character.spellSaveDc(disguise)}',
      );
      expect(session.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Silent Image').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(
        find.byType(TextField).first,
        'Guard near doorway',
      );
      await helpers.tap(tester, find.text('Confirm illusion'));
      await helpers.tap(tester, find.text('Level 1 · 3 remaining'));
      expect(
        session.characterState.concentrationTarget,
        'Image · Guard near doorway',
      );
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(session.characterState.activeDisguiseSelf, isNotNull);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      final concentration = find.byTooltip('Concentration: Silent Image');
      await helpers.tap(tester, concentration);
      final move = find.widgetWithText(TextButton, 'Move image · Magic action');
      expect(tester.widget<TextButton>(move).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, move);
      await tester.enterText(
        find.byType(TextField).first,
        'Guard walking to table',
      );
      await helpers.tap(tester, find.text('Confirm Magic action'));
      expect(
        session.characterState.concentrationTarget,
        'Image · Guard walking to table',
      );
      expect(session.characterState.concentrationTurnsRemaining, 99);
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(
        tester,
        find.byTooltip('Disguise Self · Active illusion'),
      );
      await helpers.tap(tester, find.text('Confirm spell has ended'));
      expect(session.characterState.activeDisguiseSelf, isNull);
      expect(session.characterState.concentrationSpellId, image.id);
    },
  );
}
