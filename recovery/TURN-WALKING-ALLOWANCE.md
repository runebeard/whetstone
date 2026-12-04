# Turn walking allowance — 4 December 2026

Restores the original numeric walking-allowance pattern observed in
UNIVERSAL-ACTIONS-ORIGINAL-COMPARISON.md: Speed 30, Dash +30, total 60, a blocked
duplicate adds nothing, and advancing the turn resets the allowance.

The Combat card shows recorded walking Speed, tracked Dash count and total
`Speed * (1 + Dashes)`. Its direct Dash button uses the existing normal Action /
available Action Surge rules. Cunning Action/Nimble Escape Dash, Monk Step of
the Wind (including Fleet Step), and combat Adrenaline Rush each add one only
after their existing confirmation/cost checks succeed. No rolls or movement
positions are inferred. Readied movement, Disengage, Patient Defense and
out-of-combat Adrenaline Rush do not add a Dash.

Reference walking Speed comes from selected origin (otherwise a suggested 30),
or the active known Beast's manual form card/reference walking Speed. The
scrollable editor accepts 0..10000 and records a current-turn correction for the
owner or canonical known Beast independently. Cancel/no-op Save writes nothing;
Use reference Speed clears only that actor's correction. Returning from a Beast
retains the owner's separate correction. This does not change owner/form/
companion statistics or HP. Actual class, armor, condition, spell and terrain
modifiers need table confirmation; flying/swimming, distance already moved and
permanent owner-Speed editing are not restored by this walking-only control.
The UI explicitly asks the player to confirm current Speed.

An optional strictly parsed TurnMovement stores Dash count and per-actor walking
corrections in combat saves only. Old records without the key are unchanged.
Opening a legacy combat with Dashing infers one Dash once; explicit new counts
prevent double migration. Next Turn, encounter boundaries and completed rests
clear the turn record. Portable reload and actual detailed Vault editing retain
it while the encounter continues. Editor results are rejected if the turn,
encounter, actor, movement record or reference changed while it was open.

A new regression exposed an old rest defect: Dashing survived a rest and could
be reinterpreted as an active Dash after reload. Completed rests now end Dashing,
Dodging and Disengaging while retaining unrelated conditions. Cancelled rests
remain unchanged. This is reconstructed expiry cleanup, not a claim that the
original APK's rest branch was inspected here.

Nineteen new checks and seventeen existing rest checks pass. Coverage includes
strict parsing, literal zero, 35-foot origin defaults, default/no-op/cancel/reset,
original 30->60 behavior, blocked repeats, independent Bonus Action / Action Surge
Dashes, legacy reload, owner/form/companion separation, portable/actual Vault
preservation, stale editor rejection, narrow large text, rest cancellation/
completion/reload, and exact pending Tiger critical 17 with unchanged dice.
Full milestone analysis/tests/build and installed verification are tracked
separately in PLANS.md. Complete numeric movement and Beta 5 parity remain open.


Milestone follow-up: all 1,933 tests, clean analysis and Android checks passed. Exact installed sampling, two restarts, zero/large text, turn reset and cleanup passed; see `TURN-WALKING-ANDROID-SMOKE.md`. Source/tag are backed up.
