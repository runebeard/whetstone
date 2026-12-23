enum MovementMode {
  walking('Walking'),
  flying('Flying'),
  swimming('Swimming'),
  climbing('Climbing'),
  etherealVertical('Ethereal vertical'),
  crawling('Crawling'),
  longJump('Long Jump'),
  highJump('High Jump');

  const MovementMode(this.label);
  final String label;

  bool get isJump => this == longJump || this == highJump;

  int jumpLimit({
    required int strength,
    required int modifier,
    required bool running,
  }) {
    final distance = this == longJump
        ? strength
        : (3 + modifier).clamp(0, TurnMovement.limit);
    return running ? distance : distance ~/ 2;
  }

  int costPerFoot({required bool hasMatchingSpeed, required bool difficult}) =>
      1 +
      (this == crawling ||
              this == etherealVertical ||
              ((this == swimming || this == climbing) && !hasMatchingSpeed)
          ? 1
          : 0) +
      (difficult ? 1 : 0);
}

typedef MovementAllowance = ({int remaining, bool hasMatchingSpeed});

/// Speed corrections, Dash count and movement spent on one combat turn.
class TurnMovement {
  static const limit = 10000;
  static const maximumSpentFeet = limit * (limit + 1);
  final int dashes;
  final int spentFeet;
  final bool spellJumpUsed;
  final bool bootJumpUsed;
  final bool treeStrideUsed;
  final int levitateFeet;
  final Map<String, int> walkingSpeeds;
  const TurnMovement({
    this.dashes = 0,
    this.spentFeet = 0,
    this.spellJumpUsed = false,
    this.bootJumpUsed = false,
    this.treeStrideUsed = false,
    this.levitateFeet = 0,
    this.walkingSpeeds = const {},
  });

  bool get isEmpty =>
      dashes == 0 &&
      spentFeet == 0 &&
      !spellJumpUsed &&
      !bootJumpUsed &&
      !treeStrideUsed &&
      levitateFeet == 0 &&
      walkingSpeeds.isEmpty;

  int allowanceFor(int speed) => speed * (1 + dashes);

  int remainingFor(int speed) {
    final allowance = allowanceFor(speed);
    return (allowance - spentFeet).clamp(0, allowance);
  }

  TurnMovement addDash() => TurnMovement(
    dashes: (dashes + 1).clamp(0, limit),
    spentFeet: spentFeet,
    spellJumpUsed: spellJumpUsed,
    bootJumpUsed: bootJumpUsed,
    treeStrideUsed: treeStrideUsed,
    levitateFeet: levitateFeet,
    walkingSpeeds: walkingSpeeds,
  );

  TurnMovement withSpeed(String actor, int? speed) => TurnMovement.fromJson({
    ...toJson(),
    'walkingSpeeds': {...walkingSpeeds}
      ..remove(actor)
      ..addAll(speed == null ? <String, int>{} : {actor: speed}),
  });

  TurnMovement withSpentFeet(int feet) =>
      TurnMovement.fromJson({...toJson(), 'spentFeet': feet});

  TurnMovement useSpellJump() => spellJumpUsed
      ? this
      : TurnMovement.fromJson({
          ...toJson(),
          'spentFeet': spentFeet + 10,
          'spellJumpUsed': true,
        });

  TurnMovement useBootJump() => bootJumpUsed
      ? this
      : TurnMovement.fromJson({
          ...toJson(),
          'spentFeet': spentFeet + 10,
          'bootJumpUsed': true,
        });

  TurnMovement useTreeStride({required bool spendToExit}) => treeStrideUsed
      ? this
      : TurnMovement.fromJson({
          ...toJson(),
          'spentFeet': spentFeet + (spendToExit ? 10 : 5),
          'treeStrideUsed': true,
        });

  TurnMovement spendLevitateMovement(int feet) => TurnMovement.fromJson({
    ...toJson(),
    'levitateFeet': levitateFeet + feet,
    'spentFeet': spentFeet + feet,
  });

  Map<String, Object?> toJson() => {
    'dashes': dashes,
    if (spentFeet != 0) 'spentFeet': spentFeet,
    if (spellJumpUsed) 'spellJumpUsed': true,
    if (bootJumpUsed) 'bootJumpUsed': true,
    if (treeStrideUsed) 'treeStrideUsed': true,
    if (levitateFeet != 0) 'levitateFeet': levitateFeet,
    if (walkingSpeeds.isNotEmpty) 'walkingSpeeds': walkingSpeeds,
  };

  factory TurnMovement.fromJson(Object? raw) {
    if (raw is! Map ||
        raw['dashes'] is! int ||
        (raw['dashes'] as int) < 0 ||
        (raw['dashes'] as int) > limit) {
      throw const FormatException('Invalid turn movement');
    }
    final spentFeet = raw.containsKey('spentFeet') ? raw['spentFeet'] : 0;
    if (spentFeet is! int || spentFeet < 0 || spentFeet > maximumSpentFeet) {
      throw const FormatException('Invalid movement spent');
    }
    final spellJumpUsed = raw.containsKey('spellJumpUsed')
        ? raw['spellJumpUsed']
        : false;
    if (spellJumpUsed is! bool) {
      throw const FormatException('Invalid Jump spell use');
    }
    final bootJumpUsed = raw['bootJumpUsed'] ?? false;
    if (bootJumpUsed is! bool) {
      throw const FormatException('Invalid boots jump use');
    }
    final treeStrideUsed = raw.containsKey('treeStrideUsed')
        ? raw['treeStrideUsed']
        : false;
    if (treeStrideUsed is! bool) {
      throw const FormatException('Invalid Tree Stride use');
    }
    final levitateFeet = raw.containsKey('levitateFeet')
        ? raw['levitateFeet']
        : 0;
    if (levitateFeet is! int || levitateFeet < 0 || levitateFeet > 20) {
      throw const FormatException('Invalid Levitate movement');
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
      spentFeet: spentFeet,
      spellJumpUsed: spellJumpUsed,
      bootJumpUsed: bootJumpUsed,
      treeStrideUsed: treeStrideUsed,
      levitateFeet: levitateFeet,
      walkingSpeeds: Map.unmodifiable(parsed),
    );
  }
}
