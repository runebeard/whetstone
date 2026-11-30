# Original Beta 5 weapon reference

Add Weapon now offers **Browse Beta 5 weapons** in the existing creation,
advancement and live weapon-editor entry points. Search the 39 original bundled
SRD entries by name/property, filter by category and preview damage, range,
properties, ammunition and the original mastery property. All data is generated
from the retained original APK export, not reconstructed from memory.

**Use weapon details** replaces the new draft for 37 dice-based entries. It
preserves dice, versatile dice, type, category, properties and numeric ranges.
The existing editor still uses manually supplied base attack and damage totals:
the attack field is deliberately cleared and must be filled, and an explicit
review is required before saving. Add applicable ability/item damage bonuses,
choose Strength use and enter the exact ammunition inventory stack name.
Automatic class bonuses such as selected Ranger Archery remain separate.
Choosing another template clears the prior confirmation and numerical choices.
Mastery starts unselected and remains subject to existing training/type limits.
Cancelling the preview/browser preserves the draft; existing edits stay manual.

Blowgun and Unarmed Strike retain their original fixed damage of 1 in the
reference. They cannot be used as editor templates because the current weapon
roll pipeline requires dice. No fake dice or silently unsupported formula is
introduced. Existing unarmed-strike actions remain available separately.

This restores catalog access and safe manual setup, not the original dynamic
ability/proficiency weapon model or full equipment/combat parity. Proficiency,
ability choice, magic-item modifiers and ammunition matching are reviewed by
the player. Original mastery text is a reference, not a training grant.

Source: `beta5-reference/original-installed-srd-packs.json`, exported from the
original Beta 5 bundled library in the owned emulator; SHA-256
`d51d5fcaf822522ac8cfc18c14f47a1256288c0a5706f33078cd6fe027cde619`.
Regenerate with `dart scripts/generate_beta5_weapon_reference.dart` from the
repository root. The generated file preserves all original weapon fields;
templates deliberately consume only the supported equipment details.

Attribution: SRD 5.2.1 by Wizards of the Coast LLC, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), available from
[the official SRD page](https://www.dndbeyond.com/srd). The preview displays this
attribution. Recovery changes are the search/filter, preview, manual editor
mapping, modifier-review requirement and unsupported-formula guard.

Eight focused tests cover exact original-data equality, every supported
template, fixed-damage preservation, combined search/filter, dirty-draft reset,
mandatory review/base attack, repeated selection, serialization/Archery,
cancellation, unchanged existing edits and narrow/large-text layouts. Full
original UI and device parity remain open.
