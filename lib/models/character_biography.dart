enum BiographyField {
  age('Age'),
  pronouns('Pronouns'),
  alignment('Alignment'),
  appearance('Appearance', multiline: true),
  backstory('Backstory', multiline: true),
  personalityTraits('Personality traits', multiline: true),
  motivations('Motivations and goals', multiline: true);

  const BiographyField(this.label, {this.multiline = false});
  final String label;
  final bool multiline;
}

class CharacterBiography {
  final Map<BiographyField, String> values;

  const CharacterBiography([this.values = const {}]);

  String valueOf(BiographyField field) => values[field] ?? '';

  Map<String, Object?> toJson() => {
    for (final entry in values.entries)
      if (entry.value.trim().isNotEmpty) entry.key.name: entry.value,
  };

  factory CharacterBiography.fromJson(Map<String, Object?> json) =>
      CharacterBiography({
        for (final field in BiographyField.values)
          if (json[field.name] case final String value
              when value.trim().isNotEmpty)
            field: value,
      });
}
