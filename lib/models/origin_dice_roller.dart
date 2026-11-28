import 'check_roll.dart';

class OriginDiceRoller extends DiceRoller {
  final DiceRoller base;
  final bool Function() hasHalflingLuck;
  const OriginDiceRoller(this.base, this.hasHalflingLuck);
  @override
  int rollDie(int sides) => base.rollDie(sides);
  @override
  int rollD20() {
    final roll = base.rollD20();
    return roll == 1 && hasHalflingLuck() ? base.rollD20() : roll;
  }
}
