# Installed Rampage, Swallow and Ready checks

Verified 1 December 2026 on the owned WhetstoneRecoveryTest Android emulator,
serial emulator-5556, using the separate com.runebeard.whetstone.recovery
package. No original-app data store was read or copied. Two synthetic Druid 8
characters were generated from recovery models and imported through normal
Paste → Review → Import UI, without replacing existing characters. Pasted
JSON was compared exactly with each validated synthetic package before review.

## Giant Hyena

Installed the preserved `druid-hyena-frog-toad-2026-12-01` APK from source
`1481a812da1708c841d340a2f5863861f7561e53`, SHA-256
`8e594302ae7a7bd8ce81eed0beb2596c46eeae1671b2dea81d6fcec788a6b193`.

The imported active form showed AC 12, physical saves matching STR 16/
DEX 14/CON 14, +5 Bite, 2d6 + 3 damage and three Wild Shape uses.
The trigger dialog was visually inspected: own-turn/previously Bloodied
requirements, movement restrictions, daily limit and buttons were readable.
Cancellation preserved the available Bonus Action and daily use.

Confirmation rolled an attack total of 24, then a confirmed hit rolled
1 + 3 + 3 = 7 Piercing. Only Bonus Action was marked spent; Action and
Reaction remained available, as did the ordinary Attack action. The Rampage
control was disabled and showed its daily use spent. Force-stop/reopen
retained both the spent Bonus Action and daily use. Next Turn advanced to
Round 2 and restored all three action budgets, but the daily Rampage control
remained disabled. HP 12/20, temporary HP 8 and Wild Shape uses were retained.

## Giant Frog and readied Swallow

Upgraded the recovery package to the final `druid-readied-swallow-2026-12-01`
APK from `479486ea472364d4612fdf0048aacc1ca2e6b447`, SHA-256
`80d0256535a27719d06664cb615bb538d44ae4a2f3eef6a3db3e0b897b936478`.
Giant Frog checks below used this exact final APK; Hyena checks above used
the preceding verified APK, not the later one.

The imported Frog showed AC 11, expected physical saves, +3 Bite and 1d6 + 2
damage. Visually inspected Swallow guidance covered the Small-or-smaller
grappled target, target conditions/cover, Bite restriction, next-turn Acid,
survivor disgorgement and death escape. Cancellation left costs untouched.
Confirmed Swallow marked only Action spent, with no immediate damage or
player conditions. Next Turn started Round 2 without automatically rolling
Acid. After explicit ending-turn confirmation, the separate roller produced
3 + 4 = 7 Acid; all three action budgets remained available. Timing,
target survival/disgorgement and target identity were resolved as synthetic
table confirmations, not an automated NPC simulation.

The actual Ready picker offered Swallow (grappled target), alongside ordinary
movement and Bite. Readying a synthetic trigger spent Action and displayed
the plan. Triggering requested one Reaction. Canceling retained the plan
and unspent Reaction; confirming spent Reaction and removed the plan without
spending Bonus Action. The final summary showed HP 12/20, temporary HP 8,
AC 11 and no player conditions. Wild Shape remained 3/3.

## Evidence and limits

Raw UI XML, screenshots and a source/checksum/observations receipt are local
under `outputs/local-final-beasts-evidence`, outside the Git checkout.
Only this prose verification report is published. The final summary and
Hyena/Frog confirmation screens were visually inspected. The owned emulator
was shut down gracefully and the final ADB device list was empty.

This is a scoped installed-build smoke test. Octopus/Toad and remaining
original workflows were covered by Flutter tests/build checks, not this
native walkthrough. Swallowed-target occupancy, automatic Bite locking,
duplicate ending-turn enforcement and defenses remain table-managed.
Physical-device, original import/known-form management/card parity and full
Beta 5 parity remain open. The APK JSON verification receipts describe
build-time checks; this report records the subsequent bounded device checks.
