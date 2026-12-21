import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Mind Blank',
    id: 'mind-blank',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final focus = beta5ReferenceSpell(
    'Detect Magic',
    id: 'detection',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 15,
    maxHp: 30,
    currentHp: 19,
    spells: [spell, focus],
    resources: fullCasterSlots(15),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  test(
    'Mind Blank persists through reload and short rest and expires with its timer',
    () {
      final state = CharacterState.fromCharacter(character).copyWith(
        activeConditions: {mindBlankCondition},
        conditionTurns: {mindBlankCondition: 601},
      );
      final saved = CharacterState.fromJson(state.toJson());
      expect(saved.damageAfterResistance(13, IncomingDamageType.psychic), 0);
      expect(saved.damageAfterResistance(13, IncomingDamageType.force), 13);
      expect(saved.conditionProtectionsFor(character)['Charmed'], 'Mind Blank');
      final short = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: saved,
      ).updatedState;
      expect(short.conditionTurns[mindBlankCondition], 1);
      final expired = short.advanceConditionTurn();
      expect(expired.damageAfterResistance(13, IncomingDamageType.psychic), 13);
      expect(
        expired.conditionProtectionsFor(character).containsKey('Charmed'),
        isFalse,
      );
    },
  );

  testWidgets(
    'Self casting ends Charmed and typed Psychic damage spends no HP or concentration',
    (tester) async {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          activeConditions: {'Charmed'},
          concentrationSpellId: focus.id,
          concentrationTurnsRemaining: 100,
          temporaryHp: 4,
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
      await helpers.tap(tester, find.text('Mind Blank').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 8 · 1 remaining'));
      expect(session.characterState.activeConditions, {mindBlankCondition});
      expect(session.characterState.conditionTurns[mindBlankCondition], 14400);
      expect(session.characterState.resourceValues[spellSlotId(8)], 0);
      expect(session.characterState.concentrationSpellId, focus.id);
      await helpers.tap(tester, find.text('Conditions'));
      final charmed = find.widgetWithText(CheckboxListTile, 'Charmed');
      expect(tester.widget<CheckboxListTile>(charmed).onChanged, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '14');
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<IncomingDamageType>),
      );
      await tester.scrollUntilVisible(
        find.text('Psychic'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, find.text('Psychic').last);
      await helpers.tap(tester, find.text('🗡 Damage'));
      expect(session.characterState.currentHp, 19);
      expect(session.characterState.temporaryHp, 4);
      expect(session.characterState.concentrationSpellId, focus.id);
      expect(find.text('Concentration Save'), findsNothing);
      expect(session.timeline.first.title, 'Mind Blank · Psychic immunity');
    },
  );
}
