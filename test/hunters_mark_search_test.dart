import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'precise_hunter_test.dart' as precise;
import 'ranger_favored_enemy_test.dart' as marks;
import 'support/sequence_dice_roller.dart';

Character seeker() => marks
    .ranger(1)
    .copyWith(
      skillProficiencies: {
        'perception': SkillProficiency.expertise,
        'survival': SkillProficiency.expertise,
      },
      abilityScores: {
        for (final ability in Ability.values)
          ability: ability == Ability.wisdom ? 14 : 10,
      },
    );
CharacterSession searchSession(Character c, {bool combat = false}) =>
    CharacterSession(
      characterState: precise.markedState(c),
      inventory: [],
      archivedInventory: [],
      isInCombat: combat,
    );
Future<void> skill(WidgetTester t, String name) =>
    helpers.tap(t, find.widgetWithText(SkillTile, name));
Future<void> searchAction(WidgetTester t, String name) async {
  await helpers.tap(t, find.text('Use an Action'));
  await helpers.tap(t, find.text('Search'));
  await helpers.tap(t, find.text(name));
}

void main() {
  for (final name in ['Perception', 'Survival']) {
    testWidgets(
      '$name finding the named mark gains Advantage while preserving Expertise',
      (t) async {
        final c = seeker();
        var s = searchSession(c);
        final resources = s.characterState.resourceValues;
        final dice = SequenceDiceRoller([8, 18]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await skill(t, name);
        expect(dice.index, 0);
        await helpers.tap(t, find.text('Find marked creature'));
        expect(dice.index, 2);
        expect(s.timeline.first.title, '$name: 24');
        expect(
          s.timeline.first.detail,
          contains('Hunter’s Mark · Finding Ogre'),
        );
        expect(s.characterState.resourceValues, resources);
        expect(s.usedCombatActions, isEmpty);
      },
    );
  }

  testWidgets('other purposes roll normally and cancelling spends nothing', (
    t,
  ) async {
    final c = seeker();
    var s = searchSession(c);
    final dice = SequenceDiceRoller([8]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await skill(t, 'Perception');
    await helpers.tap(t, find.text('Cancel check'));
    expect(dice.index, 0);
    expect(s.usedCombatActions, isEmpty);
    await skill(t, 'Perception');
    await helpers.tap(t, find.text('Other purpose'));
    expect(dice.index, 1);
    expect(s.timeline.first.title, 'Perception: 14');
    expect(s.timeline.first.detail, isNot(contains('Finding Ogre')));
  });

  for (final mode in ['Advantage', 'Disadvantage']) {
    testWidgets('marked search combines selected $mode without stacking', (
      t,
    ) async {
      final c = seeker();
      var s = searchSession(c);
      final dice = SequenceDiceRoller(mode == 'Advantage' ? [8, 18] : [8]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text(mode));
      await skill(t, 'Survival');
      await helpers.tap(t, find.text('Find marked creature'));
      expect(dice.index, mode == 'Advantage' ? 2 : 1);
      expect(
        s.timeline.first.title,
        mode == 'Advantage' ? 'Survival: 24' : 'Survival: 14',
      );
    });
  }

  testWidgets(
    'Search action target cancellation preserves Action and a confirmed search spends it once',
    (t) async {
      final c = seeker();
      var s = searchSession(c, combat: true);
      final dice = SequenceDiceRoller([8, 18]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await searchAction(t, 'Perception');
      await helpers.tap(t, find.text('Cancel check'));
      expect(s.usedCombatActions, isEmpty);
      expect(dice.index, 0);
      await searchAction(t, 'Perception');
      await helpers.tap(t, find.text('Find marked creature'));
      expect(dice.index, 2);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.timeline.first.title, 'Search · Perception: 24');
      expect(s.timeline.first.detail, contains('Hunter’s Mark · Finding Ogre'));
    },
  );

  testWidgets(
    'unrelated skills and missing mark or unnamed target have no prompt',
    (t) async {
      final c = seeker();
      for (final state in [
        precise.markedState(c).copyWith(clearConcentration: true),
        precise.markedState(c).copyWith(concentrationTarget: ''),
      ]) {
        var s = CharacterSession.fromJson(
          searchSession(c).toJson()..['characterState'] = state.toJson(),
        );
        final dice = SequenceDiceRoller([8]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await skill(t, 'Perception');
        expect(dice.index, 1);
        expect(find.text('Find marked creature'), findsNothing);
      }
      var s = searchSession(c);
      final dice = SequenceDiceRoller([8]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await skill(t, 'Insight');
      expect(dice.index, 1);
      expect(find.text('Find marked creature'), findsNothing);
    },
  );

  testWidgets('marked search target dialog fits phone width and larger text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final c = seeker();
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.6)),
          child: child!,
        ),
        home: CharacterOverview(
          character: c,
          initialSession: searchSession(c),
          onCharacterChanged: (_) {},
          onSessionChanged: (_) {},
          diceRoller: SequenceDiceRoller([]),
        ),
      ),
    );
    await skill(t, 'Perception');
    await helpers.tap(t, find.text('Cancel check'));
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Primal Knowledge Strength check gains no mark search confirmation',
    (t) async {
      final c = seeker().copyWith(
        level: 4,
        additionalClassLevels: {'Barbarian': 3},
      );
      var s = CharacterSession.fromJson(
        searchSession(c, combat: true).toJson()
          ..['characterState'] = precise
              .markedState(c)
              .copyWith(
                activeConditions: {ragingCondition},
                conditionTurns: {ragingCondition: 2},
              )
              .toJson(),
      );
      final dice = SequenceDiceRoller([8, 18]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await searchAction(t, 'Perception');
      await helpers.tap(t, find.text('Use Strength'));
      expect(dice.index, 2);
      expect(find.text('Find marked creature'), findsNothing);
      expect(s.timeline.first.detail, contains('Primal Knowledge'));
      expect(s.timeline.first.detail, isNot(contains('Finding Ogre')));
    },
  );
}
