# Hunter's Mark search checks

Wisdom Perception and Survival checks now ask whether the purpose is to find
the named creature currently marked by tracked Hunter's Mark. **Find marked
creature** grants the spell's Advantage to that check; **Other purpose** keeps
the ordinary roll rules; **Cancel check** rolls nothing and spends nothing.

This applies to the exploration skill grid and the combat Search action. Combat
confirmation occurs before spending the Action or an available Action Surge.
Ordinary skill rolls add no action cost. The result names the marked creature
in the timeline, preserves proficiency/Expertise, and combines Advantage and
Disadvantage through the shared D20 pipeline. No spell slot, free cast, damage,
target HP or concentration duration is changed by the search check.

The benefit needs a live tracked mark and nonempty target, but no Ranger level
threshold; it comes from the spell. Other skills and unrelated purposes gain
no mark-derived benefit. A Primal Knowledge check using Strength does not
qualify for this Wisdom-only benefit, though its existing Rage Advantage still
applies. The target/concentration is revalidated after confirmation.

Evidence: the retained original Beta 5 SRD fixture contains the complete Hunter's
Mark description, including the Wisdom Perception/Survival benefit for finding
the target. This was previously guidance only in the recovery build. See
`beta5-reference/original-installed-srd-packs.json` and the original reference
generation/evidence notes. The behavior is reconstructed Dart, not recovered
original source. SRD 5.2.1 is by Wizards of the Coast LLC, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) and available from
[the official SRD page](https://www.dndbeyond.com/srd).

Nine focused tests cover both skills, Expertise, marked/other/cancel purposes,
existing Advantage/Disadvantage, combat Action cancellation/consumption,
unrelated skills, missing/unnamed marks, Primal Knowledge and phone/large-text
layout. Twenty-three Precise Hunter primary/follow-up checks also passed.
Actual search feasibility, hiding/detection outcomes, DCs, passive checks,
readied searches and exact original UI/device/full parity remain table-managed
or unverified.
