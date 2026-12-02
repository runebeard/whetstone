# Manual flying and swimming speeds

On 2 December 2026, the original Beta 5 synthetic Recovery-Druid-Eight Brown
Bear editor saved blank flying/swimming fields as 10 and 15. The card displayed
`Speed 40 ft • Fly 10 ft • Swim 15 ft`, retaining HP 22/22, AC 11, senses,
languages, notes, Climb 30 ft and its attack descriptions. Reopening retained
10/15. Saving fly 0 with blank swim displayed `Speed 40 ft • Fly 0 ft` and no
swim entry. Reopening retained explicit zero and blank. Both were restored to
blank and saved; the card again displayed only Speed 40 ft, with HP 22/22 and
AC 11. The original app was closed. Raw snapshots remain outside Git in
outputs/local-original-form-movement-evidence; no store or export was copied.

The recovery adds optional Flying speed and Swimming speed fields to the
existing manual AC/speed dialog. Blank records no such movement; zero is
distinct and persists. Values are nonnegative integers up to 10,000 feet,
a recovery validation bound rather than a claimed original limit. They remain
manual card values: no form eligibility, attack/check, action, character-summary
or canonical reference movement change is inferred. Climb/other movement and
kind/general-companion editing remain separate.

Older AC/walking records omit both optional keys. The editor inherits actual
Beast fly/swim defaults in its draft without rewriting older records on viewing,
unchanged Save or Cancel. A changed save writes both optional keys, including
explicit nulls for cleared values. This prevents an explicitly cleared Hawk
flight speed from reappearing after reload. An inconsistent single-key record
is rejected instead of silently guessing its missing value. Reference movement
remains visible separately from saved manual movement.

Existing active-instance, stale-dialog, expiry, class gate and fresh paid
transformation guards apply to both new fields. Profile, live/maximum HP,
conditions, action/resource state and pending criticals remain independent.
Fifteen new checks passed with clean analysis; 88 existing related card,
description, HP/maximum/condition checks also passed. Coverage includes every
reference's defaults, omission/null/zero parsing, legacy Toad and Hawk migration,
both modes and portable reload, actual Vault editing, optional validation,
level-7 flight restriction in the real picker, critical damage, paid same-form
cleanup, stale dialogs, both rests and narrow-phone large text.

The final Android milestone and installed workflow are recorded after checks.
Old-schema controlled-creature import, general companions and full Beta 5 parity
remain open.

Milestone source `a119944b91a0d19f2116d0a7b10bd1f32fb20b8b` passed all 1,780
tests, clean analysis and Android identity/signature checks. APK SHA-256:
`0dcfb53caa28def834b11bb1e69665dd091c98a3a4c81a0bac7a8ce250ad3043`.
The exact installed APK passed retained upgrade state, unchanged legacy Save,
10/15 saving, large-font 0/blank saving and restart persistence without restoring
cleared swim. Normal font was restored. See FORM-MOVEMENT-ANDROID-SMOKE.md for
scope and exclusions. Source and milestone tag are backed up on GitHub.
