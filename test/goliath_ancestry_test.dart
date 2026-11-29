import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/origin_combat_traits.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

const ancestryId = '${originGrantPrefix}giant-ancestry';
Character giant(
  String lineage, {
  String characterClass = 'Fighter',
  int constitution = 14,
}) => withOriginGrants(
  origins
      .baseline(
        origins.makeOrigin(
          species: 'goliath',
          characterClass: characterClass,
          choices: {'lineage': lineage},
        ),
      )
      .copyWith(
        level: characterClass == 'Rogue' ? 7 : 5,
        abilityScores: {
          for (final a in Ability.values)
            a: a == Ability.constitution ? constitution : 10,
        },
      ),
);

Future<void> incoming(
  WidgetTester tester,
  int amount, {
  bool fire = false,
}) async {
  await helpers.tap(tester, find.byType(HpBox));
  await tester.enterText(find.byType(TextField), '$amount');
  if (fire) {
    await helpers.tap(
      tester,
      find.byType(DropdownButtonFormField<IncomingDamageType>),
    );
    await helpers.tap(tester, find.text('Fire').last);
  }
  await helpers.tap(tester, find.text('🗡 Damage'));
}

void main() {
  testWidgets(
    'exploration Stone damage keeps the spent pool without a combat Reaction marker',
    (tester) async {
      final c = giant('Stone');
      var s = lucky.sessionFor(c);
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([3]),
        (value) => s = value,
      );
      await incoming(tester, 7);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('stone-endurance-reduction')),
      );
      await helpers.tap(tester, find.text('Apply damage'));
      expect(s.characterState.currentHp, 8);
      expect(s.characterState.resourceValues[ancestryId], 1);
      expect(s.usedCombatActions, isEmpty);
      s = CharacterSession.fromJson(s.toJson());
      expect(s.characterState.resourceValues[ancestryId], 1);
    },
  );
  for (final lineage in ['Cloud', 'Fire', 'Frost', 'Hill', 'Storm']) {
    testWidgets(
      '$lineage ancestry confirms trigger, keeps cancellation free and persists correct costs',
      (tester) async {
        final c = giant(lineage);
        var s = lucky.sessionFor(c, combat: true);
        final rolls = ['Fire', 'Frost', 'Storm'].contains(lineage)
            ? [4]
            : <int>[];
        final dice = SequenceDiceRoller(rolls);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byKey(const ValueKey('giant-ancestry')));
        expect(find.text(giantAncestryNames[lineage]!), findsOneWidget);
        await helpers.tap(tester, find.text('Close'));
        expect(s.usedCombatActions, isEmpty);
        expect(s.characterState.resourceValues[ancestryId], 2);
        expect(dice.index, 0);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('resource-$ancestryId-2')),
        );
        await helpers.tap(tester, find.text('Confirm trigger · Use ancestry'));
        final cost = lineage == 'Cloud'
            ? CombatActionCost.bonusAction
            : lineage == 'Storm'
            ? CombatActionCost.reaction
            : null;
        expect(s.usedCombatActions, {?cost});
        expect(s.characterState.resourceValues[ancestryId], 1);
        expect(s.characterState.currentHp, c.maxHp);
        expect(s.attackActionAttacksRemaining, 0);
        expect(dice.index, rolls.length);
        expect(
          s.timeline.any((e) => e.title == giantAncestryNames[lineage]),
          isTrue,
        );
        if (lineage == 'Frost') {
          expect(
            s.timeline.any(
              (e) =>
                  e.detail?.contains('until the start of your next turn') ??
                  false,
            ),
            isTrue,
          );
        }
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(tester, c, s, dice, (value) => s = value);
        if (cost != null) {
          await helpers.tap(
            tester,
            find.byKey(const ValueKey('giant-ancestry')),
          );
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(
                    FilledButton,
                    'Confirm trigger · Use ancestry',
                  ),
                )
                .onPressed,
            isNull,
          );
          await helpers.tap(tester, find.text('Close'));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (die, constitution, amount, expectedHp) in [
    (3, 14, 12, 3),
    (12, 14, 4, 10),
    (1, 6, 4, 6),
  ]) {
    testWidgets(
      'Stone reduction die=$die Constitution=$constitution incoming=$amount',
      (tester) async {
        final c = giant('Stone', constitution: constitution);
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller([die]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await incoming(tester, amount);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('stone-endurance-reduction')),
        );
        await helpers.tap(tester, find.text('Cancel'));
        expect(s.characterState.currentHp, 10);
        expect(s.characterState.resourceValues[ancestryId], 2);
        expect(s.usedCombatActions, isEmpty);
        expect(dice.index, 0);
        await incoming(tester, amount);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('stone-endurance-reduction')),
        );
        await helpers.tap(tester, find.text('Apply damage'));
        expect(s.characterState.currentHp, expectedHp);
        expect(s.characterState.resourceValues[ancestryId], 1);
        expect(s.usedCombatActions, {CombatActionCost.reaction});
        expect(dice.index, 1);
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await incoming(tester, 1);
        expect(
          find.byKey(const ValueKey('stone-endurance-reduction')),
          findsNothing,
        );
        expect(s.characterState.currentHp, expectedHp - 1);
        expect(s.characterState.resourceValues[ancestryId], 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Stone reduction precedes typed resistance', (tester) async {
    final c = giant(
      'Stone',
      characterClass: 'Warlock',
    ).copyWith(level: 10, subclasses: {'Warlock': 'Fiend Patron'});
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(
        c,
      ).copyWith(fiendishResistance: IncomingDamageType.fire),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([3]),
      (value) => s = value,
    );
    await incoming(tester, 12, fire: true);
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('stone-endurance-reduction')),
    );
    await helpers.tap(tester, find.text('Apply damage'));
    expect(s.characterState.currentHp, 7); // (12 - (3 + 2)) / 2, rounded down.
  });
  testWidgets(
    'Stone shares the Reaction with Uncanny Dodge and combines with Evasion failure',
    (tester) async {
      final c = giant('Stone', characterClass: 'Rogue');
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([3]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await incoming(tester, 12);
      await helpers.tap(tester, find.text('Uncanny Dodge'));
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('stone-endurance-reduction')),
      );
      expect(
        tester
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'Uncanny Dodge'),
            )
            .value,
        isFalse,
      );
      await helpers.tap(tester, find.byKey(const ValueKey('evasion-none')));
      await helpers.tap(tester, find.text('Failure · half-damage save').last);
      await helpers.tap(tester, find.text('Apply damage'));
      expect(
        s.characterState.currentHp,
        9,
      ); // Evasion halves 12 to 6, then Stone subtracts 5.
      expect(s.characterState.resourceValues[ancestryId], 1);
      expect(s.usedCombatActions, {CombatActionCost.reaction});
      expect(dice.index, 1);
    },
  );
  testWidgets('Stone pool opens guidance without silently spending a use', (
    tester,
  ) async {
    final c = giant('Stone');
    var s = lucky.sessionFor(c, combat: true);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('resource-$ancestryId-2')),
    );
    expect(find.text('Confirm trigger · Use ancestry'), findsNothing);
    await helpers.tap(tester, find.text('Close'));
    expect(s.characterState.resourceValues[ancestryId], 2);
  });
  testWidgets('ancestry uses recover only on Long Rest', (tester) async {
    final c = giant('Cloud');
    var s = lucky.sessionFor(c);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await helpers.tap(tester, find.byKey(const ValueKey('giant-ancestry')));
    await helpers.tap(tester, find.text('Confirm trigger · Use ancestry'));
    expect(s.usedCombatActions, isEmpty);
    await helpers.tap(tester, find.text('Short Rest'));
    await helpers.tap(tester, find.text('Close'));
    expect(s.characterState.resourceValues[ancestryId], 1);
    await helpers.tap(tester, find.text('Long Rest'));
    await helpers.tap(tester, find.text('Take Long Rest'));
    expect(s.characterState.resourceValues[ancestryId], 2);
  });
}
