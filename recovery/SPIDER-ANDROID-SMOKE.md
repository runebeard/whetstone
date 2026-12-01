# Installed Giant Spider smoke check

On 1 December 2026, the owned isolated `WhetstoneRecoveryTest` emulator
(`emulator-5556`, emulator identity and completed boot checked) installed the
exact verified Recovery artifact:
`outputs/Whetstone-recovery-druid-giant-spider-2026-12-01-debug.apk`.
Source: `dea0c473d6c94b82085aa4dbf4a06e0b57a29dbd`.
SHA-256: `34efb23f1abd189dafd3f0399b9e3860443d2d9ab912a6181cde40a52c712e0d`.
The hash was checked before installation. This source passed all 1,529
Flutter tests, clean analysis, Android build and package/launcher/signature
checks and was backed up on GitHub before the device run.

The normal Import Character → Review → Import flow received a synthetic
`Recovery Spider Check` package generated and decoded using the app's own
models. It seeded Druid 8, HP 12/20, 8 temporary HP, active Giant Spider and
an unspent Web/Action. This checks a seeded active form; normal Wild Shape
activation is covered by widget tests and earlier utility-form device work.

Observed in the installed APK:

- Import review retained HP and combat state. Opening showed form AC 14,
  HP/temp HP, no player conditions, +5 Bite and combined 1d8 + 3 + 2d6 damage
  controls. Web initially showed ready, Recharge 5–6.
- The Web dialog displayed the visible-target/range requirement, DC 13
  Dexterity save and web object defenses. Its complete text/buttons were
  visually checked. Cancellation preserved the available Action and Web.
- Confirming the synthetic target's failed save spent Action and Web. No
  player Restrained condition or damage roll was introduced.
- Force-stop/relaunch and reopening retained the spent Action and Web.
  The Web button's accessibility state was disabled.
- Next Turn refreshed Action and rolled recharge. The actual observed d6
  sequence was **1, 2, 6**: the first two left Web expended; the third restored
  it in round 4 and enabled its button. Timeline entries retained each face,
  threshold and ready/expended result. The exact 5 boundary is covered by
  the focused Flutter tests.
- A subsequent Bite rolled natural 15 + 5 = 20 and spent Action. Damage
  displayed **5 Piercing + 8 Poison = 13**, with the separate underlying dice
  and a reminder to apply each type's defenses. Bite did not expend ready Web.
- Final HP remained 12/20 with 8 temporary HP, AC 14, no player conditions
  and Wild Shape 3/3. These actions did not spend a Wild Shape use.

Raw screenshots/XML, including the confirmation, persisted spent state,
recharge history and typed damage, stay local in
`outputs/local-spider-evidence`. Its `native-smoke-record.json` retains source,
APK hash and observed values. They are outside the Git checkout and excluded
from publication, following the earlier raw-capture review boundary.
This prose records the scoped result; the build-time APK record predates it.

The owned emulator was shut down gracefully after testing. This checks the
installed Giant Spider workflow and shared saved state; physical-device,
other-form/workflow and full Beta 5 parity testing remain open.
