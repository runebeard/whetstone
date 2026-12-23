import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Staff of Charming tracks separate daily defense and reaction charge',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Charming',
      );
      final staff = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Bard',
        level: 5,
        resources: fullCasterSlots(5),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [staff],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([4]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(staff.name));
      }

      await open();
      await helpers.tap(tester, find.text('Resist Enchantment'));
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Resist Enchantment'),
      );
      expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isTrue);
      expect(s.inventory.single.magicItemDetails!.currentCharges, 10);
      expect(s.usedCombatActions, isEmpty);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await open();
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Resist Enchantment'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Reflect Enchantment'));
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Reflect Enchantment'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 9);
      expect(s.usedCombatActions, {CombatActionCost.reaction});
      await open();
      await helpers.tap(tester, find.text('Record dawn recharge'));
      await helpers.tap(tester, find.text('Record dawn'));
      expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isFalse);
      expect(s.inventory.single.magicItemDetails!.currentCharges, 10);
      expect(dice.index, 1);
    },
  );

  testWidgets(
    'Staff of Charming offers all Command options and casts Comprehend Languages',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Charming',
      );
      final staff = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        resources: fullCasterSlots(5),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [staff],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(staff.name));
        await helpers.tap(tester, find.text('Use charges'));
      }

      await open();
      await helpers.tap(
        tester,
        find.text('Command · 1 charge · Your spell save DC'),
      );
      await helpers.tap(tester, find.text('Halt'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(
        s.timeline.any(
          (event) => event.detail?.contains('Command: Halt') == true,
        ),
        isTrue,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(tester, find.text('Comprehend Languages · 1 charge'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(
        s.characterState.conditionTurns[comprehendLanguagesCondition],
        600,
      );
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.inventory.single.magicItemDetails!.currentCharges, 8);
    },
  );
}
