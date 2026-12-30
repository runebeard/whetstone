import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Ring of Invisibility persists through a damage roll and ends on removal',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Ring of Invisibility',
      );
      final ring = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      const weapon = Weapon(
        id: 'ring-test',
        name: 'Test weapon',
        attackModifier: 2,
        damage: '1d6',
        damageFormula: '1d6',
        damageType: 'slashing',
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        weapons: [weapon],
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [ring],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(ring.name));
      }

      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Become Invisible'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(
        s.characterState.activeConditions,
        contains(ringInvisibilityCondition),
      );
      expect(s.usedCombatActions, {CombatActionCost.action});
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('damage-attacks-weapon:ring-test')),
      );
      expect(
        s.characterState.activeConditions,
        contains(ringInvisibilityCondition),
      );
      await open();
      await helpers.tap(tester, find.widgetWithText(TextButton, 'Remove item'));
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Remove item'),
      );
      expect(
        s.characterState.activeConditions,
        isNot(contains(ringInvisibilityCondition)),
      );
      expect(s.inventory.single.equipped, isFalse);
    },
  );

  testWidgets('Boots of Speed preserve unused time and recharge on Long Rest', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere((item) => item.name == 'Boots of Speed');
    final boots = source.copyWith(
      magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
    );
    final c = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 1,
      walkingSpeedOverride: 30,
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [boots],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    Future<void> click(String label) async {
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(boots.name));
      await helpers.tap(tester, find.widgetWithText(FilledButton, label));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Bonus Action'),
      );
    }

    await click('Activate Boots of Speed');
    expect(s.characterState.conditionTurns[bootsSpeedCondition], 100);
    expect(find.text('Walking allowance this turn: 60 ft.'), findsOneWidget);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(s.characterState.bootsSpeedRemaining, 99);
    await click('End Boots of Speed');
    expect(s.characterState.bootsSpeedRemaining, 99);
    expect(find.text('Walking allowance this turn: 30 ft.'), findsOneWidget);
    await lucky.show(
      tester,
      c,
      CharacterSession.fromJson(s.toJson()),
      dice,
      (value) => s = value,
    );
    await helpers.tap(tester, find.text('Next Turn'));
    await click('Activate Boots of Speed');
    expect(s.characterState.conditionTurns[bootsSpeedCondition], 99);
    await helpers.tap(tester, find.byTooltip('Boots of Speed · Elapsed time'));
    await tester.enterText(find.byType(TextField), '10');
    await helpers.tap(tester, find.text('Save'));
    expect(s.characterState.bootsSpeedRemaining, 0);
    final rest = RestPlan.forCharacter(
      type: RestType.longRest,
      character: c,
      currentState: s.characterState,
    );
    expect(rest.updatedState.bootsSpeedRemaining, 100);
  });

  testWidgets(
    'Winged Boots spend one charge for an hour of flight and cease on removal',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere((item) => item.name == 'Winged Boots');
      final boots = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: 1,
        ),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [boots],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(boots.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 0);
      expect(s.characterState.conditionTurns[wingedBootsCondition], 600);
      expect(
        find.text('Flying remaining: 30 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(boots.name));
      await helpers.tap(tester, find.widgetWithText(TextButton, 'Remove item'));
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Remove item'),
      );
      expect(s.characterState.hasTimedCondition(wingedBootsCondition), isFalse);
      expect(
        find.text('Flying remaining: 30 ft. (30 ft. Speed)'),
        findsNothing,
      );
    },
  );
  testWidgets(
    'Gem of Seeing spend one charge for ten minutes of Truesight and cease on removal',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Gem of Seeing',
      );
      final gem = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: 1,
        ),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [gem],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(gem.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 0);
      expect(s.characterState.conditionTurns[gemSeeingCondition], 100);
      expect(find.byTooltip('Gem of Seeing · Elapsed time'), findsOneWidget);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(gem.name));
      await helpers.tap(tester, find.widgetWithText(TextButton, 'Remove item'));
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Remove item'),
      );
      expect(s.characterState.hasTimedCondition(gemSeeingCondition), isFalse);
      expect(find.byTooltip('Gem of Seeing · Elapsed time'), findsNothing);
    },
  );
}
