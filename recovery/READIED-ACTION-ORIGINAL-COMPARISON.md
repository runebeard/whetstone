# Original Beta 5 Readied Action comparison — 3 December 2026

Observed the installed original package com.runebeard.whetstone on owned
WhetstoneRecoveryTest/emulator-5556, using only synthetic Recovery-Ranger-Five.
No original vault/store/export was read. Raw captures remain outside Git.

## Observed original workflow

The Core Actions chooser lists Ready with “Choose a trigger and response, then
use your Reaction when the trigger occurs.” Selecting Ready immediately spends
the Action. The main card shows Action Readied / Waiting for its trigger and a
Trigger button; no trigger text editor or effect picker appeared in this path.

Trigger spends the Reaction, removes the pending card and leaves the Action
spent. It opens no attack/damage dialog and does not change the visible movement
budget. A second Ready persisted after force-stop/relaunch and reopening the same
synthetic character: Turn 2, Action Used, Reaction Ready, pending Trigger present.
End Turn advanced to Turn 3, cleared the pending card, and restored both budgets.

Ended the temporary combat session. The character is again Exploring, HP 44/44,
AC 16, initiative +7, speed 30 ft, no conditions. No companion, inventory or
spell edits were made. The test leaves ordinary synthetic timeline entries.

## Rebuild coverage and scope

The rebuild already supports this manual resolution through Resolve at the
table. It records an explicit trigger/response before spending the Action, and
clears that plan while spending a Reaction on Trigger. Selected weapon/movement
and Beast options are additional reconstructed automation, not evidence that
the original generic Ready path performed those effects automatically.

Two focused regressions exercise actual manual Ready -> portable reload ->
Trigger with no requested dice and unchanged owner, inventory, familiar, Steed
and form records; and cancellation with no session mutation followed by expiry
of an older plan with no effect key. Existing Ready coverage checks selected
weapon rolls, movement logging, reload and expiry, plus Beast effect cancellation
and stale-form protection. No runtime change was needed for the observed
original generic workflow.

This closes the bounded original generic Ready comparison. Spell-specific
readying/concentration and any other unobserved original paths are not certified
by this comparison. Complete universal-action and Beta 5 parity remain open.


Validation: clean analysis and all 96 focused/related Ready and general widget checks passed, including both new regressions.
