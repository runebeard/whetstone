import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final character = seedCharacters.first.copyWith(
    characterClass: 'Druid',
    level: 11,
    maxHp: 30,
    currentHp: 12,
    resources: fullCasterSlots(11),
  );

  test(
    'Feast stacks with Aid, retains strongest casting and expires on recorded time',
    () {
      final first = CharacterState.fromCharacter(character)
          .applyAid(5, 4800)
          .applyHeroesFeast(12, 14400)
          .applyHeroesFeast(5, 14400);
      expect(first.maxHp, 47);
      expect(first.currentHp, 29);
      expect(first.baseMaxHp, 30);
      expect(first.maximumHpBonus, 17);
      expect(first.feastBonus, 12);
      expect(first.damageAfterResistance(9, IncomingDamageType.poison), 4);
      expect(
        first.conditionProtectionsFor(character).keys,
        containsAll(['Frightened', 'Poisoned']),
      );
      final saved = CharacterState.fromJson(first.toJson());
      expect(saved.feastTurns, {12: 14400, 5: 14400});
      final endedStrong = saved.endHeroesFeast(12);
      expect(endedStrong.maxHp, 40);
      expect(endedStrong.currentHp, 22);
      final rested = RestPlan.forCharacter(
        type: RestType.longRest,
        character: character,
        currentState: saved,
      ).updatedState;
      expect(rested.feastBonus, 12);
      expect(rested.aidBonus, 0);
      expect(rested.maxHp, 42);
      expect(rested.feastTurns[12], 9600);
      expect(rested.advanceFeastTime(9600).maxHp, 30);
    },
  );

  testWidgets(
    'Heroes Feast spends slot to conjure, then grants benefits after confirmed meal',
    (tester) async {
      final spell = beta5ReferenceSpell(
        "Heroes' Feast",
        id: 'feast',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final druid = character.copyWith(spells: [spell]);
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(
          druid,
        ).copyWith(activeConditions: {'Poisoned', 'Frightened'}),
        inventory: [],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([7, 6]);
      await lucky.show(tester, druid, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 6 · 1 remaining'));
      expect(session.characterState.feastPending, isTrue);
      expect(session.characterState.feastBonus, 0);
      expect(session.characterState.resourceValues[spellSlotId(6)], 0);
      expect(dice.index, 0);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, druid, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.byTooltip('Heroes’ Feast · Pending meal'));
      await helpers.tap(tester, find.text('Confirm one-hour meal completed'));
      expect(session.characterState.feastPending, isFalse);
      expect(session.characterState.feastBonus, 13);
      expect(session.characterState.maxHp, 43);
      expect(session.characterState.currentHp, 25);
      expect(session.characterState.activeConditions, isEmpty);
      expect(dice.index, 2);
      expect(session.characterState.resourceValues[spellSlotId(6)], 0);
    },
  );
}
