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
  testWidgets(
    'Beacon of Hope grants Wisdom save advantage and maximizes self Cure Wounds healing',
    (tester) async {
      final beacon = beta5ReferenceSpell(
        'Beacon of Hope',
        id: 'beacon',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final cure = beta5ReferenceSpell(
        'Cure Wounds',
        id: 'cure',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 5,
        spells: [beacon, cure],
        resources: fullCasterSlots(5),
        maxHp: 60,
        currentHp: 10,
        initiallyPinnedActionKeys: {beacon.actionKey, cure.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([4, 18]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(beacon.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.characterState.concentrationTarget, 'Self');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      expect(dice.index, 2);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text(cure.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Heal yourself'));
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      expect(
        session.characterState.currentHp,
        26 + character.abilityModifierFor(Ability.wisdom),
      );
      expect(dice.index, 2);
      expect(session.characterState.concentrationSpellId, beacon.id);
    },
  );

  testWidgets(
    'Mass Heal validates allocation and clears conditions from the healed caster',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Mass Heal',
        id: 'mass',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 17,
        spells: [spell],
        resources: fullCasterSlots(17),
        maxHp: 100,
        currentHp: 20,
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          activeConditions: {'Blinded', 'Deafened', 'Poisoned', 'Frightened'},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, '80');
      await tester.enterText(fields.last, '621');
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, 'Confirm healing');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(fields.last, '620');
      await tester.pumpAndSettle();
      await helpers.tap(tester, confirm);
      await helpers.tap(tester, find.text('Level 9 · 1 remaining'));
      expect(session.characterState.currentHp, 100);
      expect(session.characterState.activeConditions, {'Frightened'});
      expect(session.characterState.resourceValues[spellSlotId(9)], 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
    },
  );
}
