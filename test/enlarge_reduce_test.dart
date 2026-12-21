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
  final spell = beta5ReferenceSpell(
    'Enlarge/Reduce',
    id: 'size',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  const weapon = Weapon(
    id: 'sword',
    name: 'Longsword',
    attackModifier: 4,
    damage: '1d8 + 1',
    damageFormula: '1d8 + 1',
    damageType: 'Slashing',
    usesStrength: true,
  );
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 5,
    spells: [spell],
    weapons: [weapon],
    resources: fullCasterSlots(5),
    initiallyPinnedActionKeys: {spell.actionKey, weapon.actionKey},
  );

  Future<void> cast(WidgetTester tester, String effect) async {
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text(effect));
    await helpers.tap(tester, find.text('Yourself'));
    await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
  }

  testWidgets(
    'Enlarge persists affected weapons and applies Strength save advantage and damage dice',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([4, 17, 6, 3, 20, 4, 2, 3, 2]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await cast(tester, 'Enlarge');
      expect(session.characterState.concentrationTarget, 'Self · Enlarge');
      expect(session.characterState.concentrationAffectedTargets, {'sword'});
      expect(session.characterState.concentrationTurnsRemaining, 10);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.byTooltip('Strength saving throw'));
      expect(dice.index, 2);
      final damage = find.byKey(const ValueKey('damage-attacks-weapon:sword'));
      await helpers.tap(tester, damage);
      expect(session.timeline.first.title, 'Longsword Damage: 10');
      expect(dice.index, 4);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:sword')),
      );
      await helpers.tap(tester, damage);
      expect(session.timeline.first.title, 'Longsword Critical Damage: 12');
      expect(dice.index, 9);
    },
  );

  testWidgets(
    'Reduce imposes Strength save disadvantage and respects weapon return to normal size',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([18, 3, 1, 4, 5]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await cast(tester, 'Reduce');
      expect(session.characterState.concentrationTarget, 'Self · Reduce');
      await helpers.tap(tester, find.byTooltip('Strength saving throw'));
      expect(dice.index, 2);
      final damage = find.byKey(const ValueKey('damage-attacks-weapon:sword'));
      await helpers.tap(tester, damage);
      expect(session.timeline.first.title, 'Longsword Damage: 1');
      expect(dice.index, 4);
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Enlarge/Reduce'),
      );
      await helpers.tap(tester, find.text('Weapon returned to normal size'));
      await helpers.tap(tester, find.text('Longsword').last);
      expect(session.characterState.concentrationAffectedTargets, isEmpty);
      await helpers.tap(tester, damage);
      expect(session.timeline.first.title, 'Longsword Damage: 6');
      expect(dice.index, 5);
    },
  );
}
