# Saved Swallow occupancy and turn limits

Giant Frog and Giant Toad previously had table-confirmed Swallow/Acid
assistance without a saved target slot. This checkpoint adds one occupied
slot per active form, Bite/second-Swallow restrictions, saved digestion
limits and a safe path for earlier recovery saves.

The original selector corroborates the forms, not these detailed automation
rules. Target sizes, Bite restrictions and distinct Acid behavior are
reconstructed from [SRD 5.2.1, pages 351 and 354](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf).
No original-app NPC tracking or controlled-creature import format is claimed.

## Tracking and costs

A fresh transformation into either form starts an empty tracked slot.
Confirming a valid standalone or readied Swallow records occupancy only
after its existing Action/Action Surge/Reaction cost is paid. Cancellation
does not occupy the slot or spend anything. A second Swallow is unavailable
while occupied. Ordinary and readied Bite attempts are blocked before
attack dice, costs or readied-plan consumption; Berserker Retaliation cannot
offer the occupied form's Bite. Damage for a previously rolled Bite remains
resolvable, including its pending critical, without representing a new attack.

The compact session record stores only form name, occupancy, a zero/one
own-turn wait and whether Acid is resolved. It contains no NPC identity,
HP, defenses or automatically applied player conditions. The record survives
session/portable reload, actual Vault editing, combat end and encounter
restart. Foreign trackers normalize to an empty tracked slot rather than
silently opening the old untracked path. Class-ineligible, incapacitated,
reverted, expired or newly replaced forms discard their old tracker without
refunding costs. Malformed types and impossible saved timing fail clearly.

## Acid timing

Giant Frog waits until its next own turn; beginning that turn enables the
ending-turn confirmation without rolling damage automatically. Once resolved,
its Acid stays spent for that swallowed target through later turns/reloads.
The flag is saved before the outcome dialog. The player resolves defenses
and survival at the table: a confirmed survivor is disgorged Prone and the
slot clears; a killed target or deferred outcome leaves the slot occupied
and cannot duplicate the roll. The existing 2d4 roller remains separate
from weapon damage and critical dice.

Giant Toad can resolve its separate 3d6 Acid once at each own turn's end.
The saved flag blocks a duplicate roll through reopening or restoring an
Action. Next Turn or the first own turn of a new encounter resets the flag
without rolling damage or freeing the target. A new encounter never refills
the Frog's completed one-time digestion. Both controls still require actual
ending-turn/target eligibility confirmation; the app does not model an
initiative end-phase or NPC defenses. Acid spends no additional action and
preserves queued D20 modes and previously pending Bite critical damage.

Short Rest preserves occupancy and digestion state; it is not an own-turn
boundary. The rebuild's existing Long Rest ends Wild Shape, which clears
its tracker. Canceling either rest preserves the current record.

## Target departure and older saves

Target left → Clear Swallow requires confirmation that a departure was
already resolved under the rules at the table. It updates only tracking,
restores Bite eligibility and spends/refunds no action or resource. It does
not grant a free escape/disgorgement or move/change conditions on an NPC.

An earlier active-form save with no tracker remains explicitly table-managed
until a new Swallow, fresh transformation or adoption of an existing target.
The old manual Acid path remains available in that compatibility state.
Track an existing swallowed target confirms that the target was previously
swallowed and its costs already paid, then records waiting/due/already-resolved
timing without charging again. Once a tracker exists, an empty slot cannot
use that migration path to bypass a new Swallow Action. NPC identity, actual
conditions, defenses, escape and outside-combat elapsed-time adjudication
remain at the table. Separate original form cards/import and full parity
remain open.

## Deferred Frog outcomes

After Acid has been recorded for an occupied Frog slot, Resolve Frog Swallow
outcome reopens the same survival/disgorgement decision, including after a
portable/session reload. It refers the player to the recorded Timeline
damage rather than inventing a new total. Reviewing/canceling rolls no dice,
does not spend/refund actions, and does not reopen the Acid use. Confirming
survival clears the slot and records Prone/disgorgement guidance; confirming
a killed target or deferring again retains occupancy and the spent Acid flag.
The control is absent for empty/untracked Frogs and Toads. A changed or
cleared form cannot complete a stale outcome dialog. Seven new checks and
fifty-one related checks passed with clean analysis, including cancellation,
actual damage → defer → portable reload → outcome completion, killed-target
limits, absent controls and narrow-phone large-text layout.

Thirty-one new checks and forty-six existing Frog/Toad/Ready/fresh-instance/
known-form checks passed with clean analysis. Coverage includes strict state
decoding, new/legacy/occupied forms, both digestion schedules/outcomes,
duplicate prevention, cancellation, portable/Vault/encounter persistence,
both rest outcomes, readied attack/ability/Retaliation blocking, manual
departure, form lifecycle cleanup, pending critical/mode isolation and
narrow-phone large-text outcome handling. Full-suite/Android results are
recorded in PLANS.md.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd, licensed under
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are saved occupancy, attack restrictions, timing/duplicate
guards, explicit outcomes, migration and persistence.
