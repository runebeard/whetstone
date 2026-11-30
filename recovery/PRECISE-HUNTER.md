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

An immediate different-target follow-up such as Horde Breaker does not inherit
the original target confirmation. Target-specific Advantage for these nested
follow-ups remains manually selected before rolling; a separate confirmation
within each follow-up workflow is still open. Attacks outside combat, target
eligibility, hidden sources of Disadvantage and exact original UI/device parity
remain table-managed or unverified.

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
