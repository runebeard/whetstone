# Installed Exhaustion walking Speed — 4 December 2026

Exact source `87258343affebc086dc3cadcd3828c36fd465a1d` passed all 1,948 tests,
clean analysis, seven protected original-fixture checks and Android package/
label/signature checks. Source and tag are backed up:
`milestone/exhaustion-walking-speed-2026-12-04`.
APK: `outputs/Whetstone-recovery-exhaustion-walking-speed-2026-12-04-debug.apk`.
SHA-256: `70ffa42ee7dd6d57793d80aa33942ccce91d39b732ccbe02f13015ee5f5c79b8`.
Checked the exact hash/source/count/package metadata before installation.
Immutable APK JSON keeps its original Pending device flag; these are later results.

Used only owned WhetstoneRecoveryTest/emulator-5556 and recovery package.
Imported generated RecoveryExhaustionSpeedCheck through normal review: level-5
Ranger, HP 12/20/temp 8, AC 16, one Exhaustion and In Combat. New summary showed
Walking Speed 25 and allowance 25. Dash spent Action and displayed 50 / Dashes 1.

Saved a confirmed current-turn Speed 45. Allowance became 90, not 80, retaining
the one Dash. Cold restart retained summary 45, allowance 90 and Dashes 1.
Next Turn cleared the correction/count and returned to adjusted reference 25.
End Combat retained effective Explore Speed 25 and removed the allowance card.

At text scale 1.6, the new Explore summary Speed 25 remained readable; screenshot
was visually inspected. Normal font was restored in finally. Opened the owner's
Conditions dialog, used Reduce Exhaustion once, then Close. Explore immediately
showed Speed 30, with HP 12/20, temp 8, AC 16 and no active conditions unchanged.
A separate local narrow/large-text Conditions dialog probe also passed; it
required no runtime change and is not included in the 1,948 suite count.

Deleted only RecoveryExhaustionSpeedCheck after verifying its exact named
confirmation; the normal UI confirmed deletion. Reopened the existing synthetic
Recovery Tracked Toad Check without edits: walking summary/allowance 0, Dashes 0,
owner HP 12/20/temp 8, form HP 39/39, manual form AC 12, Round 4, available
Action/Reaction and spent Bonus Action remained. Font was 1.0; emulator closed.

Raw source and recovery XML, large-text screenshot and generated packet stay
local in outputs/local-exhaustion-speed-evidence, outside Git. No original
vault/store/export was read. Original source Ranger was separately restored
after comparison; see EXHAUSTION-WALKING-SPEED.md. Other Speed modifiers,
alternate modes and complete Beta 5 parity remain open.

