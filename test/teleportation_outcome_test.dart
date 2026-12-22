import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/teleportation_outcome.dart';

void main() {
  test('Teleport outcomes cover the full 1d100 table at each familiarity', () {
    final expected = {
      TeleportFamiliarity.permanentCircle: [0, 0, 0, 100],
      TeleportFamiliarity.linkedObject: [0, 0, 0, 100],
      TeleportFamiliarity.veryFamiliar: [5, 8, 11, 76],
      TeleportFamiliarity.seenCasually: [33, 10, 10, 47],
      TeleportFamiliarity.viewedOnce: [43, 10, 20, 27],
      TeleportFamiliarity.falseDestination: [50, 50, 0, 0],
    };
    for (final entry in expected.entries) {
      final counts = List.filled(TeleportOutcome.values.length, 0);
      for (var result = 1; result <= 100; result++) {
        counts[entry.key.outcomeFor(result).index]++;
      }
      expect(counts, entry.value, reason: entry.key.label);
    }
  });
}
