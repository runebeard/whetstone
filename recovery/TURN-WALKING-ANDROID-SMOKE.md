# Installed turn walking allowance — 4 December 2026

Exact source `d9aca2c80dc76a77daf81d1ebac27bea9a195b1d` passed all 1,933 tests,
clean analysis, seven protected-evidence checks and Android package/label/
signature checks. Source/tag are backed up on GitHub:
`milestone/turn-walking-allowance-2026-12-04`.
Preserved APK: `outputs/Whetstone-recovery-turn-walking-allowance-2026-12-04-debug.apk`.
SHA-256: `6f7d9d4078926c02f2a47032e04d985a9fb0c50ef1952875db9a5e3862fbe333`.
Verified the exact checksum and metadata before installation. Immutable APK JSON
keeps its initial deviceVerification Pending; these are subsequent native results.

Used only owned WhetstoneRecoveryTest/emulator-5556 and recovery package.
Imported generated RecoveryWalkingCheck through normal review, confirming the
name, level-5 Ranger, HP 12/20 and In Combat state before confirming import.
Incomplete input attempts were rejected before import; chunked input produced
the complete validated packet. No original vault/store/export was read.

Initial live record: HP 12/20, temp 8, AC 16, initiative +7, no conditions,
Round 1 and walking allowance 30. Editing Speed to 45 then Cancel retained 30.
Saving 45 retained the Action; Dash changed the allowance to 90 with Dashes 1,
spent the Action and disabled another direct Dash.

Cold restart retained recorded Speed 45, allowance 90 and Dashes 1. Next Turn
restored reference 30, Dashes 0 and available Action/Bonus Action/Reaction.
At font scale 1.6 the editor, zero input, Save and direct Dash remained usable;
zero Speed plus one Dash correctly displayed zero allowance. Screenshot was
visually inspected. Normal font was restored in finally.

A second cold restart retained literal Speed 0 and Dashes 1. Next Turn again
restored 30 / Dashes 0. Final synthetic owner remained HP 12/20, temp 8, AC 16,
initiative +7, no conditions. End Combat removed the Combat movement card.
Deleted only RecoveryWalkingCheck after checking the exact named confirmation;
the normal UI confirmed its permanent removal.

Reopened existing Recovery Tracked Toad Check without editing it: owner HP
12/20/temp 8, form HP 39/39, Recovery Toad description and manual form AC 12
remained. Its separate canonical Giant Toad walking allowance correctly used
manual form Speed 0, with Dashes 0. Round 4 retained available Action/Reaction and
spent Bonus Action. Font scale verified 1.0; owned emulator closed.

Raw XML, the large-text screenshot and generated synthetic packet remain local
in outputs/local-turn-walking-evidence, outside Git. Native sampling covers
ordinary Dash/manual Speed; multi-Dash class paths, actual Vault/portable edits,
pending criticals, both rest types and stale editors have deterministic coverage.
Automatic Speed modifiers, alternate modes and complete Beta 5 parity remain open.

