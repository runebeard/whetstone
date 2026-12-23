import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Invulnerability halves typed and unspecified damage without stacking',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == potionInvulnerabilityCondition,
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 3,
        maxHp: 60,
        currentHp: 60,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(
        s.characterState.conditionTurns[potionInvulnerabilityCondition],
        10,
      );
      expect(
        s.characterState.damageAfterResistance(11, IncomingDamageType.other),
        5,
      );
      expect(
        s.characterState.damageAfterResistance(
          11,
          IncomingDamageType.force,
          additionalResistance: IncomingDamageType.force,
        ),
        5,
      );
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '11');
      await helpers.tap(
        tester,
        find.byType(DropdownButtonFormField<IncomingDamageType>),
      );
      await helpers.tap(tester, find.text('Force').last);
      await helpers.tap(tester, find.text('🗡 Damage'));
      expect(s.characterState.currentHp, 55);
    },
  );

  testWidgets(
    'Vitality removes Exhaustion and Poisoned then maximizes spent Hit Dice',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == potionVitalityCondition,
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 3,
        maxHp: 60,
        currentHp: 10,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          exhaustionLevel: 3,
          activeConditions: {'Poisoned'},
          conditionTurns: {'Poisoned': 100},
        ),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(s.characterState.exhaustionLevel, 0);
      expect(s.characterState.activeConditions, isNot(contains('Poisoned')));
      expect(s.characterState.conditionTurns[potionVitalityCondition], 14400);
      final reopened = CharacterSession.fromJson(s.toJson());
      final rest = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: reopened.characterState,
      ).spendHitDice(character: c, count: 1, roller: dice);
      expect(
        rest.updatedState.currentHp,
        20 + c.abilityModifierFor(Ability.constitution),
      );
      expect(rest.updatedState.conditionTurns[potionVitalityCondition], 13800);
      expect(dice.index, 0);
    },
  );

  testWidgets(
    'Water Breathing lasts 24 hours and can expire through elapsed time',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == potionWaterBreathingCondition,
      );
      final c = seedCharacters.first;
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: false,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name).last);
      await helpers.tap(tester, find.text('Drink potion'));
      expect(
        s.characterState.conditionTurns[potionWaterBreathingCondition],
        14400,
      );
      await helpers.tap(tester, find.byTooltip('Timed potions'));
      await tester.enterText(find.byType(TextField), '1440');
      await helpers.tap(tester, find.text('Save'));
      expect(
        s.characterState.hasTimedCondition(potionWaterBreathingCondition),
        isFalse,
      );
    },
  );

  for (final (name, duration, rolls, damage) in [
    (potionGrowthCondition, 100, [4, 3], 7),
    (potionDiminutionCondition, 1800, [3, 4, 3], 1),
  ]) {
    testWidgets(
      '$name tracks altered weapon damage and returns dropped items to normal',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final item = catalog.singleWhere((item) => item.name == name);
        const weapon = Weapon(
          id: 'potion-sword',
          name: 'Test sword',
          attackModifier: 4,
          damage: '1d6',
          damageFormula: '1d6',
          damageType: 'slashing',
          usesStrength: true,
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Fighter',
          level: 1,
          weapons: [weapon],
          initiallyPinnedActionKeys: {weapon.actionKey},
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([...rolls, 4]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Drink potion'));
        expect(s.characterState.conditionTurns[name], duration);
        await lucky.show(
          tester,
          c,
          CharacterSession.fromJson(s.toJson()),
          dice,
          (value) => s = value,
        );
        expect(s.characterState.potionSizeWeaponIds, {weapon.id});
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('damage-attacks-weapon:potion-sword')),
        );
        expect(
          s.timeline.any(
            (event) => event.title == 'Test sword Damage: $damage',
          ),
          isTrue,
        );
        await helpers.tap(tester, find.byTooltip('Restore potion weapon size'));
        await helpers.tap(tester, find.text('Test sword').last);
        expect(s.characterState.potionSizeWeaponIds, isEmpty);
      },
    );
  }

  testWidgets(
    'Gaseous potion uses flight without concentration and ends with a Bonus Action',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == potionGaseousCondition,
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        walkingSpeedOverride: 30,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.characterState.hasSelfGaseousFormFor(c), isTrue);
      expect(
        s.characterState.damageAfterResistance(11, IncomingDamageType.slashing),
        5,
      );
      expect(
        find.text('Flying remaining: 10 ft. (10 ft. Speed)'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('End gaseous potion'));
      await helpers.tap(tester, find.text('End form'));
      expect(s.characterState.hasSelfGaseousFormFor(c), isFalse);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(find.text('Walking allowance this turn: 30 ft.'), findsOneWidget);
    },
  );
}
