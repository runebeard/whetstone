# Original Beta 5 core action comparison — 3 December 2026

Used only original package com.runebeard.whetstone on owned emulator
WhetstoneRecoveryTest/emulator-5556 and synthetic Recovery-Ranger-Five.
No original vault/store/export was read. Raw captures stay outside Git.

## Observed list and sampled outcomes

Core Actions lists Grapple, Shove, Escape Grapple, Dodge, Disengage, Help, Hide,
Ready, Search, Study, Influence and Utilize. Dash is a separate movement button.

| Action | Original observed behavior | Rebuild status |
| --- | --- | --- |
| Grapple | Immediately leaves 1 attack from level-5 Extra Attack; reminder says STR or DEX DC 12, failure Grappled, target at most one size larger | Shared unarmed attack budget and target-confirmed resolution already restored |
| Shove | Immediately leaves 1 attack; STR or DEX DC 12 reminder offers push 5 feet or Prone, target at most one size larger | Both target-confirmed outcomes and shared budget already implemented |
| Escape Grapple | Athletics +1 / Acrobatics +4 picker, then editable DC initially 10; Acrobatics rolled d20 1 + 4 = 5 and spent Action | Skill/DC/check workflow already restored, with a Grappled precondition and last-grapple confirmation before clearing the condition |
| Dodge | Spends Action; Dodging card states incoming attacks Disadvantaged and Dexterity saves Advantaged until next turn | Timed condition and Dexterity save behavior already restored |
| Disengage | Spends Action; card states movement does not provoke Opportunity Attacks | Timed reminder already restored |
| Help | Spends Action immediately; reminder grants relevant ally Advantage | Rebuild additionally records ability-check or distraction purpose; ally rolls remain at table |
| Hide | Spends Action; Stealth d20 3 + 7 = 10; DC 15 not met reminder | Check/DC reminder already restored |
| Ready | Action cost, pending Trigger, Reaction cost, reload and turn expiry | Direct comparison complete; see READIED-ACTION-ORIGINAL-COMPARISON.md |
| Search | Insight, Medicine, Perception, Survival; Perception d20 3 + 8 = 11 spends Action | Same skill group and selected tracked checks restored |
| Study | Arcana, History, Investigation, Nature, Religion; dismissing picker leaves Action available | Same skill group and cancellation restored; no original Study roll sampled |
| Influence | Animal Handling, Deception, Intimidation, Performance, Persuasion; dismissal leaves Action available | Same group restored, plus no-check option; no original Influence roll sampled |
| Utilize | Spends Action immediately; Object interaction completed reminder without inventory mutation | Rebuild additionally records chosen inventory object; object effects remain manual |

The original numeric movement card starts at 30 ft movement this turn / Speed
30 ft. Dash +30 ft spends the Action and changes it to 60 ft / Speed 30 ft ·
Dash +30 ft. Pressing again with Action spent leaves 60 unchanged. Advancing the
turn restores the 30-foot display. The rebuild currently records Dashing and its
rule reminder, not this numeric movement allowance. This remains a concrete gap;
current-Speed editing, alternate movement modes and all class/condition modifiers
need separate design and checks before any numeric restoration is called complete.

These are bounded samples from one synthetic Ranger. They do not certify every
DC, success/failure branch, caster, resource effect or target-side condition.
Broad universal-action parity remains open.


Cleanup: ended the synthetic combat session. Final fresh capture retains Exploring, HP 44/44, AC 16, initiative +7, Speed 30 ft and no conditions. No HP/inventory/spell/companion changes were made. Ordinary synthetic combat/action timeline entries remain. Font scale is 1.0; the owned emulator was closed after verification.

## Follow-up — 13 December 2026

Reopened the installed Beta 5 package, version `0.1.0-beta.5` and version code
`9`, on the same dedicated emulator and checked the two previously unsampled
rolls on the same synthetic Ranger.

| Original action | Observed result |
| --- | --- |
| Study → Investigation | d20 9 + 0 = 9. Action used. |
| Influence → Persuasion | d20 5 − 1 = 4 on the next turn. Action used. |

The Flutter regression exercises the same two skill choices and checks both
Action costs. The rebuilt Dash card now also has a separate regression for the
observed 30 → 60 ft. allowance, repeat rejection and turn reset.

The original synthetic Ranger returned to exploration at 44/44 HP with no
active conditions. The emulator was shut down and raw captures retained
locally. The observed universal-action list is covered. Broader attack and
class-feature action checks, map positions and target effects remain open or
table-managed.
