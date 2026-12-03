# Installed familiar-card verification

Final checks completed 3 December 2026 on owned WhetstoneRecoveryTest,
emulator-5556, com.runebeard.whetstone.recovery, with only the synthetic
Recovery Tracked Toad Check. The verified APK is
Whetstone-recovery-srd-familiar-navigation-2026-12-02-debug.apk, source
`e6243073623627b8271b7e08e0d10a14890c1901`, SHA-256
`25a1e0d25b38590644a2a7fd3189c0a595a6332a844584f96d00abae4cfa4f19`.
All 1,800 tests, clean analysis, Android identity/signature checks and GitHub
source/milestone backup passed before installation.

The initial 1,799-test APK exposed an Add familiar button under Android's
navigation bar. The corrected APK placed its final bounds at y=1084–1168,
above the system bar beginning at y=1196, and a real tap opened the familiar
picker. Added Bat at 1/1 HP with no change to Wild Shape 1-of-3 remaining or
canonical Giant Toad Bite controls. Bat expanded independently; decrement kept
its card at 0/1, increment restored 1/1 and controls respected their bounds.
Selecting Blinded and Close saved that familiar's condition.

Force-stop/reopen retained Bat at 1/1 and Blinded while owner HP 12/20, temp
HP 8, summary AC 11 and no actor conditions stayed intact. At Android font
scale 1.6, scrolling reached HP, conditions and removal controls above the
system bar. The final layout was visually inspected. Decrement retained a
0/1 Blinded familiar; Remove opened the warning, Keep preserved it, and a
second confirmed Remove deleted only that card.

The earlier continuation stopped at an automatic approval usage limit before
the final large-text/removal checks. Those actions were resumed successfully
on 3 December. Font scale was restored to 1.0. Final native captures retained
the Toad's description, canonical/reference stats, manual AC 12/walk 0/fly 0/
swim None, Form HP 39/39, no form conditions, Round 4 and spent Bonus Action;
Action and Reaction remained available. The temporary familiar was removed.
Raw XML/PNGs remain outside Git in outputs/local-srd-familiar-evidence.

This establishes the stated installed workflow, not every profile, original
spell/rest lifecycle, special familiar entries, full reference details/editing,
Steed, original backup import, physical-device coverage or full Beta 5 parity.
