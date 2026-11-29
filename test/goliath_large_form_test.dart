import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final disadvantage in [false, true]) {
    testWidgets(
      'Large Form grants Strength check Advantage with disadvantage=$disadvantage, but not saves',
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
        var s = lucky.sessionFor(c);
        final dice = SequenceDiceRoller([8, 18, 7]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('origin-trait-large-form')),
        );
        await helpers.tap(tester, find.text('Activate Large Form'));
        if (disadvantage) {
          await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
          await helpers.tap(tester, find.text('Disadvantage'));
        }
        await helpers.tap(tester, find.text('Athletics'));
        expect(dice.index, disadvantage ? 1 : 2);
        expect(s.characterState.activeConditions, contains(largeFormCondition));
        await helpers.tap(tester, find.text('Profile'));
        expect(
          find.textContaining('Large (Large Form) · Speed 45 feet'),
          findsOneWidget,
        );
        expect(c.origin!.size, 'Medium');
        expect(c.origin!.speed, 35);
        s = CharacterSession(
          characterState: s.characterState,
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        await lucky.show(tester, c, s, dice, (value) => s = value);
        final before = dice.index;
        await helpers.tap(tester, find.byTooltip('Strength saving throw'));
        expect(dice.index, before + 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
