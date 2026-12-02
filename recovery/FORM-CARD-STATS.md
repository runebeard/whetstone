# Manual form-card AC and walking speed

On 2 December 2026, the original Beta 5 synthetic Recovery-Druid-Eight Brown
Bear editor saved AC 11 → 12 and walking speed 40 → 45 ft. The expanded card
displayed AC 12 and Speed 45 ft while HP stayed 22/22, senses/languages/notes
and the Climb 30 ft trait were retained. The owner summary still showed AC 15,
speed 30 ft, HP 59/59 and temp HP 8. Reopening the editor retained 12 and 45.
Both were restored to AC 11 and Speed 40 ft; the restored card and 22/22 HP were
verified before force-stopping the original. Raw snapshots remain outside Git
in outputs/local-original-form-card-stats-evidence. No original store was read.

The recovery now provides cancelable manual form-card AC and walking speed.
Defaults come from the canonical Beast. Changed values appear in a separate
Manual form card line alongside unchanged reference statistics/movement.
They remain table-managed, matching the observed separation of the source card
from its owner summary. They do not change owner statistics, canonical Beast
attacks/checks, or the recovery's existing summary calculations. The pre-existing
difference between original owner-summary AC and recovery Beast-summary AC is
not resolved by this slice.

AC accepts integers 1–10,000; walking speed accepts 0–10,000 feet. These are
recovery validation bounds, not claimed original limits. Zero walking speed
does not end the form. Flying/swimming edits, climb/other movement changes,
kind changes, automatic effects and general companions remain separate.

Older sessions acquire no override on viewing or unchanged Save. Cancel is free.
Overrides persist through portable reload, actual Vault edits, turns, encounter
end and Short Rest; they clear with the established fresh/same-form instance,
reversion, expiry, actual actor incapacitation and Long Rest. Stale dialogs and
foreign/ineligible records cannot reassign values to another form. The source
paid-transform lifecycle after editing was not independently repeated.

Independent descriptive profiles, form/owner HP and conditions, resources,
action budgets and pending critical damage are retained. Original-schema
import conversion and complete Beta 5 parity remain open. Verification results
and the final installed APK scope are appended after completion.

All 16 new focused checks and 72 related description/HP/maximum/condition checks
passed, with clean analysis. Coverage includes strict parsing and validation,
both modes, independent owner/reference/HP/condition/profile/cost state,
portable and actual Vault persistence, pending critical damage, free cancel and
unchanged saves, zero speed, turn/encounter/rest/fresh-instance lifecycle,
expiry/incapacitation, stale dialogs, foreign/level gates and narrow large text.
