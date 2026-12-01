# Frog, Seahorse and distinct Bubble Dash actions

The original Beta 5 selector corroborates Frog and Seahorse names, AC,
ground/swim speeds and CR 0. Detailed physical scores, skills, senses and
abilities are reconstructed from
[SRD 5.2.1, pages 348–349 and 361](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=348),
checked 1 December 2026. These are not individual original creature exports.
Both suggestions are available from Druid class level 2.

Frog has STR 1/DEX 13/CON 8, AC 11, Speed 20/Swim 20, Darkvision 30/Passive
Perception 11, Perception +1/Stealth +3 floors and Bite +3 for fixed 1 Piercing
damage. Critical hits add no damage dice. Amphibious breathing and Standing
Leap distances (10-foot Long Jump/5-foot High Jump) are explicit table guidance.

Seahorse has STR 1/DEX 12/CON 8, AC 12, Speed 5/Swim 20, Passive Perception
12 and Perception +2/Stealth +5 floors. Its block has no listed weapon attack.
The compiled form now permits an absent primary weapon, so Seahorse shows no
invented Bite, retained owner weapon, Unarmed Strike or Multiattack. Reversion
restores the owner's weapons; stale readied weapons and foreign saved
Multiattack queues cannot manufacture an attack. Existing armed forms retain
their definitions and explicit non-null assertions in their source tests.

Seahorse's Bubble Dash is an **Action** to move up to its current Swim Speed
while underwater without Opportunity Attacks during that movement. Giant
Seahorse's existing version remains a **Bonus Action** for up to half current
Swim Speed. The two variants have explicit definitions, costs and descriptions.
Underwater confirmation occurs before spending anything; cancellation preserves
budgets and queued D20 modes. Action Surge can pay for Seahorse's non-Magic
Action, but an ordinary remaining Extra Attack attack cannot. No full-turn
Dash/Disengage condition, attack/damage roll, Wild Shape use or HP change is
added. Actual movement, Speed restrictions, breathing and later Opportunity
Attacks remain table-managed.

Ready offers Seahorse's Action as `Bubble Dash (underwater movement)`, persists
a form-bound plan, and spends only Reaction after underwater confirmation.
Cancellation preserves the plan/Reaction and an available Action Surge.
Changed forms reject stale movement plans; Giant Seahorse's Bonus Action is
not offered as a readied Action.

Nineteen new checks and fourteen existing movement/readied-save checks passed
with clean analysis. They cover source/gates, both fixed Bite outcomes, actual
search activation/resource costs, attackless UI, budgets/cancellation, mode
preservation, portable reload/Next Turn, Action Surge/Extra Attack, stale
weapons/plans, Retaliation, reversion, actual Ready picker and narrow-phone
large-text confirmation. Full-suite/Android results follow in PLANS.md.

There are now 57 suggested blocks, including recovery-only Crab. Seven captured
original selector entries lack blocks. Other Beast abilities, original cards/
known-form management/import conversion and full original/device parity remain
open. No raw original export or UI capture is added by this milestone.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, optional weapon support and distinct
movement-action confirmation, costs, persistence and Ready integration.
