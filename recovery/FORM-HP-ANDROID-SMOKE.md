# Installed manual form HP checks

Verified 2 December 2026 in the owned WhetstoneRecoveryTest emulator
(emulator-5556), package com.runebeard.whetstone.recovery, using the existing
synthetic Recovery Tracked Toad Check character. The exact immutable APK is
Whetstone-recovery-druid-form-hit-points-2026-12-02-debug.apk, source
`023dcb054b13997d4432d6c1bcd2f527804538de`, SHA-256
`c10350c34569005ee5ea72192fd9994c654f9895a051cdf559ad3fe70b4c59f4`.
Its full suite passed 1,698 tests with clean analysis, Android identity/signature
checks and successful GitHub branch/tag publication.

Before upgrade this synthetic Toad was active in Round 2 with character
HP 12/20, temporary HP 8, AC 11, three Wild Shape uses, an empty Swallow slot
and a spent Action. Installation retained those values and offered Track form HP
without silently inventing a saved current value.

Canceling setup left the card untracked. Reopening showed the explicit reference
maximum of 39; entering exactly zero and confirming created Form HP 0/39.
The Toad stayed active, loss was disabled and restoration was enabled.
Restoration/loss/restoration produced 1 → 0 → 1. The old spent Action and empty
Swallow state remained intact; the character summary stayed HP 12/20, temp HP 8
and AC 11, with no player condition.

Force-stop/reopen retained Form HP 1/39 and the spent Action. Next Turn advanced
to Round 3 and restored the normal action budget while form HP stayed 1/39,
without automatic damage/healing. The resource still showed three uses.
Paid transformation into the same Giant Toad spent exactly one use (3 → 2)
and Bonus Action, retained available Action/Reaction and created a fresh 39/39
card. One-point controls then produced 39 → 38 → 39, and restoration was
disabled at the maximum. Character HP/temp HP/AC remained unchanged.

Changed only the owned emulator's font scale to 1.6, scrolled the card into view
and repeated 39 → 38 → 39 with reachable controls. Its large-text screenshot was
visually inspected. Restored font scale to 1.0 and shut down the owned emulator.

Raw XML/screenshots remain locally in outputs/local-form-hp-evidence, outside
Git. These checks cover this installed Toad workflow and the stated upgrade/
reload boundaries. They do not independently verify every original form or
generic companion, original form-ID/import conversion, conditions/max editing,
physical devices or full Druid/Beta 5 parity.

