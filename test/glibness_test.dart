import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Glibness',
    id: 'glib',
    castingAbility: Ability.charisma,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Bard',
    level: 15,
    spells: [spell],
    resources: fullCasterSlots(15),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  testWidgets(
    'Glibness affects Charisma checks but not saves or other skills',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([2, 3, 19, 4]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Glibness').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 8 · 1 remaining'));
      expect(session.characterState.conditionTurns[glibnessCondition], 600);
      expect(session.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.byTooltip('Charisma saving throw'));
      expect(session.timeline.first.detail, isNot(contains('Glibness')));

      final state = CharacterState.fromJson(session.characterState.toJson());
      await lucky.show(
        tester,
        character,
        CharacterSession(
          characterState: state,
          inventory: [],
          archivedInventory: [],
        ),
        dice,
        (s) => session = s,
      );
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Persuasion'));
      expect(session.timeline.first.detail, contains('Glibness: use 15'));
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Persuasion'));
      expect(session.timeline.first.detail, isNot(contains('Glibness')));
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Stealth'));
      expect(session.timeline.first.detail, isNot(contains('Glibness')));
      expect(dice.index, 4);
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: session.characterState,
      ).updatedState;
      expect(rested.hasTimedCondition(glibnessCondition), isFalse);
    },
  );
}
