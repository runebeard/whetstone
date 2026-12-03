# Original Otherworldly Steed inspection

Inspected 3 December 2026 in the original Beta 5 on synthetic Recovery-Druid-Eight.
Add companion or form offers an Otherworldly Steed builder, distinct from
custom creation. It has slot levels 2–9 and Celestial/Fey/Fiend choices.

Observed original previews (all eight Celestial levels):

| Slot | Type | HP | AC | Movement |
| ---: | --- | ---: | ---: | --- |
| 2 | Celestial | 25 | 12 | Speed 60 ft |
| 3 | Celestial | 35 | 13 | Speed 60 ft |
| 4 | Celestial | 45 | 14 | Speed/Fly 60 ft |
| 5 | Celestial | 55 | 15 | Speed/Fly 60 ft |
| 6 | Celestial | 65 | 16 | Speed/Fly 60 ft |
| 7 | Celestial | 75 | 17 | Speed/Fly 60 ft |
| 8 | Celestial | 85 | 18 | Speed/Fly 60 ft |
| 9 | Celestial | 95 | 19 | Speed/Fly 60 ft |
| 9 | Fey | 95 | 19 | Speed/Fly 60 ft |
| 2 | Fiend | 25 | 12 | Speed 60 ft |
| 9 | Fiend | 95 | 19 | Speed/Fly 60 ft |

Adding the level-9 Fey preview created Otherworldly Steed (Fey), kind Companion,
at 95/95 HP and AC 19 beside Brown Bear. It displayed Large Fey, speed/fly 60,
passive Perception 11, Telepathy 1 mile (works only with you), level-9 note,
Life Bond (same spell healing within 5 feet), Fey Step (1/Long Rest, steed/rider
teleport up to 60 feet), and a read-only Otherworldly Slam melee/reach-5-ft
reference. The Slam row was not clickable. The card had generic HP, Conditions,
Edit and Remove controls. Confirmed removal deleted the temporary Steed.

Celestial cards were also created at levels 2 and 9: Healing Touch (1/Long Rest),
one creature within 5 feet regains 2d8 + 2 and 2d8 + 9 HP respectively. A level-2
Fiend showed Fell Glare (1/Long Rest), DC 16 Wisdom save within 60 feet or
Frightened until the end of your next turn. The level-9 Fiend also retained DC
16 in the original. Its size/type, senses, telepathy,
Life Bond and read-only Slam matched the shared reference. These temporary
source cards were each removed through confirmation; Brown Bear stayed 22/22.
No source store/export was copied; custom/homebrew creation was not used.

## Reconstructed manual recording

Add Otherworldly Steed is available in Explore and Combat. Its cancelable draft
offers slots 2–9 and all three types, previews HP = 5 + 10 × slot, AC = 10 + slot,
60-ft walking and 60-ft flying from slot 4. Each committed card has a distinct
saved ID, separate bounded HP, live conditions and Keep/Remove confirmation.
Zero HP retains the card. Life Bond, type feature and Slam are reference text;
there is no creature attack roll, automatic healing, teleport or saving throw.
Healing Touch's slot interpolation follows the observed level-2/9 endpoints.
Fell Glare preserves the observed DC-16 reference; caster-specific DC behavior
is not verified or automated.

Cards save outside combat and through portable documents and Vault editing.
Legacy sessions without the new field remain unchanged. Parsing rejects bad
slots/types/IDs, mismatched HP identity, invalid conditions, duplicate IDs and
lists over 64. Immutable updates and stale-dialog checks protect other records.
Owner HP/resources/actions, familiars, Wild Shape identity/reference/HP/conditions,
card overrides and pending critical damage stay separate.

Manual records conservatively persist across turns, rests, actor incapacitation
and form changes until explicitly removed. The original's complete lifecycle is
not established; this does not grant Find Steed eligibility, cast the spell or
consume its slot. General creature editing, temp HP, spell linkage, automatic
traits, original controlled-creature import and full Beta 5 parity remain open.
Captures stay outside Git in outputs/local-original-steed-evidence.
