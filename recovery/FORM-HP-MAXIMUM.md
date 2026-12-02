# Form HP maximum editing

## Original behavior observed

On 2 December 2026 the owned original Beta 5 synthetic Recovery-Druid-Eight
opened Edit Brown Bear from its active form card. The editor exposes a maximum
HP field separately from AC and Speed. The following values were observed:

- Full 22/22, maximum changed to 23: 23/23.
- Two one-point losses: 21/23.
- Save the editor with maximum unchanged: still 21/23.
- Maximum changed to 24: 22/24, retaining two missing HP.
- Maximum changed to 1: 0/1, with the form still present and active.
- Maximum restored to 22: 21/22; one restoration returned it to 22/22.

The original test card was restored to its initial maximum/current HP and no
conditions. The character independently retained HP 59/59, temporary HP 8,
AC 15 and no conditions. Captures remain outside Git in
outputs/local-original-form-maximum-evidence. No original store/backup/new
export was read or copied.

The resulting rule is to keep missing form HP while changing the maximum,
clamping the current value at zero. Saving the unchanged maximum neither heals
nor changes HP. This is observed application behavior, not a newly invented
healing feature. The zero result also independently confirms the original
Brown Bear remained active after a maximum edit, extending the earlier
Hawk/Tiger export-flag evidence.

## Recovery scope

Tracked built-in form cards now offer Edit form HP maximum. The dialog shows a
live before/after preview, permits whole numbers from 1 to the existing recovery
save limit of 1,000,000, and blocks invalid values before saving. It preserves
missing HP using the original rule. Cancel and unchanged saves write nothing;
obsolete dialogs cannot resurrect or overwrite an ended/replaced form.

Only the active instance's saved HP maximum/current value changes. Character
HP/temp HP, form conditions, resources, action budgets, pending criticals and
the read-only stat-block reference remain separate. Existing portable/Vault
storage persists the custom maximum without a schema-field rename. Older
untracked forms first require explicit current-HP setup. Fresh paid
transformations use the established reference-based new-instance lifecycle and
discard the old instance's override; this continuation did not independently
repeat an original paid transformation after a custom maximum edit.

Thirteen new checks plus forty-one HP/condition checks passed with clean analysis.
They replay all observed Brown Bear values, verify preview/validation/cancel/
unchanged saves, owner/condition/cost isolation in both modes, portable and actual
Vault persistence, stale-dialog guards, pending criticals, rest/fresh-instance
lifecycle and narrow-phone large text.

Other original form-editor fields (name/kind, size/type, AC, movement, senses,
languages, notes), generic companion editing, temporary HP on forms, automatic
condition effects, old-schema import conversion and full parity remain open.


## Verified milestone and installed scope

Source `0f405438274b77ed767683815c9d4ff060be81dc` passed all 1,731 tests,
clean analysis and Android identity/signature checks. The immutable APK is
`Whetstone-recovery-druid-form-hp-maximum-2026-12-02-debug.apk`, SHA-256
`8e216b999b875ee8b226423650821db15d1d29320b38a5903a6abf5907e9d2f5`.
Its recovery branch and milestone tag are backed up on GitHub.

Installed checks replayed the same missing-HP rule on a synthetic Toad, confirmed
cancel/no-op, separate reference and owner HP, custom-maximum reload, the active
zero bound and a reachable 1.6-font preview/save dialog. The test restored normal
font and Form HP 39/39, preserved the prior spent Bonus Action and shut down the
owned emulator. See [FORM-MAXIMUM-ANDROID-SMOKE.md](FORM-MAXIMUM-ANDROID-SMOKE.md)
for the exact bounded scope.
