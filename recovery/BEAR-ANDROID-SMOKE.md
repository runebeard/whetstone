# Original Brown Bear evidence and installed Recovery Multiattack

On 30 November 2026, the owned isolated `WhetstoneRecoveryTest` emulator
(`emulator-5556`, Android emulator/boot identity checked) ran both original
Beta 5 and the verified Recovery APK. No physical device was used. The
emulator was shut down gracefully after these checks; ADB then listed no
devices.

## Original individual export

Only synthetic `Recovery-Druid-Eight` was changed. Its Hawk form was ended;
Manage Forms replaced known Weasel/Wolf with Black Bear/Brown Bear, keeping
eight known forms. The chooser showed Black Bear HP 19/AC 11/Speed 30/Swim 30
and Brown Bear HP 22/AC 11/Speed 40. Brown Bear was activated and expanded.
The card showed Large Beast, Darkvision 60/Passive Perception 13, Climb 30,
one Bite plus one Claw, +5 attacks, 1d8 + 3 Piercing Bite and 1d4 + 3 Slashing
Claw, with Large-or-smaller Prone guidance only on Claw.

The normal Transfer → Export Character picker selected only
`Recovery-Druid-Eight`. The raw individual package was validated for format,
character identity and exactly one Brown Bear before retaining it. No whole
vault backup or private character-store read/copy was used.

Locally retained `outputs/local-bear-evidence/original-druid8-brown-bear.character.json` is 70,998 bytes,
SHA-256 `81e41253dd16dc0fa91bcb386426eff072bdecb447fd25150db1bc10907957eb`.
The export confirms STR 17/DEX 12/CON 15, AC 11, senses and both attack
definitions. A golden test now compares these fields and the Multiattack
trait with the compiled form through a public-statistics projection,
`beta5-reference/brown-bear-reference-stats.json`. The raw package, character
identity/IDs/session data and captured UI are excluded from GitHub. Automatic
publication review rejected the raw export/captures as potentially sensitive
live data; the safer published fixture contains only public Beast rules.
The original screenshot stays in `outputs/local-bear-evidence` as
`original-brown-bear-card.png`. Its old-schema package still
requires import conversion before use in Recovery.

## Installed Recovery checks

Installed artifact:
`outputs/Whetstone-recovery-druid-brown-bear-multiattack-2026-11-30-debug.apk`,
source `3f1a11b7bb4e9bbf8a9ca4f3b2c45356ba95ee92`, SHA-256
`a85dc21cec1c45d19c09e8686fafe7cacbcdb3f8a8fab3ac455de3a9e1bc56b7`.
The artifact previously passed all 1,462 Flutter tests, clean analysis,
Android build, Recovery package/launcher and signing-certificate checks.

A synthetic recovery-format Druid 8 package, `Recovery Bear Check`, was
generated using the app's own models/encoder, decoded for validation, then
entered into normal Import Character → Review → Import. It had HP 12/20,
8 temporary HP, active Brown Bear and an already paid one-Bite/one-Claw
Multiattack. No existing character was overwritten.

Observed through the installed app:

- Import review retained live HP and combat state. Opening showed Brown
  Bear AC 11, HP/temp HP, both +5 attacks and their distinct damage formulas.
- The paid Action and exactly two named attack quotas appeared. Claw spent
  only its quota. A second Claw was blocked while Bite remained.
- Force-stop/relaunch and reopening retained the paid Action and only Bite;
  another Claw remained blocked. Bite spent the final quota. Bite damage
  used 1d8 + 3 and recorded Piercing damage (observed total 4).
- Next Turn refreshed Action but did not automatically prepare Multiattack.
  Cancelling its confirmation left Action available and zero queued attacks.
  Confirming it then spent Action and prepared one Bite plus one Claw.
- Wild Shape remained 3/3 in this seeded-form fixture, and HP/temp HP were
  unchanged. Form activation/resource spending was outside this fixture's
  scope; the earlier utility-form native check covers a normal activation.

Locally retained Recovery screenshots: `outputs/local-bear-evidence/recovery-bear-queued.png`
and `recovery-bear-reloaded.png`. UI snapshots retain the reloaded queue,
finished queue and newly confirmed Multiattack under `recovery-bear-*.xml`
in that same local-only directory.
These are narrow installed-APK checks of Brown Bear and queue persistence.
Lion, other Beast abilities, complete original form cards/known management,
physical-device tests and full Beta 5 parity are not certified by this run.
