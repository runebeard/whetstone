import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'life_domain_spells_test.dart' as clerics;
import 'support/sequence_dice_roller.dart';

const kit = InventoryItem(
  name: 'Healer’s Kit',
  quantity: 1,
  weightPerItem: 3,
  category: ItemCategory.equipment,
);
Character healer({String className = 'Fighter'}) =>
    withOriginGrants(
      origins.baseline(
        origins.makeOrigin(
          species: 'human',
          characterClass: className,
          choices: {
            'size': 'Medium',
            'speciesSkill': 'perception',
            'humanFeat': 'healer',
          },
        ),
      ),
    ).copyWith(
      initialInventory: [kit],
      maxHp: 20,
      currentHp: 5,
      abilityScores: {
        for (final a in Ability.values) a: a == Ability.constitution ? 18 : 10,
      },
    );
CharacterSession sessionFor(Character c, {bool combat = true}) =>
    CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [...c.initialInventory],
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
        key: UniqueKey(),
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

Future<void> start(WidgetTester tester) =>
    helpers.tap(tester, find.text('Healer · Battle Medic'));

void main() {
  testWidgets(
    'an older partial kit can be recorded without spending or restoring inventory',
    (tester) async {
      final c = healer();
      var s = sessionFor(c, combat: false);
      final dice = SequenceDiceRoller([]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Healer').last);
      await helpers.tap(tester, find.text('Set kit uses remaining'));
      await tester.enterText(find.byType(TextField), '3');
      tester.testTextInput.hide();
      await helpers.tap(tester, find.text('Save'));
      expect(s.characterState.healerKitUsesRemaining, 3);
      expect(s.inventory.single.quantity, 1);
      expect(s.characterState.currentHp, 5);
      expect(s.characterState.hitDiceSpent, 0);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.index, 0);
      expect(tester.takeException(), isNull);
    },
  );
  for (final full in [false, true]) {
    testWidgets(
      'self target is unavailable with spent Hit Dice or full HP full=$full',
      (tester) async {
        final c = healer();
        var s = sessionFor(c);
        s = CharacterSession(
          characterState: s.characterState.copyWith(
            currentHp: full ? 20 : 5,
            hitDiceSpent: full ? 0 : 1,
          ),
          inventory: [kit],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([]);
        await show(tester, c, s, dice, (v) => s = v);
        await start(tester);
        expect(find.textContaining('Yourself ·'), findsNothing);
        await helpers.tap(tester, find.text('Cancel'));
        expect(s.characterState.healerKitUsesRemaining, 10);
        expect(s.usedCombatActions, isEmpty);
        expect(dice.index, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Battle Medic can spend an available Action Surge without refilling the normal Action',
    (tester) async {
      final c = healer();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [kit],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        actionSurge: ActionSurgeState.available,
      );
      final dice = SequenceDiceRoller([4]);
      await show(tester, c, s, dice, (v) => s = v);
      await start(tester);
      await helpers.tap(tester, find.text('Yourself · d10 · 1 available'));
      await helpers.tap(tester, find.text('Use kit · Action'));
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.characterState.healerKitUsesRemaining, 9);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Supreme Healing does not maximize non-spell Battle Medic healing',
    (tester) async {
      final c = withBuiltInSpellGrants(
        clerics
            .life(17)
            .copyWith(
              origin: healer().origin,
              maxHp: 80,
              currentHp: 10,
              initialInventory: [kit],
            ),
      );
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([1, 3]);
      await show(tester, c, s, dice, (v) => s = v);
      await start(tester);
      await helpers.tap(tester, find.text('Yourself · d8 · 17 available'));
      await helpers.tap(tester, find.text('Use kit · Action'));
      expect(
        s.timeline.first.title,
        'Battle Medic healing: ${3 + c.proficiencyBonus}',
      );
      expect(dice.index, 2);
      expect(s.characterState.resourceValues[spellSlotId(1)], 4);
      expect(s.characterState.hitDiceSpentBySize, {8: 1});
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'last stabilization use removes an exhausted kit without spending any Hit Dice',
    (tester) async {
      final c = healer().copyWith(clearOrigin: true);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(healerKitUsesRemaining: 1),
        inventory: [kit],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, find.text('Use an Action'));
      await helpers.tap(tester, find.text('Utilize'));
      await helpers.tap(tester, find.text('Healer’s Kit'));
      await helpers.tap(tester, find.text('Use kit · Action'));
      expect(s.inventory, isEmpty);
      expect(s.characterState.hitDiceSpent, 0);
      expect(s.characterState.healerKitUsesRemaining, 10);
      expect(dice.index, 0);
      expect(tester.takeException(), isNull);
    },
  );
  for (final (level, owned, values, healing) in [
    (3, true, [1, 4, 1, 1], 11),
    (3, false, [1, 1], 8),
    (17, true, <int>[], 22),
  ]) {
    testWidgets(
      'Healer spell rerolls are scoped to owned feat and preserve Supreme Healing level=$level owned=$owned',
      (tester) async {
        var c = withBuiltInSpellGrants(
          clerics
              .life(level)
              .copyWith(
                origin: owned ? healer().origin : null,
                clearOrigin: !owned,
                maxHp: 80,
                currentHp: 10,
              ),
        );
        final spell = c.spells.singleWhere((s) => s.name == 'Cure Wounds');
        c = c.copyWith(initiallyPinnedActionKeys: {spell.actionKey});
        var s = sessionFor(c);
        final dice = SequenceDiceRoller(values);
        await show(tester, c, s, dice, (v) => s = v);
        await helpers.tap(tester, find.text('Cure Wounds').first);
        await helpers.tap(tester, find.text('Cast').last);
        await helpers.tap(tester, find.text('Heal yourself'));
        await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
        expect(s.timeline.first.title, 'Cure Wounds healing: $healing');
        expect(s.characterState.currentHp, 10 + healing);
        expect(s.characterState.resourceValues[spellSlotId(1)], 3);
        expect(dice.index, values.length);
        expect(s.characterState.healerKitUsesRemaining, 10);
        expect(s.characterState.hitDiceSpent, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final other in [false, true]) {
    testWidgets(
      'Battle Medic self/other=$other rerolls once and charges supplies without Constitution',
      (tester) async {
        final c = healer();
        var s = sessionFor(c);
        final dice = SequenceDiceRoller([1, other ? 1 : 6]);
        await show(tester, c, s, dice, (v) => s = v);
        await start(tester);
        await helpers.tap(
          tester,
          find.text(
            other ? 'Other creature · d12' : 'Yourself · d10 · 1 available',
          ),
        );
        expect(dice.index, 0);
        await helpers.tap(tester, find.text('Use kit · Action'));
        expect(s.characterState.currentHp, other ? 5 : 13);
        expect(s.characterState.hitDiceSpentBySize, other ? isEmpty : {10: 1});
        expect(s.characterState.healerKitUsesRemaining, 9);
        expect(s.inventory.single.quantity, 1);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(dice.index, 2);
        expect(
          s.timeline.first.title,
          'Battle Medic healing: ${other ? 3 : 8}',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Battle Medic cancellations spend no supplies, dice or actions', (
    tester,
  ) async {
    final c = healer();
    var s = sessionFor(c);
    final dice = SequenceDiceRoller([]);
    await show(tester, c, s, dice, (v) => s = v);
    await start(tester);
    await helpers.tap(tester, find.text('Cancel'));
    await start(tester);
    await helpers.tap(tester, find.text('Yourself · d10 · 1 available'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(s.characterState.healerKitUsesRemaining, 10);
    expect(s.characterState.hitDiceSpent, 0);
    expect(s.characterState.currentHp, 5);
    expect(s.usedCombatActions, isEmpty);
    expect(s.inventory.single.quantity, 1);
    expect(dice.index, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'last kit charge removes exactly one kit and multiclass target spends chosen die size',
    (tester) async {
      final c = healer().copyWith(
        level: 2,
        additionalClassLevels: {'Druid': 1},
        initialInventory: [kit.copyWith(quantity: 2)],
      );
      var s = sessionFor(c);
      s = CharacterSession(
        characterState: s.characterState.copyWith(healerKitUsesRemaining: 1),
        inventory: s.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([4]);
      await show(tester, c, s, dice, (v) => s = v);
      await start(tester);
      await helpers.tap(tester, find.text('Yourself · d8 · 1 available'));
      await helpers.tap(tester, find.text('Use kit · Action'));
      expect(s.characterState.hitDiceSpentBySize, {8: 1});
      expect(s.inventory.single.quantity, 1);
      expect(s.characterState.healerKitUsesRemaining, 10);
      expect(s.characterState.currentHp, 11);
      expect(dice.index, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Fast Hands pays Bonus Action and preserves the normal Action', (
    tester,
  ) async {
    final c = healer(
      className: 'Rogue',
    ).copyWith(level: 3, subclasses: {'Rogue': 'Thief'});
    var s = sessionFor(c);
    final dice = SequenceDiceRoller([4]);
    await show(tester, c, s, dice, (v) => s = v);
    await start(tester);
    await helpers.tap(tester, find.text('Yourself · d8 · 3 available'));
    await helpers.tap(tester, find.text('Use kit · Fast Hands'));
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    expect(s.characterState.healerKitUsesRemaining, 9);
    expect(s.characterState.currentHp, 11);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'ordinary Utilize stabilizes with a kit without the feat and without rolling healing',
    (tester) async {
      final c = healer().copyWith(clearOrigin: true);
      var s = sessionFor(c);
      final dice = SequenceDiceRoller([]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, find.text('Use an Action'));
      await helpers.tap(tester, find.text('Utilize'));
      await helpers.tap(tester, find.text('Healer’s Kit'));
      await helpers.tap(tester, find.text('Use kit · Action'));
      expect(s.timeline.first.title, 'Healer’s Kit · Stabilized target');
      expect(s.characterState.currentHp, 5);
      expect(s.characterState.hitDiceSpent, 0);
      expect(s.characterState.healerKitUsesRemaining, 9);
      expect(dice.index, 0);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('missing kit and incapacitation preserve resources', (
    tester,
  ) async {
    final c = healer().copyWith(initialInventory: []);
    var s = sessionFor(c);
    final dice = SequenceDiceRoller([]);
    await show(tester, c, s, dice, (v) => s = v);
    await start(tester);
    expect(find.text('Add a Healer’s Kit to inventory first.'), findsOneWidget);
    expect(s.usedCombatActions, isEmpty);
    s = CharacterSession(
      characterState: s.characterState.copyWith(
        activeConditions: {'Incapacitated'},
      ),
      inventory: [kit],
      archivedInventory: [],
      isInCombat: true,
    );
    await show(tester, c, s, dice, (v) => s = v);
    await start(tester);
    expect(find.text('You cannot use this kit now.'), findsOneWidget);
    expect(s.characterState.healerKitUsesRemaining, 10);
    expect(s.usedCombatActions, isEmpty);
    expect(dice.index, 0);
    expect(tester.takeException(), isNull);
  });
  test(
    'partial kit charges survive rest, portable export and bounded import',
    () {
      final c = healer();
      final initial = CharacterState.fromCharacter(
        c,
      ).copyWith(healerKitUsesRemaining: 3, hitDiceSpentBySize: {10: 1});
      final rested = RestPlan.forCharacter(
        type: RestType.longRest,
        character: c,
        currentState: initial,
      ).updatedState;
      expect(rested.healerKitUsesRemaining, 3);
      expect(rested.hitDiceSpent, 0);
      final s = CharacterSession(
        characterState: rested,
        inventory: [kit],
        archivedInventory: [],
      );
      final decoded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(decoded.session.characterState.healerKitUsesRemaining, 3);
      expect(
        CharacterState.fromJson({
          ...initial.toJson(),
          'healerKitUsesRemaining': -5,
        }).healerKitUsesRemaining,
        1,
      );
      expect(
        CharacterState.fromJson({
          ...initial.toJson(),
          'healerKitUsesRemaining': 99,
        }).healerKitUsesRemaining,
        10,
      );
      final old = initial.toJson()..remove('healerKitUsesRemaining');
      expect(CharacterState.fromJson(old).healerKitUsesRemaining, 10);
    },
  );
  testWidgets(
    'Battle Medic can be used from the Profile outside combat without an action cost',
    (tester) async {
      final c = healer();
      var s = sessionFor(c, combat: false);
      final dice = SequenceDiceRoller([4]);
      await show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Healer').last);
      await helpers.tap(tester, find.text('Use Battle Medic'));
      await helpers.tap(tester, find.text('Yourself · d10 · 1 available'));
      await helpers.tap(tester, find.text('Use kit'));
      expect(s.characterState.currentHp, 11);
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.healerKitUsesRemaining, 9);
      expect(tester.takeException(), isNull);
    },
  );
}
