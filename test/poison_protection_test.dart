import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_superior_defense_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Protection from Poison removes Poisoned and halves typed damage',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Protection from Poison',
        id: 'poison-protection',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        spells: [spell],
        resources: fullCasterSlots(3),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          activeConditions: {'Poisoned', 'Deafened'},
          conditionTurns: {'Poisoned': 8},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(tester, character, session, SequenceDiceRoller([]), (s) {
        session = s;
      });
      Future<void> beginCast() async {
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
      }

      await beginCast();
      await helpers.tap(tester, find.text('Another creature'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(session.characterState.hasPoisonProtection, isFalse);
      expect(session.characterState.activeConditions, {'Poisoned', 'Deafened'});

      await helpers.tap(tester, find.text('Next Turn'));
      await beginCast();
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 2 · 1 remaining'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], 0);
      expect(session.characterState.conditionTurns, {
        poisonProtectionCondition: 600,
      });
      expect(session.characterState.activeConditions, {
        'Deafened',
        poisonProtectionCondition,
      });

      final before = session.characterState.currentHp;
      await hp.damage(tester, 'Poison', 11);
      expect(session.characterState.currentHp, before - 5);
      await hp.damage(tester, 'Fire', 9);
      expect(session.characterState.currentHp, before - 14);

      final reloaded = CharacterSession.fromJson(
        session.toJson(),
      ).characterState;
      expect(reloaded.hasPoisonProtection, isTrue);
      expect(
        reloaded.damageAfterResistance(
          11,
          IncomingDamageType.poison,
          additionalResistance: IncomingDamageType.poison,
        ),
        5,
      );
      final rested = RestPlan.forCharacter(
        character: character,
        currentState: reloaded,
        type: RestType.shortRest,
      ).updatedState;
      expect(rested.hasPoisonProtection, isFalse);
      expect(rested.damageAfterResistance(11, IncomingDamageType.poison), 11);
      expect(
        reloaded
            .copyWith(conditionTurns: {poisonProtectionCondition: 1})
            .advanceConditionTurn()
            .hasPoisonProtection,
        isFalse,
      );
    },
  );
}
