import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

import 'package:whetstone/content/bag_of_tricks.dart';
import 'package:whetstone/models/inventory_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Every d8 face matches the original equipment tables, including repeat rolls',
    () async {
      final bag = (await loadBeta5EquipmentReference()).singleWhere(
        (i) => i.name == 'Bag of Tricks',
      );
      expect(bag.isTrickBag, isTrue);
      expect(bag.requiresSeparateMagicItem, isTrue);
      expect(trickBagTables, hasLength(3));
      for (final colour in trickBagTables.keys) {
        final source = bag.description!.split('$colour Bag of Tricks').last;
        for (var i = 1; i <= 8; i++) {
          final draw = bag.drawTrick(colour, i);
          final name = trickBagTables[colour]![i - 1];
          expect(source, contains('$i | $name |'));
          expect(draw.trickBagDraws.single, '1 · $name');
        }
        final drawn = bag
            .drawTrick(colour, 2)
            .drawTrick(colour, 2)
            .drawTrick(colour, 2);
        final loaded = InventoryItem.fromJson(drawn.toJson());
        expect(loaded.trickBagDraws, hasLength(3));
        expect(() => loaded.drawTrick(colour, 2), throwsArgumentError);
        expect(loaded.quantity, 1);
        final ready = loaded.restoreTricksAtDawn();
        expect(ready.trickBagDraws, isEmpty);
        expect(ready.trickBagColour, colour);
        expect(
          () => ready.drawTrick(
            trickBagTables.keys.firstWhere((v) => v != colour),
            3,
          ),
          throwsArgumentError,
        );
      }
      expect(bag.trickBagDraws, isEmpty);
      expect(
        () => bag.copyWith(quantity: 2).drawTrick('Tan', 2),
        throwsArgumentError,
      );
    },
  );

  testWidgets(
    'Bag draws wait for confirmation, preserve copies and refresh at dawn',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final bag = catalog.singleWhere((item) => item.name == 'Bag of Tricks');
      final c = seedCharacters.first;
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [bag],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([8]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(bag.name));
      }

      await open();
      await helpers.tap(tester, find.text('Draw from bag'));
      await helpers.tap(tester, find.text('Tan'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Cancel'),
      );
      expect(dice.index, 0);
      expect(s.inventory.single.trickBagColour, isNull);
      await open();
      await helpers.tap(tester, find.text('Draw from bag'));
      await helpers.tap(tester, find.text('Tan'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(dice.index, 1);
      expect(s.usedCombatActions, {CombatActionCost.action});
      final restored = CharacterSession.fromJson(s.toJson());
      expect(restored.inventory.single.trickBagDraws, ['1 · Tiger']);
      expect(restored.inventory.single.trickBagColour, 'Tan');
      expect(restored.usedCombatActions, {CombatActionCost.action});
      expect(s.timeline.any((event) => event.title.contains('Tiger')), isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await open();
      await helpers.tap(tester, find.text('Manage 1 · Tiger'));
      await tester.enterText(find.byType(TextField), 'Guard the doorway');
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Command · Bonus Action'));
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(
        s.timeline.any(
          (entry) => entry.detail?.contains('Guard the doorway') == true,
        ),
        isTrue,
      );
      await open();
      await helpers.tap(tester, find.text('Manage 1 · Tiger'));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Command · Bonus Action'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Confirm 0 HP'));
      expect(s.inventory.single.activeTricks, isEmpty);
      expect(s.inventory.single.trickBagDraws, hasLength(1));
      await open();
      await helpers.tap(tester, find.text('Record dawn recharge'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.inventory.single.trickBagDraws, hasLength(1));
      await open();
      await helpers.tap(tester, find.text('Record dawn recharge'));
      await helpers.tap(tester, find.text('Record dawn'));
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(s.inventory.single.trickBagDraws, isEmpty);
      expect(s.inventory.single.trickBagColour, 'Tan');
    },
  );
}
