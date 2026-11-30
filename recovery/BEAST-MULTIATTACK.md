# Black Bear and saved Beast Multiattack

Black Bear is available from Druid class level 4. The captured original
selector corroborates its name, CR 1/2, AC 11 and movement. Its physical
scores, skills, senses, Rend and two-Rend Multiattack are reconstructed from
[SRD 5.2.1, page 345](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=345),
checked 30 November 2026. This is not an original exported creature block.

The combat Multiattack button confirms and spends one non-Magic Action
(or an available Action Surge), then queues exactly two Rends. Each attack
and damage roll uses the existing controls independently. Cancelling the
confirmation spends nothing. Ordinary Rend remains an ordinary Attack;
it does not start Multiattack. Readying Rend grants one Reaction attack.

The saved per-weapon queue is separate from Extra Attack. Finishing it
does not consume separately remaining Attack-action attacks, and Extra
Attack does not multiply it. The queue survives session and portable export
reloads and actual Vault definition editing, including when only Action
Surge paid for it and the normal Action remains available. A pending queue
cannot be replaced or refilled by starting another Multiattack.

Unused attacks clear on own/different-turn boundaries, form loss/change,
incapacity, expiry, completed rest, combat end and manual Action reset.
Loaded unpaid, excessive, foreign-weapon, expired or ineligible queues are
discarded. A readied Rend asks whose turn it is when a queue is pending;
only the different-turn choice discards those unused attacks. It never
consumes a queued Rend or grants extra readied attacks.

Multiattack does not trigger Attack-action Nick handling. Horde Breaker
still uses its existing once-per-own-turn target-confirmed weapon-attack
workflow and does not consume another queued Rend. Its trigger is an
attack with a weapon, rather than specifically the Attack action; see the
[official Ranger rules](https://www.dndbeyond.com/classes/2190882-ranger?page=5).
Targets, positioning and actual hits remain table-confirmed.

Sixteen new checks and 30 related Beast/Horde Breaker checks passed with
clean analysis. Coverage includes source/gates, malformed and stale saved
state, cancellation, independent critical damage, exact attack limits,
Action Surge/Extra Attack, portable reload, real Vault editing, turn/form/
incapacity/expiry cleanup, readied reactions, Horde Breaker and phone layout
with large text. Full-suite and Android milestone results are recorded in
PLANS.md after publishing.

There are 53 suggested blocks, including recovery-only Crab; 11 captured
original selector entries lack blocks. Mixed-weapon Multiattack, remaining
Beast abilities, original form cards/known choices/import conversion and
complete original/device parity remain open.

## Expired restored forms

A later boundary check reproduced four failures: a loaded or live zero/
negative duration could retain the form and its physical/attack benefits.
Normalization now ends an expired, incapacitated or class-ineligible known
form before applying benefits and persists that cleanup after opening.
The Multiattack validator also rejects negative durations. Action costs,
HP/temp HP and resources are preserved; stale queues and optional-save
replacement flags clear with the form. An absent duration on a valid older
manual form remains supported. Six new checks and 54 related Beast checks
passed; the four reproductions now pass, with clean analysis. This extends
expiry handling to restored state rather than changing a valid form's length.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping and explicit Multiattack confirmation,
per-weapon budget, persistence, turn cleanup and compatibility handling.
