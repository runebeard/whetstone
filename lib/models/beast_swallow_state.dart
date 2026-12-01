/// One target slot belonging to one active Wild Shape instance.
class BeastSwallowState {
  final String formName;
  final bool occupied;
  final int turnsUntilAcid;
  final bool acidResolved;

  const BeastSwallowState({
    required this.formName,
    this.occupied = false,
    this.turnsUntilAcid = 0,
    this.acidResolved = false,
  }) : assert(turnsUntilAcid >= 0 && turnsUntilAcid <= 1),
       assert(occupied || (turnsUntilAcid == 0 && !acidResolved)),
       assert(!acidResolved || turnsUntilAcid == 0);

  bool get canResolveAcid => occupied && turnsUntilAcid == 0 && !acidResolved;
  BeastSwallowState advanceTurn({required bool repeats}) => occupied
      ? BeastSwallowState(
          formName: formName,
          occupied: true,
          turnsUntilAcid: turnsUntilAcid > 0 ? turnsUntilAcid - 1 : 0,
          acidResolved: repeats ? false : acidResolved,
        )
      : this;
  BeastSwallowState resolveAcid() => canResolveAcid
      ? BeastSwallowState(
          formName: formName,
          occupied: true,
          turnsUntilAcid: turnsUntilAcid,
          acidResolved: true,
        )
      : this;
  Map<String, Object> toJson() => {
    'formName': formName,
    'occupied': occupied,
    'turnsUntilAcid': turnsUntilAcid,
    'acidResolved': acidResolved,
  };

  factory BeastSwallowState.fromJson(Object? raw) {
    if (raw is! Map<String, Object?> ||
        raw['formName'] is! String ||
        (raw['formName'] as String).isEmpty ||
        (raw['formName'] as String).length > 60 ||
        raw['occupied'] is! bool ||
        raw['turnsUntilAcid'] is! int ||
        raw['acidResolved'] is! bool) {
      throw const FormatException('Invalid saved Swallow tracker.');
    }
    final wait = raw['turnsUntilAcid'] as int;
    final occupied = raw['occupied'] as bool;
    final resolved = raw['acidResolved'] as bool;
    if (wait < 0 ||
        wait > 1 ||
        (wait > 0 && resolved) ||
        (!occupied && (wait != 0 || resolved))) {
      throw const FormatException('Invalid saved Swallow timing.');
    }
    return BeastSwallowState(
      formName: raw['formName'] as String,
      occupied: occupied,
      turnsUntilAcid: wait,
      acidResolved: resolved,
    );
  }
}
