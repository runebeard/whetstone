import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/magic_item_spell_casting.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = seedCharacters.first.copyWith(characterClass: 'Druid', level: 8);
  test('woodlands and swarming staves have recovered spell references', () {
    for (final (name, count) in [
      ('staff of the woodlands', 8),
      ('staff of swarming insects', 2),
    ]) {
      final spells = magicItemSpellOptions[name]!;
      expect(spells.length, count);
      for (final option in spells) {
        expect(option.spell.name, option.name);
      }
    }
  });
  testWidgets('woodland staff transforms and returns without a second charge', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere(
      (item) => item.name == 'Staff of the Woodlands',
    );
    final item = source.copyWith(
      equipped: true,
      magicItemDetails: source.magicItemDetails!.copyWith(
        attuned: true,
        applyPassiveBonuses: true,
      ),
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
    await helpers.tap(
      tester,
      find.widgetWithText(FilledButton, 'Transform into tree'),
    );
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Action'),
    );
    expect(s.inventory.single.magicItemDetails!.staffTreeForm, isTrue);
    expect(s.inventory.single.magicItemDetails!.currentCharges, 5);
    expect(s.inventory.single.equipped, isFalse);
    await lucky.show(
      tester,
      c,
      CharacterSession.fromJson(s.toJson()),
      dice,
      (value) => s = value,
    );
    await helpers.tap(tester, find.text('Next Turn'));
    await open();
    expect(find.text('Use charges'), findsNothing);
    await helpers.tap(
      tester,
      find.widgetWithText(FilledButton, 'Return staff to normal'),
    );
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Action'),
    );
    expect(s.inventory.single.magicItemDetails!.staffTreeForm, isFalse);
    expect(s.inventory.single.magicItemDetails!.currentCharges, 5);
  });
  testWidgets(
    'insect cloud lasts ten minutes without concentration and ends in strong wind',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Swarming Insects',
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
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Insect Cloud'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.characterState.conditionTurns[insectStaffCloudCondition], 100);
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.inventory.single.magicItemDetails!.currentCharges, 9);
      await helpers.tap(tester, find.byTooltip('Disperse Insect Cloud'));
      await helpers.tap(tester, find.text('End cloud'));
      expect(
        s.characterState.hasTimedCondition(insectStaffCloudCondition),
        isFalse,
      );
    },
  );
  testWidgets(
    'Ring of Three Wishes tracks three charges and becomes nonmagical after last',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Ring of Three Wishes',
      );
      expect(source.magicItemDetails!.maximumCharges, 3);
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
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(tester, find.text('Wish · 1 charge'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.name, 'Nonmagical Ring');
      expect(s.inventory.single.magicItemDetails, isNull);
      expect(
        s.timeline.any((event) => event.title == 'Wish · Magic item cast'),
        isTrue,
      );
      expect(dice.index, 0);
    },
  );
}
