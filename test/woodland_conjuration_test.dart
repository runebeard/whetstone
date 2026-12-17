import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('Conjure Celestial resolves either light from the saved slot', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Conjure Celestial',
      id: 'celestial',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Cleric',
      level: 15,
      spells: [spell],
      resources: fullCasterSlots(15),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller(List.filled(12, 4));
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 8 · 1 remaining'));
    await helpers.tap(tester, find.text('Healing Light · Another creature'));
    final healing = 20 + character.abilityModifierFor(Ability.wisdom);
    expect(session.timeline.first.title, 'Healing Light · $healing HP');
    expect(session.characterState.concentrationTurnsRemaining, 100);
    expect(session.usedCombatActions, {CombatActionCost.action});
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, find.text('Next Turn'));
    await helpers.tap(
      tester,
      find.byTooltip('Concentration: Conjure Celestial'),
    );
    await helpers.tap(tester, find.text('Apply Celestial light'));
    await helpers.tap(tester, find.text('Searing Light'));
    expect(
      find.textContaining('Save DC ${character.spellSaveDc(spell)}'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Save succeeded'));
    expect(session.timeline.first.title, 'Conjure Celestial Damage: 14');
    expect(session.timeline.first.detail, contains('Radiant'));
    expect(session.usedCombatActions, isEmpty);
    expect(session.characterState.resourceValues[spellSlotId(8)], 0);
    expect(dice.index, 12);
  });

  testWidgets('An elemental restrains one named target and saves its type', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Conjure Elemental',
      id: 'elemental',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 11,
      spells: [spell],
      resources: fullCasterSlots(11),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller(List.filled(14, 3));
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Water · Cold damage'));
    await helpers.tap(tester, find.text('Level 6 · 1 remaining'));
    final concentration = find.byTooltip('Concentration: Conjure Elemental');
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Record Elemental trigger'));
    await tester.enterText(find.byType(TextField), 'Ogre');
    await helpers.tap(tester, find.text('Save failed'));
    expect(session.characterState.concentrationAffectedTargets, {'Ogre'});
    expect(session.timeline.first.title, 'Conjure Elemental Damage: 27');
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, concentration);
    expect(find.text('Record Elemental trigger'), findsNothing);
    await helpers.tap(tester, find.text('Record restrained creature’s save'));
    expect(
      find.textContaining('Confirm Ogre started its turn.'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Save failed'));
    expect(session.timeline.first.title, 'Conjure Elemental Damage: 15');
    expect(session.timeline.first.detail, contains('Cold damage'));
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Record restrained creature’s save'));
    await helpers.tap(tester, find.text('Save succeeded'));
    expect(session.characterState.concentrationAffectedTargets, isEmpty);
    expect(session.characterState.concentrationSpellId, spell.id);
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(6)], 0);
    expect(dice.index, 14);
  });

  testWidgets('Minor Elementals scales the critical rider from the cast tier', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Conjure Minor Elementals',
      id: 'minor-elementals',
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
    final dice = SequenceDiceRoller(List.filled(6, 4));
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(
      tester,
      find.byTooltip('Concentration: Conjure Minor Elementals'),
    );
    await helpers.tap(tester, find.text('Roll extra elemental damage'));
    await helpers.tap(tester, find.text('Lightning · Critical hit'));
    expect(session.timeline.first.title, 'Conjure Minor Elementals Damage: 24');
    expect(session.timeline.first.detail, contains('Lightning damage'));
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(5)], 0);
    expect(dice.index, 6);
  });

  testWidgets('Woodland Beings rolls triggered damage and grants Disengage', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Conjure Woodland Beings',
      id: 'woodland',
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
    final dice = SequenceDiceRoller(List.filled(6, 5));
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.concentrationTurnsRemaining, 100);
    expect(dice.index, 0);
    final concentration = find.byTooltip(
      'Concentration: Conjure Woodland Beings',
    );
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Record Woodland Beings save'));
    expect(
      find.textContaining('Save DC ${character.spellSaveDc(spell)}'),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Save succeeded'));
    expect(session.timeline.first.title, 'Conjure Woodland Beings Damage: 15');
    expect(session.timeline.first.detail, contains('Force'));
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Disengage · Bonus Action'));
    expect(session.usedCombatActions, {
      CombatActionCost.action,
      CombatActionCost.bonusAction,
    });
    expect(
      session.characterState.hasTimedCondition(disengagingCondition),
      isTrue,
    );
    expect(session.characterState.resourceValues[spellSlotId(5)], 0);
    expect(dice.index, 6);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(
      session.characterState.hasTimedCondition(disengagingCondition),
      isFalse,
    );
  });

  testWidgets('Conjure Fey keeps the Beta 5 upcast and later-turn attack', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Conjure Fey',
      id: 'fey',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 13,
      spells: [spell],
      resources: fullCasterSlots(13),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([15, 2, 3, 4, 5, 14, 4, 5, 6, 7]);
    final bonus = character.abilityModifierFor(Ability.wisdom);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 7 · 1 remaining'));
    await helpers.tap(tester, find.text('Roll spell attack'));
    await helpers.tap(tester, find.text('Hit · Roll damage'));
    expect(session.timeline.first.title, 'Conjure Fey Damage: ${14 + bonus}');
    expect(session.timeline.first.detail, contains('Frightened'));
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(7)], 0);
    final concentration = find.byTooltip('Concentration: Conjure Fey');
    final repeat = find.widgetWithText(
      TextButton,
      'Teleport and attack with the Fey',
    );
    await helpers.tap(tester, concentration);
    expect(tester.widget<TextButton>(repeat).onPressed, isNull);
    await helpers.tap(tester, find.text('Close'));
    await helpers.tap(tester, find.text('Next Turn'));
    final saved = CharacterSession.fromJson(session.toJson());
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, repeat);
    await helpers.tap(tester, find.text('Roll spell attack'));
    await helpers.tap(tester, find.text('Hit · Roll damage'));
    expect(session.timeline.first.title, 'Conjure Fey Damage: ${22 + bonus}');
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(session.characterState.resourceValues[spellSlotId(7)], 0);
    expect(dice.index, 10);
  });
}
