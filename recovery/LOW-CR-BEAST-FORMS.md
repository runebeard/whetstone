# Five further forms, Beast resistance and fixed damage

Baboon, Badger, Camel, Deer and Draft Horse now have suggested Wild Shape stat
blocks available from Druid class level 2. Names, CR, AC and movement are
corroborated by the original level-8 selector. Full statistics are reconstructed
from the official [SRD 5.2.1, pages 345-348](https://media.dndbeyond.com/compendium-images/srd/5.2/SRD_CC_v5.2.1.pdf#page=345),
checked 30 November 2026. They are not original exported creature records.

The forms use the existing physical-stat, attack, duration, HP/temporary-HP and
cost handling. Baboon uses the shared Pack Tactics confirmation and preserves
its negative Bite modifier, including a zero-damage roll. Camel retains its
published Constitution save bonus through the Beast save-floor mechanism.
Deer's Agile movement protection and climbing/burrowing remain explicit table
guidance. Draft Horse uses its own Hooves and does not receive Warhorse Charge.

Badger's Poison resistance joins the shared typed-damage pipeline while the
eligible form is active. It halves once alongside any independent resistance,
before temporary HP, and stops on reversion, incapacity, expiry or invalid
class-level ownership. It does not affect other damage types or permanently
change character defenses. The resistance derives from the saved form name;
no new persistent resistance pool is introduced.

Fixed Beast damage now displays its actual total on the damage button instead
of the internal one-sided-die marker. It rolls no damage dice or doubled
critical dice. A qualifying Strength-based fixed attack adds existing Rage
damage once; a non-Strength fixed attack does not. The display and actual roll
share the same calculated total. Ordinary dice-based attacks remain unchanged.

Eight focused tests and twenty previous Beast checks passed with clean
analysis. They cover source/metadata/stat corroboration, level gates,
resistance stacking/temp-HP/expiry/ownership/serialization and actual HP UI,
Baboon zero damage, Camel saves, distinct horse actions, fixed-damage labels
and Strength/non-Strength Rage. Movement, target HP/defenses, hiding, later
damage-dice feature combinations, known-form management, separate original
form cards and full device/UI parity remain table-managed or unverified.
There were 20 suggested forms at this checkpoint; the
[subsequent trait group](TRAIT-BEAST-FORMS.md) raised this to 26. The
[latest utility group](UTILITY-BEAST-FORMS.md) brings the list to 45, with 19
captured original entries still lacking a block.

This work includes material from the System Reference Document 5.2.1
(“SRD 5.2.1”) by Wizards of the Coast LLC, available at
https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative
Commons Attribution 4.0 International License, available at
https://creativecommons.org/licenses/by/4.0/legalcode.
Recovery changes are form mapping, trait integration, derived typed
resistance, fixed-damage display/calculation and compatibility handling.
