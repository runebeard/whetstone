import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../services/roll_feedback.dart';

class AppSettingsScreen extends StatefulWidget {
  final AppSettings initialSettings;
  final Future<void> Function(AppSettings) onSave;
  const AppSettingsScreen({
    super.key,
    required this.initialSettings,
    required this.onSave,
  });
  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  late AppSettings settings = widget.initialSettings;
  bool saving = false;
  Future<void> save(AppSettings updated) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.onSave(updated);
      if (mounted) setState(() => settings = updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save settings. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> preview(RollSound sound) async {
    final played = await RollFeedback.sound(sound);
    if (mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            played
                ? 'Playing sound preview.'
                : 'Sound preview is unavailable or muted on this device.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Roll feedback', style: Theme.of(context).textTheme.titleLarge),
          SwitchListTile(
            key: const ValueKey('roll-sounds-setting'),
            title: const Text('Roll sounds'),
            subtitle: const Text(
              'Play sounds for rolls on Android. Respects silent mode.',
            ),
            value: settings.rollSoundsEnabled,
            onChanged: saving
                ? null
                : (v) => save(settings.copyWith(rollSoundsEnabled: v)),
          ),
          SwitchListTile(
            key: const ValueKey('roll-haptics-setting'),
            title: const Text('Roll vibration'),
            subtitle: const Text(
              'Vibrate for rolls when supported by your device.',
            ),
            value: settings.rollHapticsEnabled,
            onChanged: saving
                ? null
                : (v) => save(settings.copyWith(rollHapticsEnabled: v)),
          ),
          if (saving) const LinearProgressIndicator(),
          const SizedBox(height: 16),
          Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final appearance in AppAppearance.values)
                ChoiceChip(
                  key: ValueKey('appearance-${appearance.name}'),
                  label: Text(appearance.label),
                  selected: settings.appearance == appearance,
                  onSelected: saving
                      ? null
                      : (selected) {
                          if (selected) {
                            save(settings.copyWith(appearance: appearance));
                          }
                        },
                ),
            ],
          ),
          Text(settings.appearance.description),
          const SizedBox(height: 16),
          const Text('Preview sounds'),
          for (final (sound, label) in [
            (RollSound.diceRoll, 'Dice roll'),
            (RollSound.naturalTwenty, 'Natural 20'),
            (RollSound.naturalOne, 'Natural 1'),
            (RollSound.fixedEffect, 'Fixed effect'),
          ])
            ListTile(
              title: Text(label),
              trailing: const Icon(Icons.volume_up),
              enabled: settings.rollSoundsEnabled && !saving,
              onTap: settings.rollSoundsEnabled && !saving
                  ? () => preview(sound)
                  : null,
            ),
        ],
      ),
    ),
  );
}
