# Manual Wild Shape card HP

Active-instance maximum editing was restored subsequently with the original
missing-HP behavior; see [FORM-HP-MAXIMUM.md](FORM-HP-MAXIMUM.md).

Separate manual condition selection was added subsequently; see
[FORM-CONDITIONS.md](FORM-CONDITIONS.md). Condition automation and general
companions remain separate from these card controls.

## Original evidence

On 2 December 2026 the installed original Beta 5 package
com.runebeard.whetstone reopened only the owned synthetic
Recovery-Druid-Eight character in the WhetstoneRecoveryTest emulator.
Its active Brown Bear card under Companions & Forms displayed Form HP 22/22,
AC 11, Large Beast and an explicit character-HP-retained note. Expanding it
exposed Lose 1 HP and Restore 1 HP. One decrement showed 21/22; one increment
restored 22/22; an additional increment at maximum stayed 22/22.
After these changes the character summary still showed HP 59/59,
temporary HP 8 and AC 15. The original test card was left restored to 22/22.

Raw UI captures stay locally in outputs/local-original-form-hp-evidence,
outside Git. No original store, backup or new export was read or copied.
The retained exact Hawk/Tiger exports separately identify creature maximum/current
HP and dismissAtZeroHp false. They support preserving those form cards at zero;
zero-HP behavior was not independently exercised on the original Brown Bear.

## Restored scope

Eligible active built-in Wild Shape cards now support separate manual form HP,
with one-point loss/restoration and limits at zero and the saved maximum.
The character's HP, temporary HP, form AC, actions, Wild Shape uses, attack state
and daily/recharge abilities are unaffected by a form-HP adjustment.
The card identifies these as separate values; its stat-block HP remains a
read-only reference. Form HP reaching zero neither damages the character nor
ends the form. No death-save, target, damage resistance or automatic hit/damage
rule is invented for this manual tracker.

Each newly paid built-in transformation, including the same Beast again,
starts a new full card using the sourced reference maximum. The HP record
belongs to that form instance and persists through turn/encounter changes,
portable exports, reload and actual Vault definition editing. Short Rest
preserves its damage; completed Long Rest ends the form and clears its record,
following the established recovery rest lifecycle. Reversion, expiry,
incapacitation and an ineligible class/form clear it. Stale foreign records
are discarded without transferring HP to another Beast.

Older recovery saves have no recorded form HP. They remain untracked until
Track form HP is chosen and the user confirms a current whole-number value
between zero and that form's reference maximum. The dialog defaults to the
reference maximum but makes the missing prior value explicit; it does not
silently assume an old damaged form was full. Canceling is free and invalid
values cannot be saved. Unknown table-approved names receive no fabricated
maximum or automatic tracker.

The new optional recovery session field is formHitPoints, with formName,
maximum and current. Parsing rejects malformed types/ranges rather than
silently clamping corrupted saves. Clamping applies only to deliberate HP
adjustments. The source registry's unobserved profiles are reconstructed from
SRD 5.2.1, not newly recovered original data for every form.

Twenty-one new checks and seventy-four related form/reference/Swallow checks
passed with clean analysis. Coverage includes original export zero-dismissal
flags, strict parsing, portable reload, stale/class/expiry guards, independent
owner/form damage, zero/maximum limits, free legacy setup/cancellation,
fresh/same-form transformations, actual Vault editing, rest/turn/encounter
lifecycle, retained daily/action limits and a pending critical damage roll,
plus narrow-phone large-text layout. Full-suite/build and installed scopes
are recorded after milestone verification.

Generic companions, form conditions/temporary HP/maximum editing, original form
IDs and old-schema import conversion, original character-summary AC differences
and full Druid/Beta 5 parity remain open.


## Verified milestone and installed scope

Source `023dcb054b13997d4432d6c1bcd2f527804538de` passed all 1,698 tests,
clean analysis and Android package/label/signature checks. The immutable APK is
`Whetstone-recovery-druid-form-hit-points-2026-12-02-debug.apk`, SHA-256
`c10350c34569005ee5ea72192fd9994c654f9895a051cdf559ad3fe70b4c59f4`.
The branch and milestone tag are backed up on GitHub.

The installed recovery Toad passed explicit older-save setup/cancellation,
zero/one/maximum controls, separate owner HP/temp HP, force-stop persistence,
next-turn preservation and a paid same-form reset to full HP with exact costs.
Large-text Android controls were used and visually inspected; font scale was
restored and the emulator shut down. See
[FORM-HP-ANDROID-SMOKE.md](FORM-HP-ANDROID-SMOKE.md) for the exact bounded scope.
