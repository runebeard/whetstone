# Giant Hyena, Giant Frog and Giant Toad

These were the last three captured original form names without compiled blocks.
All 63 entries in the original Druid 8 selector now resolve to a block, with
64 suggested forms including recovery-only Crab. This is catalog coverage,
not proof of complete original behavior. Original CR/AC/movement metadata is
corroborated by the captured selector. Detailed abilities are reconstructed
from [SRD 5.2.1, pages 351–354](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf),
checked 1 December 2026; no new original individual exports were captured.

## Giant Hyena

Available at Druid class level 8: AC 12, STR 16/DEX 14/CON 14, Speed 50,
Perception +3, Darkvision 60/Passive 13. Bite is +5, reach 5, for
2d6 + 3 Piercing, or 4d6 + 3 on a critical.

Rampage is a separate 1/Day Bonus Action. Its confirmation requires the
current own turn and damage just dealt to a creature that was already
Bloodied. Making an attack or first reducing a healthy creature to Bloodied
does not qualify. Movement up to half current Speed and the eligible Bite
target are resolved at the table; no Disengage or immunity to Opportunity
Attacks is invented. It does not apply the triggering damage again.

Confirmation spends Bonus Action and the shared saved daily counter before
one Bite attack. Cancellation is free; a miss/natural 1 still spends both.
The separate result prompt rolls full Bite damage only on a confirmed hit,
with independent critical dice while preserving a previous Bite's pending
critical damage. It neither starts an Attack action nor multiplies through
Extra Attack, consumes an ordinary pending attack, or spends Action Surge.
An eligible Hunter may trigger Horde Breaker from the own-turn Rampage Bite,
with its existing once-per-turn/second-target handling. Rampage cannot recurse.

Used Rampage survives portable/session reload and turns without a recharge
roll. It uses the same per-form-instance daily lifecycle and Long-Rest-only
recovery described in OCTOPUS-INK-CLOUD.md. A spent Bonus Action blocks the
control without consuming its unused daily use.

## Giant Frog and Giant Toad

Both have AC 11, Speed 30/Swim 30, Amphibious breathing and Standing Leap
guidance (Long Jump 20/High Jump 10, with or without a running start).
Frog is eligible at Druid 2: STR 12/DEX 13/CON 11, Perception +2/Stealth +4,
Darkvision 30/Passive 12. Bite is +3 for 1d6 + 2 Piercing, with conditional
Medium-or-smaller Grappled/escape DC 11 guidance. Toad requires Druid 8:
STR 15/DEX 13/CON 13, Darkvision 60/Passive 10. Its +4 Bite rolls separate
1d6 + 2 Piercing and 2d4 Poison, with Grappled/escape DC 12 guidance.
Criticals double each rolled component without duplicating the modifier.

Swallow is a separate Action/available non-Magic Action Surge, requiring an
already grappled Small-or-smaller target for Frog or Medium-or-smaller for
Toad. It has no attack roll, save or immediate Acid damage. Cancellation
spends nothing. Completion preserves any remaining ordinary Extra Attack
budget and saves its Action cost through reload. The dialog/history provides
the target's replacement Blinded/Restrained conditions, Total Cover, the
no-Bite restriction while swallowing and death/escape/Prone consequences.
It never applies those target conditions to the player.

The Acid roller is explicitly table-confirmed passive damage, with no
additional Action/Bonus Action/Reaction or weapon/critical modifiers:
Frog deals 2d4 Acid at the end of its **next** turn after swallowing and
disgorges a survivor Prone; Toad deals 3d6 Acid at the end of **each** own
turn while the target remains inside and does not automatically disgorge it.
The confirmation requires a still-swallowed target, correct ending turn and
only one resolution for that ending turn. No damage runs automatically on
Next Turn, which starts an own turn and would be the wrong timing.

The later [Swallow tracking checkpoint](SWALLOW-TRACKING.md) adds saved
occupancy, Bite/second-Swallow restrictions, own-turn timing and duplicate
guards for tracked forms, plus legacy adoption and explicit departure/
Frog-survivor handling. Older untracked forms retain their manual path until
tracking is established. Target identity, HP, actual conditions, defenses
and escape still remain at the table. Exploration use, original cards,
known-form management/import conversion, and full device/parity work remain
open. This milestone restores the explicit Action and Acid assistance,
not those unimplemented workflows.

Readied Swallow is now supported separately: Ready offers a form-bound
grappled-target effect and prepays the Action. The saved plan survives a
portable/session round trip. Triggering confirms the same target restrictions
before spending Reaction and clearing the plan; cancellation preserves both.
An available Action Surge and pending Bite critical/D20 mode are retained.
Changed, reverted or otherwise unavailable forms reject a stale plan without
costs. Passive Acid is not offered as a readied Action. Six new checks and
twenty-six related Frog/Toad/Hyena checks passed with clean analysis.

Twelve Hyena tests and fourteen Frog/Toad tests passed; thirty existing
Octopus/Spider checks also passed with clean analysis. Coverage includes
original catalog coverage, gates, normal/critical dice and types, target
guidance, cancellation, exact costs, Extra Attack/Surge isolation, pending
criticals/modes, portable persistence, daily limits, misses, Horde Breaker
and narrow-phone large-text dialogs. Full-suite/Android results follow in PLANS.md.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, Rampage costs/single attack/daily state,
Swallow costs, separate Acid assistance and table-managed target guidance.
