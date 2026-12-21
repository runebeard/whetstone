/// A transformed creature's temporary Hit Point pool.
class PolymorphEffect {
  final String form;
  final int maximum;
  final int remaining;

  const PolymorphEffect({
    required this.form,
    required this.maximum,
    required this.remaining,
  });

  String get label => '$form · Temporary HP $remaining/$maximum';

  PolymorphEffect withRemaining(int hp) => PolymorphEffect(
    form: form,
    maximum: maximum,
    remaining: hp.clamp(0, maximum),
  );

  static PolymorphEffect? fromLabel(String? label) {
    final match = RegExp(
      r'^(.{1,60}) · Temporary HP ([0-9]{1,4})/([1-9][0-9]{0,3})$',
    ).firstMatch(label ?? '');
    if (match == null) return null;
    final remaining = int.parse(match.group(2)!);
    final maximum = int.parse(match.group(3)!);
    return remaining > 0 && remaining <= maximum
        ? PolymorphEffect(
            form: match.group(1)!,
            maximum: maximum,
            remaining: remaining,
          )
        : null;
  }
}
