import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = seedCharacters.first.copyWith(characterClass: 'Fighter', level: 1);

  testWidgets(
    'broom flight follows carried load and preserves a sent destination',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Broom of Flying',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
      }

      await open();
      await helpers.tap(tester, find.text('Mount and hover'));
      await helpers.tap(tester, find.text('200 lb. or less · Fly 50 ft.'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(
        find.text('Flying remaining: 50 ft. (50 ft. Speed)'),
        findsOneWidget,
      );
      await open();
      await helpers.tap(tester, find.text('Adjust carried load'));
      await helpers.tap(
        tester,
        find.text('Over 200, up to 400 lb. · Fly 30 ft.'),
      );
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
      expect(
        s.characterState.activeConditions,
        contains(broomHeavyLoadCondition),
      );
      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(TextButton, 'Land or dismount'),
      );
      await helpers.tap(tester, find.text('End flight'));
      expect(
        s.characterState.activeConditions,
        isNot(contains(broomHeavyLoadCondition)),
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(tester, find.widgetWithText(TextButton, 'Send broom'));
      await tester.enterText(find.byType(TextField), 'Old Tower');
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Send broom'),
      );
      expect(
        s.inventory.single.magicItemDetails!.broomDestination,
        'Old Tower',
      );
      expect(s.usedCombatActions, {CombatActionCost.action});
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Recall broom'),
      );
      await helpers.tap(tester, find.text('Record return'));
      expect(s.inventory.single.magicItemDetails!.broomDestination, isNull);
    },
  );

  testWidgets(
    'Ring of Animal Influence casts with a final charge and survives',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Ring of Animal Influence',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(currentCharges: 1),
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
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(
        tester,
        find.textContaining('Speak with Animals · 1 charge'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.quantity, 1);
      expect(s.inventory.single.magicItemDetails!.currentCharges, 0);
      expect(s.characterState.conditionTurns[speakWithAnimalsCondition], 100);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 0);
    },
  );

  testWidgets(
    'Ring of the Ram rolls fixed attack and damage and spends selected charges',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Ring of the Ram',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([12, 3, 4, 5, 6, 8]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Use charges'));
      }

      await open();
      await helpers.tap(tester, find.text('Attack a creature'));
      await helpers.tap(
        tester,
        find.text('2 charges · 4d10 Force · Push 10 ft.'),
      );
      await helpers.tap(tester, find.text('Confirm hit'));
      expect(s.inventory.single.magicItemDetails!.currentCharges, 1);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 5);
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(
        tester,
        find.text('Break an unattended nonmagical object'),
      );
      await helpers.tap(tester, find.text('1 charge · +5 Strength check'));
      expect(s.inventory.single.quantity, 1);
      expect(s.inventory.single.magicItemDetails!.currentCharges, 0);
      expect(s.timeline.first.title, 'Ring of the Ram · Strength check: 13');
      expect(dice.index, 6);
    },
  );
}
