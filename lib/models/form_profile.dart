/// Descriptive overrides for one active form; never a combat-stat replacement.
class FormProfile {
  final String formName;
  final String displayName;
  final String size;
  final String creatureType;
  final String senses;
  final String languages;
  final String notes;

  const FormProfile({
    required this.formName,
    required this.displayName,
    required this.size,
    required this.creatureType,
    this.senses = '',
    this.languages = 'None',
    this.notes = '',
  });

  static const limits = {
    'formName': 60,
    'displayName': 60,
    'size': 40,
    'creatureType': 60,
    'senses': 1000,
    'languages': 1000,
    'notes': 4000,
  };

  static String? fieldError(String field, String value) {
    final limit = limits[field]!;
    if (value.length > limit) return 'Use at most $limit characters.';
    if (['formName', 'displayName', 'size', 'creatureType'].contains(field) &&
        value.trim().isEmpty) {
      return 'Enter a value.';
    }
    if (field != 'notes' && value.trim() != value) {
      return 'Remove leading or trailing spaces.';
    }
    if (value.runes.any(
      (rune) =>
          (rune < 32 && !(field == 'notes' && [9, 10, 13].contains(rune))) ||
          rune == 127,
    )) {
      return 'Remove unsupported control characters.';
    }
    return null;
  }

  Map<String, Object> toJson() => {
    'formName': formName,
    'displayName': displayName,
    'size': size,
    'creatureType': creatureType,
    'senses': senses,
    'languages': languages,
    'notes': notes,
  };

  bool sameValues(FormProfile other) =>
      toJson().entries.every((e) => other.toJson()[e.key] == e.value);

  factory FormProfile.fromJson(Object? raw) {
    if (raw is! Map<String, Object?> ||
        limits.keys.any(
          (field) =>
              raw[field] is! String ||
              fieldError(field, raw[field] as String) != null,
        )) {
      throw const FormatException('Invalid saved form description.');
    }
    return FormProfile(
      formName: raw['formName'] as String,
      displayName: raw['displayName'] as String,
      size: raw['size'] as String,
      creatureType: raw['creatureType'] as String,
      senses: raw['senses'] as String,
      languages: raw['languages'] as String,
      notes: raw['notes'] as String,
    );
  }
}
