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
  for (final (name, tier, dieCount, initialType, laterType, turns) in [
    ('Wall of Thorns', 7, 8, 'piercing', 'slashing', 100),
    ('Blade Barrier', 7, 6, 'force', 'force', 100),
    ('Incendiary Cloud', 9, 10, 'fire', 'fire', 10),
  ]) {
    testWidgets('$name keeps its duration and repeat damage after reload', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'persistent-area',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: name == 'Blade Barrier' ? 'Cleric' : 'Druid',
        level: 17,
        spells: [spell],
        resources: fullCasterSlots(17),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller(List.filled(dieCount * 2, 4));
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level $tier · 1 remaining'));
      await helpers.tap(tester, find.text('Failed save'));
      expect(session.timeline.first.title, '$name Damage: ${dieCount * 4}');
      expect(session.timeline.first.detail, contains('$initialType damage'));
      expect(session.characterState.concentrationTurnsRemaining, turns);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      if (spell.isIncendiaryCloud) {
        expect(session.timeline.first.title, '$name moves 10 ft.');
      }
      final concentration = find.byTooltip('Concentration: $name');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Roll Repeat Effect'));
      await helpers.tap(tester, find.text('Successful save'));
      expect(
        session.timeline.first.title,
        '$name Repeat Effect: ${dieCount * 2}',
      );
      expect(session.timeline.first.detail, contains('$laterType damage'));
      expect(session.characterState.resourceValues[spellSlotId(tier)], 0);
      expect(session.usedCombatActions, isEmpty);
      expect(dice.index, dieCount * 2);
      if (spell.isIncendiaryCloud) {
        await helpers.tap(tester, concentration);
        await helpers.tap(tester, find.text('Dispersed by strong wind'));
        expect(session.characterState.concentrationSpellId, isNull);
      }
    });
  }
}
