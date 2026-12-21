/// Save counts for a creature affected by Flesh to Stone.
class PetrificationProgress {
  final int failures;
  final int successes;

  const PetrificationProgress({this.failures = 1, this.successes = 0});

  bool get petrified => failures >= 3;
  bool get resisted => successes >= 3;

  String get label =>
      '${petrified ? 'Petrified' : 'Restrained'} · $failures failed / $successes successful saves';

  PetrificationProgress recordSave(bool succeeded) => PetrificationProgress(
    failures: succeeded ? failures : failures + 1,
    successes: succeeded ? successes + 1 : successes,
  );

  static PetrificationProgress? fromLabel(String? label) {
    final match = RegExp(
      r'^(Restrained|Petrified) · ([1-3]) failed / ([0-2]) successful saves$',
    ).firstMatch(label ?? '');
    if (match == null) return null;
    final progress = PetrificationProgress(
      failures: int.parse(match.group(2)!),
      successes: int.parse(match.group(3)!),
    );
    return progress.petrified == (match.group(1) == 'Petrified')
        ? progress
        : null;
  }
}
