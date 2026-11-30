import 'package:flutter/services.dart';
import '../models/roll_notice.dart';

enum RollSound {
  diceRoll('dice_roll'),
  naturalTwenty('natural_20'),
  naturalOne('natural_1'),
  fixedEffect('fixed_effect');

  const RollSound(this.assetName);
  final String assetName;
}

class RollFeedback {
  static const channel = MethodChannel('com.runebeard.whetstone/roll_feedback');

  static Future<bool> sound(RollSound sound) async {
    try {
      return await channel.invokeMethod<bool>('play', sound.assetName) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> play(
    RollNoticeTone tone, {
    required bool sounds,
    required bool haptics,
    bool fixedEffect = false,
  }) async {
    final sound = switch (tone) {
      RollNoticeTone.criticalSuccess => RollSound.naturalTwenty,
      RollNoticeTone.criticalFailure => RollSound.naturalOne,
      _ => fixedEffect ? RollSound.fixedEffect : RollSound.diceRoll,
    };
    // Feedback must never change or delay a roll's recorded result.
    if (sounds) await RollFeedback.sound(sound);
    if (haptics) {
      try {
        switch (tone) {
          case RollNoticeTone.criticalSuccess:
            await HapticFeedback.heavyImpact();
          case RollNoticeTone.criticalFailure:
            await HapticFeedback.mediumImpact();
          default:
            await HapticFeedback.selectionClick();
        }
      } on PlatformException {
        /* Device feedback is optional. */
      } on MissingPluginException {
        /* Unsupported platforms remain usable. */
      }
    }
  }
}
