# Installed third-level creation and Rogue Expertise — 4 December 2026

Exact source `b6558341af9e4125db3e0bffd7085d5ba1501bfe`, tag
`milestone/rogue-expertise-2026-12-04`, passed all 1,997 tests, clean analysis,
seven protected-evidence checks and Android build/package/label/signature checks.
APK: `outputs/Whetstone-recovery-rogue-expertise-2026-12-04-debug.apk`.
SHA-256: `b75b66f182efed8da0fe8fe0140e3d2ea23080e0fb35c6aa04c9502eff75e10a`.
Matched immutable APK metadata/source/test count/checksum before installation.
The artifact JSON retains its initial Pending device flag; these are later results.

Used only owned WhetstoneRecoveryTest/emulator-5556 and the recovery package.
Created `RecoveryRogueExpertiseCheck` through normal Quick Create: Rogue,
starting level 3, explicit Thief selection, suggested Dwarf/Criminal origin.
Review showed HP 27, AC 14, Initiative +5, Proficiency +2, Dexterity 17,
Constitution 15 and all six class/origin skills. Confirmed Create and reopened
the named character. Level 3 and HP 27/27 were retained.

From Profile, opened Rogue Expertise Level 1. Confirmation was disabled with
zero choices and with only Sleight of Hand selected. Cancel left the grant
available. At system font scale 1.6, reopened the dialog, scrolled its content
and selected Sleight of Hand and Stealth, both origin-granted proficiencies.
Confirmation enabled only with the pair. Confirmed and restored font scale 1.0.

Force-stopped/reopened the app and only this synthetic character. Level 3 Rogue,
Thief, HP 27/27 and Max HP 27 survived. Profile retained the feature recording
Expertise in Sleight of Hand and Stealth. Scrolled through the completed Profile
to Exit Character and verified the pending Rogue Expertise control was absent.
The level-6 second grant and exact skill modifier calculations have automated
coverage; they were not separately exercised on this Android check.

Removed only this named synthetic character via its normal Delete confirmation,
verified its permanent-deletion message, retained font 1.0 and closed the owned
emulator. No original APK/package/store/export was accessed. An initial startup
capture had no root, and another reported the Quick Create button outside the
expected viewport during startup reflow; the harness stopped before tapping
and used a new stable capture. No application change was needed. Raw fresh UI
captures use `work/rogue-native-*.xml` outside Git.

This verifies these recovered flows on the owned emulator, not full original
UI parity, all classes on Android, physical devices or all Beta 5 functionality.
