# Companion maximum HP installed checks — 3 December 2026

Exact source c9b945fe5ee9c0560d73068d970c65d3b700e4f4 passed all 1,873 tests,
clean analysis and verified Android package/label/signature checks, and was
pushed with milestone/companion-hp-maximum-2026-12-03. Preserved APK:
outputs/Whetstone-recovery-companion-hp-maximum-2026-12-03-debug.apk.
SHA-256: 2bc2c09db3ee3d5fd903cf7b6921045489b63c36b05bd956fa3541c5969b4b12.
Certificate SHA-256:
d858e643337689a7aee6a141a5d49a8771ff85c4d49ee6a3c0125eb93543e713.
APK hash was verified before upgrade installation. Immutable JSON retains its
initial deviceVerification=Pending; this document records subsequent results.

Tested only owned WhetstoneRecoveryTest/emulator-5556 and synthetic Recovery
Tracked Toad Check. Added Cat, reduced it to 1/2, and opened its maximum editor.
An empty draft showed validation and disabled Save. Previewing 4 showed 3/4;
Cancel kept 1/2. Saving that verified preview yielded 3/4. Reopening and saving
unchanged maximum 4 produced an identical full UI XML hash and retained 3/4.

Added a separate level-2 Celestial Steed and reduced HP to 24/25. Its maximum-30
preview showed 29/30; saving retained that missing HP. Cold restart retained
Cat 3/4 and Steed 29/30 as distinct records. Cat's maximum-1 preview showed
0/1, saving retained the card at zero, and confirmed removal left the Steed
29/30 untouched. At font scale 1.6, the Steed maximum editor saved 31 from
29/30 to 30/31. Normal font was restored in finally. Confirmed removal then
left no temporary familiar/companion headers.

Reference senses, creature type, AC, source notes, Steed slot and Healing Touch
reference remained intact. Final owner HP 12/20/temp 8/AC 11/no conditions,
Giant Toad 39/39/no form conditions, descriptive and manual card overrides,
Round 4, spent Bonus Action, Action/Reaction availability, Wild Shape 1/3 and
Bite +4/1d6 + 2 + 2d4 were unchanged. Font was confirmed 1.0. The original
source Bat editor was inspected/canceled and its temporary familiar removed;
Brown Bear remained 22/22. No original store/export was copied.

The Android Ctrl+A shortcut did not replace the first unsaved test input.
That draft was never saved. Subsequent entry explicitly cleared and checked
the empty field, and each intended preview was asserted before Save.

Raw source and recovery XML remain outside Git in
outputs/local-companion-hp-maximum-evidence. These checks sample Cat/Celestial;
both kinds' stale-dialog, portable, invalid-input, limit, critical and narrow
layout behavior also have automated coverage. Original companion maximum-change
behavior beyond the shared form rule remains reconstructed as documented in
COMPANION-HP-MAXIMUM.md. Full generic editing and Beta 5 parity remain open.
