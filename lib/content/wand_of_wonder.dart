import '../models/check_roll.dart';

enum WandOfWonderOutcome {
  randomSpell(20, 'Random spell', 10),
  stunned(25, 'Stunned until your next turn'),
  gustOfWind(30, 'Gust of Wind'),
  psychicDamage(35, 'Psychic damage to the wielder', 6),
  rain(40, 'Heavy rain'),
  butterflies(45, 'Obscuring butterflies'),
  lightningBolt(50, 'Lightning Bolt'),
  enlarge(55, 'Enlarge the nearest creature'),
  creature(60, 'Uncontrolled summoned creature', 4),
  grass(64, 'Grass grows'),
  etherealObject(68, 'Object displaced to the Ethereal Plane'),
  shrink(72, 'The wielder shrinks'),
  leaves(77, 'Leaves appear on a creature'),
  blindingLight(82, 'Blinding light'),
  invisibility(87, 'Invisibility on the wielder'),
  gems(92, 'Gem barrage', 4),
  polymorph(97, 'Random Polymorph', 4),
  petrification(100, 'Petrification save');

  const WandOfWonderOutcome(this.upperRoll, this.label, [this.secondarySides]);
  final int upperRoll;
  final String label;
  final int? secondarySides;

  static WandOfWonderOutcome forRoll(int roll) {
    RangeError.checkValueInInterval(roll, 1, 100, 'roll');
    return values.firstWhere((outcome) => roll <= outcome.upperRoll);
  }
}

class WandOfWonderResult {
  final int roll;
  final WandOfWonderOutcome outcome;
  final int? secondary;

  const WandOfWonderResult(this.roll, this.outcome, this.secondary);

  factory WandOfWonderResult.generate(DiceRoller roller) {
    final roll = roller.rollDie(100);
    final outcome = WandOfWonderOutcome.forRoll(roll);
    final sides = outcome.secondarySides;
    return WandOfWonderResult(
      roll,
      outcome,
      sides == null ? null : roller.rollDie(sides),
    );
  }

  String? get spell => switch (outcome) {
    WandOfWonderOutcome.randomSpell => switch (secondary!) {
      <= 2 => 'Darkness',
      <= 4 => 'Faerie Fire',
      <= 6 => 'Fireball',
      <= 8 => 'Slow',
      _ => 'Stinking Cloud',
    },
    WandOfWonderOutcome.gustOfWind => 'Gust of Wind',
    WandOfWonderOutcome.lightningBolt => 'Lightning Bolt',
    WandOfWonderOutcome.enlarge => 'Enlarge/Reduce',
    WandOfWonderOutcome.invisibility => 'Invisibility',
    WandOfWonderOutcome.polymorph => 'Polymorph',
    _ => null,
  };

  String? get creature => outcome == WandOfWonderOutcome.creature
      ? switch (secondary!) {
          1 => 'Rhinoceros',
          2 => 'Elephant',
          _ => 'Rat',
        }
      : null;

  String? get polymorphForm => outcome == WandOfWonderOutcome.polymorph
      ? switch (secondary!) {
          1 => 'Black Bear',
          2 => 'Giant Wasp',
          _ => 'Rat',
        }
      : null;
}
