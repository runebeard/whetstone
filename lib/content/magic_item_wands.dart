import '../models/check_roll.dart';

/// Charge costs and fixed save DCs for the recovered SRD damage wands.
enum MagicItemDamageWand {
  fireballs('wand of fireballs', 'Fireball', 3, 8, 6, 'Fire'),
  lightningBolts(
    'wand of lightning bolts',
    'Lightning Bolt',
    3,
    8,
    6,
    'Lightning',
  ),
  magicMissiles('wand of magic missiles', 'Magic Missile', 1, 3, 4, 'Force');

  const MagicItemDamageWand(
    this.itemName,
    this.spellName,
    this.baseLevel,
    this.baseDice,
    this.dieSides,
    this.damageType,
  );

  final String itemName;
  final String spellName;
  final int baseLevel;
  final int baseDice;
  final int dieSides;
  final String damageType;

  bool get hasSavingThrow => this != magicMissiles;
  int levelForCharges(int charges) => baseLevel + charges - 1;

  DiceExpression damageForCharges(int charges) {
    final count = baseDice + charges - 1;
    return DiceExpression(
      diceCount: count,
      dieSides: dieSides,
      modifier: hasSavingThrow ? 0 : count,
    );
  }

  static MagicItemDamageWand? forName(String name) => values
      .where((wand) => wand.itemName == name.trim().toLowerCase())
      .firstOrNull;
}
