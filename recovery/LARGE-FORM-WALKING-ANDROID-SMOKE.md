# Installed Large Form walking reference — 4 December 2026

Exact source `f685e7d8aa9bc8ac28bb9fd58f70c77601e76f75` passed all 1,958 tests,
clean analysis, seven protected-evidence checks and Android identity/signature
checks. Source/tag are backed up: `milestone/large-form-walking-speed-2026-12-04`.
APK: `outputs/Whetstone-recovery-large-form-walking-speed-2026-12-04-debug.apk`.
SHA-256: `cca8f0c1478ee50964e92a937eb9106ac0c70ddb5896747c0dca66cdf69c7738`.
Checked exact hash/source/test-count/package metadata before installation.
Immutable APK JSON retains its initial Pending device flag; these are later results.

Used owned WhetstoneRecoveryTest/emulator-5556 and recovery package only.
Imported generated RecoveryLargeFormSpeedCheck through normal review, checking
the exact packet text, name and HP/activity preview. The managed level-5 Goliath
Ranger had base walking 35, one Exhaustion, HP 12/20/temp 8 and AC 16. Initial
effective Speed was 30. Closing the Large Form activation dialog retained 30
and left Bonus Action available.

Confirmed activation in the synthetic test's eligible space. Walking allowance
became 40 and Bonus Action was spent. Dash then spent Action and displayed
80 / Dashes 1. A confirmed current-turn correction of 45 displayed 90, without
applying the active origin bonus or Exhaustion again.

Cold restart retained correction 45, allowance 90 and Dashes 1. Use reference
Speed restored computed Speed 40 / allowance 80, proving the active bonus and
Exhaustion survived. End Large Form reduced the reference to 30 / allowance 60
and retained spent Action/Bonus Action. Next Turn reset to 30 / Dashes 0.
The activation dialog then showed Activate Large Form disabled, confirming
the use had not recovered merely by ending the effect or advancing the turn.

End Combat retained Explore effective Speed 30, HP 12/20/temp 8, AC 16 and the
unchanged test Exhaustion level 1. Deleted only RecoveryLargeFormSpeedCheck
after checking the exact named confirmation; normal UI confirmed removal.
Normal font 1.0 was retained and the owned emulator closed.

Raw XML and the generated ASCII-safe synthetic packet remain local in
outputs/local-large-form-walking-evidence, outside Git. No original APK/store/
vault export was accessed in this installed run. This verifies the recovered
managed-owner path; cross-form species eligibility, other Speed modifiers,
alternate movement and full Beta 5 parity remain open.

