# Independent ordinary SRD familiar cards

On 2 December 2026 the original Beta 5 synthetic Recovery-Druid-Eight's Add
companion or form menu offered Add from SRD, Create custom and Otherworldly
Steed. Custom creation was not used. The SRD picker listed eleven ordinary
Beast familiar forms before special entries: Bat, Cat, Frog, Hawk, Lizard,
Octopus, Owl, Rat, Raven, Spider and Weasel. Their displayed HP/AC/movement
matches the existing recovered Beast profiles, including original Hawk HP 7.
Special entries (including Imp, Pseudodragon, Quasit, Skeleton and Sphinx of
Wonder) were observed but remain outside this bounded ordinary-Beast slice.

Selecting Bat immediately added a separate Familiar card beside Brown Bear,
without a casting or resource prompt. Expansion showed Tiny Beast, HP 1/1,
AC 12, speed 5/fly 30, Blindsight 60 ft/passive Perception 11, Languages None,
Bite reference, Conditions/Edit/Remove. Lose 1 HP retained the Bat at 0/1;
it was not automatically deleted. Remove opened a Keep/Remove confirmation
warning that its live HP and conditions would be lost. Confirmed removal
deleted only the temporary Bat; Brown Bear remained at 22/22 and AC 11.
The source was restored and closed. A Steed preview was inspected/canceled
without adding one. Raw captures stay outside Git in
outputs/local-original-companion-evidence; no store or export was copied.

The recovery adds manual ordinary SRD familiar recording in Explore and Combat,
with separate stable IDs, current/max HP, reference AC/size/movement/senses,
individual manual conditions, zero/max bounds and confirmed removal. Multiple
cards of the same species retain separate identities. Adding is explicitly
recording an existing familiar; summoning, eligibility and costs are resolved
at the table. These controls do not cast Find Familiar, charge a slot/action,
create Druid Wild Companion state, or grant Beast attacks to a familiar.

An optional session list persists outside combat, portable exports, actual Vault
editing, turns, rests, class changes, Wild Shape replacement/reversion and actor
incapacitation. These manually recorded cards remain until explicit removal;
source rest/lifecycle behavior was not independently exercised, so automatic
spell/dismissal linkage is not claimed. Druid's existing named Wild Companion
feature remains separate. Older sessions create no list on viewing or canceled
addition. Malformed/mismatched/duplicate-ID/oversized records are rejected.
Stale condition/removal dialogs cannot recreate a deleted or discard an updated
record. A 64-card bound is a recovery validation limit, not a claimed original
limit. Owner HP/conditions/resources/budgets and all active-form trackers,
descriptions, movement and pending critical damage stay independent.

Nineteen new checks and 103 existing related form checks passed with clean
analysis: exact ordinary profiles, strict immutable parsing, empty/cancel,
both modes, zero/max, duplicate species, live isolated conditions, confirmed
removal, criticals, fresh-form/incapacitation/turn/encounter/rest persistence,
actual Vault/portable state, non-Druid availability, cap/stale guards and narrow
large-text access. The final Android build/installed scope follows separately.

Special familiar profiles, familiar editing/reference actions/temp HP, Steed,
automatic spell lifecycle, custom creation and original controlled-creature
import conversion remain open. Full Beta 5 parity is not claimed.

A second source-only Bat check selected Blinded and Done: the condition appeared
on that familiar's card while Brown Bear retained 22/22. The temporary familiar
was removed through confirmation and the original app closed. Captures remain
local. The first full verification caught 15 existing navigation failures caused
by inserting an empty familiar section above Explore's Combat button. Familiar
cards were moved below Skills in Explore and below Saving Throws in Combat;
102 familiar and existing widget/navigation checks then passed. The final
source layout is included in the repeated full milestone verification.

The initial ordinary-card source `7fdffd555c3b639b403f334825636b7a63dc2e8a`
passed all 1,799 tests, clean analysis and Android identity/signature checks,
with preserved APK SHA-256
`35c2b043dc3e86963c0b519eb3bceb749923e216bc249032eb66f95c45d67175`.
Source/tag are backed up on GitHub. Installed upgrade retained prior state, but
its final Add familiar button overlapped Android's navigation bar. The tap hit
Back and opened Exit Character; Stay retained the character. This APK is not
claimed to have passed the complete installed familiar flow.

Combat and Explore scrolling now include bottom system-bar space where needed.
A new 360×640/48-pixel-navigation-bar test scrolls to the final Combat control,
asserts its lower edge stays above the bar and opens the actual familiar picker.
All 103 familiar/navigation checks passed with clean analysis. Final full
verification and installed comparison use a separate navigation-fix milestone.

Final installed checks completed on 3 December 2026 using corrected source
`e6243073623627b8271b7e08e0d10a14890c1901`: all 1,800 tests, clean analysis,
Android checks and GitHub backup passed. APK SHA-256:
`25a1e0d25b38590644a2a7fd3189c0a595a6332a844584f96d00abae4cfa4f19`.
The final button cleared the system bar and opened the picker; Bat add/0/1 HP,
isolated Blinded save/restart, 1.6-font controls, Keep/confirmed removal passed.
Normal font and prior owner/form/cost state were retained, and the test familiar
was removed. See SRD-FAMILIARS-ANDROID-SMOKE.md for exact scope and remaining gaps.
