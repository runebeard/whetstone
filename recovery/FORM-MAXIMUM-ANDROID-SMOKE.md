# Installed form HP maximum checks

Verified 2 December 2026 on the owned WhetstoneRecoveryTest emulator,
emulator-5556, package com.runebeard.whetstone.recovery, using only the existing
synthetic Recovery Tracked Toad Check. The immutable APK is
Whetstone-recovery-druid-form-hp-maximum-2026-12-02-debug.apk, source
`0f405438274b77ed767683815c9d4ff060be81dc`, SHA-256
`8e216b999b875ee8b226423650821db15d1d29320b38a5903a6abf5907e9d2f5`.
All 1,731 tests, clean analysis, Android package/label/signature checks and
GitHub recovery-branch/milestone publication completed successfully.

The existing Toad upgraded at Form HP 39/39, character HP 12/20, temporary HP 8,
AC 11, no form/player conditions and a spent Bonus Action in Round 4.
Canceling the new maximum dialog preserved the card. Its preview showed
39/39 → 40/40; saving produced 40/40 while stat-block reference HP stayed 39.
Two normal one-point losses produced 38/40. Changing maximum to 41 previewed
and saved 39/41, preserving two missing HP. Saving unchanged 41 stayed 39/41.
The character retained HP 12/20, temp HP 8, AC 11 and no conditions.

Force-stop/reopen retained the custom 39/41 card. Entered maximum 1 with a preview
of 39/41 → 0/1. At Android font scale 1.6 the title, field, preview, Cancel and
Save maximum remained visible/reachable; the screenshot was visually inspected.
The keyboard was confirmed hidden before committing numeric drafts. Saving
kept the active Toad at 0/1. Restored font scale 1.0, changed maximum back to 39
and observed 38/39, then used one restoration to return to 39/39.

The prior spent Bonus Action remained selected throughout manual edits, including
the zero clamp; no manual edit advanced the round. Final owner HP/temp HP/AC/
conditions and the stat-block reference remained unchanged. Raw XML/screenshots
remain locally in outputs/local-form-maximum-evidence outside Git.
The owned emulator was shut down after restoring normal font and card values.

These checks cover the stated installed Toad workflow, custom-maximum reload,
bounds and large-text dialog. They do not establish original paid-transform
override behavior, every form/generic companion, other profile fields, physical
devices, old-schema import conversion or complete Beta 5 parity.

