# Octopus forms and daily Ink Cloud

The original Beta 5 selector corroborates Octopus and Giant Octopus names,
CR, AC and walking speeds. Detailed statistics and abilities are reconstructed
from [SRD 5.2.1, pages 352 and 357–358](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf).
These are not individual original character exports or certified original UI behavior.

Octopus has AC 12, STR 4/DEX 15/CON 11, walking Speed 5/Swim 30,
Perception +2/Stealth +6, Darkvision 30/Passive Perception 12, Compression
and underwater-only Water Breathing. Tentacles are +4, reach 5, for fixed
1 Bludgeoning; critical hits do not invent damage dice.

Giant Octopus is available at Druid class level 8: AC 11, STR 17/DEX 13/CON 13,
walking Speed 10/Swim 60, Perception +4/Stealth +5, Darkvision 60/Passive 14.
It breathes underwater and can hold its breath for one hour outside water.
Tentacles are +5, reach 10, for 2d6 + 3 Bludgeoning, or 4d6 + 3 on a critical.
Conditional hit guidance describes Medium-or-smaller Grappled (escape DC 13),
all eight tentacles and Restrained while Grappled. Actual hits, target size,
tentacle occupancy and escape remain table-managed; player conditions are untouched.
Its melee reach now qualifies for Berserker Retaliation against a triggering
creature within 5 feet. Ape's ranged Rock remains excluded.

Each form has Ink Cloud (1/Day), a Reaction with a separate explicit trigger:
Octopus requires a creature ending its turn within 5 feet while the Octopus
is underwater; Giant Octopus requires taking damage underwater. Incoming
damage must be entered separately, so using the Reaction never applies it twice.
The confirmation describes a centered 5-foot or 10-foot Cube respectively,
movement up to current Swim Speed, and Heavy Obscurement for up to a minute
or until strong current/similar dispersal. Movement, speed restrictions,
visibility and Opportunity Attacks remain table-managed. No whole-turn Dash,
Disengage, player Blinded condition, area timer or target tracker is fabricated.

Canceling is free. Confirming spends only the shared Reaction and this form's
daily use; Action, Bonus Action, HP/temp HP, resources, modes and dice are
untouched. The used state survives session/portable reload, Vault editing,
own-turn reset and combat end/restart. It does not roll a recharge d6.
SRD limited-use rules restore 1/Day uses after a completed Long Rest, unlike
recharge abilities that also recover on Short Rests. A Long Rest whose only
benefit is daily recovery is actionable; cancellation preserves the use.

Daily counters belong to the active form instance in this reconstruction.
Ending/changing/expiring or incapacitating the form clears its counters;
a fresh transformation begins a fresh stat block. This policy is documented
explicitly because the selector evidence does not establish the original
app's daily-counter lifecycle. Original import/card/known-form parity remains open.

Nineteen new tests and forty related Ape/Brown Bear/Giant Spider checks passed,
with clean analysis. Coverage includes source metadata/gates, normal/critical
damage, cancellation and exact costs, both rest types, only-benefit recovery,
portable/Vault/encounter persistence, malformed/stale state, expiry,
shared Reaction/Retaliation and narrow-phone large-text confirmation.
Full-suite and Android checkpoint results are recorded in PLANS.md.
There are 61 suggested blocks including recovery-only Crab; the three remaining
captured original entries without blocks are Giant Frog, Giant Hyena and Giant Toad.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes include form mapping, Ink Cloud confirmation, daily use
persistence/rest handling and compatibility with shared Reactions.
