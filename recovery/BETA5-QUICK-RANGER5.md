# Original Beta 5 Quick Create: Ranger 5

On 30 November 2026, the original APK in the isolated Android 35 emulator
completed Quick Create with starting level 5, Ranger, Hunter, the suggested
build, and the test name `Recovery-Ranger-Five`. The installed original bundled
SRD was used. This is synthetic test data; no private user character was read.

The previously unexplained Start Playing behavior was the required name field
below the initial review viewport. Scrolling to that field and entering the
name allowed Start Playing to open the character. This resolves that earlier
uncertainty; it was not evidence of an original app defect.

The original review/live character showed:

- Orc, Criminal, Hunter; HP 44, AC 16, Proficiency +3, Initiative +7, Speed 30 ft.
- STR 12, DEX 19, CON 14, INT 10, WIS 14, CHA 8.
- Level-4 Ability Score Improvement: Dexterity +2; Archery and Alert feats.
- Dagger, Studded Leather Armor, Scimitar, Shortsword and Longbow.
- Six prepared spells: Cure Wounds, Goodberry, Longstrider, Lesser Restoration,
  Pass without Trace and Spike Growth.
- Class choices: Sprig of Mistletoe focus; Longbow and Scimitar masteries;
  Archery; Perception Expertise; Common Sign Language and Draconic from Deft
  Explorer; Colossus Slayer.
- Slots 4/2, Favored Enemy 3, Adrenaline Rush 3 (Short Rest), Relentless
  Endurance 1 (Long Rest).

The UI Export Character action produced
`beta5-reference/original-quick-ranger5.character.json`. SHA-256:
`7dcd21a8c410c0b06b5bdf764c382fc6d1f8a024dcd79e708aa1aa743993d5ba`.
The JSON was copied from the original export field without model conversion.
It contains original `classLevels`, structured feats, identity/training,
class-choice snapshots, resources, equipment, spells and live state. The
original review screenshot is preserved in the parent workspace as
`outputs/beta5-emulator-ranger5-review.png`.

The recovery importer now accepts this recorded level-five Orc Criminal Hunter
layout. It preserves the final scores, Hit Points, proficiency, Initiative,
prepared spells, weapon and equipment references, and live resources. The
rebuild grants Hunter’s Mark from the mapped Favored Enemy resource. The original
class choices and recorded feats remain visible on the sheet. Structured Druid,
custom class, and other unconverted layouts still require conversion.

The test emulator was shut down after the original export.
