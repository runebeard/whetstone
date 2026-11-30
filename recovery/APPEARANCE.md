# Original Settings appearance recovery

On 30 November 2026 the original Beta 5 Settings dialog was inspected in the
isolated Android emulator. It offers two choices:

- Classic: the familiar amber-and-dark appearance.
- Gothic: charcoal, muted rose and warm parchment tones.

Selecting Gothic immediately changed the original UI and stored
`appearance: gothic`. The captured original settings are retained at
`beta5-reference/original-gothic-settings.json`, SHA-256
`ded38305a1c3032cbd000b7398aa1c7f46213c6ae59b00d2c816271700e0e43b`.
Reference screenshots of Classic Settings and Gothic Settings/Vault are also
retained in that directory. The original app was returned to Classic afterward.

The recovery app now saves the same appearance identifiers and applies a live
root theme across Settings, Vault and character routes. It retains the current
route, character state, onboarding and feedback preferences. Older or unknown
appearance values fall back to Classic. Failed saves retain the previous
selection. Classic preserves the existing recovery palette.

Gothic uses original screenshot samples for these Material roles:

| Role | Sampled color |
| --- | --- |
| Page surface | `#141217` |
| Card surface | `#1c1920` |
| Floating button container | `#562638` |
| Floating button icon | `#ffdce4` |

Other Material roles are reconstructed from a muted rose seed. This is not
recovered Dart source or a claim of exact pixel/layout parity. Focused checks
cover readable body/action contrast, original identifiers, file persistence,
live cross-route changes, restart, quiet-preference preservation and save
failure. Related roll/startup checks also pass (18 focused checks total), with
clean analysis and Android compilation.

The original Settings also explicitly says roll sounds respect silent mode.
The Android sound handler now checks the device's ringer mode and suppresses
playback outside Normal mode, without changing the saved sound preference.
Preview failure text includes the possibility that the device is muted.

Android emulator verification: Gothic applied live and survived a cold app
restart with its saved preferences. Sampled recovery page/card/button colors
matched the recorded roles. A native preview started in Normal mode, was
suppressed after selecting Silent through Android's volume controls, and
started again after returning to Normal. Android's audio service confirmed
both mode transitions. The original app was restored to Classic, the device
was restored to Normal sound mode, and the emulator was shut down. No crash
buffer entries were reported. Audible sound and physical vibration remain
unverified because this is a headless emulator with audio output disabled.

Parent workspace screenshots include
`outputs/recovery-emulator-gothic-settings.png`,
`outputs/recovery-emulator-gothic-vault.png`, and
`outputs/recovery-emulator-silent-preview.png`.
