class AppSettings {
  final bool onboardingComplete;
  final bool sampleCharactersEnabled;
  final bool rollSoundsEnabled;
  final bool rollHapticsEnabled;

  const AppSettings({
    this.onboardingComplete = false,
    this.sampleCharactersEnabled = false,
    this.rollSoundsEnabled = true,
    this.rollHapticsEnabled = true,
  });

  AppSettings copyWith({
    bool? onboardingComplete,
    bool? sampleCharactersEnabled,
    bool? rollSoundsEnabled,
    bool? rollHapticsEnabled,
  }) {
    return AppSettings(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      sampleCharactersEnabled:
          sampleCharactersEnabled ?? this.sampleCharactersEnabled,
      rollSoundsEnabled: rollSoundsEnabled ?? this.rollSoundsEnabled,
      rollHapticsEnabled: rollHapticsEnabled ?? this.rollHapticsEnabled,
    );
  }

  Map<String, Object> toJson() {
    return {
      'schemaVersion': 1,
      'onboardingComplete': onboardingComplete,
      'sampleCharactersEnabled': sampleCharactersEnabled,
      'rollSoundsEnabled': rollSoundsEnabled,
      'rollHapticsEnabled': rollHapticsEnabled,
    };
  }

  factory AppSettings.fromJson(Map<String, Object?> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported app settings version.');
    }
    return AppSettings(
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      sampleCharactersEnabled:
          json['sampleCharactersEnabled'] as bool? ?? false,
      rollSoundsEnabled: json['rollSoundsEnabled'] as bool? ?? true,
      rollHapticsEnabled: json['rollHapticsEnabled'] as bool? ?? true,
    );
  }
}
