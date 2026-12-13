import 'inventory_item.dart';

enum CoinDenomination {
  platinum('Platinum Pieces', 'PP', 1000),
  gold('Gold Pieces', 'GP', 100),
  electrum('Electrum Pieces', 'EP', 50),
  silver('Silver Pieces', 'SP', 10),
  copper('Copper Pieces', 'CP', 1);

  const CoinDenomination(this.label, this.abbreviation, this.copperValue);

  static const weight = 0.02;
  final String label;
  final String abbreviation;
  final int copperValue;

  static CoinDenomination? forItem(InventoryItem item) {
    if (item.category != ItemCategory.equipment ||
        item.weightPerItem != weight ||
        item.equipped ||
        item.linkedWeaponId != null ||
        (item.cost?.isNotEmpty ?? false) ||
        (item.description?.isNotEmpty ?? false)) {
      return null;
    }
    final name = item.name.trim().toLowerCase();
    return values.where((coin) => coin.label.toLowerCase() == name).firstOrNull;
  }

  InventoryItem item(int quantity) => InventoryItem(
    name: label,
    quantity: quantity,
    weightPerItem: weight,
    category: ItemCategory.equipment,
  );
}

/// Purse balances use the same coin items as starting equipment and inventory.
class CurrencyPurse {
  final Map<CoinDenomination, BigInt> _counts;

  CurrencyPurse._(this._counts);

  factory CurrencyPurse.fromInventory(Iterable<InventoryItem> inventory) {
    final counts = <CoinDenomination, BigInt>{};
    for (final item in inventory) {
      final coin = CoinDenomination.forItem(item);
      if (coin != null && item.quantity > 0) {
        counts.update(
          coin,
          (previous) => previous + BigInt.from(item.quantity),
          ifAbsent: () => BigInt.from(item.quantity),
        );
      }
    }
    return CurrencyPurse._(counts);
  }

  BigInt count(CoinDenomination coin) => _counts[coin] ?? BigInt.zero;

  BigInt get copperValue => _counts.entries.fold(
    BigInt.zero,
    (sum, entry) => sum + entry.value * BigInt.from(entry.key.copperValue),
  );

  String get goldValue {
    final hundred = BigInt.from(100);
    final value = copperValue;
    return '${value ~/ hundred}.${(value % hundred).toString().padLeft(2, '0')} GP';
  }

  double get weight =>
      _counts.values.fold(BigInt.zero, (sum, count) => sum + count).toDouble() *
      CoinDenomination.weight;

  CurrencyPurse withCount(CoinDenomination coin, int amount) =>
      CurrencyPurse._({..._counts, coin: BigInt.from(amount)});

  CurrencyPurse consolidate() => CurrencyPurse._fromCopperValue(copperValue);

  CurrencyPurse? spendCopper(int cost) {
    if (cost < 0) return null;
    final remaining = copperValue - BigInt.from(cost);
    return remaining.isNegative
        ? null
        : CurrencyPurse._fromCopperValue(remaining);
  }

  factory CurrencyPurse._fromCopperValue(BigInt remaining) {
    final amounts = <CoinDenomination, BigInt>{};
    for (final coin in CoinDenomination.values) {
      final value = BigInt.from(coin.copperValue);
      amounts[coin] = remaining ~/ value;
      remaining %= value;
    }
    return CurrencyPurse._(amounts);
  }

  bool matches(CurrencyPurse other) =>
      CoinDenomination.values.every((coin) => count(coin) == other.count(coin));

  List<InventoryItem>? replaceCoins(Iterable<InventoryItem> inventory) {
    final result = [
      for (final item in inventory)
        if (CoinDenomination.forItem(item) == null) item,
    ];
    for (final coin in CoinDenomination.values) {
      final count = this.count(coin);
      if (count == BigInt.zero) continue;
      final quantity = int.tryParse(count.toString());
      if (quantity == null || quantity < 0) return null;
      result.add(coin.item(quantity));
    }
    return result;
  }
}
