# Manual familiar and Steed card AC/movement

Restored 3 December 2026 for existing SRD familiar and Otherworldly Steed cards.
The original generic Bat editor exposes AC, walking, flying and swimming fields;
source form-card editing verified independent AC/movement changes and explicit
zero versus blank speeds (FORM-CARD-STATS.md and FORM-FLY-SWIM.md). This slice
applies those manual-card controls to the restored independent companion records.

Each card has a cancelable AC/walking/flying/swimming editor. AC is 1–10,000;
movement is 0–10,000, with blank flying/swimming meaning None and zero retained
as zero. These are recovery validation bounds, not asserted original limits.
Default values come from the original creature/slot reference. A changed card
shows manual values and reference AC separately; canonical speed/traits remain
read-only. Manual values do not grant movement, casting eligibility, attacks,
check modifiers or changes to owner/Wild Shape summaries.

The optional saved cardStats overlay is canonical-name checked. Old records
without it retain defaults and are not rewritten by viewing or unchanged Save.
Legacy AC/walking-only overlays inherit reference optional movement in the draft
without adding keys on no-op Save. Explicit blank/zero movement is preserved.
Restoring reference values clears only the override. HP, custom maximum,
conditions, descriptions, IDs and Steed type/slot remain separate, and immutable
HP/condition/profile updates retain card overrides. Stale dialogs cannot overwrite
updated or removed records.

Nineteen new and 64 related checks passed with clean analysis: both kinds in
Explore/Combat, strict and mismatched parsing, all four fields, portable/actual
Vault editing, old missing fields/no-op/cancel/default reset, explicit blank/zero,
invalid values, separate state/costs/reference, stale updates/removal, pending
critical dice and 320×568 large-text access. The shared form editor keeps its
existing defaults and behavior. Original companion transactions beyond inspected
fields remain reconstructed from the verified generic form editing behavior.

Full generic kind/temp-HP editing, original controlled-creature import, spell
linkage, automatic traits and complete Beta 5 parity remain open. Custom packs
and homebrew creation were not used.
