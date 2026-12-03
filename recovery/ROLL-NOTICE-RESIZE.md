# Roll notice resizing

An active critical-result card overflowed by exactly 20 pixels when text scale
changed from 1.0 to 1.6. Text used the new scale immediately, while
AnimatedPositioned interpolated card height from its previous smaller value.
The overflow was reproducible on the initial animation frame even though the
settled large-text layout fit correctly.

Card width/height now come from a child SizedBox and update immediately with
text metrics. AnimatedPositioned still animates vertical movement between roll
positions, and the existing opacity animation still fades results. Result
content, styling, lifetime, feedback, dice and saved state are unchanged.

The initial regression test failed with the exact 20-pixel overflow before the
fix. Three new checks now pass: initial/middle/settled frames while growing and
shrinking text, real critical attack/damage followed by screen/font resizing
without changing recorded results or consuming more dice, and actual animated
movement plus mid/final fade opacity. All 20 resize/companion-description checks
passed with clean analysis before full milestone verification.

## Verified build and installed check

Source d5f49069731c4dd0dd1d35ea09801ffbd2c341e8 passed all 1,893 tests, clean
analysis and verified Android package/label/signature checks. Source and tag
milestone/roll-notice-resize-2026-12-03 were pushed to GitHub. Preserved APK:
outputs/Whetstone-recovery-roll-notice-resize-2026-12-03-debug.apk, SHA-256
ad4c13b051e51bacb0f288faf0a4274d363f5fb8447d0a1b0194b852e77c105b.
Certificate SHA-256:
d858e643337689a7aee6a141a5d49a8771ff85c4d49ee6a3c0125eb93543e713.
The APK hash was checked before installation on the owned test emulator.
Immutable APK JSON retains its initial deviceVerification=Pending; these
subsequent results are recorded here.

On synthetic Recovery Tracked Toad Check, an Intelligence save followed by a
font increase was captured in fresh XML as d20 2 + 7 = 9. A second save at scale
1.6 was visually captured as d20 8 + 7 = 15, with title, calculation and total
fitting the card and no overflow stripe. Critical transition frames are covered
by deterministic automated checks; native sampling used these ordinary saves.
Normal font was restored in finally and confirmed 1.0. There were no temporary
companions. Final owner HP 12/20/temp 8/AC 11/no conditions, Giant Toad 39/39/no
form conditions, descriptive/manual overrides, Round 4 and spent Bonus Action
with Action/Reaction available remained unchanged. The two manual saves add
their normal roll events; no HP/resource/action change was required.

Raw XML and the inspected screenshot stay outside Git in
outputs/local-roll-notice-resize-evidence. Full Beta 5 parity remains open.
