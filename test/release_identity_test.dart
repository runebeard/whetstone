import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/app_info.dart';
import 'package:whetstone/app_theme.dart';
import 'package:whetstone/models/app_settings.dart';
import 'package:whetstone/screens/character_vault.dart';
import 'package:whetstone/widgets/app_title.dart';

void main() {
  testWidgets('Cold launch presents the portrait before a ready Vault', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Ready'))),
    );
    final context = tester.element(find.text('Ready'));
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/brand/soulsmith-splash.jpg'),
        context,
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(home: CharacterVault(showLaunchArtwork: true)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(Image), findsOneWidget);
    expect(find.byKey(const ValueKey('recovery-release-badge')), findsNothing);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('recovery-release-badge')),
      findsOneWidget,
    );
  });

  test('both appearances use Cinzel titles and Montserrat body text', () {
    for (final appearance in AppAppearance.values) {
      final text = whetstoneTheme(appearance).textTheme;
      expect(text.titleLarge?.fontFamily, 'Cinzel');
      expect(text.headlineSmall?.fontFamily, 'Cinzel');
      expect(text.bodyMedium?.fontFamily, 'Montserrat');
      expect(text.labelLarge?.fontFamily, 'Montserrat');
    }
  });

  testWidgets('Vault startup uses the supplied portrait splash', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CharacterVault()));
    final splash = tester.widget<Image>(find.byType(Image));
    expect(
      (splash.image as AssetImage).assetName,
      'assets/brand/soulsmith-splash.jpg',
    );
    expect(splash.fit, BoxFit.contain);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('recovery-release-badge')),
      findsOneWidget,
    );
  });

  test(
    'Recovery UI matches the isolated debug identity and retains base metadata',
    () async {
      expect(appName, 'Soulsmith');
      expect(appDisplayName, 'Soulsmith');
      expect(appBuildLabel, 'Recovery 0.1.0');

      final pubspec = await File('pubspec.yaml').readAsString();
      final androidBuild = await File(
        'android/app/build.gradle.kts',
      ).readAsString();
      final manifest = await File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsString();
      final debugManifest = await File(
        'android/app/src/debug/AndroidManifest.xml',
      ).readAsString();

      expect(pubspec, contains('version: 0.1.0-alpha.1+1'));
      expect(androidBuild, contains('com.runebeard.whetstone'));
      expect(androidBuild, contains('applicationIdSuffix = ".recovery"'));
      expect(debugManifest, contains('android:label="$appDisplayName"'));
      expect(manifest, contains('android:label="Soulsmith"'));
      expect(manifest, isNot(contains('android.permission.INTERNET')));
    },
  );

  testWidgets(
    'Recovery title exposes the build label and fits narrow app bars',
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
          home: Scaffold(
            appBar: AppBar(
              title: const WhetstoneAppTitle(),
              actions: [
                TextButton(onPressed: () {}, child: const Text('Library')),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Soulsmith'), findsOneWidget);
      expect(find.byTooltip('Recovery 0.1.0'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
