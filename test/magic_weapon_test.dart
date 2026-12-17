import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (level, tier, slots, bonus) in [
    (3, 2, 2, 1),
    (5, 3, 2, 2),
    (11, 6, 1, 3),
  ]) {
    testWidgets('Magic Weapon at tier $tier gives +$bonus until expiry', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        'Magic Weapon',
        id: 'magic-weapon-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      const club = Weapon(
        id: 'club',
        name: 'Club',
        attackModifier: 4,
        damage: '1d4 + 2',
        damageFormula: '1d4+2',
        damageType: 'Bludgeoning',
        usesStrength: true,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: level,
        weapons: [club],
        spells: [spell],
        resources: fullCasterSlots(level),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([10, 3]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Club').last);
      await helpers.tap(tester, find.text('Level $tier · $slots remaining'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.conditionTurns[magicWeaponCondition], 600);
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.magicWeapon, (
        weaponId: 'club',
        bonus: bonus,
      ));
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:club')),
      );
      expect(session.timeline.first.title, 'Club Attack: ${14 + bonus}');
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('damage-attacks-weapon:club')),
      );
      expect(session.timeline.first.title, 'Club Damage: ${5 + bonus}');
      expect(character.weapons.single.attackModifier, 4);
      final rest = RestPlan.forCharacter(
        character: character,
        currentState: session.characterState,
        type: RestType.shortRest,
      );
      expect(rest.updatedState.magicWeapon, isNull);
    });
  }
}
