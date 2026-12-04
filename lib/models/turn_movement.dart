/// Manually confirmed walking Speeds and Dash count for one combat turn.
class TurnMovement {
  static const limit = 10000;
  final int dashes;
  final Map<String, int> walkingSpeeds;
  const TurnMovement({this.dashes = 0, this.walkingSpeeds = const {}});

  bool get isEmpty => dashes == 0 && walkingSpeeds.isEmpty;

  TurnMovement addDash() => TurnMovement(
    dashes: (dashes + 1).clamp(0, limit),
    walkingSpeeds: walkingSpeeds,
  );

  TurnMovement withSpeed(String actor, int? speed) => TurnMovement.fromJson({
    'dashes': dashes,
    'walkingSpeeds': {...walkingSpeeds}
      ..remove(actor)
      ..addAll(speed == null ? <String, int>{} : {actor: speed}),
  });

  Map<String, Object?> toJson() => {
    'dashes': dashes,
    if (walkingSpeeds.isNotEmpty) 'walkingSpeeds': walkingSpeeds,
  };

  factory TurnMovement.fromJson(Object? raw) {
    if (raw is! Map ||
        raw['dashes'] is! int ||
        (raw['dashes'] as int) < 0 ||
        (raw['dashes'] as int) > limit) {
      throw const FormatException('Invalid turn movement');
    }
    final speeds = raw.containsKey('walkingSpeeds')
        ? raw['walkingSpeeds']
        : const {};
    if (speeds is! Map || speeds.length > 256) {
      throw const FormatException('Invalid walking Speeds');
    }
    final parsed = <String, int>{};
    for (final entry in speeds.entries) {
      final actor = entry.key;
      final value = entry.value;
      if (actor is! String ||
          !(actor == 'owner' ||
              actor.startsWith('form:') &&
                  actor.length > 5 &&
                  actor.length <= 205 &&
                  actor.substring(5).trim() == actor.substring(5) &&
                  !actor.contains(RegExp(r'[\x00-\x1f]'))) ||
          value is! int ||
          value < 0 ||
          value > limit) {
        throw const FormatException('Invalid walking Speed');
      }
      parsed[actor] = value;
    }
    return TurnMovement(
      dashes: raw['dashes'] as int,
      walkingSpeeds: Map.unmodifiable(parsed),
    );
  }
}
