import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/widgets/ac_box.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Climbing potion prompts for the situational Athletics advantage',
    (tester) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {potionClimbingCondition},
          conditionTurns: {potionClimbingCondition: 600},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: false,
      );
      final dice = SequenceDiceRoller([4, 16, 11]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Athletics'));
      await helpers.tap(tester, find.text('Climbing check · Advantage'));
      expect(dice.index, 2);
      expect(s.timeline.first.title, contains('Athletics'));
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Athletics'));
      await helpers.tap(tester, find.text('Other Athletics check'));
      expect(dice.index, 3);
    },
  );

  for (final (name, movement) in [
    (potionFlyingCondition, 'Flying'),
    (potionClimbingCondition, 'Climbing'),
  ]) {
    testWidgets('$name grants a shared, saved alternate Speed', (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere((item) => item.name == name);
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        walkingSpeedOverride: 35,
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
      await helpers.tap(tester, find.text(name));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(s.characterState.conditionTurns[name], 600);
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.inventory.single.quantity, 0);
      final allowance = find.text('$movement remaining: 35 ft. (35 ft. Speed)');
      expect(allowance, findsOneWidget);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      expect(allowance, findsOneWidget);
      await helpers.tap(tester, find.byTooltip('Timed potions'));
      await tester.enterText(find.byType(TextField), '60');
      await helpers.tap(tester, find.text('Save'));
      expect(allowance, findsNothing);
      expect(s.characterState.hasTimedCondition(name), isFalse);
    });
  }

  testWidgets('Speed adds Haste action and AC, then expires without lethargy', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final item = catalog.singleWhere(
      (item) => item.name == potionSpeedCondition,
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
    final base = tester.widget<AcBox>(find.byType(AcBox)).armourClass;
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text(item.name));
    await helpers.tap(tester, find.text('Drink potion'));
    expect(s.characterState.conditionTurns[potionSpeedCondition], 10);
    expect(tester.widget<AcBox>(find.byType(AcBox)).armourClass, base + 2);
    expect(find.text('Walking allowance this turn: 60 ft.'), findsOneWidget);
    await helpers.tap(
      tester,
      find.widgetWithText(OutlinedButton, 'Use Haste action'),
    );
    await helpers.tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Dash'),
      ),
    );
    expect(s.hasteActionSpent, isTrue);
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    expect(find.text('Walking allowance this turn: 120 ft.'), findsOneWidget);
    await helpers.tap(tester, find.byTooltip('Timed potions'));
    await tester.enterText(find.byType(TextField), '1');
    await helpers.tap(tester, find.text('Save'));
    expect(s.characterState.hasTimedCondition(potionSpeedCondition), isFalse);
    expect(s.characterState.hasTimedCondition(hasteLethargyCondition), isFalse);
    expect(tester.widget<AcBox>(find.byType(AcBox)).armourClass, base);
  });

  testWidgets('Invisibility survives reload but ends on the next attack roll', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final item = catalog.singleWhere(
      (item) => item.name == potionInvisibilityCondition,
    );
    const weapon = Weapon(
      id: 'test-sword',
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
    final dice = SequenceDiceRoller([10, 15, 12]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text(item.name));
    await helpers.tap(tester, find.text('Drink potion'));
    final saved = CharacterSession.fromJson(s.toJson());
    expect(
      saved.characterState.hasTimedCondition(potionInvisibilityCondition),
      isTrue,
    );
    await lucky.show(tester, c, saved, dice, (value) => s = value);
    await helpers.tap(tester, find.text('⚡ Init'));
    await helpers.tap(tester, find.text('Record Initiative'));
    expect(s.combatInitiative, 15 + s.characterState.initiativeModifier);
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('attack-attacks-weapon:test-sword')),
    );
    expect(
      s.characterState.hasTimedCondition(potionInvisibilityCondition),
      isFalse,
    );
    expect(dice.index, 3);
  });

  test(
    'utility potions expire during rest and are suppressed by antimagic',
    () {
      final c = seedCharacters.first;
      final state = CharacterState.fromCharacter(c).copyWith(
        activeConditions: utilityPotionConditions,
        conditionTurns: {
          for (final effect in utilityPotionConditions) effect: 1,
        },
      );
      expect(state.hasSelfHasteFor(c), isTrue);
      final suppressed = state.copyWith(
        antimagicFieldConcentration: true,
        concentrationSpellId: 'antimagic',
      );
      expect(suppressed.hasSelfHasteFor(c), isFalse);
      expect(suppressed.hasTimedCondition(potionSpeedCondition), isTrue);
      expect(state.advanceConditionTurn().hasSelfHasteFor(c), isFalse);
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: state,
      );
      expect(
        utilityPotionConditions.any(rested.updatedState.hasTimedCondition),
        isFalse,
      );
    },
  );
}
