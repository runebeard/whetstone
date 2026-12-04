# Ability increase dialog recovery — 4 December 2026

While preparing the next Ranger creation levels, an isolated phone-layout probe
reproduced a vertical overflow in the existing advancement Ability Score
Improvement dialog at 320×568 and text scale 1.6. The title/content now scroll
together; ability selectors expand within the available width and long labels
truncate visually without changing the selected ability.

Four regression checks in `test/ability_improvement_dialog_test.dart` exercise
the full advancement route. At widths 320/360 and scales 1.6/2.0, a Quick-created
level-3 Ranger can advance to 4, use the existing level-up HP/proficiency
calculation, select Constitution twice and save. Constitution becomes 16,
maximum HP 44, while current HP, origin and Hunter remain intact. Other checks
cover cancellation without applying scores, a new empty choice after cancel,
rejection of two Dexterity increases from 19 and a valid split increase capped
at 20. All four checks pass with clean analysis.

The initial HP fixture incorrectly entered a total already including the new
Dwarf HP bonus. Advancement adds new origin HP and Constitution bonuses when
saving; the tests now use its actual level-up calculation. The HP field now
explains that entry contract to help avoid counting bonuses twice.

The first full run exposed an older Profile test assuming that the Spells
heading was built before scrolling. The added HP guidance moved that section
below the initial lazy viewport. The test now scrolls explicitly to Spells and
back to the level field; its full HP/resource-preservation workflow passes,
along with all four new dialog checks. This was a test-navigation fix.

The original Ranger-5 export's structured feat records explicitly identify a
level-4 Ability Score Improvement with Dexterity +2. This confirms the next
creation target, but this layout fix does not add Ranger 4–5 Quick Create,
structured feat import, alternative feat selection or original UI parity.
Full-suite/build and any later installed results belong to milestone provenance
and verification checkpoints. The outside-repository red probe is retained as
`work/asi-layout-probe_test.dart`; it is not part of the full test count.
