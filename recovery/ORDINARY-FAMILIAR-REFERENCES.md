# Complete ordinary familiar reference cards — 3 December 2026

Individually added, expanded and removed all eleven ordinary forms in the
original Beta 5 on synthetic Recovery-Druid-Eight. Brown Bear remained 22/22;
the final source capture has no temporary familiar. The original store/export
was not read, and custom/homebrew creation was not used.

| Form | HP | AC | Source senses |
| --- | ---: | ---: | --- |
| Bat | 1 | 12 | Blindsight 60 ft; Passive Perception 11 |
| Cat | 2 | 12 | Darkvision 60 ft; Passive Perception 13 |
| Frog | 1 | 11 | Darkvision 30 ft; Passive Perception 11 |
| Hawk | 7 | 12 | Passive Perception 16 |
| Lizard | 2 | 10 | Darkvision 30 ft; Passive Perception 9 |
| Octopus | 3 | 12 | Darkvision 30 ft; Passive Perception 12 |
| Owl | 1 | 11 | Darkvision 120 ft; Passive Perception 15 |
| Rat | 1 | 10 | Darkvision 30 ft; Passive Perception 12 |
| Raven | 2 | 12 | Passive Perception 13 |
| Spider | 1 | 12 | Darkvision 30 ft; Passive Perception 10 |
| Weasel | 1 | 13 | Darkvision 60 ft; Passive Perception 13 |

All eleven are Tiny Beast and Languages None. Their card references include
27 notes and eleven read-only attack descriptions, verified with original
clickable/long-clickable flags false. Cat/Lizard/Rat/Spider/Weasel climbing
appears in source notes rather than the generic walking/flying/swimming line.
The recovery now follows that layout while retaining the climbing reference.

Added Cat Jumper; Frog Amphibious/Standing Leap; Hawk Pack Tactics and Bloodied
Beak reference; Lizard Spider Climb; Octopus Compression, Water Breathing and
Ink Cloud; Owl Flyby; Rat Agile; Raven Mimicry; Spider Spider Climb/Web Walker;
and each source skill line. These are source reference descriptions only.
They do not grant automatic effects, actions, attacks, dice rolls, daily uses,
owner proficiencies, casting eligibility or Wild Shape statistics.

All 18 familiar references are now defined separately from Wild Shape profiles.
This fixes missing ordinary passive Perception and senses without changing
canonical Beast forms or silently updating saved live HP. Original Hawk HP 7
is retained. Existing IDs, conditions, zero HP and custom maxima remain intact;
there is no new serialized field or reference migration.

Thirteen new and 64 existing companion checks passed with clean analysis.
All eleven source senses and read-only attack rows are exercised in the real
familiar UI alongside another familiar, a Steed and active form. Reference
taps leave session state, writes and dice unchanged. Literal older Bat/Cat
saves gain details without writes or HP/condition resets, retain a 0/3 custom
Bat maximum through portable documents, and still allow manual HP restoration.
Long Octopus text retains manual conditions and Keep controls at 320×568 and
1.6 text scale.

Raw XML and extracted reference data stay outside Git in
outputs/local-ordinary-familiar-evidence. Generic creature editing/temp HP,
spell linkage, automatic traits, original controlled-creature import and
complete Beta 5 parity remain open.
