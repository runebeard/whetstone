# Recovery form picker: Android smoke check

On 30 November 2026 the verified `druid-utility-search-2026-11-30` Recovery
APK was installed with `adb install -r` on the owned, isolated
`WhetstoneRecoveryTest` Android emulator, serial `emulator-5556`. The AVD name,
emulator flag and completed boot were checked before interaction. This
updates the separate Recovery package; the original Beta 5 package was not
replaced or cleared.

App source: `b183cc0de46f85133b4b9bde670e52723cae2bf0`.
APK SHA-256: `f8a8f51edb4fcdbbbff5597e4b3c6af27eb989db79deef0d83341bbea8807104`.
All 1,407 Flutter tests, analysis and Android build/package/label/signature
checks had passed before this smoke check. The source/tag/APK are preserved.

A small synthetic level-8 Druid package named `Recovery Form Check` was
generated with the recovery models and validated by the portable decoder.
Through the normal Import Character UI, review displayed level 8, HP 20/20,
empty inventory/journal and In Combat; confirmation added a separate entry.
No original character store, private bulk file or user's character was read
or replaced. The initial long ADB typing attempt produced an incomplete
entry; bounded input chunks supplied a valid package on the retry. This was
a test-input limitation, not a claimed application import failure.

Observed in the installed APK:

- The picker showed alphabetical suggestions and the search/manual field
  above the list. Typing `pteranodon` filtered to the eligible form.
- Selecting Pteranodon retained HP 20/20, granted 8 temporary HP and displayed
  form AC 13. Bonus Action was selected as spent; Wild Shape showed 2 of 3
  remaining. Ordinary Action was still available.
- The form exposed Bite `Hit +4` and `Dmg 1d8 + 2`. An actual D20 roll of 6
  produced attack 10 and spent the Action. The damage roll of 1 produced
  3 Piercing damage.
- After force-stopping and relaunching only the Recovery app, the synthetic
  entry retained its temporary HP and combat status. Reopening retained
  Pteranodon, AC 13, HP 20/20 +8 Temp, both spent Action/Bonus Action,
  the spent Attack action and 2 of 3 Wild Shape uses.

Screenshots are retained as
`beta5-reference/recovery-utility-picker.png` and
`beta5-reference/recovery-utility-pteranodon-damage.png`. The owned emulator
was shut down gracefully after verification.

This is a narrow installed-APK import/search/activation/roll/persistence
smoke check. It does not establish physical-device performance, audible
feedback, upgrade compatibility with the original package, every form's
workflow or complete Beta 5 parity. Movement, hits and target defenses remain
table-adjudicated where the UI states that.
