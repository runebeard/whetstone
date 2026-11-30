# Seven further forms and a searchable picker

Giant Badger, Giant Bat, Giant Centipede, Mule, Pony, Pteranodon and Scorpion
now have suggested Wild Shape blocks. Original selector metadata corroborates
their names, CR, AC and ground/fly movement. Physical statistics, attacks,
senses, skill/save minima and traits are reconstructed from
[SRD 5.2.1, pages 349-350, 357 and 359-360](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=349),
checked 30 November 2026. These are not original exported creature records.

Giant Badger uses the shared active-form Poison resistance and its own
two-die Bite. Mule and Pony retain published Strength save minima and distinct
Hooves; neither receives Warhorse Charge. Mule carrying capacity and
burrowing remain table guidance. Giant Bat and Pteranodon require Druid class
level 8 because they fly; their attacks use Dexterity and gain no Strength
Rage damage. Blindsight and Pteranodon Flyby are explicit guidance.

Giant Centipede records conditional target Poisoned until the start of the
player's next turn. Its Bite rolls only Piercing damage; it does not invent
Poison damage or put the condition on the player. Resolve target immunity,
eligibility and expiry at the table. Scorpion uses the shared typed-damage
workflow: fixed 1 Piercing plus 1d6 Poison, doubling only Poison dice on a
critical and retaining separate amounts for target defenses.

The form picker now sorts eligible suggestions alphabetically and places a
single search/manual-name field above the list. Filtering trims whitespace
and ignores case; clearing the query restores the list. The existing manual
known-form entry and typed-name level/Fly guards remain intact. Filtering and
Cancel spend no actions, uses or dice; reopening clears the query. This is a
recovery usability addition for the larger list, not a claim that original
known-form selection/count/replacement behavior has been recovered.

Eight new form checks and three picker checks passed alongside 74 prior
Beast checks, with clean analysis. Coverage includes source corroboration,
actual typed resistance/temp-HP damage, save/attack/damage controls, critical
and Rage behavior, target-effect guidance, search eligibility/costs,
cancellation/reopen state and phone/large-text selection.

There are 45 suggested blocks, including recovery-only Crab. Nineteen of the
63 captured original selector entries still lack blocks: Ape, Black Bear,
Brown Bear, Constrictor Snake, Crocodile, Frog, Giant Crab, Giant Frog, Giant
Hyena, Giant Octopus, Giant Spider, Giant Toad, Hawk, Lion, Octopus, Panther,
Piranha, Reef Shark and Seahorse. This is a block-coverage count, not a count
of missing features or proof of parity for forms already present. Multiattack,
grapples/swallowing, other Beast abilities, original known-form management,
separate form cards, original import conversion and full workflow/device
comparison remain open. Hawk's original/SRD discrepancy is retained in
[the scouting notes](SCOUTING-BEAST-FORMS.md).

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, integration/compatibility checks and the
searchable form picker.
