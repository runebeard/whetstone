# Installed Wild Shape reference checks

Verified on 1 December 2026 in the owned WhetstoneRecoveryTest emulator,
serial emulator-5556, package com.runebeard.whetstone.recovery. Reused only
the existing synthetic recovery test characters through normal app UI.
No original character store, private backup or unrelated file was read.

## Initial card APK

Installed the immutable card APK from
`dd13262aabc7dac95673c646e14b8fc7f86673b8`, SHA-256
`11475865f83449a140610e8b16b7657b8c2df6a2498695da92f8a0f1ffaf2ab8`.
Its source passed all 1,664 tests and Android identity/signature checks.

The existing synthetic Known Forms Druid reopened in Giant Hyena with
HP 12/20, temporary HP 8 and form AC 12, matching the pre-upgrade display.
Combat showed a separate read-only Large Beast card with reference HP 45,
AC 12 and Speed 50 feet; Form details showed physical scores, senses,
Bite/Rampage guidance and the existing 2,399-turn timer. Card/details
screenshots were visually inspected.

Manage known forms retained eight selected choices. Searching Hawk showed
the selected original Hawk (Tiny, HP 7) and unselected Blood Hawk (Small,
HP 7). The unselected checkbox was disabled at capacity while its Preview
button remained usable. Both actual previews opened; returning retained the
Hawk query and eight choices. Canceling management retained the live form
and available normal actions/Rampage.

Entered exactly 10 through the normal HP damage dialog: temporary HP fell
from 8 to zero and character HP from 12 to 10. The creature reference stayed
45 HP and form AC stayed 12, with no player condition. Force-stop/reopen
retained HP 10/20, the active Hyena and its 45-HP reference. Ending combat
retained the same read-only card in Exploration, where its layout and
reachable Form details/Combat controls were visually inspected.

The preview return also reproduced a keyboard defect: search focus was
restored and reopened the keyboard, crowding the results until Back hid it.
This was observed for both Hawk and the unselected Blood Hawk. Four new
tests subsequently reproduced the same focus failure in both pickers with
the keyboard visible or manually hidden before preview.

## Expanded reference APK

Upgraded to the immutable reference-rules APK from
`4938ff071dffd4a6e4d099463da04a817fef8fa3`, SHA-256
`c2836f73f3a96ea1c78a6d3f2f34681e11baf70876ad4aa9ccf72d0339e6faa3`.
This source passed all 1,673 tests and Android identity/signature checks.
The existing synthetic character retained Exploring mode, HP 10/20, active
Hyena, AC 12 and eight known choices across the upgrade. Further expanded
dialog and final keyboard-fix checks are recorded after final publication.

Raw XML/screenshots remain in the local
`outputs/local-form-reference-evidence` directory outside the repository.
These bounded installed checks do not establish every form's original
statistics, physical-device behavior, original controlled-creature HP editing,
form-ID/import conversion or complete Beta 5 parity.


## Final preview keyboard APK — 2 December 2026

Installed the immutable keyboard-fix APK from
`b7e3bb9cfbdb36c9cead0bcfde52c871fadad4d2`, SHA-256
`596892884ca58b09ea9827a40cfb02a2871c179683f1252a48b21e1550b4d3b3`.
All 1,677 tests, clean analysis, Android identity/signature checks and GitHub
branch/tag publication had completed successfully in the prior run.

The existing synthetic Known Forms character retained Exploring mode, active
Hyena, HP 10/20, AC 12 and eight known choices through installation. Its final
Hawk preview showed Tiny Beast, stat-block HP 7 and Beast Perception +6.
Returning to the full known-form list retained the Hawk query, selected Hawk
and disabled/unselected Blood Hawk. The search field was unfocused and Android
reported `mInputShown=false` without a compensating Back press. The full list
and Cancel/Save controls remained reachable. Cancel preserved the live state.

Explicitly reverted this synthetic Hyena through normal UI, then opened the
transformation picker and searched Hawk with the keyboard visible. Android
reported `mInputShown=true` before preview. Opened the real Preview button,
closed its expanded Hawk dialog, and observed the retained Hawk query with
`mInputShown=false`, an unfocused field and a reachable Cancel control. Cancel
left the character untransformed at HP 10/20 and base AC 15. The explicit reversion
was the intended state change; neither preview activated Hawk or rolled dice.
The separate card/HP and full-list behavior remains bounded by the scopes above.

Final raw captures remain local outside Git; original controlled-creature HP
editing, old form-ID/import conversion, other device workflows and full parity
remain open.
