import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/magic_item_details.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'quick_create_test.dart' as quick;
import 'support/sequence_dice_roller.dart';

const wand = InventoryItem(
  name: 'Test wand',
  quantity: 1,
  weightPerItem: 1,
  category: ItemCategory.equipment,
  magicItemDetails: MagicItemDetails(
    rarity: 'rare',
    requiresAttunement: true,
    attuned: true,
    maximumCharges: 7,
    currentCharges: 5,
    rechargeTrigger: 'dawn',
    rechargeFormula: '1d6 + 1',
    useActionCost: 'action',
  ),
);

Character thief(int level) => seedCharacters.first.copyWith(
  characterClass: 'Rogue',
  level: level,
  subclasses: {'Rogue': 'Thief'},
);

CharacterSession session(
  Character c,
  List<InventoryItem> items, {
  bool combat = false,
}) => CharacterSession(
  characterState: CharacterState.fromCharacter(c),
  inventory: items,
  archivedInventory: [],
  isInCombat: combat,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'all original equipment and structured magic item metadata load',
    () async {
      final catalog = await loadBeta5EquipmentReference();
      expect(catalog, hasLength(448));
      expect(
        catalog.where((item) => item.magicItemDetails != null),
        hasLength(273),
      );
      final item = catalog.singleWhere(
        (item) => item.name == 'Wand of Fireballs',
      );
      expect(item.magicItemDetails?.maximumCharges, 7);
      expect(item.magicItemDetails?.requiresAttunement, isTrue);
      expect(item.magicItemDetails?.rechargeTrigger, 'dawn');
      expect(InventoryItem.fromJson(item.toJson()).toJson(), item.toJson());
      final mail = catalog.firstWhere((item) => item.name == 'Chain Mail');
      expect(mail.category, ItemCategory.equipment);
    },
  );

  testWidgets('SRD catalog is searchable and the added magic item is saved', (
    tester,
  ) async {
    final c = thief(13);
    var s = session(c, []);
    await tester.runAsync(loadBeta5EquipmentReference);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('inventory-browse-srd')),
    );
    await tester.enterText(find.byType(TextField), 'Wand of Fireballs');
    await tester.pumpAndSettle();
    await helpers.tap(
      tester,
      find.widgetWithText(ListTile, 'Wand of Fireballs'),
    );
    await helpers.tap(tester, find.text('Add to inventory'));
    final item = s.inventory.single;
    expect(item.name, 'Wand of Fireballs');
    expect(item.magicItemDetails?.currentCharges, 7);
    expect(item.magicItemDetails?.attuned, isFalse);
    expect(
      InventoryItem.fromJson(item.toJson()).magicItemDetails?.maximumCharges,
      7,
    );
  });

  for (final (level, expectedRolls, after) in [
    (12, 0, 3),
    (13, 1, 5),
    (14, 1, 3),
  ]) {
    testWidgets(
      'charged property uses Fast Hands and Thief level $level charge rules',
      (tester) async {
        final c = thief(level);
        var s = session(c, [wand], combat: true);
        final dice = SequenceDiceRoller(
          level == 12 ? [] : [level == 13 ? 6 : 5],
        );
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text('Test wand'));
        await helpers.tap(tester, find.text('Use charges'));
        await tester.enterText(find.byType(TextField), '2');
        await helpers.tap(tester, find.text('Save'));
        await helpers.tap(tester, find.text('Fast Hands · Bonus Action'));
        expect(s.inventory.single.magicItemDetails?.currentCharges, after);
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        expect(dice.index, expectedRolls);
        expect(
          s.timeline.any((event) => event.title == 'Test wand activated'),
          isTrue,
        );
        await lucky.show(tester, c, s, dice, (value) => s = value);
        expect(s.inventory.single.magicItemDetails?.currentCharges, after);
      },
    );
  }

  for (final level in [12, 13]) {
    testWidgets('attunement limit uses Rogue class level $level', (
      tester,
    ) async {
      final c = thief(level);
      final items = [
        for (var i = 0; i < 3; i++) wand.copyWith(name: 'Attuned $i'),
        wand.copyWith(
          name: 'Fourth wand',
          magicItemDetails: wand.magicItemDetails!.copyWith(attuned: false),
        ),
      ];
      var s = session(c, items);
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text('Fourth wand').last);
      final button = find.widgetWithText(TextButton, 'Attune');
      expect(tester.widget<TextButton>(button).onPressed != null, level == 13);
      if (level == 13) {
        await helpers.tap(tester, button);
        await helpers.tap(tester, find.text('Confirm'));
        expect(s.inventory.last.magicItemDetails?.attuned, isTrue);
      }
    });
  }

  testWidgets('dawn recharge uses the saved formula and caps at maximum', (
    tester,
  ) async {
    final c = thief(13);
    var s = session(c, [wand]);
    final dice = SequenceDiceRoller([5]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text('Test wand').last);
    await helpers.tap(tester, find.text('Record dawn recharge'));
    await helpers.tap(tester, find.text('Record dawn'));
    expect(s.inventory.single.magicItemDetails?.currentCharges, 7);
    expect(dice.index, 1);
  });
}
