# Origin recovery sources

The Beta 5 APK contains species/background snapshot keys, origin-feat choice validation, background ability bonuses and starting-equipment rebuilding symbols. These establish the workflows, not the exact lost Dart implementation. The recovered catalog uses the nine species and four backgrounds in the 2024 Basic Rules, with the Origin feat choices named in the APK. Imported/private catalogs and custom packs are outside this work.

Rules and factual metadata are reconstructed from:

- https://www.dndbeyond.com/sources/dnd/br-2024/character-origins
- https://www.dndbeyond.com/sources/dnd/br-2024/character-classes
- https://www.dndbeyond.com/sources/dnd/br-2024/feats
- https://www.dndbeyond.com/sources/dnd/br-2024/equipment
- https://www.dndbeyond.com/sources/dnd/br-2024/spell-descriptions
- https://www.dndbeyond.com/posts/1785-the-backgrounds-and-origin-feats-in-the-2024

The spell metadata generator stores only names, levels, class lists, casting times, ranges, components and durations. Effect descriptions are not copied into the generated catalog.
The equipment metadata generator extracts factual item weights and weapon dice, damage types, categories and properties. Class/background packages and expanded pack contents are reconciled against the official tables. Combat-triggered feat/species benefits that are not automated are explicitly described as table-managed in the app; the origin catalog does not claim complete combat automation or exact recovery of the lost Dart code.
Savage Attacker, Tavern Brawler Push and Healer/Battle Medic workflows were subsequently reconstructed from the official feat reference above. The equipment rules establish ten uses per Healer's Kit and stabilization without healing. Partial kit charges are session state and persist through ordinary rests; an exhausted kit is removed from tracked inventory. Original Beta 5 UI and real-device behavior remain unverified.

Lucky's preselected D20 and incoming-attack workflows and Musician's optional rest performance were reconstructed from the official Origin-feat article above. Musician records distinct listening allies and the proficient instrument actually played as the rest ends; borrowed instruments are allowed after player confirmation. It does not alter the performer's own Inspiration or other characters' saved pools. Ally eligibility, non-stacking and any transfer remain table-resolved. These are reconstructed interactions, not a claim to recover the original APK UI.

Orc Adrenaline Rush and Relentless Endurance use the official Character Origins rules above; the APK strings also name both traits and an Adrenaline Rush action identifier. The reconstruction tracks Rush's Bonus Action, temporary HP and rest recovery. Endurance is optional after eligible tracked damage, preserves concentration until its damage save, and excludes the ordinary massive-damage threshold. Special death effects, exact movement and original APK interaction remain table-managed or unverified.

Stonecunning and Draconic Flight durations and activation costs use the same official Character Origins reference. The APK contains activation/active identifiers and early-ending labels for both. The reconstruction keeps ten-minute effects through session reloads and combat changes, advances tracked turns or explicitly entered elapsed minutes, ends them on completed rests, and refills uses only on Long Rest. Draconic Flight is separate from Sorcerer Dragon Wings and ends on incapacitation. Stone contact, Tremorsense limits, flight movement and falling are table-resolved. No original UI or physical device comparison has yet been performed.

Dragonborn Breath Weapon, Goliath Large Form and all six Giant Ancestry choices were reconstructed from that same official origin reference. The APK names Breath Weapon, Large Form (including its Speed bonus/early ending), and Giant Ancestry action identifiers. The app now tracks breath attack replacement/area damage, Large Form duration and Strength skill checks, confirmed ancestry costs/damage, and Stone’s Endurance before resistance. Ally/enemy sheets, specific trigger eligibility, target saves, spatial effects and target-condition expiry remain table-managed. Original APK UI and device parity remain unverified.

Escape Grapple is supported by the APK's `escapeGrapple`, `Escape Grapple`, and `Grapple escape DC` strings. Its Action, Athletics/Acrobatics and DC rules are reconstructed from https://www.dndbeyond.com/sources/dnd/br-2024/rules-glossary (Grappling); Powerful Build's Advantage uses the Character Origins reference above. The recovery clears the shared condition only for a confirmed final grapple and leaves later post-roll bonuses/condition corrections at the table. This is separate from Freedom of Movement's existing no-action escape.

The APK names Dwarven Resilience, Fey Ancestry and Brave. Their condition-specific saving-throw Advantage follows the official origin rules above; the save workflow now asks whether the Poisoned/Charmed/Frightened trigger applies and preserves its mode through supported saving-throw rerolls. An ordinary save excludes the conditional benefit. Giant Fire/Frost damage controls roll the listed trait die and leave any critical-hit adjustment at the table; exact original damage handling remains unverified.

This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.
