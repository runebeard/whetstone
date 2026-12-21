import 'package:flutter/material.dart';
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
  final bond = beta5ReferenceSpell(
    'Warding Bond',
    id: 'bond',
    castingAbility: Ability.wisdom,
  ).withPrepared(true);
  final bless = beta5ReferenceSpell(
    'Bless',
    id: 'bless',
    castingAbility: Ability.wisdom,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Cleric',
    level: 5,
    maxHp: 30,
    currentHp: 15,
    spells: [bond, bless],
    resources: fullCasterSlots(5),
  );

  test(
    'Warding Bond replaces the previous target and expires on elapsed turns and rests',
    () {
      final first = CharacterState.fromCharacter(
        character,
      ).castWardingBond('Aria');
      final replaced = first.castWardingBond('Fen', turns: 1200);
      const key = '${wardingBondConditionPrefix}Fen';
      expect(replaced.activeWardingBond, key);
      expect(
        replaced.conditionTurns.keys.where(
          (k) => k.startsWith(wardingBondConditionPrefix),
        ),
        [key],
      );
      final saved = CharacterState.fromJson(
        replaced.toJson(),
      ).advanceConditionTurn();
      expect(saved.conditionTurns[key], 1199);
      final short = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: saved,
      ).updatedState;
      expect(short.conditionTurns[key], 599);
      expect(
        RestPlan.forCharacter(
          type: RestType.shortRest,
          character: character,
          currentState: short,
        ).updatedState.activeWardingBond,
        isNull,
      );
      expect(
        first
            .castWardingBond('Fen', turns: 1)
            .advanceConditionTurn()
            .activeWardingBond,
        isNull,
      );
    },
  );

  testWidgets(
    'Casting and transferred damage preserve slots, temporary HP and concentration rules',
    (tester) async {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          temporaryHp: 5,
          concentrationSpellId: bless.id,
          concentrationTurnsRemaining: 10,
        ),
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text('Warding Bond').first);
      await helpers.tap(tester, find.text('Cast'));
      expect(find.text('Confirm bond'), findsOneWidget);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[spellSlotId(2)], 3);
      await helpers.tap(tester, find.text('Warding Bond').first);
      await helpers.tap(tester, find.text('Cast'));
      await tester.enterText(find.byType(TextField).last, 'Fen');
      await helpers.tap(tester, find.text('Confirm bond'));
      await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
      const label = '${wardingBondConditionPrefix}Fen';
      expect(session.characterState.activeWardingBond, label);
      expect(session.characterState.conditionTurns[label], 600);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(session.characterState.concentrationSpellId, bless.id);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.byTooltip(label));
      await helpers.tap(tester, find.text('Record shared damage'));
      await tester.enterText(find.byType(TextField).last, '8');
      await helpers.tap(tester, find.text('Save'));
      expect(session.characterState.temporaryHp, 0);
      expect(session.characterState.currentHp, 12);
      expect(find.text('Concentration Save'), findsOneWidget);
      await helpers.tap(tester, find.text('Skip'));
      expect(session.characterState.activeWardingBond, label);
      await helpers.tap(tester, find.byTooltip(label));
      await helpers.tap(tester, find.text('Record shared damage'));
      await tester.enterText(find.byType(TextField).last, '12');
      await helpers.tap(tester, find.text('Save'));
      expect(session.characterState.currentHp, 0);
      expect(session.characterState.activeWardingBond, isNull);
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
    },
  );
}
