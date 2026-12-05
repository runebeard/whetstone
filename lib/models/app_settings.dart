enum AppAppearance {
  classic(
    'Soulsmith',
    'Deep slate, bright cyan and warm gold from the Soulsmith artwork.',
  ),
  gothic('Gothic', 'Charcoal, muted rose and warm parchment tones.');

  const AppAppearance(this.label, this.description);
  final String label;
  final String description;
}

class AppSettings {
  final bool onboardingComplete;
  final bool sampleCharactersEnabled;
  final bool rollSoundsEnabled;
  final bool rollHapticsEnabled;
  final AppAppearance appearance;

  const AppSettings({
    this.onboardingComplete = false,
    this.sampleCharactersEnabled = false,
    this.rollSoundsEnabled = true,
    this.rollHapticsEnabled = true,
    this.appearance = AppAppearance.classic,
  });

  AppSettings copyWith({
    bool? onboardingComplete,
    bool? sampleCharactersEnabled,
    bool? rollSoundsEnabled,
    bool? rollHapticsEnabled,
    AppAppearance? appearance,
  }) {
    return AppSettings(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      sampleCharactersEnabled:
          sampleCharactersEnabled ?? this.sampleCharactersEnabled,
      rollSoundsEnabled: rollSoundsEnabled ?? this.rollSoundsEnabled,
      rollHapticsEnabled: rollHapticsEnabled ?? this.rollHapticsEnabled,
      appearance: appearance ?? this.appearance,
    );
  }

  Map<String, Object> toJson() {
    return {
      'schemaVersion': 1,
      'onboardingComplete': onboardingComplete,
      'sampleCharactersEnabled': sampleCharactersEnabled,
      'rollSoundsEnabled': rollSoundsEnabled,
      'rollHapticsEnabled': rollHapticsEnabled,
      'appearance': appearance.name,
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
      appearance: AppAppearance.values.firstWhere(
        (a) => a.name == json['appearance'],
        orElse: () => AppAppearance.classic,
      ),
    );
  }
}
