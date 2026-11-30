# Exact original Hawk recovered

The earlier Hawk mismatch is resolved by an individual original Beta 5
export, not by substituting the SRD Hawk. On 30 November 2026, the owned
`WhetstoneRecoveryTest` emulator reopened synthetic `Recovery-Druid-Eight`,
ended Tiger form, and opened Wild Shape's Manage Forms. With eight forms
selected, selecting Hawk did not increase the count. Removing Riding Horse
showed `Choose 1 more · 7/8`; selecting Hawk restored eight. Saving returned
to the known-form chooser, which displayed Hawk HP 7, AC 12, Speed 10 ft and
Fly 60 ft. No Long Rest was required by the observed management flow.

After activating Hawk, its expanded original card showed Tiny Beast,
Passive Perception 16, Pack Tactics, Perception +6 and Beak +4 for 1d4 + 2
Piercing, replaced by 1d8 + 2 against a Bloodied target. The normal Transfer
→ Export Character UI was used to select **only Recovery-Druid-Eight**.
The raw individual export was validated for format, character identity and
the single Hawk creature before saving. No whole character store, vault
backup or unrelated private file was read or copied.

Retained exact export:
`beta5-reference/original-druid8-hawk.character.json`, 69,652 bytes,
SHA-256 `074f9003e874108b42a05cfb1929f883b6de7490d737001c45a8dbefaec92068`.
The original card screenshot is `beta5-reference/original-hawk-card.png`.
The owned emulator was shut down gracefully after collection.

The export confirms STR 6, DEX 14, CON 10, INT 3, WIS 14, CHA 5, maximum and
current creature HP 7, AC 12 and the visible attacks/traits. Its profile is
Blood Hawk-like, with the original Hawk name and Tiny size. This differs
from SRD 5.2.1's Hawk (AC 13, different physical/attack statistics); preserve
the direct Beta 5 evidence when restoring this entry. The original selector
fixture was not rewritten to hide the discrepancy.
The saved known-form ID is `dnd-2024-familiar-hawk`.

The recovery suggestion now uses the exported physical/attack statistics,
senses, skill minimum, Pack Tactics and target-confirmed Bloodied damage
through existing workflows. Fly Speed requires Druid class level 8,
including typed-name and loaded-state guards. The list now contains 52
blocks; 12 captured original entries still lack blocks. Original separate
form-card HP/size, known-form management, import conversion and complete
UI/device parity remain open. The old-schema export is evidence and still
requires conversion before recovery import.

Three new checks and 29 prior Beast/search checks passed with clean analysis:
exact exported statistics/actions, actual name-search activation, ordinary
use/Bonus Action costs, Pack Tactics, Bloodied critical dice and typed-name
Fly gating. This restores the observed original profile rather than
claiming a new native check of the recovery APK.

The original built-in reference identifies SRD 5.2.1 by Wizards of the Coast
LLC, available at https://www.dndbeyond.com/srd and licensed under
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are the evidence capture, explicit original-profile mapping
and compatibility verification.
