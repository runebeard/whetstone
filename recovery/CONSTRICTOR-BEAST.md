# Constrictor Snake and its separate saving-throw action

Constrictor Snake now has a suggested block from Druid class level 2. The
original selector corroborates its name, CR 1/4, AC 13 and movement. Physical
scores, skills, senses, Bite and Constrict are reconstructed from
[SRD 5.2.1, pages 346-347](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=346),
checked 30 November 2026. This is not an original exported creature record.

Bite uses +4 and 1d8 + 2 Piercing through ordinary weapon controls. It does
not apply Constrict's grapple. A separate `Constrict · Action` button asks
the player to confirm a visible Medium-or-smaller creature within 5 feet and
the result of its DC 12 Strength saving throw at the table. Cancellation
spends nothing. Success spends the Action and records no damage/effect;
failure spends it, rolls 3d4 Bludgeoning and records Grappled, escape DC 12.
Target defenses, visibility, position, escape and ending the grapple remain
table-managed. The player's HP and conditions are unchanged.

The save-based action has its own compiled definition and uses the ordinary
non-Magic Action/Action Surge budget. It cannot replace one remaining Extra
Attack attack, never consumes a Wild Shape use, and preserves spent budgets
through ordinary session persistence. It rolls damage only: no player D20,
weapon critical doubling or Strength attack damage bonus applies. A queued
D20 mode and a pending Bite critical remain available for the appropriate
later roll. Reversion, invalid class levels and ordinary action availability
control whether its button is shown/enabled.

Eight new checks and 49 prior Beast/search checks passed. They cover source
statistics and separate Bite/save definitions, cancellation, target save
success/failure, resources/HP, queued mode, reload/Next Turn, Extra Attack
exclusion, Action Surge costs, pending Bite critical and Rage separation,
reversion/level gates, actual Bite controls and phone/large-text dialogs.

There are now 51 suggested blocks, including recovery-only Crab. Thirteen
captured original entries still lack blocks. Remaining attack/card/known-form
work, exploration use, target management,
original import conversion and complete original/device parity remain open.
This workflow restores the standalone combat Constrict action; it does not
declare every original creature-action workflow complete.

## Readied saving-throw actions

The subsequent Ready integration offers Constrict alongside ordinary readied
weapons and movement. Ready spends the ordinary Action and saves a
form-bound effect with the described trigger. Portable character/session
round trips retain this plan. Triggering confirms the eligible target and
save result before spending a Reaction or clearing the plan. Cancellation
preserves both; a changed or lost form rejects the stale ability without
spending the Reaction. Success/failure uses the same target-save and damage
rules as standalone Constrict, with Reaction in the history. It never spends
another Action or an available Action Surge budget.

Five further checks plus 39 related Beast checks passed with clean analysis.
They cover the actual Ready picker, portable round trip, cancellation, both
save outcomes, Reaction/Action Surge/resource accounting, form-loss guards
and phone/large-text confirmation. This follows the normal reconstructed
Ready action rules; exact original UI/device comparison for Constrict
remains open.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping and explicit saving-throw action,
confirmation, budget, damage/history and compatibility handling.
