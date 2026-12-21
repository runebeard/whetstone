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
  testWidgets(
    'Mislead loses invisibility after attacking but keeps the double',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Mislead',
        id: 'mislead',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      const blade = Weapon(
        id: 'blade',
        name: 'Dagger',
        attackModifier: 4,
        damage: '1d4 + 1',
        damageFormula: '1d4 + 1',
        damageType: 'Piercing',
        usesStrength: true,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 9,
        walkingSpeedOverride: 30,
        spells: [spell],
        weapons: [blade],
        resources: fullCasterSlots(9),
        initiallyPinnedActionKeys: {spell.actionKey, blade.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([10]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 5 · 1 remaining'));
      expect(session.characterState.hasSelfInvisibilityFor(character), isTrue);
      expect(session.characterState.concentrationTurnsRemaining, 600);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:blade')),
      );
      expect(session.characterState.hasSelfInvisibilityFor(character), isFalse);
      expect(session.characterState.concentrationSpellId, spell.id);
      final restored = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, restored, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('Concentration: Mislead'));
      await helpers.tap(tester, find.text('Direct double · Magic action'));
      expect(find.text('Direct double · Feet (0–60)'), findsOneWidget);
      await helpers.tap(tester, find.text('Save'));
      expect(session.usedCombatActions, contains(CombatActionCost.action));
      expect(session.timeline.first.detail, contains('60 ft.'));
      expect(session.characterState.concentrationSpellId, spell.id);
      expect(session.characterState.hasSelfInvisibilityFor(character), isFalse);
    },
  );
}
