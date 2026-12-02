# Wild Shape reference cards

The subsequent [manual form HP restoration](FORM-HIT-POINTS.md) adds separate
saved HP controls to the active card. Reference statistics remain read-only;
the original card-only milestone scopes below predate that extension.

Combat and Exploration now show a read-only card for an eligible active built-in
form: size, creature type, stat-block HP, AC and Speed, with a scrollable details
dialog for physical scores, senses, attacks and traits. Both the transformation
chooser and Manage known forms show reference HP/size and offer an independent
Preview button. Preview remains available when the known-form list is full and
returns to the same draft/search without selecting or transforming.

The reference registry covers all 63 names in the captured original selector and
the recovery-only Crab. Size and HP for the uncaptured profiles are reconstructed
from [SRD 5.2.1, pp. 344–364](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=344);
each entry retains its page. These values are not independently captured Beta 5
stats for every form. The two exact original individual exports corroborate
Tiger (Large Beast, maximum HP 30) and Hawk (Tiny Beast, maximum HP 7).
Hawk deliberately overrides the published 1-HP Hawk; the original has the
Blood Hawk-like profile documented in [ORIGINAL-HAWK.md](ORIGINAL-HAWK.md).
The source exports and their integrity hashes are unchanged.

Reference HP is not a second live damage pool. Existing character HP/temporary
HP, form AC/physical-stat application and all paid costs retain their established
recovery behavior. The card and details explicitly distinguish the reference.
Unknown table-approved names receive no invented metadata or preview, and
expired/class-ineligible built-in forms receive no active card. Original separate
controlled-creature HP editing, IDs/import conversion and complete card/workflow
parity remain open.

Twenty new checks cover all-name registry coverage, exact exported Hawk/Tiger
metadata, Combat and Exploration, portable reload, no writes/dice/costs on viewing,
real HP-dialog damage, expiry/Fly/unknown guards, transformation after preview,
full-count preview, unsaved replacement preservation, unknown-name behavior and
narrow-phone large-text layouts. All 84 focused/related checks and static
analysis passed. Installed-APK verification and the full-suite/Android milestone
are tracked separately after publication.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd, licensed under
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are the original Hawk override, source mapping, read-only cards,
safe previews and live-state compatibility.


## Expanded table reference

The shared dialog also exposes the existing form skill modifiers, saving-throw
modifiers, damage resistances, conditional on-hit guidance and complete
save-action/Swallow rules. These are creature reference values, explicitly
labelled Beast skills/saving throws, not replacements for the Druid's combined
live check modifiers. This makes Web object AC/HP/defenses and Swallow's target
size, cover, Acid and exit guidance available before transformation as well as
from the active card. It grants no action, attack, target condition or damage.

Nine additional checks and 36 card/known-form checks passed with clean analysis.
They cover the exact Hawk skill reference, Pony save, Badger resistance, full Web
and Frog/Toad rules, attackless Seahorse's real skills without fabricated saves,
Web preview cancellation without writes/dice/costs and expanded Swallow details
on a narrow large-text phone. No new combat automation or original import support
is claimed by this reference-only extension.

The initial card milestone was verified at `dd13262aabc7dac95673c646e14b8fc7f86673b8`
with all 1,664 tests, clean analysis and Android package/label/signature checks.
Preserved APK: `Whetstone-recovery-druid-form-reference-cards-2026-12-01-debug.apk`,
SHA-256 `11475865f83449a140610e8b16b7657b8c2df6a2498695da92f8a0f1ffaf2ab8`.
The recovery branch and milestone tag were backed up on GitHub.

## Preview focus correction

Installed Android testing reproduced the search keyboard reopening when a
preview closed, even after the user had hidden it before preview. The shared
preview helper now explicitly releases the search focus before pushing the
reference dialog. The query, selected/draft forms and live session remain intact.
Four failures reproduced before the fix; all four and 45 related checks passed
after it with clean analysis. Tests deliberately use real taps rather than the
generic test helper that would otherwise hide this focus defect.

The expanded-reference milestone `4938ff071dffd4a6e4d099463da04a817fef8fa3`
passed all 1,673 tests, clean analysis and Android package/label/signature checks.
Its immutable APK SHA-256 is
`c2836f73f3a96ea1c78a6d3f2f34681e11baf70876ad4aa9ccf72d0339e6faa3`;
the recovery branch and milestone tag are backed up on GitHub.
Installed scopes and the first APK's real HP/reload checks are in
[FORM-REFERENCE-ANDROID-SMOKE.md](FORM-REFERENCE-ANDROID-SMOKE.md).
