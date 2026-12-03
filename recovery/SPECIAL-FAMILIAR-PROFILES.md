# Complete original SRD familiar picker coverage

On 3 December 2026 the original Beta 5 picker was inspected through its final
row. Its eleven ordinary familiar forms are followed by seven more entries:

| Form | HP | AC | Size/type | Movement |
| --- | ---: | ---: | --- | --- |
| Imp | 21 | 13 | Tiny Fiend (Devil) | 20 ft., fly 40 ft. |
| Pseudodragon | 10 | 14 | Tiny Dragon | 15 ft., fly 60 ft. |
| Quasit | 25 | 13 | Tiny Fiend (Demon) | 40 ft. |
| Skeleton | 13 | 14 | Medium Undead | 30 ft. |
| Sphinx of Wonder | 24 | 13 | Tiny Celestial | 20 ft., fly 40 ft. |
| Sprite | 10 | 15 | Tiny Fey | 10 ft., fly 40 ft. |
| Venomous Snake | 5 | 12 | Tiny Beast | 30 ft., swim 30 ft. |

Each was added separately to the synthetic Recovery-Druid-Eight, expanded to
read its size/type, senses and languages, then removed through the original
confirmation before the next inspection. Final Brown Bear remained at 22/22
and AC 11 with no remaining test familiar, and the original app was closed.
No original store or export was read. Raw snapshots remain outside Git in
outputs/local-special-familiar-evidence.

Source senses/languages were retained, including Imp's magical-darkness
qualification and Common/Infernal; Pseudodragon's Blindsight/Darkvision and
understood-but-unspoken languages; Skeleton's inability to speak; Sprite's
passive Perception 13 and Common/Elvish/Sylvan; and the Sphinx's Celestial/Common.
These are reference labels, not automated traits or language grants.

The recovery now includes all 18 observed picker entries. Familiar card
references are separate from Beast-only Wild Shape definitions, preserving
Fiend, Dragon, Undead, Celestial and Fey labels instead of coercing them to
Beast. The picker asks the player to confirm special-form eligibility and
summoning/costs at the table. It records existing familiars without granting
Pact features, spells, resources, Wild Shape choices or monster attacks.

Older ordinary familiar IDs/HP/conditions keep the same serialized structure.
New profiles use the existing independent HP, condition, removal and persistence
flow. Thirteen new checks plus all 20 existing familiar checks passed: exact
source metadata/order, immutable references, each special entry's real add/
damage/portable reload and type/language display, unchanged legacy records,
no Wild Shape/attack grants, mixed-card isolation, cancellation and long-name/
language access on a narrow large-text phone. Final analysis/build/device
results follow separately.

This completes the observed picker-entry coverage, not full familiar or Beta 5
parity. Trait/action automation, full ordinary reference details, familiar
editing/temp HP, Steed, spell-linked lifecycles and original import remain open.
Custom creation and homebrew tooling remain outside the active scope.

An additional end-of-list swipe left the original picker unchanged, with
Venomous Snake still the final row. The final read-only picker was canceled
and the original app closed. Analysis is clean; all 33 focused familiar checks
passed before the full milestone build.

Milestone source `5d8832104b99e3b3c8445040d5e4e0d3b8cc7e46` passed all 1,813
tests, clean analysis and Android checks, with source/tag backed up on GitHub.
APK SHA-256: `d89be8414b7b02f0658867f6bbcf9001b16d4a0b798fb32d6068023e1d7f2e27`.
Installed checks confirmed special type/language display, independent Imp and
Pseudodragon damage/conditions through restart, large-text long-language access,
selective removal, final picker entry/cancel and owner/form/cost preservation.
Normal font was restored and both test cards removed. See
SPECIAL-FAMILIARS-ANDROID-SMOKE.md for scope; full parity remains open.
