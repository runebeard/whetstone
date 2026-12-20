import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_light.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final character = seedCharacters.first.copyWith(
    characterClass: 'Sorcerer',
    level: 5,
    resources: fullCasterSlots(5),
  );

  test(
    'Light recasting, independent Daylight sources, coverage and time survive reload',
    () {
      final state = CharacterState.fromCharacter(character)
          .castSpellLight(
            const SpellLight(
              kind: SpellLightKind.light,
              target: 'Shield',
              color: 'Blue',
              turns: 600,
            ),
          )
          .castSpellLight(
            const SpellLight(
              kind: SpellLightKind.daylightObject,
              target: 'Statue',
              turns: 1200,
            ),
          )
          .castSpellLight(
            const SpellLight(
              kind: SpellLightKind.daylightPoint,
              target: 'Door',
              turns: 600,
            ),
          )
          .castSpellLight(
            const SpellLight(
              kind: SpellLightKind.light,
              target: 'Lantern',
              turns: 600,
            ),
          );
      expect(state.spellLights.map((l) => l.target), [
        'Statue',
        'Door',
        'Lantern',
      ]);
      final covered = state.changeSpellLight(
        state.spellLights.first.key,
        covered: true,
      );
      final saved = CharacterState.fromJson(covered.toJson());
      expect(saved.spellLights.first.covered, isTrue);
      expect(saved.spellLights.first.illumination, 'Covered · Light blocked');
      final afterTurn = saved.advanceConditionTurn();
      expect(afterTurn.spellLights.first.turns, 1199);
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: afterTurn,
      ).updatedState;
      expect(rested.spellLights.single.target, 'Statue');
      expect(rested.spellLights.single.turns, 599);
      expect(rested.advanceSpellLights(599).spellLights, isEmpty);
    },
  );

  testWidgets(
    'Light supports named sources, covering, reload and dispelling by Darkness',
    (tester) async {
      final light = beta5ReferenceSpell(
        'Light',
        id: 'light',
        castingAbility: Ability.charisma,
      );
      final darkness = beta5ReferenceSpell(
        'Darkness',
        id: 'darkness',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final mage = character.copyWith(
        spells: [light, darkness],
        initiallyPinnedActionKeys: {light.actionKey, darkness.actionKey},
      );
      var session = lucky.sessionFor(mage, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, mage, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Light').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text('Light').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).first, 'Staff');
      await tester.enterText(find.byType(TextField).last, 'Cyan');
      await helpers.tap(tester, find.text('Confirm source'));
      expect(
        session.characterState.spellLights.single.label,
        'Light · Staff · Cyan',
      );
      expect(session.characterState.spellLights.single.turns, 600);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, find.byTooltip('Magical lights · 1'));
      await helpers.tap(tester, find.text('Light · Staff · Cyan'));
      await helpers.tap(tester, find.text('Cover with opaque object'));
      expect(session.characterState.spellLights.single.covered, isTrue);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, mage, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.byTooltip('Magical lights · 1'));
      await helpers.tap(tester, find.text('Light · Staff · Cyan'));
      await helpers.tap(tester, find.text('Uncover object'));
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.characterState.spellLights.single.turns, 599);
      await helpers.tap(tester, find.text('Darkness').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
      await helpers.tap(tester, find.text('Confirm overlap'));
      expect(session.characterState.spellLights, isEmpty);
      expect(session.characterState.concentrationSpellId, darkness.id);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
    },
  );

  testWidgets(
    'Daylight tracks a point and dispels confirmed overlapping lower-tier Darkness',
    (tester) async {
      final daylight = beta5ReferenceSpell(
        'Daylight',
        id: 'daylight',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final darkness = beta5ReferenceSpell(
        'Darkness',
        id: 'darkness',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final mage = character.copyWith(
        spells: [daylight, darkness],
        initiallyPinnedActionKeys: {daylight.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(mage).copyWith(
          concentrationSpellId: darkness.id,
          concentrationSlotLevel: 2,
          concentrationTurnsRemaining: 100,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(
        tester,
        mage,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Daylight').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).first, 'Hall');
      await helpers.tap(tester, find.text('Confirm source'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(
        session.characterState.spellLights.single.kind,
        SpellLightKind.daylightPoint,
      );
      expect(session.characterState.concentrationSpellId, darkness.id);
      await helpers.tap(tester, find.byTooltip('Magical lights · 1'));
      await helpers.tap(tester, find.text('Daylight · Point · Hall'));
      expect(find.text('Cover with opaque object'), findsNothing);
      await helpers.tap(
        tester,
        find.text('Confirm overlap · Dispel your Darkness'),
      );
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.spellLights.single.target, 'Hall');
    },
  );
}
