import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Prayer of Healing grants ten-minute Short Rest benefits once per Long Rest',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Prayer of Healing',
        id: 'prayer',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 5,
        spells: [spell],
        maxHp: 30,
        currentHp: 12,
        resources: [
          ...fullCasterSlots(5),
          const CharacterResource(
            id: 'short-pool',
            name: 'Practice resource',
            maximum: 3,
            initialValue: 0,
            rechargePeriod: RechargePeriod.shortRest,
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(
          character,
        ).applyAid(5, 600),
        inventory: [],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([4, 5]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Heal yourself'));
      await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
      await helpers.tap(tester, find.text('Apply rest benefits'));
      expect(session.characterState.prayerHealingReceived, isTrue);
      expect(session.characterState.currentHp, 26);
      expect(session.characterState.aidTurns, {5: 500});
      expect(session.characterState.resourceValues['short-pool'], 3);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(dice.index, 2);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      expect(find.text('Heal yourself'), findsNothing);
      expect(find.text('Heal other creatures'), findsOneWidget);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(
        RestPlan.forCharacter(
          type: RestType.longRest,
          character: character,
          currentState: saved.characterState,
        ).updatedState.prayerHealingReceived,
        isFalse,
      );
    },
  );
}
