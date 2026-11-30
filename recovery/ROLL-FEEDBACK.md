# Roll feedback recovery

The original APK's settings file in the isolated test emulator contains
`rollSoundsEnabled: true`, `rollHapticsEnabled: true` and `appearance: classic`.
The captured test configuration is retained at
`beta5-reference/original-enabled-settings.json`, SHA-256
`9a3892037d7400626b3d514e6e9c1db446f672046fe7b5ae1abc7a43542ebb5c`.
The two roll-toggle keys also survive in the APK strings. The four WAV files
under `assets/sounds/` were recovered from the user-provided Beta 5 APK earlier
and are already tracked in Git.

This milestone restores the Vault Settings button, separate sound/haptic
preferences, previews and settings persistence. Older recovery settings without
these flags use enabled defaults matching the captured original configuration.
Onboarding, sample restoration and Vault replacement retain existing feedback
preferences. A failed settings write does not poison subsequent queued saves;
the screen retains its prior value and allows retry.

Roll notices now request feedback after recording the roll, without changing
dice, totals, actions, resources or HP. Critical-success/failure tones use the
`natural_20`/`natural_1` clips; ordinary rolls use `dice_roll`. Explicit fixed
Wild Shape damage uses `fixed_effect`. This is reconstructed feedback mapping;
exact original timing/coverage remains unverified. Ordinary navigation/editing
haptics remain separate from the roll preference.

Android bundles and preloads the WAV assets through SoundPool, using Flutter's
asset lookup and a bounded platform-channel command. Only the four named
effects can be requested; playback uses one simultaneous stream. Activity exit
releases the sound pool. Unsupported or failed sound calls return quietly and
do not prevent a result or optional vibration. Sound playback is Android-only;
the other platforms remain usable without this native sound implementation.
No new package dependency or Android permission was added.

Implementation references:
https://api.flutter.dev/flutter/services/MethodChannel-class.html,
https://api.flutter.dev/javadoc/io/flutter/embedding/engine/loader/FlutterLoader.html,
https://developer.android.com/reference/android/media/SoundPool.

Focused checks cover original/older settings, real file persistence and write
retry, all four sound routes, independent vibration, missing/failed audio,
Settings/Vault handoff, unchanged attack totals with feedback on/off, failed
save recovery and phone-width larger text. Android compilation passed.

Android emulator check, 30 November: installed the built APK over existing
Recovery data, opened Settings and requested each of the four previews. Every
request reported playback accepted (a nonzero native SoundPool stream). Both
toggles were then disabled separately; the saved JSON and visible switches
retained false after cold app restarts. No crash-buffer entries or asset-load
errors were reported. Screenshot: parent workspace
`outputs/recovery-emulator-roll-settings.png`. The emulator was shut down.

The headless emulator has audio output disabled. These checks verify asset
loading, native playback requests and persistence, not audibility or physical
vibration. Physical-device feedback and the remaining original Settings
appearance controls remain open, as does full Beta 5 parity.

Follow-up: the original Classic/Gothic appearance options are now restored;
see [APPEARANCE.md](APPEARANCE.md). The original silent-mode requirement was
also verified from the Settings UI and added to native playback. An emulator
preview was accepted in Normal mode, suppressed in Silent, and accepted again
after restoring Normal. Physical sound/vibration and exact feedback timing
remain open.
