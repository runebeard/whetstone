import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/app_settings.dart';
import 'package:whetstone/models/roll_notice.dart';
import 'package:whetstone/persistence/app_settings_repository.dart';
import 'package:whetstone/screens/app_settings_screen.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/services/roll_feedback.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_prey_test.dart' as prey;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final audio = <MethodCall>[];
  final haptics = <MethodCall>[];
  setUp(() {
    audio.clear();
    haptics.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(RollFeedback.channel, (call) async {
          audio.add(call);
          return true;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') haptics.add(call);
          return null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(RollFeedback.channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test(
    'original enabled settings and older saves retain expected roll defaults',
    () {
      final original = jsonDecode(
        File(
          'recovery/beta5-reference/original-enabled-settings.json',
        ).readAsStringSync(),
      );
      final settings = AppSettings.fromJson(original as Map<String, Object?>);
      expect(settings.rollSoundsEnabled, isTrue);
      expect(settings.rollHapticsEnabled, isTrue);
      final old = AppSettings.fromJson({'schemaVersion': 1});
      expect(old.rollSoundsEnabled, isTrue);
      expect(old.rollHapticsEnabled, isTrue);
      final quiet = settings.copyWith(
        rollSoundsEnabled: false,
        rollHapticsEnabled: false,
      );
      final restored = AppSettings.fromJson(quiet.toJson());
      expect(restored.rollSoundsEnabled, isFalse);
      expect(restored.rollHapticsEnabled, isFalse);
      expect(restored.onboardingComplete, settings.onboardingComplete);
    },
  );

  test(
    'real settings storage preserves quiet preferences and recovers after a failed write',
    () async {
      final dir = await Directory.systemTemp.createTemp('whetstone-feedback-');
      addTearDown(() => dir.delete(recursive: true));
      var fail = true;
      final repository = FileAppSettingsRepository(
        directory: () async {
          if (fail) throw const FileSystemException('Transient test failure');
          return dir;
        },
      );
      const quiet = AppSettings(
        onboardingComplete: true,
        rollSoundsEnabled: false,
        rollHapticsEnabled: false,
      );
      await expectLater(
        repository.saveSettings(quiet),
        throwsA(isA<FileSystemException>()),
      );
      fail = false;
      await repository.saveSettings(quiet);
      final restored = await FileAppSettingsRepository(
        directory: () async => dir,
      ).loadSettings();
      expect(restored.rollSoundsEnabled, isFalse);
      expect(restored.rollHapticsEnabled, isFalse);
    },
  );

  test(
    'all four recovered effects route to their own sound with independent vibration',
    () async {
      for (final (tone, fixed, sample) in [
        (RollNoticeTone.normal, false, 'dice_roll'),
        (RollNoticeTone.criticalSuccess, false, 'natural_20'),
        (RollNoticeTone.criticalFailure, false, 'natural_1'),
        (RollNoticeTone.damage, true, 'fixed_effect'),
      ]) {
        await RollFeedback.play(
          tone,
          sounds: true,
          haptics: false,
          fixedEffect: fixed,
        );
        expect(audio.last.arguments, sample);
      }
      expect(audio.every((c) => c.method == 'play'), isTrue);
      expect(haptics, isEmpty);
      audio.clear();
      await RollFeedback.play(
        RollNoticeTone.criticalSuccess,
        sounds: false,
        haptics: true,
      );
      expect(audio, isEmpty);
      expect(haptics.single.arguments, 'HapticFeedbackType.heavyImpact');
      haptics.clear();
      await RollFeedback.play(
        RollNoticeTone.damage,
        sounds: false,
        haptics: false,
      );
      expect(haptics, isEmpty);
    },
  );

  test(
    'unsupported audio never prevents vibration or a completed roll',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            RollFeedback.channel,
            (_) async => throw PlatformException(code: 'audio-unavailable'),
          );
      expect(await RollFeedback.sound(RollSound.diceRoll), isFalse);
      await RollFeedback.play(
        RollNoticeTone.normal,
        sounds: true,
        haptics: true,
      );
      expect(haptics.single.arguments, 'HapticFeedbackType.selectionClick');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(RollFeedback.channel, null);
      expect(await RollFeedback.sound(RollSound.diceRoll), isFalse);
    },
  );

  testWidgets(
    'Vault Settings persists toggles and forwards quiet preferences to play',
    (t) async {
      final settings = InMemoryAppSettingsRepository(
        settings: const AppSettings(
          onboardingComplete: true,
          sampleCharactersEnabled: true,
        ),
      );
      await t.pumpWidget(WhetstoneApp(settingsRepository: settings));
      await t.pumpAndSettle();
      await helpers.tap(t, find.byKey(const ValueKey('app-settings')));
      await helpers.tap(t, find.byKey(const ValueKey('roll-sounds-setting')));
      await helpers.tap(t, find.byKey(const ValueKey('roll-haptics-setting')));
      expect(settings.settings.rollSoundsEnabled, isFalse);
      expect(settings.settings.rollHapticsEnabled, isFalse);
      await t.pageBack();
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Eldrin'));
      final view = t.widget<CharacterOverview>(find.byType(CharacterOverview));
      expect(view.rollSoundsEnabled, isFalse);
      expect(view.rollHapticsEnabled, isFalse);
    },
  );

  testWidgets(
    'save failure leaves the current setting intact and allows retry',
    (t) async {
      var fail = true;
      await t.pumpWidget(
        MaterialApp(
          home: AppSettingsScreen(
            initialSettings: const AppSettings(),
            onSave: (_) async {
              if (fail) throw StateError('Transient failure');
            },
          ),
        ),
      );
      final toggle = find.byKey(const ValueKey('roll-sounds-setting'));
      await helpers.tap(t, toggle);
      expect(t.widget<SwitchListTile>(toggle).value, isTrue);
      expect(find.textContaining('Could not save settings'), findsOneWidget);
      fail = false;
      await helpers.tap(t, toggle);
      expect(t.widget<SwitchListTile>(toggle).value, isFalse);
    },
  );

  testWidgets(
    'real attack rolls retain their totals when feedback is disabled or enabled',
    (t) async {
      final c = prey.hunter();
      for (final enabled in [false, true]) {
        audio.clear();
        haptics.clear();
        var s = lucky.sessionFor(c, combat: true);
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: c,
              initialSession: s,
              onSessionChanged: (v) => s = v,
              onCharacterChanged: (_) {},
              diceRoller: SequenceDiceRoller([20]),
              rollSoundsEnabled: enabled,
              rollHapticsEnabled: enabled,
            ),
          ),
        );
        await t.pumpAndSettle();
        await helpers.tap(
          t,
          find.byKey(ValueKey('attack-attacks-${prey.blade.actionKey}')),
        );
        expect(
          t.widget<Text>(find.byKey(const ValueKey('latest-roll-total'))).data,
          '24',
        );
        expect(s.characterState.currentHp, c.currentHp);
        if (enabled) {
          expect(audio.single.arguments, 'natural_20');
          expect(haptics.single.arguments, 'HapticFeedbackType.heavyImpact');
        } else {
          expect(audio, isEmpty);
          expect(haptics, isEmpty);
        }
      }
    },
  );

  testWidgets(
    'Settings previews and toggles fit narrow screens with larger text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: AppSettingsScreen(
            initialSettings: const AppSettings(),
            onSave: (_) async {},
          ),
        ),
      );
      await t.scrollUntilVisible(
        find.text('Natural 20'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await helpers.tap(t, find.text('Natural 20'));
      expect(audio.single.arguments, 'natural_20');
      expect(t.takeException(), isNull);
    },
  );
}
