import 'package:flutter/material.dart';
import 'models/app_settings.dart';

ThemeData whetstoneTheme(AppAppearance appearance) {
  final gothic = appearance == AppAppearance.gothic;
  var scheme = ColorScheme.fromSeed(
    seedColor: gothic ? const Color(0xff9e536a) : Colors.amber,
    brightness: Brightness.dark,
  );
  if (gothic) {
    // Surface/card/FAB colors were sampled from the original Beta 5 UI.
    // Other Material roles are reconstructed from the muted rose seed.
    scheme = scheme.copyWith(
      surface: const Color(0xff141217),
      surfaceContainerLowest: const Color(0xff141217),
      surfaceContainerLow: const Color(0xff1c1920),
      surfaceContainer: const Color(0xff1c1920),
      surfaceContainerHigh: const Color(0xff26212a),
      surfaceContainerHighest: const Color(0xff302933),
      onSurface: const Color(0xffe9e0da),
      primaryContainer: const Color(0xff562638),
      onPrimaryContainer: const Color(0xffffdce4),
    );
  }
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    useMaterial3: true,
  );
}
