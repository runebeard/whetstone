# Ape and saved attack recharge

Ape's original Beta 5 selector corroborates CR 1/2, AC 12 and Speed 30 feet.
Its detailed profile is reconstructed from
[SRD 5.2.1, page 344](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=344),
checked 1 December 2026. The recharge rule is in the same document on page
257: roll 1d6 at the start of a turn; the listed range restores the use,
and a completed Short or Long Rest also restores it. No original individual
Ape export is claimed.

Ape is available from Druid class level 4, with STR 16/DEX 14/CON 14,
Athletics +5/Perception +3 floors, Passive Perception 13 and Climb 30.
Fist is +5 for 1d4 + 3 Bludgeoning; Rock is a separate +5 ranged attack,
25/50 feet, for 2d6 + 3 Bludgeoning. Multiattack queues two Fists and
cannot substitute Rock. Rock availability, range/long-range Disadvantage
and actual targets/hits remain table-managed.

Rock starts ready. Making its attack, including a miss/natural one, expends
it before rolling. Another Action or Action Surge does not refill it.
Its normal/critical damage retains its own dice. Fist remains usable when
Rock is spent. Readying Rock prepays an Action but does not expend Rock
until the one Reaction attack occurs. A spent Rock blocks a readied trigger
before consuming Reaction or the plan.

The current form's spent rechargeable attacks persist independently of
combat Action budgets, through portable/session reload, actual Vault
definition edits and ending combat. Reopening never rolls recharge. Next
Turn, or starting a new encounter's first own turn, rolls one d6 for each
spent attack and records the result; only 6 restores Ape Rock. Unused
attacks roll nothing. Expiring the form first avoids pointless recharge
rolls. A current-form change/end clears its temporary recharge state.

Completed Short and Long Rests restore recharge uses; cancellation preserves
them. The rest confirmation explicitly lists expended Beast attacks as a
benefit so a Short Rest can be completed even when no ordinary resource
needs recovery. Recharge attempts themselves spend no action, Wild Shape
use or HP/temp HP. Normal rest recovery retains its existing behavior.

Sixteen new tests and 47 existing Multiattack/Brown Bear/Frog/Seahorse
checks passed with clean analysis. Coverage includes source/gates, malformed
and stale saved uses, independent critical dice, misses, blocked second
Actions/modes, exact Multiattack recipe, both recharge results, portable/
Vault/encounter persistence, both rests and cancellation, actual Ready
picker/Reaction budgets, form loss/expiry and narrow-phone large-text UI.
Full-suite/Android milestone results follow in PLANS.md.

There are 58 suggested blocks, including recovery-only Crab. Six captured
original selector entries lack blocks. Other Beast abilities, original
cards/known-form management/import conversion and full device/parity work
remain open. Recharge rolls follow explicit app turn boundaries rather than
elapsed wall-clock time or background timers.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, per-weapon recharge state, costs,
turn/rest recovery, persistence, Ready and compatibility handling.
