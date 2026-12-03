# Descriptive familiar and Steed editing

Restored 3 December 2026 for existing official familiar and Steed cards.
Editors save display name, size, creature type, senses, languages and notes.
Original generic Bat editing exposes descriptive fields; original Brown Bear
name/note changes were also directly observed, as recorded in FORM-DESCRIPTIONS.md.
This recovery uses separate validated fields rather than reproducing the entire
original generic editor layout or kind/stat editing.

The saved description is an optional overlay keyed to the canonical creature
name. Old records omit it and retain exact existing defaults. Invalid fields,
control characters and mismatched canonical names are rejected. Default/no-op
saves and Cancel write nothing; restoring default values clears the overlay.
Notes are additional descriptive notes; original read-only traits/attacks remain
reference data. Size/type/senses/language descriptions do not grant rules or
modify casting eligibility, attacks, proficiency, damage or reference statistics.

Named cards show their original familiar/companion identity explicitly. Renamed
removal confirmations use the displayed name. HP, custom maximum, conditions,
IDs, Steed slot/type and reference data stay separate. Immutable HP/condition
updates retain descriptions; stale editors cannot overwrite changed or removed
records. Companion descriptions persist through portable documents and actual
Vault character editing. Existing form description behavior retains its defaults.

Seventeen new checks pass with clean analysis, alongside 77 existing related
checks (93 together before the additional mixed Vault check). Coverage includes
all six fields in Explore/Combat, strict parsing, old no-profile records,
portable/Vault persistence, no-op/cancel/default reset, independent pools,
stale changes/removal, pending Beast criticals and narrow large text.

Custom packs/homebrew creation remain outside this work. Kind/AC/movement/temp HP
editing for general companions, original import, spell linkage, automatic traits
and complete Beta 5 parity remain open.
