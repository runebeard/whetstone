import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (name, level, turns) in [
    ('Locate Creature', 4, 600),
    ('Locate Object', 2, 100),
  ]) {
    testWidgets(
      '$name preserves the query and records direction or no signal',
      (tester) async {
        final spell = beta5ReferenceSpell(
          name,
          id: 'locate',
          castingAbility: Ability.intelligence,
        ).withPrepared(true);
        final character = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 7,
          spells: [spell],
          resources: fullCasterSlots(7),
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = lucky.sessionFor(character, combat: true);
        await lucky.show(
          tester,
          character,
          session,
          SequenceDiceRoller([]),
          (s) => session = s,
        );
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
        await tester.enterText(find.byType(TextField), 'Familiar target');
        await helpers.tap(tester, find.text('Specific target'));
        final remaining =
            session.characterState.resourceValues[spellSlotId(level)];
        await helpers.tap(
          tester,
          find.text('Level $level · $remaining remaining'),
        );
        expect(
          session.characterState.concentrationTarget,
          'Specific target · Familiar target',
        );
        expect(session.characterState.concentrationTurnsRemaining, turns);
        final saved = CharacterSession.fromJson(session.toJson());
        await lucky.show(
          tester,
          character,
          saved,
          SequenceDiceRoller([]),
          (s) => session = s,
        );
        await helpers.tap(tester, find.byTooltip('Concentration: $name'));
        await helpers.tap(tester, find.text('Record location signal'));
        await helpers.tap(tester, find.text('No signal'));
        expect(session.timeline.first.detail, contains('No signal'));
        expect(session.characterState.concentrationTurnsRemaining, turns);
        await helpers.tap(tester, find.byTooltip('Concentration: $name'));
        await helpers.tap(tester, find.text('Record location signal'));
        await tester.enterText(find.byType(TextField), 'North, moving east');
        await helpers.tap(tester, find.text('Record signal'));
        expect(session.timeline.first.detail, contains('North, moving east'));
        final rested = RestPlan.forCharacter(
          type: RestType.shortRest,
          character: character,
          currentState: session.characterState,
        ).updatedState;
        expect(rested.concentrationSpellId, isNull);
      },
    );
  }

  testWidgets(
    'Locate Animals or Plants ritual records the closest specimen without spending a slot',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Locate Animals or Plants',
        id: 'locate-nature',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 3,
        spells: [spell],
        resources: fullCasterSlots(3),
      );
      var session = lucky.sessionFor(character);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast as Ritual'));
      await tester.enterText(find.byType(TextField), 'Oak');
      await helpers.tap(tester, find.text('Nearest kind'));
      await tester.enterText(find.byType(TextField), 'Northwest, 2 miles');
      await helpers.tap(tester, find.text('Record signal'));
      expect(session.timeline.first.detail, contains('Northwest, 2 miles'));
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(session.characterState.concentrationSpellId, isNull);
    },
  );
}
