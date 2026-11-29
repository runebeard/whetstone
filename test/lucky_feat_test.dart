import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

const luckId = '${originGrantPrefix}luck';
Character lucky({String className = 'Fighter', int level = 1}) =>
    withOriginGrants(
      origins
          .baseline(
            origins.makeOrigin(
              species: 'human',
              characterClass: className,
              choices: {
                'size': 'Medium',
                'speciesSkill': 'perception',
                'humanFeat': 'lucky',
                if (className == 'Monk') 'classTool1': 'Flute',
              },
            ),
          )
          .copyWith(
            level: level,
            resources: BuiltInClass.named(
              className,
            )!.classResources(level, charismaModifier: 0),
          ),
    );
CharacterSession sessionFor(Character c, {bool combat = false}) =>
    CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [],
      archivedInventory: [],
      isInCombat: combat,
    );
Future<void> show(
  WidgetTester tester,
  Character c,
  CharacterSession s,
  SequenceDiceRoller dice,
  void Function(CharacterSession) changed,
) async {
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      home: CharacterOverview(
        character: c,
        initialSession: s,
        onCharacterChanged: (_) {},
        onSessionChanged: changed,
        diceRoller: dice,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> menu(WidgetTester tester) =>
    helpers.tap(tester, find.byKey(const ValueKey('lucky-menu')));
Future<void> arm(WidgetTester tester) async {
  await menu(tester);
  await helpers.tap(tester, find.text('Arm next D20 Test'));
}

void main() {
  testWidgets(
    'ordinary damage dice keep a pending Lucky choice for the following attack test',
    (tester) async {
      const weapon = Weapon(
        id: 'practice',
        name: 'Practice',
        attackModifier: 4,
        damage: '1d20',
        damageFormula: '1d20',
        damageType: 'slashing',
      );
      final c = lucky().copyWith(
        weapons: [weapon],
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var s = sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([1, 2, 19]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('damage-attacks-weapon:practice')),
      );
      await helpers.tap(tester, find.text('Normal damage'));
      expect(s.luckyAdvantageArmed, isTrue);
      expect(s.characterState.resourceValues[luckId], 2);
      expect(dice.index, 1);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:practice')),
      );
      expect(s.luckyAdvantageArmed, isFalse);
      expect(s.characterState.resourceValues[luckId], 1);
      expect(dice.index, 3);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a concentration save and its Monk reroll keep Lucky Advantage for one point',
    (tester) async {
      final c = lucky(className: 'Monk', level: 14).copyWith(
        spells: [
          const Spell(
            id: 'focus',
            name: 'Detect Magic',
            level: 1,
            prepared: true,
            concentration: true,
            summary: 'Tracked concentration',
          ),
        ],
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(concentrationSpellId: 'focus'),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 3, 4, 18]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '4');
      await helpers.tap(tester, find.text('🗡 Damage'));
      await helpers.tap(tester, find.text('Apply damage'));
      expect(s.characterState.resourceValues[luckId], 2);
      expect(s.luckyAdvantageArmed, isTrue);
      await helpers.tap(tester, find.text('Roll Save'));
      await helpers.tap(
        tester,
        find.text('Spend 1 Focus · Reroll Failed Save'),
      );
      expect(s.characterState.currentHp, 6);
      expect(s.characterState.concentrationSpellId, 'focus');
      expect(s.characterState.resourceValues[luckId], 1);
      expect(s.characterState.resourceValues[focusResourceId], 13);
      expect(dice.index, 4);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a Monk death-save reroll keeps Lucky Advantage and resolves only the final result',
    (tester) async {
      final c = lucky(className: 'Monk', level: 14);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(currentHp: 0, activeConditions: {'Unconscious'}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 3, 1, 20]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      await helpers.tap(tester, find.byKey(const ValueKey('roll-death-save')));
      await helpers.tap(
        tester,
        find.text('Spend 1 Focus · Reroll Failed Save'),
      );
      expect(s.characterState.currentHp, 1);
      expect(s.characterState.deathSaveFailures, 0);
      expect(s.characterState.resourceValues[luckId], 1);
      expect(s.characterState.resourceValues[focusResourceId], 13);
      expect(dice.index, 4);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'using the last point defensively clears an armed choice without rolling dice',
    (tester) async {
      final c = lucky();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {luckId: 1}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      await menu(tester);
      await helpers.tap(
        tester,
        find.text('Disadvantage on an attack against me'),
      );
      await helpers.tap(
        tester,
        find.text('Attack confirmed · Spend 1 Luck Point'),
      );
      expect(s.characterState.resourceValues[luckId], 0);
      expect(s.luckyAdvantageArmed, isFalse);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.index, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Lucky spends only when the next D20 Test rolls, then clears the choice',
    (tester) async {
      final c = lucky();
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([2, 18, 5]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      expect(s.luckyAdvantageArmed, isTrue);
      expect(s.characterState.resourceValues[luckId], 2);
      expect(dice.index, 0);
      await helpers.tap(tester, find.text('Perception').first);
      expect(find.textContaining('Advantage: 2, 18'), findsOneWidget);
      expect(s.characterState.resourceValues[luckId], 1);
      expect(s.luckyAdvantageArmed, isFalse);
      await helpers.tap(tester, find.text('Perception').first);
      expect(dice.index, 3);
      expect(s.characterState.resourceValues[luckId], 1);
      expect(
        s.characterState.resourceValues['${originGrantPrefix}inspiration'],
        1,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'arming and cancellation survive portable session reload without spending',
    (tester) async {
      final c = lucky();
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      s = CharacterSession.fromJson(s.toJson());
      expect(s.luckyAdvantageArmed, isTrue);
      await show(tester, c, s, dice, (v) => s = v);
      await menu(tester);
      await helpers.tap(tester, find.text('Close'));
      expect(s.luckyAdvantageArmed, isTrue);
      await menu(tester);
      await helpers.tap(tester, find.text('Cancel pending Lucky'));
      expect(s.luckyAdvantageArmed, isFalse);
      expect(s.characterState.resourceValues[luckId], 2);
      expect(dice.index, 0);
      expect(tester.takeException(), isNull);
    },
  );
  for (final intrinsic in [false, true]) {
    testWidgets(
      'Lucky cancels Disadvantage without stacking existing Advantage intrinsic=$intrinsic',
      (tester) async {
        final c = lucky(
          className: intrinsic ? 'Barbarian' : 'Fighter',
          level: 2,
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            activeConditions: intrinsic ? {ragingCondition} : {},
            conditionTurns: intrinsic ? {ragingCondition: 3} : {},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([8]);
        await show(tester, c, s, dice, (v) => s = v);
        await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
        await helpers.tap(tester, find.text('Disadvantage'));
        await arm(tester);
        await helpers.tap(tester, find.byTooltip('Strength saving throw'));
        expect(dice.index, 1);
        expect(s.characterState.resourceValues[luckId], intrinsic ? 2 : 1);
        expect(s.luckyAdvantageArmed, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('already advantaged tests do not waste a Luck Point', (
    tester,
  ) async {
    final c = lucky();
    var s = sessionFor(c);
    final dice = SequenceDiceRoller([2, 18]);
    await show(tester, c, s, dice, (v) => s = v);
    await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
    await helpers.tap(tester, find.text('Advantage'));
    await arm(tester);
    await helpers.tap(tester, find.text('Perception').first);
    expect(s.characterState.resourceValues[luckId], 2);
    expect(s.luckyAdvantageArmed, isFalse);
    expect(dice.index, 2);
    expect(s.timeline.first.detail, contains('Lucky · no point spent'));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'incoming-attack Lucky cancels safely and spends no Action or Reaction',
    (tester) async {
      final c = lucky();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action, CombatActionCost.reaction},
      );
      final dice = SequenceDiceRoller([]);
      await show(tester, c, s, dice, (v) => s = v);
      await menu(tester);
      await helpers.tap(
        tester,
        find.text('Disadvantage on an attack against me'),
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.resourceValues[luckId], 2);
      await menu(tester);
      await helpers.tap(
        tester,
        find.text('Disadvantage on an attack against me'),
      );
      await helpers.tap(
        tester,
        find.text('Attack confirmed · Spend 1 Luck Point'),
      );
      expect(s.characterState.resourceValues[luckId], 1);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(dice.index, 0);
      expect(s.timeline.first.title, 'Lucky · Attack Disadvantage');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'exhausted or ineligible saved Lucky choices are cleared without refilling points',
    (tester) async {
      final c = lucky();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {luckId: 0}),
        inventory: [],
        archivedInventory: [],
        luckyAdvantageArmed: true,
      );
      final dice = SequenceDiceRoller([5]);
      await show(tester, c, s, dice, (v) => s = v);
      expect(s.luckyAdvantageArmed, isFalse);
      expect(s.characterState.resourceValues[luckId], 0);
      await helpers.tap(tester, find.text('Perception').first);
      expect(dice.index, 1);
      expect(s.characterState.resourceValues[luckId], 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Lucky works on a death save without spending a Reaction', (
    tester,
  ) async {
    final c = lucky();
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(
        c,
      ).copyWith(currentHp: 0, activeConditions: {'Unconscious'}),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([1, 20]);
    await show(tester, c, s, dice, (v) => s = v);
    await arm(tester);
    await helpers.tap(tester, find.byKey(const ValueKey('roll-death-save')));
    expect(s.characterState.currentHp, 1);
    expect(s.characterState.resourceValues[luckId], 1);
    expect(s.usedCombatActions, isEmpty);
    expect(dice.index, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Monk saving-throw reroll preserves Lucky Advantage without a second point',
    (tester) async {
      final c = lucky(className: 'Monk', level: 14);
      var s = sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([2, 3, 4, 18]);
      await show(tester, c, s, dice, (v) => s = v);
      await arm(tester);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      await helpers.tap(
        tester,
        find.text('Spend 1 Focus · Reroll Failed Save'),
      );
      expect(s.characterState.resourceValues[luckId], 1);
      expect(s.characterState.resourceValues[focusResourceId], 13);
      expect(dice.index, 4);
      expect(s.timeline.first.detail, contains('Advantage: 4, 18'));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('rest cancels a pending choice and only Long Rest refills Luck', (
    tester,
  ) async {
    final c = lucky();
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(
        c,
      ).copyWith(resourceValues: {luckId: 1}),
      inventory: [],
      archivedInventory: [],
    );
    final dice = SequenceDiceRoller([]);
    await show(tester, c, s, dice, (v) => s = v);
    await arm(tester);
    await helpers.tap(tester, find.text('Short Rest'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(s.luckyAdvantageArmed, isTrue);
    expect(s.characterState.resourceValues[luckId], 1);
    await helpers.tap(tester, find.text('Short Rest'));
    await helpers.tap(tester, find.text('Take Short Rest'));
    expect(s.luckyAdvantageArmed, isFalse);
    expect(s.characterState.resourceValues[luckId], 1);
    await helpers.tap(tester, find.text('Long Rest'));
    await helpers.tap(tester, find.text('Take Long Rest'));
    expect(s.characterState.resourceValues[luckId], 2);
    expect(dice.index, 0);
    expect(tester.takeException(), isNull);
  });
  test('manual zero proficiency does not create a zero-capacity Luck pool', () {
    final c = withOriginGrants(lucky().copyWith(proficiencyBonus: 0));
    expect(c.resources.any((r) => r.id == luckId), isFalse);
    final old = sessionFor(c).toJson();
    expect(CharacterSession.fromJson(old).luckyAdvantageArmed, isFalse);
  });
}
