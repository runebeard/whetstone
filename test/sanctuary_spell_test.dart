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
  testWidgets('Blur keeps its one-minute concentration and attacker guidance', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Blur',
      id: 'blur',
      castingAbility: Ability.intelligence,
    ).withPrepared(true);
    final wizard = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
      level: 5,
      spells: [spell],
      resources: fullCasterSlots(5),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(wizard, combat: true);
    await lucky.show(
      tester,
      wizard,
      session,
      SequenceDiceRoller([]),
      (s) => session = s,
    );
    await helpers.tap(tester, find.text('Blur').first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
    expect(session.characterState.concentrationTurnsRemaining, 10);
    await helpers.tap(tester, find.byTooltip('Concentration: Blur'));
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('Blindsight or Truesight'),
      ),
      findsOneWidget,
    );
    await helpers.tap(tester, find.text('Close'));
  });

  final sanctuary = beta5ReferenceSpell(
    'Sanctuary',
    id: 'sanctuary',
    castingAbility: Ability.wisdom,
  ).withPrepared(true);
  final guidance = beta5ReferenceSpell(
    'Guidance',
    id: 'guidance',
    castingAbility: Ability.wisdom,
  );
  final character = seedCharacters.first.copyWith(
    characterClass: 'Cleric',
    level: 5,
    spells: [sanctuary, guidance],
    resources: fullCasterSlots(5),
    initiallyPinnedActionKeys: {sanctuary.actionKey, guidance.actionKey},
  );

  test('Sanctuary saves its DC and ends when its timer or rest expires', () {
    final ward = CharacterState.fromCharacter(
      character,
    ).withSanctuary('DC 14', turns: 1);
    expect(ward.activeSanctuary, 'Sanctuary · DC 14');
    expect(
      CharacterState.fromJson(ward.toJson()).activeSanctuary,
      ward.activeSanctuary,
    );
    expect(ward.advanceConditionTurn().activeSanctuary, isNull);
    final rest = RestPlan.forCharacter(
      type: RestType.shortRest,
      character: character,
      currentState: ward,
    );
    expect(rest.updatedState.activeSanctuary, isNull);
  });

  testWidgets(
    'Sanctuary spends a Bonus Action, persists a failed enemy save, and ends on attack or cast',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([8]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      Future<void> cast(int slots) async {
        await helpers.tap(tester, find.text('Sanctuary').first);
        await helpers.tap(tester, find.text('Cast'));
        await helpers.tap(tester, find.text('Yourself'));
        await helpers.tap(tester, find.text('Level 1 · $slots remaining'));
      }

      await cast(4);
      final dc = character.spellSaveDc(sanctuary);
      expect(session.characterState.activeSanctuary, 'Sanctuary · DC $dc');
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.concentrationSpellId, isNull);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.byTooltip('Sanctuary · Ward'));
      await helpers.tap(tester, find.text('Failed Wisdom save'));
      expect(session.characterState.activeSanctuary, isNotNull);
      expect(session.timeline.first.detail, contains('choose a new target'));
      final unarmed = find.widgetWithText(OutlinedButton, 'Unarmed Strike');
      await helpers.tap(tester, unarmed);
      await helpers.tap(tester, find.text('Damage').last);
      await helpers.tap(tester, find.text('Miss'));
      expect(session.characterState.activeSanctuary, isNull);
      await helpers.tap(tester, find.text('Next Turn'));
      await cast(3);
      expect(session.characterState.activeSanctuary, isNotNull);
      await helpers.tap(tester, find.text('Guidance').first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Athletics').last);
      expect(session.characterState.activeSanctuary, isNull);
      expect(session.characterState.concentrationSpellId, guidance.id);
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(dice.index, 1);
    },
  );
}
