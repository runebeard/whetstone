import 'package:flutter/material.dart';
import 'models/app_settings.dart';

const soulsmithBackground = Color(0xff1b242c);
const _anvilIron = Color(0xff25313c);
const _temperedSteel = Color(0xff32414f);
const _soulfireCyan = Color(0xff2ce6ff);
const _etherealTeal = Color(0xff15a8c7);
const _forgedGold = Color(0xffc9a96e);
const _emberOrange = Color(0xffe8833a);
const _parchmentWhite = Color(0xfff2efe9);
const _ashGrey = Color(0xff9aa7b2);

ThemeData whetstoneTheme(AppAppearance appearance) {
  final gothic = appearance == AppAppearance.gothic;
  var scheme = ColorScheme.fromSeed(
    seedColor: gothic ? const Color(0xff9e536a) : _soulfireCyan,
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
  } else {
    scheme = scheme.copyWith(
      surface: soulsmithBackground,
      surfaceContainerLowest: soulsmithBackground,
      surfaceContainerLow: _anvilIron,
      surfaceContainer: _anvilIron,
      surfaceContainerHigh: _temperedSteel,
      surfaceContainerHighest: _temperedSteel,
      onSurface: _parchmentWhite,
      onSurfaceVariant: _ashGrey,
      outline: _ashGrey,
      outlineVariant: _temperedSteel,
      primary: _soulfireCyan,
      onPrimary: soulsmithBackground,
      primaryContainer: _temperedSteel,
      onPrimaryContainer: _soulfireCyan,
      secondary: _forgedGold,
      onSecondary: soulsmithBackground,
      secondaryContainer: _temperedSteel,
      onSecondaryContainer: _forgedGold,
      tertiary: _emberOrange,
      onTertiary: soulsmithBackground,
      tertiaryContainer: _temperedSteel,
      onTertiaryContainer: _parchmentWhite,
      error: _emberOrange,
      onError: soulsmithBackground,
      errorContainer: _anvilIron,
      onErrorContainer: _parchmentWhite,
    );
  }
  final theme = ThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Montserrat',
  );
  final text = gothic
      ? theme.textTheme
      : theme.textTheme.apply(
          bodyColor: _parchmentWhite,
          displayColor: _parchmentWhite,
        );
  TextStyle? heading(TextStyle? style) =>
      style?.copyWith(fontFamily: 'Cinzel', color: gothic ? null : _forgedGold);
  return theme.copyWith(
    textTheme: text.copyWith(
      displayLarge: heading(text.displayLarge),
      displayMedium: heading(text.displayMedium),
      displaySmall: heading(text.displaySmall),
      headlineLarge: heading(text.headlineLarge),
      headlineMedium: heading(text.headlineMedium),
      headlineSmall: heading(text.headlineSmall),
      titleLarge: heading(text.titleLarge),
      titleMedium: heading(text.titleMedium),
      titleSmall: heading(text.titleSmall),
    ),
    scaffoldBackgroundColor: gothic ? null : soulsmithBackground,
    appBarTheme: gothic
        ? null
        : AppBarTheme(
            backgroundColor: soulsmithBackground,
            titleTextStyle: heading(text.titleLarge),
          ),
    cardTheme: gothic ? null : const CardThemeData(color: _anvilIron),
    dialogTheme: gothic
        ? null
        : const DialogThemeData(backgroundColor: _anvilIron),
    bottomSheetTheme: gothic
        ? null
        : const BottomSheetThemeData(
            backgroundColor: _anvilIron,
            modalBackgroundColor: _anvilIron,
          ),
    dividerTheme: gothic ? null : const DividerThemeData(color: _temperedSteel),
    inputDecorationTheme: gothic
        ? null
        : const InputDecorationThemeData(
            filled: true,
            fillColor: _anvilIron,
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _temperedSteel),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _soulfireCyan, width: 2),
            ),
          ),
    floatingActionButtonTheme: gothic
        ? null
        : const FloatingActionButtonThemeData(
            backgroundColor: _soulfireCyan,
            foregroundColor: soulsmithBackground,
          ),
    filledButtonTheme: gothic
        ? null
        : FilledButtonThemeData(
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.pressed) &&
                        !states.contains(WidgetState.disabled)
                    ? _etherealTeal
                    : null,
              ),
            ),
          ),
    progressIndicatorTheme: gothic
        ? null
        : const ProgressIndicatorThemeData(
            color: _etherealTeal,
            linearTrackColor: _temperedSteel,
          ),
    navigationBarTheme: gothic
        ? null
        : NavigationBarThemeData(
            backgroundColor: _anvilIron,
            indicatorColor: _soulfireCyan,
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                color: states.contains(WidgetState.selected)
                    ? soulsmithBackground
                    : _ashGrey,
              ),
            ),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => text.labelMedium?.copyWith(
                color: states.contains(WidgetState.selected)
                    ? _soulfireCyan
                    : _ashGrey,
              ),
            ),
          ),
    tabBarTheme: gothic
        ? null
        : const TabBarThemeData(
            indicatorColor: _soulfireCyan,
            labelColor: _soulfireCyan,
            unselectedLabelColor: _ashGrey,
            dividerColor: _temperedSteel,
          ),
  );
}
