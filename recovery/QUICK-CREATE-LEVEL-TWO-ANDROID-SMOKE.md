# Installed level-2 Quick Create — 4 December 2026

Source `3117721a35457ce0111b643dbb463c8081ff3ab2`, tag
`milestone/quick-create-level-two-2026-12-04`, passed all 1,972 tests, clean
analysis, seven protected-evidence checks and Android package/label/signature
checks. Preserved APK:
`outputs/Whetstone-recovery-quick-create-level-two-2026-12-04-debug.apk`.
SHA-256: `86493134d88e8be9d93009f556604d797cd56d6bfd604978098367b0cc50413a`.
Source/test-count/hash were checked against immutable provenance before install.
The artifact JSON retains its initial Pending device flag; these are later results.

Used only the owned WhetstoneRecoveryTest/emulator-5556 and recovery package.
Created `RecoveryQuickTwoCheck` through the installed Quick Create UI, selecting
level 2 with the suggested Dwarf/Soldier Fighter. Review showed level 2, HP 22,
AC 16, Initiative +1, Proficiency +2, Strength 17 and Constitution 15. Resources
included Second Wind 2, Action Surge 1 and Stonecunning 2. Entering detailed
customization displayed level 2; backing out returned to the same review.

Confirmed Create, force-stopped and reopened the app, then reopened only this
synthetic character. Level 2, HP 22/22 and AC 16 survived. Entered combat, found
Action Surge 1/1 and used it; the pool became 0/1. Ended combat. Removed only
the named synthetic character through its normal Delete confirmation and
verified the permanent-deletion message. Font scale is 1.0 and the owned
emulator is closed. No original package, store or export was accessed.

Initial UI startup occasionally returned no root; fresh captures were retried
before interacting. A harness assertion expected the words “In Combat”; the
actual combat UI displays “Combat” and “Round 1”. The corrected assertion passed.
No application fix was needed. Raw fresh XML captures use the local
`work/quick-two-*.xml` prefix and are outside Git. These checks do not certify
all four classes on Android, physical devices or full original APK parity.
