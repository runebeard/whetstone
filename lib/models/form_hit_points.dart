/// Manual HP on one Wild Shape card; never the character's damage pool.
class FormHitPoints {
  static const limit = 1000000;
  final String formName;
  final int maximum;
  final int current;
  const FormHitPoints({
    required this.formName,
    required this.maximum,
    required this.current,
  }) : assert(maximum > 0 && maximum <= limit),
       assert(current >= 0 && current <= maximum);

  FormHitPoints adjust(int amount) => FormHitPoints(
    formName: formName,
    maximum: maximum,
    current: (current + amount).clamp(0, maximum),
  );

  FormHitPoints resize(int newMaximum) {
    if (newMaximum < 1 || newMaximum > limit) {
      throw ArgumentError.value(newMaximum, 'newMaximum');
    }
    if (newMaximum == maximum) return this;
    return FormHitPoints(
      formName: formName,
      maximum: newMaximum,
      current: (current + newMaximum - maximum).clamp(0, newMaximum),
    );
  }

  Map<String, Object> toJson() => {
    'formName': formName,
    'maximum': maximum,
    'current': current,
  };

  factory FormHitPoints.fromJson(Object? raw) {
    if (raw is! Map<String, Object?> ||
        raw['formName'] is! String ||
        (raw['formName'] as String).trim().isEmpty ||
        (raw['formName'] as String).length > 60 ||
        raw['maximum'] is! int ||
        raw['current'] is! int) {
      throw const FormatException('Invalid saved form HP.');
    }
    final maximum = raw['maximum'] as int;
    final current = raw['current'] as int;
    if (maximum <= 0 || maximum > limit || current < 0 || current > maximum) {
      throw const FormatException('Invalid saved form HP range.');
    }
    return FormHitPoints(
      formName: raw['formName'] as String,
      maximum: maximum,
      current: current,
    );
  }
}
