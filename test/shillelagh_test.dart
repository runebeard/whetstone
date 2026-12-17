import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('Shillelagh replaces the weapon die and permits Force damage', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Shillelagh',
      id: 'imbue-test',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    const staff = Weapon(
      id: 'staff',
      name: 'Quarterstaff',
      attackModifier: 3,
      damage: '1d6',
      damageFormula: '1d6',
      damageType: 'Bludgeoning',
      usesStrength: true,
    );
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 5,
      abilityScores: {Ability.strength: 10, Ability.wisdom: 18},
      spells: [spell],
      weapons: [staff],
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(character, combat: true);
    final dice = SequenceDiceRoller([12, 6]);
    await lucky.show(tester, character, session, dice, (s) => session = s);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, isEmpty);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Quarterstaff · Use Wisdom'));
    expect(session.characterState.conditionTurns[shillelaghCondition], 10);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    final saved = CharacterSession.fromJson(session.toJson());
    expect(saved.characterState.shillelaghWeapon, (
      weaponId: 'staff',
      ability: Ability.wisdom,
    ));
    await lucky.show(tester, character, saved, dice, (s) => session = s);
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('attack-attacks-weapon:staff')),
    );
    expect(session.timeline.first.title, 'Quarterstaff Attack: 19');
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('damage-attacks-weapon:staff')),
    );
    await helpers.tap(tester, find.text('Force'));
    expect(session.timeline.first.title, 'Quarterstaff Damage: 10');
    expect(session.timeline.first.detail, contains('1d10 + 4'));
    expect(session.timeline.first.detail, contains('Force damage'));
    expect(character.weapons.single.damageFormula, '1d6');
    final rest = RestPlan.forCharacter(
      character: character,
      currentState: session.characterState,
      type: RestType.shortRest,
    );
    expect(rest.updatedState.shillelaghWeapon, isNull);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Let go of the imbued weapon'));
    expect(session.characterState.shillelaghWeapon, isNull);
    expect(session.usedCombatActions, {CombatActionCost.action, CombatActionCost.bonusAction});
  });
}
