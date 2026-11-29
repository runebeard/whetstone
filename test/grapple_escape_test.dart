import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/widgets/grapple_escape_dialog.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Future<void> menu(WidgetTester tester) async {
  await helpers.tap(tester, find.text('Use an Action'));
  await helpers.tap(tester, find.text('Escape Grapple'));
}

Future<void> attempt(
  WidgetTester tester, {
  bool last = true,
  String dc = '12',
  bool acrobatics = false,
}) async {
  await menu(tester);
  await tester.enterText(find.byKey(const ValueKey('escape-dc')), dc);
  if (acrobatics) {
    await helpers.tap(tester, find.byKey(const ValueKey('escape-skill')));
    await helpers.tap(tester, find.text('Dexterity · Acrobatics').last);
  }
  if (last) {
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('escape-only-grapple')),
    );
  }
  await helpers.tap(tester, find.text('Spend Action · Attempt escape'));
}

void main() {
  for (final blocked in ['no grapple', 'Stunned', 'Action spent']) {
    testWidgets('escape is unavailable with $blocked', (tester) async {
      final c = withOriginGrants(origins.baseline(origins.makeOrigin()));
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {
            if (blocked != 'no grapple') 'Grappled',
            if (blocked == 'Stunned') 'Stunned',
          },
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {
          if (blocked == 'Action spent') CombatActionCost.action,
        },
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.text('Use an Action'));
      if (blocked == 'no grapple') {
        final item = find.ancestor(
          of: find.text('Escape Grapple'),
          matching: find.byType(SimpleDialogOption),
        );
        expect(tester.widget<SimpleDialogOption>(item).onPressed, isNull);
        await helpers.tap(tester, find.text('Cancel'));
      }
      expect(find.byType(GrappleEscapeDialog), findsNothing);
      expect(dice.index, 0);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('escape form stays usable on a small screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    GrappleEscapeChoice? result;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  result = await showDialog<GrappleEscapeChoice>(
                    context: context,
                    builder: (_) =>
                        const GrappleEscapeDialog(powerfulBuild: true),
                  ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await helpers.tap(tester, find.text('Open'));
    await tester.enterText(find.byKey(const ValueKey('escape-dc')), '14');
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('escape-only-grapple')),
    );
    await helpers.tap(tester, find.text('Spend Action · Attempt escape'));
    expect(result!.dc, 14);
    expect(result!.onlyGrapple, isTrue);
    expect(tester.takeException(), isNull);
  });
  for (final (species, acrobatics, last, rolls, success) in [
    ('goliath', true, true, [2, 18], true),
    ('goliath', false, false, [4, 16], true),
    ('dwarf', false, true, [4], false),
    ('dwarf', true, true, [17], true),
  ]) {
    testWidgets(
      'Escape $species Acrobatics=$acrobatics last=$last success=$success',
      (tester) async {
        final c = withOriginGrants(
          origins.baseline(
            origins.makeOrigin(species: species, choices: {'lineage': 'Cloud'}),
          ),
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            activeConditions: {'Grappled', 'Prone'},
            conditionTurns: {'Grappled': 4},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller(rolls);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await attempt(tester, acrobatics: acrobatics, last: last);
        expect(dice.index, rolls.length);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(
          s.characterState.activeConditions.contains('Grappled'),
          !(success && last),
        );
        expect(s.characterState.activeConditions, contains('Prone'));
        expect(
          s.characterState.conditionTurns.containsKey('Grappled'),
          !(success && last),
        );
        expect(
          s.timeline.any(
            (e) =>
                e.title == 'Escape Grapple · ${success ? 'Success' : 'Failed'}',
          ),
          isTrue,
        );
        final reloaded = CharacterSession.fromJson(s.toJson());
        expect(
          reloaded.characterState.activeConditions,
          s.characterState.activeConditions,
        );
        expect(reloaded.usedCombatActions, {CombatActionCost.action});
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'escape cancellation and invalid DC spend neither Action nor dice',
    (tester) async {
      final c = withOriginGrants(
        origins.baseline(
          origins.makeOrigin(species: 'goliath', choices: {'lineage': 'Cloud'}),
        ),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(activeConditions: {'Grappled'}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await menu(tester);
      for (final value in ['', '0', '-2', 'text', '1000']) {
        await tester.enterText(find.byKey(const ValueKey('escape-dc')), value);
        await helpers.tap(tester, find.text('Spend Action · Attempt escape'));
        expect(find.text('Enter a DC from 1 to 999.'), findsOneWidget);
        expect(s.usedCombatActions, isEmpty);
      }
      await helpers.tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      expect(s.characterState.activeConditions, {'Grappled'});
    },
  );
  testWidgets(
    'Powerful Build cancels Disadvantage and does not stack Large Form Advantage',
    (tester) async {
      final c = withOriginGrants(
        origins
            .baseline(
              origins.makeOrigin(
                species: 'goliath',
                choices: {'lineage': 'Cloud'},
              ),
            )
            .copyWith(level: 5),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {'Grappled', largeFormCondition},
          conditionTurns: {largeFormCondition: 100},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([14]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(tester, find.text('Disadvantage'));
      await attempt(tester);
      expect(dice.index, 1);
      expect(s.characterState.activeConditions, {largeFormCondition});
    },
  );
  testWidgets(
    'escape can consume Action Surge without restoring the normal Action',
    (tester) async {
      final c = withOriginGrants(
        origins.baseline(origins.makeOrigin()).copyWith(level: 2),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(activeConditions: {'Grappled'}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        actionSurge: ActionSurgeState.available,
      );
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([17]),
        (value) => s = value,
      );
      await attempt(tester);
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.characterState.activeConditions, isEmpty);
    },
  );
  testWidgets('Rogue Reliable Talent applies to an eligible escape check', (
    tester,
  ) async {
    final c = withOriginGrants(
      origins
          .baseline(origins.makeOrigin(characterClass: 'Rogue'))
          .copyWith(
            level: 7,
            skillProficiencies: {'acrobatics': SkillProficiency.proficient},
          ),
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(
        c,
      ).copyWith(activeConditions: {'Grappled'}),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([1]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await attempt(tester, dc: '12', acrobatics: true);
    expect(s.characterState.activeConditions, isEmpty);
    expect(dice.index, 1);
  });
}
