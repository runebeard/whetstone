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
