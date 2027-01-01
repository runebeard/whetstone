enum RechargePeriod {
  shortRest('Short rest'),
  longRest('Long rest'),
  manual('Manual');

  final String label;

  const RechargePeriod(this.label);
}

class CharacterResource {
  final String id;
  final String name;
  final int maximum;
  final int initialValue;
  final RechargePeriod rechargePeriod;

  const CharacterResource({
    required this.id,
    required this.name,
    required this.maximum,
    required this.initialValue,
    required this.rechargePeriod,
  }) : assert(maximum > 0),
       assert(initialValue >= 0 && initialValue <= maximum);

  /// A larger pool adds capacity, not a rest. If the old session did not
  /// record a value, its definition's starting value is the best evidence.
  int afterAdvancement(CharacterResource? previous, int? remaining) {
    if (previous == null) return initialValue;
    final spent =
        previous.maximum -
        (remaining ?? previous.initialValue).clamp(0, previous.maximum);
    return (maximum - spent).clamp(0, maximum);
  }
}
