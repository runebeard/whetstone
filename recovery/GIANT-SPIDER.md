# Giant Spider and rechargeable saving-throw abilities

The original Beta 5 selector corroborates Giant Spider's name, CR 1,
AC 14 and Speed 30 feet. Detailed statistics and abilities follow
[SRD 5.2.1, pages 353–354](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=353),
checked 1 December 2026. This is not an original individual Spider export.

The form is available from Druid class level 8, with STR 14/DEX 16/CON 12,
Perception +4/Stealth +7 floors, Darkvision 60/Passive Perception 14 and
Climb 30. Spider Climb and Web Walker explicitly describe ceiling climbing,
web movement restrictions and location sensing through a shared web;
actual movement/contact remain table-managed.

Bite is +5 for 1d8 + 3 Piercing plus 2d6 Poison. The damage types retain
separate dice/totals and defenses. A critical doubles each component's dice
without duplicating the modifier. The Poison damage has no target save.

Web is a separate non-damaging Action with Recharge 5–6. Before spending
anything, confirm one visible creature within 60 feet and its DC 13 Dexterity
save at the table. Cancellation spends nothing. Either completed save
outcome spends the Action/available non-Magic Action Surge and recharge use.
Failure records Restrained until the web is destroyed, with AC 10/HP 5,
Fire Vulnerability and Poison/Psychic Immunity for the web object. Success
has no effect. Target/web conditions and destruction remain table-managed;
no player condition, attack roll, damage or invented escape check is added.

The shared recharge registry now handles weapon and saving-throw abilities.
The existing session counter key stays compatible with the Ape milestone.
Spent Web survives portable/session reload, remains unavailable with a fresh
Action, and rolls one d6 at the next own-turn/encounter boundary: 4 fails,
5 or 6 restores it. Completed rests restore it, including a Short Rest whose
only benefit is recharge. Ape's Recharge 6 behavior remains unchanged.

Ready offers Web and persists its form-bound plan. Triggering confirms the
target/save before spending Reaction and Web's recharge use; cancellation
preserves the plan and costs. An already spent Web blocks the trigger before
Reaction/plan consumption. Action Surge is not consumed by the Reaction.
Standalone/readied Web preserves queued D20 modes and pending Bite critical
damage, and never changes Multiattack accounting.

Eleven new checks and 44 existing Ape/Lion/typed-venom checks passed with
clean analysis. Coverage includes source/gates, both Bite critical outcomes,
both Web save outcomes/cancellation, reload and 4/5 recharge boundaries,
actual Ready picker/Reaction costs, blocked readied use, pending critical/
mode preservation, Short Rest recovery and narrow-phone large-text layout.
Full-suite/Android checkpoint results follow in PLANS.md.

There are 59 suggested blocks, including recovery-only Crab. Five captured
original selector entries lack blocks. Other Beast abilities, original
cards/known-form management/import conversion and full original/device
parity remain open. No raw original export or UI capture is added.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, typed Bite damage, target-confirmed Web,
shared save/weapon recharge, persistence and Ready handling.
