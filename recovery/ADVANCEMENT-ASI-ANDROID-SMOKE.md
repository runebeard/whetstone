# Installed ability increase dialog — 4 December 2026

Source `488dcc3036d4da5c054322132e15c5a482037292`, tag
`milestone/advancement-ability-dialog-2026-12-04`, passed all 2,016 tests,
clean analysis, seven protected-evidence checks and Android build/package/label/
signature checks. APK:
`outputs/Whetstone-recovery-advancement-ability-dialog-2026-12-04-debug.apk`.
SHA-256: `f53c74ff10ebd59bdfebac8ac053fa82777e8fe810dd4e25889a92462abe20dd`.
Matched immutable source/test-count/hash metadata before installing. The APK JSON
retains its initial Pending device flag; these are later results.

Used only owned WhetstoneRecoveryTest/emulator-5556 and the recovery package.
Created `RecoveryAbilityCheck` through default level-1 Fighter Quick Create,
with Dwarf/Soldier origin, HP 13 and AC 16. Opened advancement from Profile,
entered level 4, used the existing level-up HP/proficiency calculation and
selected Champion. The pre-bonus HP entry became 37. Opened/cancelled the
ability-increase dialog; the advancement draft remained available.

At system text scale 2.0, reopened the dialog. Title, both selectors and actions
were usable. Apply was disabled with no selections. Chose Constitution (15)
for both increases; Apply enabled. Applied the increase, restored font 1.0 and
saved advancement. Explore showed level 4 Fighter, current/max HP 13/44 and AC
16. The increased maximum retained the original current HP.

After a cold restart, reopened only the synthetic character. Level 4, HP 13/44,
Champion and Constitution 17 / modifier +3 persisted. Exited normally, removed
only this named character using its Delete confirmation, verified permanent
deletion, retained font 1.0 and closed the owned emulator. No original package,
store or export was accessed. A cold-start UI dump exhausted three missing-root
retries before interacting; a fresh capture with the app process alive resumed
successfully. Evidence uses local `work/ability-native-*.xml` outside Git.

The initial full-suite test-navigation failure and repaired rerun are documented
in `ADVANCEMENT-ASI-LAYOUT.md`. Ranger 4–5 Quick Create, structured feat import,
physical devices and complete original UI parity remain open.
