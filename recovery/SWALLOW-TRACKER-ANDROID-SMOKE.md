# Installed Swallow tracker and outcome review checks

Verified 1 December 2026 on the owned WhetstoneRecoveryTest emulator,
serial emulator-5556, using com.runebeard.whetstone.recovery. Two synthetic
Druid 8 packages were generated from recovery models and decoded for
validation. Pasted JSON was compared exactly before normal Review → Import.
Neither import replaced an existing character; no original-app store or
whole-vault backup was read or copied.

## Giant Toad tracker

Installed `Whetstone-recovery-druid-swallow-tracking-2026-12-01-debug.apk`
from `098943ded2caf92e29676a898bbcbeaec34c3aac`, SHA-256
`8b7b82d16c9ce3e3111cdbfa35c8e30baeac5ea87df0cfc9e905f394026962ca`.
The synthetic active Toad began with an empty tracked slot, HP 12/20,
temporary HP 8, AC 11 and three Wild Shape uses.

The empty slot disabled Acid. Canceling Swallow preserved the empty slot
and all budgets. Confirming an eligible grappled target spent only Action,
saved occupancy and disabled another Swallow. Attempting Bite showed the
occupied-target message without an attack roll or additional cost.

Ending-turn Acid confirmation rolled 3d6: 6 + 4 + 3 = 13. The slot remained
occupied and Acid was immediately disabled with its resolved-this-turn
status. The roll/status screen was visually inspected. Force-stop/reopening
retained occupancy, the paid Action and spent Acid. Next Turn advanced to
Round 2, restored the normal action budgets and enabled Acid while retaining
the target; no Acid roll ran automatically.

Canceling Target left preserved occupancy. Confirming its already resolved
departure cleared only the slot, disabled targetless Acid and restored Bite
eligibility without spending a budget. A subsequent Bite rolled d20 5 + 4 = 9
and spent the ordinary Action. The final summary retained HP/temp HP/AC,
three Wild Shape uses and no player conditions.

## Giant Frog and deferred outcome

Upgraded to the final
`Whetstone-recovery-druid-swallow-outcome-review-2026-12-01-debug.apk` from
`f6d220cd647ba884b01ffbe5218af92ed5586a13`, SHA-256
`86e8a850a2bf0bbe7cf3f13cab346e82f39537094cafb53f8470274d6f163b5c`.
All Frog checks below used this exact final APK; Toad checks above used
the preceding tracker APK.

The Frog fixture represented a previously paid Swallow: occupied slot,
one-own-turn wait and spent Action in Round 1. Acid was disabled with the
wait status. Next Turn advanced to Round 2 and enabled ending-turn
confirmation without rolling automatically. Acid then rolled 2d4:
1 + 4 = 5. The immediate outcome showed the recorded total. Resolve outcome
later preserved occupancy and the completed one-time Acid state, with a
separate outcome-review control.

Force-stop/reopening retained the completed flag and disabled Acid. The
review reopened with its already-rolled/Timeline guidance, which was
visually inspected. Deferring again preserved state; reopening and confirming
Target survived → Disgorge cleared the slot and recorded the target's Prone
guidance. All three action budgets remained unspent in Round 2. The Timeline
showed exactly one Acid-damage event with the original 1 + 4 dice, plus the
survivor entry and Round 2 entry. No duplicate damage event was created.
The final summary retained HP 12/20, temporary HP 8, AC 11, three Wild Shape
uses and no player conditions.

## Evidence and scope

Raw XML, screenshots and a source/checksum/observations receipt are local
under `outputs/local-swallow-tracker-evidence`, outside GitHub. Only this
prose report is published. The owned emulator was shut down gracefully;
the final ADB device list was empty.

NPC eligibility, HP, defenses, survival, actual conditions and departure were
synthetic table confirmations. They were not an automated NPC simulation.
Other lifecycle, malformed-state, readied/Retaliation, rest and migration
cases have Flutter tests rather than this native walkthrough. Original
controlled-creature/import/card workflows, outside-combat time handling,
physical-device and full Beta 5 parity remain open. APK JSON receipts record
build-time verification; this report records subsequent scoped device checks.
