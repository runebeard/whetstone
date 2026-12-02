# Active form descriptions

On 2 December 2026, the installed original Beta 5 editor on the synthetic
Recovery-Druid-Eight Brown Bear offered name, kind, size/type, AC, maximum HP,
movement, senses, languages and notes. Through normal UI, the name was changed
to Recovery Bear and notes to Recovery note. Save displayed both changes on
the active card while Form HP stayed 22/22 and AC stayed 11. The source was
then restored to Brown Bear and the exact prior note, `Active Wild Shape;
character Hit Points retained`. Restored name, note, HP, senses and languages
were verified before force-stopping the original app. Raw UI captures remain
local outside Git; no original store or portable export was copied.

This bounded recovery slice adds a cancelable descriptive editor for active
built-in forms: display name, size, creature type, senses, languages and notes.
The canonical Beast key remains visible as Base form and continues to identify
attacks, reference statistics, eligibility and known-form choices. Saved size,
type and senses are descriptive/table-resolved; they do not replace combat
statistics. The details dialog retains the selected Beast's reference block.
Empty optional fields and multiline notes are supported; required text, lengths
and control characters are validated. Notes are data, never instructions.

Older saves have no synthetic override created on viewing or unchanged Save.
Cancel discards drafts. Changed descriptions survive session/portable reload,
actual Vault character editing, turns, encounter end and Short Rest. Fresh paid
transformations (including the same form), reversion, expiry, actual actor
incapacitation and Long Rest clear the prior instance's description. This uses
the recovery's established form-instance lifecycle; an original paid
transformation after renaming was not independently tested in this slice.
Stale drafts cannot restore an ended or replaced form.

Owner and form HP/maxima/conditions, action budgets, resources, canonical form
and pending critical damage remain separate. General companion editing, kind,
AC and movement editing, automatic condition effects, form temporary HP,
original IDs/import conversion and full Beta 5 parity remain open.

Verification results and installed APK scope are recorded after their checks.

Eighteen new checks and 54 related form HP/maximum/condition checks passed, with
clean analysis. Coverage includes strict malformed-input rejection, all six
fields in both modes, multiline notes, cancel/no-op/validation, portable and
actual Vault persistence, canonical known-form identity, pending critical damage,
fresh same-form reset, stale dialog rejection, rests, turns, encounter end,
expiry/reversion/incapacitation, foreign/class gates and narrow large-text access.

Milestone source `2ae59631b09d2d258b4f2e6c09caf69ced651e31` passed all 1,749
tests, clean analysis and Android identity/signature checks. APK SHA-256:
`addc0287d1fb9a730565c8006a85b41cc734414bb62e426f0fb0c941b0f27156`.
The exact installed APK passed cancel/save/six-field force-stop persistence,
separate canonical/HP/condition/budget checks and 1.6-font scrolling/unchanged
saving, with normal font restored. See FORM-DESCRIPTION-ANDROID-SMOKE.md for
bounded scope; full parity remains open. Source and tag are backed up on GitHub.
