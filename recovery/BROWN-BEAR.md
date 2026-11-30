# Brown Bear and mixed-weapon Multiattack

Brown Bear is available from Druid class level 8. Its captured original
selector entry corroborates CR 1, AC 11 and ground speed 40 feet. Physical
scores, climb speed, skills, senses and attacks follow
[SRD 5.2.1, page 346](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=346),
checked 30 November 2026. A subsequent individual export from the original
APK now directly corroborates its physical scores, AC, senses, two attacks,
damage formulas/types and Multiattack. The original Perception floor still
uses the SRD reference. See `BEAR-ANDROID-SMOKE.md` for capture provenance,
the locally retained export checksum and installed-Recovery checks. The
published comparison fixture contains only public creature statistics,
without the character envelope, IDs or live session data.

Forms can now expose multiple distinct weapons. Brown Bear has Bite +5,
1d8 + 3 Piercing, and Claw +5, 1d4 + 3 Slashing. Its Multiattack queues
exactly one of each, in either order. The confirmation and remaining status
name each queued attack. Exhausting one weapon's quota blocks further rolls
with that weapon while the other remains; export/reload preserves only the
unspent quotas. Ordinary Attack and Extra Attack accounting remain separate.

Conditional hit guidance belongs to the individual attack: only Claw
records that a Large-or-smaller creature falls Prone on a hit. Natural one
records no hit effect. Actual hits, target size and conditions remain
table-managed; no player condition is added. Damage and critical dice stay
specific to each weapon and keep their own damage types.

Ready offers both weapons, persists the chosen weapon and triggers one
Reaction attack. A changed/lost form rejects an unavailable readied weapon.
Retaliation also offers the form's current melee weapons and spends one
Reaction without consuming a Multiattack quota. Ready and Retaliation share
turn confirmation when Steady Aim or queued Multiattack attacks are active:
cancellation preserves costs and queue, a same-turn reaction preserves the
queue, and confirming another creature's turn discards unused attacks with
no Action refund.

Twelve new tests and 31 related Multiattack, Ready, Retaliation and Steady
Aim checks passed. They cover source/gates, both mixed-attack orders,
independent critical dice and damage types, exhausted-weapon blocking,
portable reload, normal Attack, per-weapon hit guidance, actual Ready
picker, stale readied weapons, cancelled/same/different-turn Retaliation,
reversion/owner weapons and narrow-phone large-text layout.

There are 54 suggested blocks, including recovery-only Crab. Ten captured
original selector entries lack blocks. Other Beast abilities, original form
cards/known choices/import conversion and complete original/device parity
remain open. Android/full-suite checkpoint results follow in PLANS.md.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, multiple-weapon UI, per-weapon quotas,
conditional effects, persistence and reaction-turn handling.
