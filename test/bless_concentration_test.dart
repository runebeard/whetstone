import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('Bless tracks self attacks and saves until concentration ends', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Bless',
      id: 'bless',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Cleric',
      level: 3,
      spells: [spell],
      weapons: const [
        Weapon(
          id: 'mace',
          name: 'Mace',
          attackModifier: 5,
          damage: '1d6',
          damageFormula: '1d6',
        ),
      ],
      resources: fullCasterSlots(3),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([12, 3, 14, 2, 15, 4, 11]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
    expect(session.characterState.concentrationTurnsRemaining, 10);
    final concentration = find.byTooltip('Concentration: Bless');
    await helpers.tap(tester, concentration);
    expect(find.textContaining('Up to 4 initial targets'), findsOneWidget);
    await helpers.tap(tester, find.text('Track Bless on yourself'));
    final saved = CharacterSession.fromJson(session.toJson());
    expect(saved.characterState.concentrationTarget, 'Self');
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(tester, find.text('Next Turn'));
    final attack = find.byKey(const ValueKey('attack-attacks-weapon:mace'));
    await helpers.tap(tester, attack);
    expect(session.timeline.first.title, 'Mace Attack: 20');
    expect(session.timeline.first.detail, contains('Bless d4 +3'));
    await helpers.tap(tester, find.byTooltip('Dexterity saving throw'));
    expect(
      session.timeline.first.title,
      'Dexterity Save: ${16 + character.savingThrowFor(Ability.dexterity).modifier}',
    );
    expect(session.timeline.first.detail, contains('Bless d4 +2'));
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('Set Save DC'));
    await helpers.tap(tester, find.text('Save'));
    expect(
      session.timeline.first.title,
      'Concentration Save: ${19 + character.savingThrowFor(Ability.constitution).modifier}',
    );
    expect(session.timeline.first.detail, contains('Bless d4 +4'));
    await helpers.tap(tester, concentration);
    await helpers.tap(tester, find.text('End Concentration'));
    await helpers.tap(tester, find.text('Next Turn'));
    await helpers.tap(tester, attack);
    expect(session.timeline.first.title, 'Mace Attack: 16');
    expect(session.timeline.first.detail, isNot(contains('Bless')));
    expect(dice.index, 7);
  });
}
