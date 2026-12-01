# Installed known-form and fresh-instance checks

Verified 1 December 2026 using the owned WhetstoneRecoveryTest emulator,
serial emulator-5556, and com.runebeard.whetstone.recovery. A synthetic Druid 8
with eight saved forms, active Giant Hyena, spent Rampage, HP 12/20 and
temporary HP 8 was generated from recovery models. Its package was validated,
pasted and compared exactly before normal Review → Import. Existing
characters were not replaced. No original-app store or bulk vault was copied.

## Known-form checkpoint

Installed `Whetstone-recovery-druid-known-forms-2026-12-01-debug.apk` from
`58cde4931436ef362b42721dee2fab4eacec5771`, SHA-256
`4c423562ee37fb5fbfb9eac96ae5eba2fd61ae91424e41d96ab9e17651461825`.

Druid features opened Manage known forms with all eight slots selected.
Searching Hawk showed its unchecked control disabled at capacity. Removing
Riding Horse showed “Choose 1 more · 7/8”; Hawk then became selectable.
Selecting Hawk returned to eight. The manager was visually inspected and
saved through its normal button. This repeats the captured original Beta 5
replacement sequence described in ORIGINAL-HAWK.md.

Saving left the active Giant Hyena, HP/temp HP, AC 12, three Wild Shape uses
and all action budgets intact. Its previously spent Rampage remained used
and disabled. The transformation picker included Hawk and excluded the
removed Riding Horse. Typing Riding Horse and attempting to use it was
rejected with the saved-known-form message; no use or Bonus Action was spent.

## Final fresh-instance checkpoint

Force-stopped the recovery app and upgraded to
`Whetstone-recovery-druid-fresh-form-instance-2026-12-01-debug.apk` from
`d569db54cd31bdf66754022b9261ab68e2fe7d90`, SHA-256
`7ebcd77115f0292c96cdb28394c8a3e3cff2bf3abc53715bfab0a0800c80ea6c`.
Reopening the synthetic character retained the saved Hawk choice and active
Hyena's spent Rampage. Thus reopening/upgrade alone did not refresh the use.

Using the resource control to transform into Giant Hyena again spent one
Wild Shape use (3/3 → 2/3) and Bonus Action. The newly paid same-name form
showed Rampage available, with its control still disabled by the spent
Bonus Action. Next Turn advanced to Round 2, restored the normal turn
budget and enabled Rampage. Action and Reaction were not charged by the
transformation. The final summary retained HP 12/20, temporary HP 8, AC 12
and no player conditions. The ready Rampage/resource screen was visually
inspected. No damage or recharge roll was involved in this check.

## Evidence and limits

Raw UI XML, screenshots and a source/checksum/observations receipt are local
under `outputs/local-known-form-evidence`, outside GitHub. Only this prose
report is published. The owned emulator was shut down gracefully and the
final ADB device list was empty.

Management/rejection checks used the first APK; persistence and fresh-instance
checks used the final APK. Other same-form recharge/Multiattack/critical cases
have Flutter regression verification, not this native walkthrough. Original
form-ID/import conversion, separate form HP/size cards, remaining abilities,
physical-device and full Beta 5 parity remain open. APK JSON receipts record
build-time checks; this report records subsequent bounded device checks.
