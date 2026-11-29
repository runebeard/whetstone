import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_tireless_test.dart' as tireless;
import 'support/sequence_dice_roller.dart';

Future<void> menu(WidgetTester tester) =>
    helpers.tap(tester, find.byKey(const ValueKey('natures-veil')));
Future<void> activate(WidgetTester tester) async {
  await menu(tester);
  await helpers.tap(tester, find.text('Activate Nature’s Veil'));
}

CharacterSession active(Character c) => CharacterSession(
  characterState: CharacterState.fromCharacter(c).copyWith(
    activeConditions: {naturesVeilCondition, 'Invisible'},
    conditionTurns: {naturesVeilCondition: 2, 'Invisible': 50},
    resourceValues: {naturesVeilResourceId: 0},
  ),
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
);

void main() {
  testWidgets(
    'combat resource entry manages an active exhausted pool without charging another use',
    (tester) async {
      final c = tireless.ranger(14);
      var s = active(c);
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('resource-$naturesVeilResourceId-0')),
      );
      await helpers.tap(tester, find.text('End Nature’s Veil'));
      expect(s.characterState.activeConditions, {'Invisible'});
      expect(s.characterState.resourceValues[naturesVeilResourceId], 0);
      expect(s.usedCombatActions, isEmpty);
    },
  );
  testWidgets(
    'Ranger fourteen advancement adds Veil and preserves spent Favored Enemy',
    (tester) async {
      final c = tireless.ranger(13);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {favoredEnemyResourceId: 1}),
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '14',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(s.characterState.resourceValues[naturesVeilResourceId], 3);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Veil resource uses Ranger level and Wisdom, preserves spent definition uses and removes stale effects',
    () {
      expect(
        tireless.ranger(13).resources.any((r) => r.id == naturesVeilResourceId),
        isFalse,
      );
      for (final (wisdom, uses) in [(3, 1), (10, 1), (16, 3), (20, 5)]) {
        final c = tireless.ranger(14, wisdom: wisdom);
        expect(
          c.resources.singleWhere((r) => r.id == naturesVeilResourceId).maximum,
          uses,
        );
        expect(
          BuiltInClass.ranger
              .classResources(
                14,
                charismaModifier: 5,
                wisdomModifier: c.abilityModifierFor(Ability.wisdom),
              )
              .singleWhere((r) => r.id == naturesVeilResourceId)
              .maximum,
          uses,
        );
      }
      final c = tireless.ranger(14);
      final updated = withBuiltInSpellGrants(
        c.copyWith(
          resources: [
            for (final r in c.resources)
              if (r.id != naturesVeilResourceId) r,
            const CharacterResource(
              id: naturesVeilResourceId,
              name: 'Nature’s Veil',
              maximum: 3,
              initialValue: 1,
              rechargePeriod: RechargePeriod.longRest,
            ),
          ],
          abilityScores: {...c.abilityScores, Ability.wisdom: 18},
        ),
      );
      expect(
        updated.resources
            .singleWhere((r) => r.id == naturesVeilResourceId)
            .initialValue,
        2,
      );
      expect(withBuiltInSpellGrants(updated).toJson(), updated.toJson());
      final mixed = c.copyWith(
        level: 20,
        additionalClassLevels: {'Fighter': 7},
      );
      expect(
        withBuiltInSpellGrants(
          mixed,
        ).resources.any((r) => r.id == naturesVeilResourceId),
        isFalse,
      );
      final state = active(c).characterState;
      expect(normalizeRangerEffects(mixed, state).activeConditions, {
        'Invisible',
      });
      expect(
        normalizeRangerEffects(
          c,
          state.copyWith(conditionTurns: {'Invisible': 50}),
        ).activeConditions,
        {'Invisible'},
      );
    },
  );
  testWidgets(
    'cancel is free and activation spends one Bonus Action/use without replacing concentration',
    (tester) async {
      final c = tireless.ranger(14);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          concentrationSpellId: huntersMarkSpellId,
          concentrationTarget: 'Ogre',
          concentrationTurnsRemaining: 40,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await menu(tester);
      await helpers.tap(tester, find.text('Close'));
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.resourceValues[naturesVeilResourceId], 3);
      await activate(tester);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.characterState.resourceValues[naturesVeilResourceId], 2);
      expect(s.characterState.conditionTurns[naturesVeilCondition], 2);
      expect(s.characterState.concentrationTarget, 'Ogre');
      expect(s.characterState.concentrationTurnsRemaining, 40);
      expect(dice.index, 0);
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await menu(tester);
      expect(find.text('Activate Nature’s Veil'), findsNothing);
      await helpers.tap(tester, find.text('End Nature’s Veil'));
      expect(
        s.characterState.activeConditions,
        isNot(contains(naturesVeilCondition)),
      );
      expect(s.characterState.resourceValues[naturesVeilResourceId], 2);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );
  testWidgets(
    'Next Turn retains the veil through the next own turn and expires before the following turn',
    (tester) async {
      final c = tireless.ranger(14);
      var s = active(c);
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(s.characterState.conditionTurns[naturesVeilCondition], 1);
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(
        s.characterState.activeConditions,
        isNot(contains(naturesVeilCondition)),
      );
      expect(s.characterState.conditionTurns[naturesVeilCondition], isNull);
      expect(s.characterState.activeConditions, contains('Invisible'));
      expect(s.characterState.resourceValues[naturesVeilResourceId], 0);
    },
  );
  test(
    'confirmed off-turn expiry leaves casting-turn veil and unrelated invisibility intact',
    () {
      final state = active(tireless.ranger(14)).characterState;
      expect(
        state.endNaturesVeilAfterOwnTurn().activeConditions,
        contains(naturesVeilCondition),
      );
      final next = state.advanceConditionTurn().endNaturesVeilAfterOwnTurn();
      expect(next.activeConditions, {'Invisible'});
      expect(next.conditionTurns[naturesVeilCondition], isNull);
      expect(next.conditionTurns['Invisible'], 49);
      expect(next.resourceValues[naturesVeilResourceId], 0);
    },
  );
  test(
    'Short Rest ends veil without recovering uses and Long Rest recovers its own pool',
    () {
      final c = tireless.ranger(14);
      for (final type in RestType.values) {
        final rest = RestPlan.forCharacter(
          type: type,
          character: c,
          currentState: active(c).characterState,
        ).updatedState;
        expect(rest.activeConditions, isNot(contains(naturesVeilCondition)));
        expect(rest.activeConditions, contains('Invisible'));
        expect(
          rest.resourceValues[naturesVeilResourceId],
          type == RestType.shortRest ? 0 : 3,
        );
      }
    },
  );
  testWidgets(
    'exhausted uses, Incapacitated and an already-spent Bonus Action block activation',
    (tester) async {
      final c = tireless.ranger(14);
      for (final reason in ['empty', 'incapacitated', 'bonus']) {
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            activeConditions: {if (reason == 'incapacitated') 'Incapacitated'},
            resourceValues: {naturesVeilResourceId: reason == 'empty' ? 0 : 3},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: {
            if (reason == 'bonus') CombatActionCost.bonusAction,
          },
        );
        await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
        await menu(tester);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Activate Nature’s Veil'),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(tester, find.text('Close'));
        expect(
          s.characterState.activeConditions,
          isNot(contains(naturesVeilCondition)),
        );
      }
      final ongoing = active(c).characterState.copyWith(currentHp: 0);
      expect(
        normalizeRangerEffects(c, ongoing).activeConditions,
        contains(naturesVeilCondition),
      );
    },
  );
  testWidgets(
    'weapon attacks preserve the veil and do not add another use cost',
    (tester) async {
      final c = tireless
          .ranger(14)
          .copyWith(
            weapons: [
              const Weapon(
                id: 'practice',
                name: 'Practice',
                attackModifier: 3,
                damage: '1d6',
                damageFormula: '1d6',
                damageType: 'slashing',
              ),
            ],
          );
      var s = active(c);
      final dice = SequenceDiceRoller([12]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:practice')),
      );
      expect(s.characterState.activeConditions, contains(naturesVeilCondition));
      expect(s.characterState.resourceValues[naturesVeilResourceId], 0);
      expect(dice.index, 1);
    },
  );
  testWidgets(
    'exploration toolbar activation and ending work on a phone with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tireless.ranger(14);
      var s = lucky.sessionFor(c);
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await activate(tester);
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.activeConditions, contains(naturesVeilCondition));
      await menu(tester);
      await helpers.tap(tester, find.text('End Nature’s Veil'));
      expect(s.characterState.resourceValues[naturesVeilResourceId], 2);
      expect(
        s.characterState.activeConditions,
        isNot(contains(naturesVeilCondition)),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
