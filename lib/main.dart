import 'package:flutter/material.dart';
import 'app_info.dart';
import 'app_theme.dart';
import 'models/app_settings.dart';
import 'models/check_roll.dart';
import 'persistence/character_session_repository.dart';
import 'persistence/character_definition_repository.dart';
import 'persistence/content_pack_repository.dart';
import 'persistence/app_settings_repository.dart';
import 'screens/character_vault.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    WhetstoneApp(
      showLaunchArtwork: true,
      repository: FileCharacterSessionRepository(),
      definitionRepository: FileCharacterDefinitionRepository(),
      contentPackRepository: FileContentPackRepository(),
      settingsRepository: FileAppSettingsRepository(),
    ),
  );
}

class WhetstoneApp extends StatefulWidget {
  final CharacterSessionRepository? repository;
  final CharacterDefinitionRepository? definitionRepository;
  final DiceRoller? diceRoller;
  final ContentPackRepository? contentPackRepository;
  final AppSettingsRepository? settingsRepository;
  final bool showLaunchArtwork;

  const WhetstoneApp({
    super.key,
    this.repository,
    this.definitionRepository,
    this.diceRoller,
    this.contentPackRepository,
    this.settingsRepository,
    this.showLaunchArtwork = false,
  });

  @override
  State<WhetstoneApp> createState() => _WhetstoneAppState();
}

class _WhetstoneAppState extends State<WhetstoneApp> {
  AppAppearance appearance = AppAppearance.classic;
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appDisplayName,
      debugShowCheckedModeBanner: false,
      theme: whetstoneTheme(appearance),
      home: CharacterVault(
        repository: widget.repository,
        definitionRepository: widget.definitionRepository,
        diceRoller: widget.diceRoller,
        contentPackRepository: widget.contentPackRepository,
        settingsRepository: widget.settingsRepository,
        showLaunchArtwork: widget.showLaunchArtwork,
        onSettingsChanged: (settings) {
          if (mounted && appearance != settings.appearance) {
            setState(() => appearance = settings.appearance);
          }
        },
      ),
    );
  }
}
