enum TeleportOutcome { mishap, similarArea, offTarget, onTarget }

enum TeleportFamiliarity {
  permanentCircle('Permanent circle', 0, 0, 0),
  linkedObject('Linked object', 0, 0, 0),
  veryFamiliar('Very familiar', 5, 13, 24),
  seenCasually('Seen casually', 33, 43, 53),
  viewedOnce('Viewed once or described', 43, 53, 73),
  falseDestination('False destination', 50, 100, 100);

  const TeleportFamiliarity(
    this.label,
    this.mishapMaximum,
    this.similarAreaMaximum,
    this.offTargetMaximum,
  );

  final String label;
  final int mishapMaximum;
  final int similarAreaMaximum;
  final int offTargetMaximum;

  bool get guaranteedArrival => offTargetMaximum == 0;

  TeleportOutcome outcomeFor(int roll) {
    if (roll < 1 || roll > 100) {
      throw RangeError.range(roll, 1, 100, 'roll');
    }
    if (roll <= mishapMaximum) return TeleportOutcome.mishap;
    if (roll <= similarAreaMaximum) return TeleportOutcome.similarArea;
    if (roll <= offTargetMaximum) return TeleportOutcome.offTarget;
    return TeleportOutcome.onTarget;
  }
}
