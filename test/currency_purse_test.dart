import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/currency_purse.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;

void main() {
  const goldToken = InventoryItem(
    name: 'Gold Pieces',
    quantity: 2,
    weightPerItem: 1,
    category: ItemCategory.quest,
  );

  test('coin consolidation preserves exact value and other items', () {
    final inventory = [
      goldToken,
      CoinDenomination.gold.item(3),
      CoinDenomination.silver.item(12),
      CoinDenomination.copper.item(9),
    ];
    final purse = CurrencyPurse.fromInventory(inventory);
    final consolidated = purse.consolidate();
    expect(purse.goldValue, '4.29 GP');
    expect(purse.weight, closeTo(.48, .001));
    expect(consolidated.count(CoinDenomination.gold), BigInt.from(4));
    expect(consolidated.count(CoinDenomination.silver), BigInt.two);
    expect(consolidated.copperValue, purse.copperValue);
    expect(consolidated.weight, closeTo(.30, .001));
    expect(consolidated.replaceCoins(inventory), contains(same(goldToken)));
  });

  testWidgets(
    'Purse edits and consolidation preserve the balance across reloads',
    (tester) async {
      final character = seedCharacters.first.copyWith(
        initialInventory: [goldToken, CoinDenomination.gold.item(3)],
      );
      var session = CharacterSession.fromCharacter(character);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('currency-purse-card'));
      expect(find.text('3.00 GP · 0.06 lb of coins'), findsOneWidget);
      await tap(tester, card);
      await tap(tester, find.text('Silver Pieces · 0 SP'));
      await tester.enterText(find.byType(TextField), '12');
      await tap(tester, find.text('Save'));
      expect(find.text('4.20 GP · 0.30 lb of coins'), findsOneWidget);

      await tap(tester, card);
      await tap(tester, find.text('Consolidate coins'));
      await tap(tester, find.text('Cancel'));
      expect(find.text('4.20 GP · 0.30 lb of coins'), findsOneWidget);
      await tap(tester, card);
      await tap(tester, find.text('Consolidate coins'));
      await tap(tester, find.text('Consolidate'));
      expect(find.text('4.20 GP · 0.12 lb of coins'), findsOneWidget);
      final reopened = CharacterSession.fromJson(session.toJson());
      final purse = CurrencyPurse.fromInventory(reopened.inventory);
      expect(purse.count(CoinDenomination.gold), BigInt.from(4));
      expect(purse.count(CoinDenomination.silver), BigInt.two);
      expect(
        reopened.inventory
            .where((item) => item.category == ItemCategory.quest)
            .single
            .quantity,
        2,
      );
      expect(reopened.timeline.first.detail, 'Coins consolidated · 4.20 GP');
    },
  );
}
