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
  for (final (name, tier, level, dieCount, secondary, area) in [
    ('Flame Strike', 6, 11, 6, 'Radiant', 'Cylinder'),
    ('Meteor Swarm', 9, 17, 20, 'Bludgeoning', 'affected once'),
  ]) {
    testWidgets('$name separates and halves each damage type', (tester) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'mixed-damage',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: name == 'Flame Strike' ? 'Cleric' : 'Wizard',
        level: level,
        spells: [spell],
        resources: fullCasterSlots(level),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([
        ...List.filled(dieCount - 1, 6),
        5,
        ...List.filled(dieCount - 1, 2),
        1,
      ]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level $tier · 1 remaining'));
      expect(find.textContaining(area), findsOneWidget);
      expect(
        find.textContaining('DC ${character.spellSaveDc(spell)} Dexterity'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Successful save'));
      final fire = 3 * dieCount - 1;
      final other = dieCount - 1;
      expect(session.timeline.first.title, '$name Damage: ${fire + other}');
      expect(
        session.timeline.first.detail,
        contains('$fire fire + $other $secondary'),
      );
      expect(session.characterState.resourceValues[spellSlotId(tier)], 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, dieCount * 2);
    });
  }
}
