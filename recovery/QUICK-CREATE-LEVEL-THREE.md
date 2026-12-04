# Quick Create: third-level martial subclasses

Recovery work dated 4 December 2026, extending the level-2 milestone. Original
APK evidence in `BETA5-QUICK-RANGER5.md` and `BETA5-DRUID8-TIGER.md` establishes
higher-level creation with subclasses. This extension does not reproduce those
Ranger-5/Druid-8 builds or claim complete original UI parity.

## Recovered behavior

Barbarian, Fighter, Monk and Rogue can start at levels 1–3. Level 3 requires an
explicit choice from the available Basic Rules subclass for that class:
Path of the Berserker, Champion, Warrior of the Open Hand or Thief. Changing
class clears the previous choice; lowering the level removes it. Returning to
level 3 requires a fresh selection. Other classes still use their level-1 flow.
Missing, mismatched and premature programmatic subclass choices are rejected.

The saved definition carries the selected subclass and class level. Existing
subclass feature behavior reads these fields, including Champion's critical
threshold of 19. Starting HP uses maximum first Hit Die and fixed-average later
gains, with origin and Constitution adjustments at all three levels. Pools use
class level and subclass; for example, Barbarian Rage starts with three uses.
The review identifies the subclass before creation.

Detailed customization preserves an eligible level-3 subclass draft. The former
save path assumed that any draft containing a subclass had an existing saved
character and would dereference a null value. The corrected path handles the
new draft separately; selecting another class retains the detailed creator's
existing level-1 starting behavior.

## Verification and limits

Fourteen focused checks in `test/quick_create_level_three_test.dart` cover all
144 supported class/species/background combinations, HP and pools, portable
round trips, all four detailed handoffs, validation/class-switch/level-change
gates, explicit review/create, actual Vault save/reload and a 320×568 phone at
1.6 text scale with the longer Monk subclass name. The existing 40 Quick Create
checks also pass. Full-suite/Android results and subsequent installed checks
belong to milestone provenance and verification checkpoints.

Levels 4–20, higher-level casters, Fighting Styles, Expertise and other remaining
class-feature choices/effects remain open. This does not add a full subclass
catalog, new subclass combat automation, original-format import conversion or
custom packs/homebrew. No complete Beta 5 or physical-device parity is claimed.
