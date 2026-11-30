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

Quick Create is named in the APK together with class/spell/origin/weapon-preference helpers, Wizard spellbook selection, and starting level/subclass controls. The recovered level-1 flow uses the current built-in catalogs instead of requiring the lost SRD pack. Class cantrip/prepared-spell counts, the Wizard's six initial book spells/four prepared, Cleric/Druid order cantrips, and spell metadata were reconciled with the official Character Classes and Spell Descriptions references above. Suggested ability priorities are recovery defaults, not recovered original choices. Eldritch Blast tracks one 1d10 Force beam; additional beams at higher levels remain table-managed. Higher-level starting builds, complete class-feature choices and exact original UI/device parity remain open.

This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

Ranger Favored Enemy, Relentless Hunter, Precise Hunter and Foe Slayer use the official Character Classes reference above; Hunter's Mark uses Spell Descriptions. The APK names Favored Enemy, its menu, mark movement and mark damage. The reconstruction tracks confirmed targets/hits, Bonus Actions, separate free casts, slot durations and damage-concentration protection; target attack/search Advantage remains table-managed. Long Rest sleep ends the mark, while an awake Elf Trance advances four hours; rest/concentration rules use https://www.dndbeyond.com/sources/dnd/br-2024/rules-glossary. Original UI/device comparison remains unverified.

Tireless is named in the APK. Its Ranger-level gate, Wisdom-based uses, Magic action, temporary HP roll/minimum and Short Rest exhaustion benefit use the Character Classes reference above. The app retains higher temporary HP and treats this as a feature rather than spellcasting. Phone/large-text checks exposed fixed-height combat summary, resource and roll-notice overflows; those containers now accommodate larger text, and narrow toolbar controls scroll horizontally. Exact original layout and physical-device comparison remain open.

Deft Explorer (one Expertise and two languages), Ranger 9 Expertise (two more proficient skills), Roving and Feral Senses use the official Character Classes reference. Their names and Deft Explorer language/Expertise controls survive in the APK. Language names and Primordial dialect coverage use https://www.dndbeyond.com/sources/dnd/br-2024/creating-a-character. Additional languages are saved independently of origin language choices; existing Druidic/Thieves' Cant class knowledge is excluded when choosing new languages. Legacy grants require player review because original grant markers are unknown. Roving/Feral Senses remain table guidance; exact UI/device parity is unverified.

Nature's Veil uses the official Character Classes reference above. The APK preserves activate-natures-veil/end-natures-veil action names. The reconstruction tracks a separate Invisible effect, Wisdom-based Long Rest uses, Bonus Action cost and the next-own-turn phase without requiring Concentration or ending on attacks. Next Turn advances the tracker; a confirmed subsequent creature turn ends it after the next own turn, with an explicit ending control for actual turn-end/exploration timing. Other sources of invisibility are retained. Target sight and affected roll modes are table-confirmed. Exact APK interaction/device parity remains open.

Hunter's Prey and Hunter's Lore use the Hunter section of the official Character Classes reference. The APK preserves Colossus Slayer, its damage label and the Colossus Slayer/Horde Breaker choice description. The app saves the option and rest replacement eligibility, confirms missing-HP weapon hits and tracks Colossus Slayer's extra dice once per turn, including critical dice and saved combat state. Horde Breaker's extra attack and Hunter's Lore target traits remain table-managed; other Hunter features and exact APK/device parity remain open.

Horde Breaker's extra attack is now offered after a tracked own-turn weapon attack, using the same weapon and confirmed second-target restrictions from the official Hunter rules. A missed original attack is eligible. The separate own-turn flag survives reloads and vault edits, while additional arrows and ordinary weapon damage/critical modifiers are tracked. Extra-attack Weapon Mastery effects, spatial eligibility and triggers outside this attack flow remain table-managed. Original UI/device comparison remains open.

Defensive Tactics, Escape the Horde and Multiattack Defense are named in the APK. Their Ranger/Hunter level gate, post-rest replacement and attack restrictions use the official Character Classes reference. The app saves the option and records optional named-creature reminders after a confirmed attack-roll hit, even when no damage is dealt. Reminders expire with tracked turn/rest transitions; explicit creature-turn confirmation leaves Horde Breaker's own-turn use intact. Enemy attack rolls and actual target/turn-end eligibility remain table-resolved. This is a reconstruction, with original APK/device parity still unverified.

Druidic Warrior and its cantrip chooser are named in the APK. Its two Druid cantrips, Ranger spell identity, Wisdom casting and one-cantrip replacement on a Ranger level gain use the official Character Classes reference. This recovery uses the available Basic Rules spell catalog, requires confirmation that this replaces the Ranger Fighting Style feat option, and preserves ordinary same-name spells and existing pools. A recorded Ranger advancement unlocks one pending replacement; handling multiple skipped Ranger levels remains open. Guidance uses its minute concentration timer, and supported attack/damage metadata uses the existing origin-spell factory. Other styles, additional catalogs and unsupported spell effects remain open or table-resolved.

Superior Hunter's Prey is reconstructed from the Hunter section of the official
Character Classes reference above. At Hunter Ranger 11, concentration controls
ask the player to confirm damage to the marked creature and identify a different
visible creature within 30 feet. The separate once-per-turn use and one-die
Force damage roll are tracked; the Ranger 20 die upgrade applies. This is not a
separate attack, so this workflow offers no critical-hit doubling. Eligibility,
HP and resistance stay at the table. Exact original APK interaction and Superior
Hunter's Defense remain open. The saved limit is independent of ordinary mark
damage and does not reset when concentration ends.

Superior Hunter's Defense is reconstructed from Hunter level 15 in the official
Character Classes reference above. The combat toolbar asks the player to confirm
incoming damage and its known type before applying damage in the HP dialog. It
spends the shared Reaction and grants typed Resistance through the current turn;
the existing HP pipeline halves once before temporary HP. Type, active effect
and one-turn timer survive reload/export. Turn transitions, explicit actual
turn-end, rest and encounter exit end the effect; losing consciousness alone
does not end an already activated Resistance. Unknown types and invalid timers
or class ownership are normalized away. This flow deliberately requires manual
trigger confirmation before HP entry, with mixed types entered separately.
Exploration reactions and exact original APK interaction remain unverified.

Druidic Warrior follow-up: skipped recorded Ranger levels now retain individual
replacement credits, and keeping both cantrips consumes none. Legacy true/false
allowances migrate to one credit. Other-class advancement and a newly recorded
style do not retroactively grant replacements. Pending credits survive rests
and portable exports. This closes the earlier skipped-level limitation; other
styles and exact original interaction parity remain open.
