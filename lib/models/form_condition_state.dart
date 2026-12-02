/// Conditions recorded on one Wild Shape card, separate from the character.
class FormConditionState {
  final String formName;
  final Set<String> conditions;
  FormConditionState({
    required this.formName,
    Iterable<String> conditions = const [],
  }) : conditions = Set.unmodifiable(conditions);

  Map<String, Object> toJson() => {
    'formName': formName,
    'conditions': conditions.toList()..sort(),
  };

  factory FormConditionState.fromJson(Object? raw) {
    bool validName(Object? value) =>
        value is String &&
        value.isNotEmpty &&
        value.length <= 80 &&
        value.trim() == value &&
        !value.runes.any((rune) => rune < 32 || rune == 127);
    if (raw is! Map<String, Object?> ||
        !validName(raw['formName']) ||
        (raw['formName'] as String).length > 60 ||
        raw['conditions'] is! List ||
        (raw['conditions'] as List).length > 64 ||
        !(raw['conditions'] as List).every(validName)) {
      throw const FormatException('Invalid saved form conditions.');
    }
    return FormConditionState(
      formName: raw['formName'] as String,
      conditions: (raw['conditions'] as List).cast<String>(),
    );
  }
}
