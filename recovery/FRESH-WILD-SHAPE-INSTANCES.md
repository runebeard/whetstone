# Reset state for a new Wild Shape instance

Six failing regression cases reproduced a lifecycle error after the known-form
checkpoint. Selecting the same Beast again paid another Wild Shape use and
Bonus Action, but name-based cleanup treated it as the existing instance.
Spent Ink Cloud/Rampage, expended Ape Rock, queued Multiattack and Lion's
optional Roar replacement could survive. Pending Beast critical damage also
survived a new instance, including ending and later re-entering a form.

A shared form-instance cleanup now runs only after a valid transformation
selection and before applying the newly paid transformation. It also handles
actual form changes, expiration and incapacitation. It clears only the
Beast Multiattack/replacement queue, recharge/daily use sets and pending
Beast-weapon critical. Ordinary HP/temp HP updates, managing known forms,
canceling the picker and rejected managed names do not start a new instance.

The source states that using Wild Shape again ends the previous form:
[SRD 5.2.1, page 42](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=42).
The recovery's per-form daily/recharge reset policy was already documented
in OCTOPUS-INK-CLOUD.md; this change makes same-name transformations follow
that policy consistently. It is not a newly captured original-app daily-use
reset rule. Detailed original form-instance/import parity remains open.

No Action, Bonus Action or Reaction is refunded. The newly spent Bonus Action
and Wild Shape use remain spent, the normal transformation timer is applied,
and character HP plus any higher temporary HP are retained. An independent
ordinary Extra Attack budget and available Action Surge remain unchanged.
Discarding an old Multiattack does not grant a fresh Action. Reopening and
portable export preserve the new instance and its paid costs.

Ten new tests and sixty-six related known-form/Ape/Lion/Octopus checks passed
with clean analysis. Coverage includes both daily abilities, same-Ape
recharge/queued attack cleanup, Lion replacement cleanup, stale criticals
across same-name and ended/re-entered forms, normal HP updates, cancellation,
blocked managed-name selection, portable persistence and exact resource/
action/Extra Attack/Surge budgets. Six behavior failures were observed before
the fix; all ten new cases pass afterward. Android/full-suite results follow
in PLANS.md.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd, licensed under
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form-instance cleanup and pending-critical isolation.
