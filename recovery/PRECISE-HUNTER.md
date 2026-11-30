# Precise Hunter target confirmation

At Ranger class level 17, combat now offers a **Precise Hunter** toolbar control
while a named creature is currently marked by tracked Hunter's Mark. Confirm
that the next attack roll targets that creature. The control changes to an
armed icon/tooltip; tapping it again clears the confirmation without a cost.
This avoids giving Advantage against every creature just because a mark exists.

The next attack roll uses the shared Advantage calculation, including weapon,
pinned spell and unarmed Damage attacks. It combines with existing Advantage
and cancels Disadvantage using the existing rules. The roll calculation/timeline
names the confirmed target. It spends no additional Action, Reaction, free cast,
slot or resource, and does not add damage automatically. Ordinary attack/action
and ammunition costs still apply.

The confirmation is consumed by the next D20 roll. A non-attack D20 roll clears
it without benefiting. Changing/ending tracked concentration or its duration,
incapacitation, a tracked turn transition, a completed rest or closing/reopening
the character also clears it. Cancelled pre-roll choices and ammunition blocks
preserve it. Pending target confirmation is deliberately transient, not an
exported benefit or remembered target for future attacks.

Cleave, Nick and Horde Breaker now confirm their own target after their existing
eligibility/weapon prompt and before spending the extra attack's once-per-turn
limit or ammunition. Choose the marked creature for Precise Hunter, another
target for no mark-derived Advantage, or cancel only the extra attack. The
original attack and its costs stay recorded. Each follow-up requires its own
target confirmation and never inherits the original attack's confirmation.
Characters without an eligible active mark have no additional prompt.

Attacks outside combat, actual target/range eligibility, hidden sources of
Disadvantage, readied attacks across an unrecorded turn boundary and exact
original UI/device parity remain table-managed or unverified.

Evidence: the original APK retains the Precise Hunter feature name, and the
feature was already present as guidance in the recovery checkout. Behavior is
reconstructed from the official [2024 Ranger rules](https://www.dndbeyond.com/sources/dnd/br-2024/character-classes#Ranger),
checked 30 November 2026. This is reconstructed Dart, not recovered original
application code.

Thirteen focused tests cover class-level/mark/target/living-state gates,
multiclass levels, one-roll consumption, selected Advantage/Disadvantage,
cancellation and explicit clearing, other D20 tests, turn/reload clearing,
weapon/spell/unarmed rolls, unchanged resources, ammunition blocking, ending
concentration, no inherited follow-up benefit and phone/large-text layout.
Hunter's Mark, Horde Breaker and unarmed compatibility checks also passed.
Ten additional follow-up checks cover marked/other/cancel choices through each
of Cleave, Nick and Horde Breaker, original action accounting, ammunition
preservation/spending and a narrow-screen target dialog with larger text.
