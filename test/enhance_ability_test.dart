import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/metamagic.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/skill_tile.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Enhance Ability',
    id: 'enhance-ability',
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Druid',
    level: 3,
    spells: [spell],
    resources: fullCasterSlots(3),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  test('Twinned Enhance Ability adds only one target per effective level', () {
    expect(Metamagic.twinnedTargetCount(spell, 2), 2);
    expect(Metamagic.twinnedTargetCount(spell, 5), 5);
    expect(Metamagic.twinnedTargetCount(spell, 9), isNull);
  });

  testWidgets(
    'Enhance Ability sets initiative Advantage but leaves saves normal',
    (tester) async {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3, 17, 8]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      expect(find.text('Constitution'), findsNothing);
      await helpers.tap(tester, find.text('Dexterity').last);
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(
        session.characterState.enhancedAbilityFor(character),
        Ability.dexterity,
      );
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, find.text('⚡ Init'));
      expect(find.text('Initiative Roll'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('initiative-die-result')))
            .data,
        '17',
      );
      expect(dice.index, 2);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.byTooltip('Dexterity saving throw'));
      expect(dice.index, 3);
    },
  );

  testWidgets('Reloaded Enhance Ability affects only matching skill checks', (
    tester,
  ) async {
    final state = CharacterState.fromCharacter(character).copyWith(
      concentrationSpellId: spell.id,
      concentrationTurnsRemaining: 590,
      concentrationTarget: 'Self · Dexterity',
    );
    var session = CharacterSession.fromJson(
      CharacterSession(
        characterState: state,
        inventory: [],
        archivedInventory: [],
      ).toJson(),
    );
    final dice = SequenceDiceRoller([4, 16, 9, 10]);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          diceRoller: dice,
          onCharacterChanged: (_) {},
          onSessionChanged: (value) => session = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder skill(String id) => find.byWidgetPredicate(
      (widget) => widget is SkillTile && widget.check.skill.id == id,
    );
    await helpers.tap(tester, skill('acrobatics'));
    expect(dice.index, 2);
    expect(
      session.timeline.first.detail,
      contains('Enhance Ability · Dexterity'),
    );
    await helpers.tap(tester, skill('arcana'));
    expect(dice.index, 3);
    await helpers.tap(tester, find.byTooltip('Concentration: Enhance Ability'));
    await helpers.tap(tester, find.text('End Concentration'));
    await helpers.tap(tester, skill('acrobatics'));
    expect(dice.index, 4);
    expect(session.characterState.enhancedAbilityFor(character), isNull);
  });
}
