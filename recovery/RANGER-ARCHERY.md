# Ranger Archery recovery

The original Quick Create Ranger 5 export records the Archery Fighting Style
and describes its +2 bonus to Ranged weapon attack rolls. Its choice is stored
as `classLevels[].choices.fighting-style: Archery`; see
[original Ranger evidence](BETA5-QUICK-RANGER5.md). Ranger level 2 and the
Druidic Warrior alternative use the official Character Classes reference in
`ORIGINS-SOURCES.md`.

Profile now offers Archery to Rangers of level 2 or higher. The player must
confirm this is their Ranger Fighting Style and that their stored base weapon
numbers exclude the bonus. A recorded Druidic Warrior choice prevents choosing
Archery, and Archery prevents choosing that alternative. Other styles,
replacement choices and manually recorded features remain table-managed.

The saved `rangerArchery` flag adds +2 once through the shared attack-modifier
calculation. It applies to explicitly categorized Ranged weapons and recognized
standard Ranged names on older uncategorized weapons. Throwing a Melee weapon
does not qualify. Custom weapons need the proper category; an explicit category
takes precedence over the name. Spell attacks, damage, critical ranges, dice,
HP and resources remain unchanged.

Stored weapon modifiers are not rewritten. They still contain the player's
ordinary manually supplied attack bonuses; only Archery is added by this
feature. The weapon editor labels these as base modifiers and explains the
automatic class addition. Original Beta 5 exports use a different dynamic
weapon model (the reference Longbow stores attackModifier 0), so this feature
does not establish original weapon/import compatibility or full automatic
ability/proficiency calculations.

The choice survives copies, detailed editing, portable exports and current
reloads; older documents default to no automatic Archery. Losing qualifying
Ranger levels disables its effect. Normal attacks and Horde Breaker's extra
attack both use the same bonus without another action or resource cost.

Nine focused checks plus the existing Druidic Warrior/Horde Breaker checks
passed (37 total) with clean analysis. They cover eligibility/review,
alternative exclusion, weapon typing, multiclass levels, non-stacking and
unchanged damage/spells, cancellation, actual attacks, extra attacks,
editing/export and phone-width larger text. Exact original interaction,
other styles and full Beta 5 parity remain open.
