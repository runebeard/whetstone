# Lion, non-damaging saves and optional Multiattack replacement

Lion's captured original selector entry corroborates CR 1, AC 12 and Speed
50 feet. Its detailed profile is reconstructed from
[SRD 5.2.1, pages 356–357](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=356),
checked 30 November 2026, rather than an original individual Lion export.
It is available from Druid class level 8, with STR 17/DEX 15/CON 11,
Perception +3/Stealth +4 floors, Darkvision 60/Passive Perception 13,
target-confirmed Pack Tactics and Running Leap guidance.

Rend is +5 for 1d8 + 3 Slashing. Multiattack queues two Rends and can replace
at most one with Roar. The replacement has a separate button, consumes one
queued Rend on either save outcome and spends no further Action, Reaction,
Wild Shape use or dice. Cancellation preserves both the attack and the
optional replacement. A saved per-Multiattack flag prevents a second Roar
after portable reload or actual Vault editing. Completing/expiring the queue
clears that flag; a fresh Action/Action Surge Multiattack gets its own option.

Roar confirms one creature within 15 feet and its DC 11 Wisdom save at the
table. Failure records Frightened until the start of the Lion's next turn;
success has no effect. It rolls no player D20 or damage and never applies a
condition to the player. Target condition, position and expiry stay at the
table. A pending Rend critical and queued D20 mode remain intact.

Standalone Roar spends a normal non-Magic Action/available Action Surge.
It cannot consume a remaining ordinary Extra Attack attack. Ready can store
Roar, retain the plan through portable reload, and spend only Reaction after
target/save confirmation. It shares reaction-turn cleanup when Steady Aim
or an unused Multiattack queue is active. Cancelling preserves the plan and
Reaction. Save actions now support an explicitly absent damage expression;
Constrict retains its existing save/damage behavior.

Fifteen Lion checks plus 42 related Beast checks passed with clean analysis.
They cover source/gates, both save outcomes, cancellation, Roar before/after
Rend, exact attack/replacement limits, mode/critical preservation, separate
Action Surge Multiattacks, Extra Attack exclusion, invalid persisted flags,
portable/Vault retention, actual Ready picker and phone/large-text layout.
Full-suite/Android publishing results are recorded in PLANS.md afterward.

There are 55 suggested blocks, including recovery-only Crab; nine original
observed selector entries lack blocks. Other Beast abilities, original form
cards/known choices/import conversion and complete original/device parity
remain open. Running Leap and all target outcomes remain table-managed.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, optional attack replacement and saved
limits, non-damaging target saves, action costs and Ready integration.
