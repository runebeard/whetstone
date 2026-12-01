# Saved known Wild Shape choices

Original Beta 5 observations in [ORIGINAL-HAWK.md](ORIGINAL-HAWK.md) show
the Druid 8 Manage Forms flow: eight choices, no ninth selection while full,
remove Riding Horse to show 7/8, add Hawk, then save. No Long Rest was
required by that observed UI. The captured selector's 63 names now all have
recovery blocks; this work restores the separate saved-choice workflow.

Capacity and CR/Fly gates follow the Beast Shapes table in
[SRD 5.2.1, page 42](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=42):
four choices from Druid 2, six from Druid 4 and eight from Druid 8. Druid class
level is used rather than total multiclass level. Existing form-specific
CR/Fly eligibility is shared with transformation and restored-state guards.
Replacement timing and permission for other sources remain table-managed,
consistent with the observed unrestricted management UI; the recovery app
does not invent a rest gate absent from that captured flow.

Manage known forms is available from Druid features and the transformation
picker. Search filters eligible built-in forms; checked choices can be
removed at capacity, while additional selections are disabled. Saving
requires exactly the current capacity. Other table-approved Beast names
can occupy slots, with their CR/Fly eligibility and statistics explicitly
resolved at the table. They do not create packs, authored classes or
invented creature statistics. Case/whitespace normalization and deduplication
use the canonical built-in form name where possible.

Choices are saved on the recovery character definition as
`knownWildShapeForms`, preserving them through copy/advancement, actual
Vault editing/reopening and portable export/import. This is a recovery
name-based field, not a decoder for the original app's form IDs/snapshots.
Malformed list types, non-string/blank/control-character/overlong entries
and oversized payloads fail clearly rather than silently losing choices.

New Quick Create and detailed-editor Druids start with an empty managed
list; Wild Shape opens setup when they reach its prerequisite. Existing
recovery saves with no field retain their table-managed chooser until
they save choices through Manage known forms. This avoids changing the
meaning of an older save without a chosen list. Empty managed and absent
legacy lists remain distinct through serialization.

For a managed character, transformation offers only eligible saved choices.
Typing another name cannot bypass that list or spend resources. An incomplete
list after gaining capacity, or a stale/ineligible list after a class-level
change, opens management before transformation. Saving returns to the
chooser; it never activates a form or spends a use by itself. Canceling
leaves the saved definition, form, HP/temp HP, resources and action budgets
unchanged. Editing choices during a transformation does not terminate the
already active form, even if it is absent from the newly saved list; the
new list governs subsequent transformations. Existing daily/recharge and
pending critical/D20 state remain intact.

Sixteen new tests and thirty-nine existing search/Quick Create/Tiger checks
passed with clean analysis. Coverage includes capacities, multiclass gates,
strict parsing and portable round trips, exact slot limits, cancellation,
the captured eight-form replacement sequence, typed bypass prevention,
empty/level-expanded/stale choices, table-approved names, active-form budgets,
pending criticals/modes, actual Vault editing and narrow-phone large-text
selection with scrollable filtered results.

This is reconstructed recovery behavior backed by the captured management
sequence and published limits. The subsequent bounded installed-APK check
is recorded in [KNOWN-FORMS-ANDROID-SMOKE.md](KNOWN-FORMS-ANDROID-SMOKE.md).
Original form-ID/import conversion, separate form HP/size cards, other remaining
abilities and full Druid/Beta 5 parity remain open.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd, licensed under
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are saved choices, capacity/eligibility controls, search,
creation setup, transformation gating and persistence compatibility.
