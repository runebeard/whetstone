import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/app_theme.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/app_settings.dart';
import 'package:whetstone/persistence/app_settings_repository.dart';
import 'package:whetstone/screens/app_settings_screen.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/services/roll_feedback.dart';
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  test(
    'default appearance maps the supplied Soulsmith palette to its roles',
    () {
      final theme = whetstoneTheme(const AppSettings().appearance);
      final scheme = theme.colorScheme;
      expect(theme.scaffoldBackgroundColor, const Color(0xff1b242c));
      expect(theme.cardTheme.color, const Color(0xff25313c));
      expect(scheme.surfaceContainerHigh, const Color(0xff32414f));
      expect(scheme.primary, const Color(0xff2ce6ff));
      expect(theme.navigationBarTheme.indicatorColor, scheme.primary);
      expect(theme.progressIndicatorTheme.color, const Color(0xff15a8c7));
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve({
          WidgetState.pressed,
        }),
        const Color(0xff15a8c7),
      );
      expect(scheme.secondary, const Color(0xffc9a96e));
      expect(theme.textTheme.titleLarge?.color, scheme.secondary);
      expect(scheme.error, const Color(0xffe8833a));
      expect(theme.textTheme.bodyMedium?.color, const Color(0xfff2efe9));
      expect(scheme.onSurfaceVariant, const Color(0xff9aa7b2));
    },
  );
  test(
    'original appearance identifiers decode, unknown values fall back and quiet preferences survive',
    () {
      for (final (file, appearance) in [
        ('original-enabled-settings.json', AppAppearance.classic),
        ('original-gothic-settings.json', AppAppearance.gothic),
      ]) {
        final raw = jsonDecode(
          File('recovery/beta5-reference/$file').readAsStringSync(),
        );
        final settings = AppSettings.fromJson(raw as Map<String, Object?>);
        expect(settings.appearance, appearance);
        final quiet = settings.copyWith(
          rollSoundsEnabled: false,
          rollHapticsEnabled: false,
        );
        final reopened = AppSettings.fromJson(quiet.toJson());
        expect(reopened.appearance, appearance);
        expect(reopened.rollSoundsEnabled, isFalse);
        expect(reopened.rollHapticsEnabled, isFalse);
      }
      expect(
        AppSettings.fromJson({'schemaVersion': 1}).appearance,
        AppAppearance.classic,
      );
      expect(
        AppSettings.fromJson({
          'schemaVersion': 1,
          'appearance': 'future-theme',
        }).appearance,
        AppAppearance.classic,
      );
    },
  );

  test('both appearances keep readable primary text and action labels', () {
    double contrast(Color a, Color b) {
      final l1 = a.computeLuminance(), l2 = b.computeLuminance();
      return ((l1 > l2 ? l1 : l2) + .05) / ((l1 < l2 ? l1 : l2) + .05);
    }

    for (final appearance in AppAppearance.values) {
      final theme = whetstoneTheme(appearance);
      final colors = theme.colorScheme;
      expect(theme.brightness, Brightness.dark);
      expect(
        contrast(colors.onSurface, colors.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(colors.onSurface, colors.surfaceContainerLow),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(colors.onPrimary, colors.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(colors.onPrimaryContainer, colors.primaryContainer),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test(
    'appearance survives real file storage independently of feedback',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'whetstone-appearance-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final repository = FileAppSettingsRepository(
        directory: () async => directory,
      );
      await repository.saveSettings(
        const AppSettings(
          onboardingComplete: true,
          rollSoundsEnabled: false,
          rollHapticsEnabled: false,
          appearance: AppAppearance.gothic,
        ),
      );
      final restored = await FileAppSettingsRepository(
        directory: () async => directory,
      ).loadSettings();
      expect(restored.appearance, AppAppearance.gothic);
      expect(restored.rollSoundsEnabled, isFalse);
      expect(restored.rollHapticsEnabled, isFalse);
    },
  );

  testWidgets(
    'appearance changes live across routes and reloads without losing quiet settings',
    (t) async {
      final repository = InMemoryAppSettingsRepository(
        settings: const AppSettings(
          onboardingComplete: true,
          sampleCharactersEnabled: true,
          rollSoundsEnabled: false,
          rollHapticsEnabled: false,
        ),
      );
      await t.pumpWidget(WhetstoneApp(settingsRepository: repository));
      await t.pumpAndSettle();
      await helpers.tap(t, find.byKey(const ValueKey('app-settings')));
      await helpers.tap(t, find.byKey(const ValueKey('appearance-gothic')));
      expect(find.byType(AppSettingsScreen), findsOneWidget);
      expect(repository.settings.appearance, AppAppearance.gothic);
      expect(
        t
            .widget<MaterialApp>(find.byType(MaterialApp))
            .theme!
            .colorScheme
            .surface,
        whetstoneTheme(AppAppearance.gothic).colorScheme.surface,
      );
      await t.pageBack();
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Eldrin'));
      final context = t.element(find.byType(CharacterOverview));
      expect(
        Theme.of(context).colorScheme.surface,
        whetstoneTheme(AppAppearance.gothic).colorScheme.surface,
      );
      expect(find.text('34 / 42'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await t.pumpWidget(WhetstoneApp(settingsRepository: repository));
      await t.pumpAndSettle();
      expect(
        t
            .widget<MaterialApp>(find.byType(MaterialApp))
            .theme!
            .colorScheme
            .surface,
        whetstoneTheme(AppAppearance.gothic).colorScheme.surface,
      );
      expect(repository.settings.rollSoundsEnabled, isFalse);
      expect(repository.settings.rollHapticsEnabled, isFalse);
      await helpers.tap(t, find.byKey(const ValueKey('app-settings')));
      await helpers.tap(t, find.byKey(const ValueKey('appearance-classic')));
      expect(repository.settings.appearance, AppAppearance.classic);
      expect(
        t
            .widget<MaterialApp>(find.byType(MaterialApp))
            .theme!
            .colorScheme
            .surface,
        whetstoneTheme(AppAppearance.classic).colorScheme.surface,
      );
    },
  );

  testWidgets('failed appearance save keeps the prior selection', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: AppSettingsScreen(
          initialSettings: const AppSettings(),
          onSave: (_) async => throw const FileSystemException('Test failure'),
        ),
      ),
    );
    await helpers.tap(t, find.byKey(const ValueKey('appearance-gothic')));
    expect(
      t
          .widget<ChoiceChip>(find.byKey(const ValueKey('appearance-classic')))
          .selected,
      isTrue,
    );
    expect(find.textContaining('Could not save settings'), findsOneWidget);
  });

  testWidgets(
    'muted or unavailable preview reports its status without changing settings',
    (t) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(RollFeedback.channel, (_) async => false);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(RollFeedback.channel, null),
      );
      await t.pumpWidget(
        MaterialApp(
          home: AppSettingsScreen(
            initialSettings: const AppSettings(),
            onSave: (_) async {},
          ),
        ),
      );
      await helpers.tap(t, find.text('Dice roll'));
      expect(
        find.text('Sound preview is unavailable or muted on this device.'),
        findsOneWidget,
      );
      expect(
        t
            .widget<SwitchListTile>(
              find.byKey(const ValueKey('roll-sounds-setting')),
            )
            .value,
        isTrue,
      );
    },
  );
}
