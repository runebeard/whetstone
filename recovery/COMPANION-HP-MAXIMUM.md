# Independent companion maximum HP editing

Added 3 December 2026 for existing SRD familiar and Otherworldly Steed cards.
Each expanded card offers its own HP maximum editor with a live preview.
Changing the maximum preserves the amount of missing HP, clamping current HP
at zero; zero does not remove the companion. Cancel and unchanged saves write
nothing. Whole-number limits remain 1–1,000,000, matching existing saved HP.

## Source evidence and reconstruction

The original synthetic Bat's Edit dialog exposes an HP field beside AC and
movement, confirming editing on a familiar rather than only an active form.
The source dialog was canceled and the temporary Bat removed; Brown Bear
remained 22/22. Raw snapshots remain local. No original vault/store was read.

Damage-preserving maximum changes were directly observed in the original
Brown Bear editor, documented in FORM-HP-MAXIMUM.md. The same rule is applied
conservatively to familiar/Steed records here. This run inspected/canceled the
Bat editor; it did not independently change a source familiar/Steed maximum.
The complete generic editor and exact original companion lifecycle remain open.

## Saved state and checks

Existing HP serialization already supports custom maxima, so no new model
field or migration is needed. Each change replaces only the selected immutable
record, retaining ID, canonical species/type/slot, conditions and reference
statistics. Character HP/temp HP, familiars, Steeds and Wild Shape stay separate.
Older dialogs cannot overwrite updated HP or recreate removed companions.

Sixteen new tests cover Explore/Combat independence, missing-HP previews,
portable reload, cancel/no-op writes, invalid values, the existing save limit,
zero clamps, stale updates/removal, pending Beast critical damage and narrow
large text. Seventy-two new/existing maximum/form/companion checks passed.
The shared form dialog retains its original defaults and existing tests.
Source custom/homebrew creation was not used. Full Beta 5 parity remains open.
