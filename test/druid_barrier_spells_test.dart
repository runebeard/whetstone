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
  testWidgets('Wall of Stone keeps panel details and records permanence', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Wall of Stone',
      id: 'wall-of-stone',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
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
    await helpers.tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.textContaining('3 inches thick'),
      ),
    );
    await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
    expect(
      find.textContaining('DC ${character.spellSaveDc(spell)} Dexterity'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Scout');
    await helpers.tap(tester, find.text('Save succeeded'));
    await helpers.tap(tester, find.text('Done'));
    expect(
      session.timeline.first.detail,
      contains('Scout can use its Reaction'),
    );
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.concentrationTurnsRemaining, 100);
    expect(session.characterState.resourceValues[spellSlotId(5)], 0);
    final finalTurn = session.toJson();
    finalTurn['characterState'] = session.characterState
        .copyWith(concentrationTurnsRemaining: 1)
        .toJson();
    final saved = CharacterSession.fromJson(finalTurn);
    expect(
      saved.characterState.concentrationTarget,
      contains('90 HP per panel'),
    );
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(session.characterState.concentrationSpellId, isNull);
    expect(
      session.timeline.map((event) => event.title),
      contains('Wall of Stone became permanent'),
    );
    expect(dice.index, 0);
  });

  testWidgets('Antilife Shell keeps its hour timer and ends on confirmation', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Antilife Shell',
      id: 'antilife-shell',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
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
    await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
    expect(session.characterState.concentrationTurnsRemaining, 600);
    final concentration = find.byTooltip('Concentration: Antilife Shell');
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Record forced crossing'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.characterState.concentrationSpellId, spell.id);
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Record forced crossing'));
    await helpers.tap(tester, find.text('End Antilife Shell'));
    expect(session.characterState.concentrationSpellId, isNull);
    expect(session.timeline.first.title, 'Antilife Shell ended');
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(5)], 0);
    expect(dice.index, 0);
  });
}
