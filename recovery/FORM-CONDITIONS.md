# Separate manual form conditions

## Original evidence

On 2 December 2026 the original Beta 5 package reopened the owned synthetic
Recovery-Druid-Eight in WhetstoneRecoveryTest. Its expanded active Brown Bear
card had a Conditions button and a Choose Conditions list. Selecting Blinded
saved immediately: dismissing the dialog by tapping its barrier still left a
Blinded label on the form. The character summary independently remained at
HP 59/59, temporary HP 8, AC 15 and no active character conditions.
Reopening showed the selection; deselecting Blinded and using Done removed the
form label. The original test card was left restored to no conditions, HP 22/22.
The retained exact Hawk/Tiger exports also contain a separate activeConditions
array on their controlled-creature records.

No attack dice were rolled during this comparison. An attack row in Exploration
did not expose a roll control. This evidence establishes manual selection and
separate storage, not automatic attack/save/check effects. Raw UI captures
stay locally in outputs/local-original-form-conditions-evidence, outside Git.
No original store, backup or new export was read or copied.

## Recovery behavior

Known active built-in form cards now show their own conditions and a Form
conditions editor. Checkbox changes save immediately, including when the dialog
is dismissed without Close. The form-specific title and guidance distinguish
this from the character's condition editor and say to resolve effects at the
table. No condition is silently added to the character, no form attack mode or
save/check modifier is invented, and no use/action/HP change is charged.

Fresh paid transformations start a new empty form-condition record, including
replacement with the same Beast. Older saves with no record show None recorded;
opening/closing without a change writes nothing. Records persist through
portable reload, actual Vault editing, turns and encounter boundaries. Short
Rest retains the manual conditions; Long Rest, expiry, reversion or actual
character incapacitation clears them with the form instance. Marking a manual
condition on the form does not pretend to resolve its game effects automatically.
Foreign/stale/class-ineligible records are discarded, and an obsolete open
dialog cannot modify a replaced/ended form or the character.

The optional recovery session field formConditions stores formName and a sorted
condition list. Records use immutable sets and reject malformed types, empty/
overlong/control-character labels and oversized lists. Existing form HP,
pending critical damage and character resources remain independent. The shared
character dialog keeps its prior default title/behavior; form calls opt into
the separate title and guidance without introducing timers/exhaustion controls.

Twenty new checks plus forty-one HP/reference checks passed with clean analysis.
They cover parsing/immutability, owner separation, immediate save/barrier dismissal,
clearing/reload, untouched older saves, fresh/canceled replacements, stale dialogs,
portable/Vault persistence, pending criticals, form lifecycle/rest/encounter
boundaries, unknown/Fly gating and narrow-phone large text.

Automatic form-condition effects/immunities, timers, general companions, original
form-ID/import conversion and complete Druid/Beta 5 parity remain open.


## Verified milestone and installed scope

Source `2bd5d1914601fb95b8757f2ac2e1a347a839540a` passed all 1,718 tests,
clean analysis and Android identity/signature checks. The immutable APK is
`Whetstone-recovery-druid-form-conditions-2026-12-02-debug.apk`, SHA-256
`65025a25702955f02bdfd13615654c6ee7eb2e03031ae64ff4da46ff57017577`.
The recovery branch and milestone tag are backed up on GitHub.

Installed checks confirmed immediate save through barrier dismissal, unchanged
owner conditions/HP/temp HP and spent budgets, force-stop persistence, clearing,
large-text selection and paid same-form cleanup with exact use/Bonus Action costs.
Font scale was restored. See
[FORM-CONDITIONS-ANDROID-SMOKE.md](FORM-CONDITIONS-ANDROID-SMOKE.md) for exact scope.
