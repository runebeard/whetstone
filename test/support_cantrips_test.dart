import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/skill_tile.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_superior_defense_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Guidance adds one die only to the selected skill, including after reload',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Guidance',
        id: 'guidance',
        castingAbility: Ability.wisdom,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 1,
        resources: fullCasterSlots(1),
        spells: [spell],
      );
      var session = lucky.sessionFor(character);
      final dice = SequenceDiceRoller([15, 4, 10, 12, 3, 11]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text('Guidance'));
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Athletics').last);
      expect(session.characterState.concentrationTarget, 'Self · Athletics');
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      Finder skill(String id) => find.byWidgetPredicate(
        (widget) => widget is SkillTile && widget.check.skill.id == id,
      );
      await helpers.tap(tester, skill('athletics'));
      expect(
        session.timeline.first.title,
        'Athletics: ${15 + character.modifierFor(character.skills.singleWhere((s) => s.id == 'athletics')) + 4}',
      );
      expect(dice.index, 2);
      await helpers.tap(tester, skill('acrobatics'));
      expect(dice.index, 3);
      await helpers.tap(tester, skill('athletics'));
      expect(dice.index, 5);
      await helpers.tap(tester, find.byTooltip('Concentration: Guidance'));
      await helpers.tap(tester, find.text('End Concentration'));
      await helpers.tap(tester, skill('athletics'));
      expect(dice.index, 6);
    },
  );

  testWidgets(
    'Resistance reduces only the chosen damage type once per confirmed turn',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Resistance',
        id: 'resistance',
        castingAbility: Ability.wisdom,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        maxHp: 50,
        currentHp: 50,
        resources: fullCasterSlots(5),
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([3, 20, 20, 20, 4, 20]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Resistance').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Fire').last);
      expect(
        session.characterState.resistanceCantripTypeFor(character),
        IncomingDamageType.fire,
      );
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await hp.damage(tester, 'Fire', 7);
      await helpers.tap(tester, find.text('Reduce 1d4'));
      await helpers.tap(tester, find.text('Roll Save'));
      expect(session.characterState.currentHp, 46);
      expect(
        session.characterState.hasTimedCondition(
          resistanceCantripUsedCondition,
        ),
        isTrue,
      );
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await hp.damage(tester, 'Fire', 5);
      expect(find.text('Confirm new turn · Reduce 1d4'), findsOneWidget);
      await helpers.tap(tester, find.text('Apply without reduction'));
      await helpers.tap(tester, find.text('Roll Save'));
      expect(session.characterState.currentHp, 41);
      await hp.damage(tester, 'Cold', 5);
      expect(find.text('Resistance · Damage reduction'), findsNothing);
      await helpers.tap(tester, find.text('Roll Save'));
      expect(session.characterState.currentHp, 36);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(
        session.characterState.hasTimedCondition(
          resistanceCantripUsedCondition,
        ),
        isFalse,
      );
      await hp.damage(tester, 'Fire', 7);
      await helpers.tap(tester, find.text('Reduce 1d4'));
      await helpers.tap(tester, find.text('Roll Save'));
      expect(session.characterState.currentHp, 33);
      expect(session.usedCombatActions, isEmpty);
      expect(dice.index, 6);
    },
  );
}
