import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

const adrenalineId = '${originGrantPrefix}adrenaline';
const enduranceId = '${originGrantPrefix}endurance';

void main() {
  for (final (combat, temporaryHp) in [(true, 0), (true, 9), (false, 1)]) {
    testWidgets(
      'Adrenaline Rush combat=$combat prior temporary HP=$temporaryHp',
      (tester) async {
        final c = withOriginGrants(
          origins
              .baseline(origins.makeOrigin(species: 'orc'))
              .copyWith(proficiencyBonus: 3),
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            currentHp: 4,
            temporaryHp: temporaryHp,
            activeConditions: {'Poisoned'},
            resourceValues: {adrenalineId: 2, enduranceId: 0},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
        );
        final dice = SequenceDiceRoller([]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('adrenaline-rush')),
        );
        await helpers.tap(tester, find.text('Cancel'));
        expect(s.characterState.temporaryHp, temporaryHp);
        expect(s.characterState.resourceValues[adrenalineId], 2);
        expect(s.usedCombatActions, isEmpty);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('adrenaline-rush')),
        );
        await helpers.tap(tester, find.text('Use Adrenaline Rush'));
        expect(s.characterState.currentHp, 4);
        expect(s.characterState.temporaryHp, temporaryHp > 3 ? temporaryHp : 3);
        expect(s.characterState.resourceValues[adrenalineId], 1);
        expect(s.characterState.resourceValues[enduranceId], 0);
        expect(s.characterState.activeConditions, contains('Poisoned'));
        expect(
          s.characterState.activeConditions.contains(dashingCondition),
          combat,
        );
        expect(
          s.usedCombatActions,
          combat ? {CombatActionCost.bonusAction} : isEmpty,
        );
        expect(s.timeline.first.title, 'Adrenaline Rush');
        expect(dice.index, 0);
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(tester, c, s, dice, (value) => s = value);
        if (combat) {
          // Both toolbar and resource card enforce the same spent Bonus Action.
          await helpers.tap(
            tester,
            find.byKey(const ValueKey('adrenaline-rush')),
          );
          expect(find.text('Use Adrenaline Rush'), findsNothing);
          await helpers.tap(
            tester,
            find.byKey(const ValueKey('resource-$adrenalineId-1')),
          );
          expect(find.text('Use Adrenaline Rush'), findsNothing);
          expect(s.characterState.resourceValues[adrenalineId], 1);
          await helpers.tap(tester, find.text('Next Turn'));
          expect(
            s.characterState.activeConditions,
            isNot(contains(dashingCondition)),
          );
          expect(
            s.characterState.temporaryHp,
            temporaryHp > 3 ? temporaryHp : 3,
          );
          await helpers.tap(
            tester,
            find.byKey(const ValueKey('resource-$adrenalineId-1')),
          );
          await helpers.tap(tester, find.text('Use Adrenaline Rush'));
          expect(s.characterState.resourceValues[adrenalineId], 0);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final blocked in ['unconscious', 'Stunned', 'no uses', 'Bonus Action']) {
    testWidgets('Adrenaline Rush blocks $blocked without a cost', (
      tester,
    ) async {
      final c = withOriginGrants(
        origins.baseline(origins.makeOrigin(species: 'orc')),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          currentHp: blocked == 'unconscious' ? 0 : 5,
          activeConditions: {if (blocked == 'Stunned') 'Stunned'},
          resourceValues: {adrenalineId: blocked == 'no uses' ? 0 : 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {
          if (blocked == 'Bonus Action') CombatActionCost.bonusAction,
        },
      );
      final before = s.characterState.toJson();
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(tester, find.byKey(const ValueKey('adrenaline-rush')));
      expect(find.text('Use Adrenaline Rush'), findsNothing);
      expect(s.characterState.toJson(), before);
      expect(s.timeline, isEmpty);
    });
  }

  testWidgets('short rest recovers Rush while Endurance remains spent', (
    tester,
  ) async {
    final c = withOriginGrants(
      origins.baseline(origins.makeOrigin(species: 'orc')),
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(
        c,
      ).copyWith(resourceValues: {adrenalineId: 0, enduranceId: 0}),
      inventory: [],
      archivedInventory: [],
    );
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await helpers.tap(tester, find.text('Short Rest'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(s.characterState.resourceValues[adrenalineId], 0);
    await helpers.tap(tester, find.text('Short Rest'));
    await helpers.tap(tester, find.text('Take Short Rest'));
    expect(s.characterState.resourceValues[adrenalineId], 2);
    expect(s.characterState.resourceValues[enduranceId], 0);
    await helpers.tap(tester, find.text('Long Rest'));
    await helpers.tap(tester, find.text('Take Long Rest'));
    expect(s.characterState.resourceValues[enduranceId], 1);
  });

  testWidgets('unmanaged Orc origin has no automatic Rush control', (
    tester,
  ) async {
    final c = withOriginGrants(
      origins.baseline(origins.makeOrigin(species: 'orc', managed: false)),
    );
    var s = lucky.sessionFor(c);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    expect(find.byKey(const ValueKey('adrenaline-rush')), findsNothing);
  });
}
