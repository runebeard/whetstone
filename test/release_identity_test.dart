import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/app_info.dart';
import 'package:whetstone/widgets/app_title.dart';

void main() {
  test(
    'Recovery UI matches the isolated debug identity and retains base metadata',
    () async {
      expect(appName, 'Whetstone');
      expect(appDisplayName, 'Whetstone Recovery');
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
      expect(manifest, contains('android:label="Whetstone Alpha"'));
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
      expect(find.text('Whetstone Recovery'), findsOneWidget);
      expect(find.byTooltip('Recovery 0.1.0'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
