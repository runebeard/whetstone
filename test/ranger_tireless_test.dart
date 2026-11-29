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
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'support/sequence_dice_roller.dart';

Character ranger(int level, {int wisdom = 16}) => withBuiltInSpellGrants(
  marks
      .ranger(level)
      .copyWith(
        abilityScores: {
          for (final a in Ability.values) a: a == Ability.wisdom ? wisdom : 10,
        },
      ),
);
Future<void> open(WidgetTester tester, int remaining) => helpers.tap(
  tester,
  find.byKey(ValueKey('resource-$tirelessResourceId-$remaining')),
);
Future<void> use(WidgetTester tester) =>
    helpers.tap(tester, find.text('Use Tireless · Roll temporary HP'));

void main() {
  testWidgets(
    'Tireless adds Wisdom to its d8 and remains usable at phone width with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = ranger(10);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([8]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await open(tester, 3);
      await use(tester);
      expect(s.characterState.temporaryHp, 11);
      expect(s.characterState.resourceValues[tirelessResourceId], 2);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(tester.takeException(), isNull);
      await helpers.tap(tester, find.text('End Combat'));
      await helpers.tap(
        tester,
        find.widgetWithText(OutlinedButton, 'Tireless · Temporary HP'),
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.resourceValues[tirelessResourceId], 2);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Tireless is Ranger-level gated, Wisdom based and preserves definition expenditure',
    () {
      expect(
        ranger(9).resources.any((r) => r.id == tirelessResourceId),
        isFalse,
      );
      for (final (wisdom, uses) in [(3, 1), (10, 1), (16, 3), (20, 5)]) {
        final c = ranger(10, wisdom: wisdom);
        final r = c.resources.singleWhere((r) => r.id == tirelessResourceId);
        expect(r.maximum, uses);
        expect(r.initialValue, uses);
        expect(r.rechargePeriod, RechargePeriod.longRest);
        expect(
          BuiltInClass.ranger
              .classResources(
                10,
                charismaModifier: 5,
                wisdomModifier: c.abilityModifierFor(Ability.wisdom),
              )
              .singleWhere((r) => r.id == tirelessResourceId)
              .maximum,
          uses,
        );
      }
      final c = ranger(10);
      final spent = c.copyWith(
        resources: [
          for (final r in c.resources)
            if (r.id != tirelessResourceId) r,
          const CharacterResource(
            id: tirelessResourceId,
            name: 'Tireless',
            maximum: 3,
            initialValue: 1,
            rechargePeriod: RechargePeriod.longRest,
          ),
        ],
        abilityScores: {...c.abilityScores, Ability.wisdom: 18},
      );
      final updated = withBuiltInSpellGrants(
        Character.fromJson(spent.toJson()),
      );
      expect(
        updated.resources
            .singleWhere((r) => r.id == tirelessResourceId)
            .initialValue,
        2,
      );
      expect(withBuiltInSpellGrants(updated).toJson(), updated.toJson());
      final mixed = c.copyWith(
        level: 20,
        additionalClassLevels: {'Fighter': 11},
      );
      expect(
        withBuiltInSpellGrants(
          mixed,
        ).resources.any((r) => r.id == tirelessResourceId),
        isFalse,
      );
    },
  );
  testWidgets(
    'cancel is free and confirmed Magic action keeps higher temporary HP through reload',
    (tester) async {
      final c = ranger(10);
      var s = lucky.sessionFor(c, combat: true);
      s = CharacterSession(
        characterState: s.characterState.copyWith(
          temporaryHp: 15,
          concentrationSpellId: huntersMarkSpellId,
          concentrationTarget: 'Ogre',
          concentrationTurnsRemaining: 80,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([4]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await open(tester, 3);
      await helpers.tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.resourceValues[tirelessResourceId], 3);
      await open(tester, 3);
      await use(tester);
      expect(dice.index, 1);
      expect(s.characterState.temporaryHp, 15);
      expect(s.characterState.currentHp, 20);
      expect(s.characterState.concentrationTarget, 'Ogre');
      expect(s.characterState.concentrationTurnsRemaining, 80);
      expect(s.characterState.resourceValues[tirelessResourceId], 2);
      expect(s.usedCombatActions, {CombatActionCost.action});
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await open(tester, 2);
      expect(find.text('Use Tireless · Roll temporary HP'), findsNothing);
      expect(dice.index, 1);
      expect(s.characterState.resourceValues[tirelessResourceId], 2);
    },
  );
  testWidgets(
    'negative Wisdom grants at least one temporary HP outside combat without spell restrictions',
    (tester) async {
      final c = ranger(10, wisdom: 3);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(activeConditions: {ragingCondition}),
        inventory: [],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([1]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, find.text('Tireless · Temporary HP'));
      await use(tester);
      expect(s.characterState.temporaryHp, 1);
      expect(s.characterState.currentHp, 20);
      expect(s.characterState.resourceValues[tirelessResourceId], 0);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.index, 1);
    },
  );
  testWidgets('Tireless cannot use Action Surge after the regular Action', (
    tester,
  ) async {
    final c = ranger(10);
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
      usedCombatActions: {CombatActionCost.action},
      actionSurge: ActionSurgeState.available,
    );
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, c, s, dice, (v) => s = v);
    await open(tester, 3);
    expect(find.text('Use Tireless · Roll temporary HP'), findsNothing);
    expect(s.actionSurge, ActionSurgeState.available);
    expect(s.characterState.resourceValues[tirelessResourceId], 3);
    expect(dice.index, 0);
  });
  testWidgets(
    'exhausted pools and incapacitated characters cannot activate Tireless',
    (tester) async {
      final c = ranger(10);
      for (final exhausted in [false, true]) {
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            activeConditions: exhausted ? {} : {'Incapacitated'},
            resourceValues: {tirelessResourceId: exhausted ? 0 : 3},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([]);
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await open(tester, exhausted ? 0 : 3);
        expect(find.text('Use Tireless · Roll temporary HP'), findsNothing);
        expect(s.usedCombatActions, isEmpty);
        expect(dice.index, 0);
      }
    },
  );
  test(
    'Short Rest decreases Ranger 10 Exhaustion once without spending or recovering Tireless',
    () {
      for (final level in [9, 10]) {
        final c = ranger(level);
        final state = CharacterState.fromCharacter(c).copyWith(
          exhaustionLevel: 3,
          temporaryHp: 12,
          resourceValues: {tirelessResourceId: 1},
        );
        final short = RestPlan.forCharacter(
          type: RestType.shortRest,
          character: c,
          currentState: state,
        ).updatedState;
        expect(short.exhaustionLevel, level == 10 ? 2 : 3);
        expect(short.resourceValues[tirelessResourceId], 1);
        expect(short.temporaryHp, 12);
        final long = RestPlan.forCharacter(
          type: RestType.longRest,
          character: c,
          currentState: state,
        ).updatedState;
        expect(long.exhaustionLevel, 2);
        if (level == 10) expect(long.resourceValues[tirelessResourceId], 3);
      }
      final c = ranger(10);
      expect(
        RestPlan.forCharacter(
          type: RestType.shortRest,
          character: c,
          currentState: CharacterState.fromCharacter(c),
        ).updatedState.exhaustionLevel,
        0,
      );
    },
  );
  testWidgets(
    'advancing Ranger nine to ten grants Tireless without refilling Favored Enemy',
    (tester) async {
      final c = ranger(9);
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
        '10',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(s.characterState.resourceValues[tirelessResourceId], 3);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      expect(tester.takeException(), isNull);
    },
  );
}
