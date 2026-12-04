# Quick Create: second-level martial characters

Recovery work dated 4 December 2026. Original APK evidence in
`BETA5-QUICK-RANGER5.md` and `BETA5-DRUID8-TIGER.md` establishes higher-level
Quick Create. This is a bounded extension of the recovered flow; it does not
claim reproduction of either original higher-level example.

## Recovered behavior

- Starting-level picker supports levels 1–2 for Barbarian, Fighter, Monk and
  Rogue. Other classes retain their existing level-1 spell/choice flow.
- Changing to a class without level-2 support resets the selection to level 1.
  Unsupported programmatic levels fail explicitly rather than silently making
  a different character.
- Level 2 uses the maximum first Hit Die plus the fixed average second-level
  gain, with Constitution on both levels and a minimum gain of 1. Dwarf/Tough
  origin HP and Constitution increases apply at both levels exactly once.
- Resources use the selected class level, including Fighter Action Surge and
  Monk Focus/Uncanny Metabolism. Existing level-dependent actions use the saved
  class level. Proficiency remains +2 at these levels.
- Review displays the selected level. Detailed customization preserves it and
  recomputes both HP gains when Constitution changes. A different class chosen
  inside the detailed creator starts at level 1 as before.
- Starting gear, skills, origin spells, direct creation and portable exports
  retain the existing flow. Onboarding no longer labels Quick Create as level 1
  only.

## Verification

Fourteen focused checks in `test/quick_create_level_two_test.dart` cover all
144 supported class/species/background combinations, HP including extreme low
Constitution, class pools, exact portable character/session round trips, all
four detailed handoffs, edited Constitution, invalid levels, unchanged level-1
defaults, direct review/create, class-switch reset, cancellation and a
320×568 phone at 1.6 text scale. Existing 26 Quick Create checks also passed
during development. Analysis is clean. Full-suite and Android results belong
to the milestone provenance and subsequent verification checkpoint.

## Still open

Level 3–20, higher-level caster choices, subclasses, Fighting Styles,
Expertise and other missing class-feature choices remain open. No original
Ranger-5 or Druid-8 build parity, original-format import conversion, complete
class-feature automation or installed Android verification is claimed here.
No custom pack or homebrew work was included.
