import '../models/ability.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/character_resource.dart';
import '../models/character_state.dart';
import '../models/feature.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import 'beta5_spell_reference.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';
import 'druidic_warrior.dart';

const rangerFeaturePrefix = 'whetstone:ranger:';

const huntersMarkSpellId = '${Spell.rangerGrantPrefix}hunters-mark';
const rangerAdvancementSpellPrefix = 'whetstone:advancement:ranger:';
final _rangerSpellCatalog = {
  ...beta5SpellReferenceData,
  ...originSpellMetadata,
};

int rangerSpellLevel(String name) => _rangerSpellCatalog[name]!['level'] as int;
bool isHuntersMark(Spell spell) =>
    Spell.normalizedName(spell.name) == "hunter's mark";

/// 2024 Ranger Spellcasting progression, independent of shared multiclass slots.
int rangerPreparedSpellCount(int level) => const [
  0,
  2,
  3,
  4,
  5,
  6,
  6,
  7,
  7,
  9,
  9,
  10,
  10,
  11,
  11,
  12,
  12,
  14,
  14,
  15,
  15,
][level.clamp(0, 20)];

List<String> rangerAdvancementSpellOptions(
  Character projected,
  int rangerLevel,
  Iterable<Spell> spells,
) {
  final maxSpellLevel =
      spellSlotsForClass(
        'Ranger',
        rangerLevel,
      ).map(spellSlotLevel).lastOrNull ??
      0;
  final excluded = {
    "hunter's mark",
    for (final spell in spells) Spell.normalizedName(spell.name),
    for (final grant in originSpellGrants(projected))
      Spell.normalizedName(grant.$2),
  };
  final existingIds = spells.map((spell) => spell.id).toSet();
  return [
    for (final entry in _rangerSpellCatalog.entries)
      if ((entry.value['level'] as int) > 0 &&
          (entry.value['level'] as int) <= maxSpellLevel &&
          (entry.value['classes'] as List).contains('Ranger') &&
          !existingIds.contains(_rangerAdvancementSpellId(entry.key)) &&
          !excluded.contains(Spell.normalizedName(entry.key)))
        entry.key,
  ]..sort();
}

String _rangerAdvancementSpellId(String name) =>
    '$rangerAdvancementSpellPrefix${name.toLowerCase().replaceAll(' ', '-')}';

List<Spell> rangerPreparedChoices(Character character) => [
  for (final spell in character.spells)
    if (spell.prepared &&
        spell.level > 0 &&
        !isHuntersMark(spell) &&
        (spell.id.startsWith('whetstone:quick:ranger:spell:') ||
            spell.id.startsWith(rangerAdvancementSpellPrefix)))
      spell,
];

Spell rangerAdvancementSpell(String name) {
  final id = _rangerAdvancementSpellId(name);
  if (!originSpellMetadata.containsKey(name)) {
    return beta5ReferenceSpell(
      name,
      id: id,
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
  }
  return originSpell(
    'advancement',
    name,
    Ability.wisdom,
    id: id,
    summary:
        'Ranger spell · Wisdom. Resolve targeting and effects at the table.',
  );
}

String? preciseHunterTarget(Character character, CharacterState state) {
  if (character.levelInClass('Ranger') < 17) return null;
  return activeHuntersMarkTarget(character, state);
}

String? activeHuntersMarkTarget(Character character, CharacterState state) {
  if (!state.canConcentrate ||
      (state.concentrationTurnsRemaining != null &&
          state.concentrationTurnsRemaining! <= 0)) {
    return null;
  }
  final spell = character.spells
      .where((spell) => spell.id == state.concentrationSpellId)
      .firstOrNull;
  if (spell == null || !isHuntersMark(spell)) return null;
  final target = state.concentrationTarget?.trim();
  return target == null || target.isEmpty ? null : target;
}

int huntersMarkTurns(int? slotLevel) => (slotLevel ?? 1) >= 5
    ? 14400
    : (slotLevel ?? 1) >= 3
    ? 4800
    : 600;

CharacterState normalizeRangerEffects(
  Character character,
  CharacterState state,
) {
  var updated =
      state.activeConditions.contains(naturesVeilCondition) &&
          (character.levelInClass('Ranger') < 14 ||
              !{1, 2}.contains(state.conditionTurns[naturesVeilCondition]))
      ? state.endNaturesVeil()
      : state;
  final invalid = updated.hunterDefenseMarkers
      .where(
        (m) =>
            !character.hasDefensiveTactics ||
            character.hunterDefense != HunterDefense.multiattackDefense ||
            updated.conditionTurns[m] != 1,
      )
      .toSet();
  final validSuperior = {
    for (final type in updated.hunterSuperiorDefenseTypes)
      '$hunterSuperiorDefensePrefix${type.label}',
  };
  invalid.addAll(
    updated.hunterSuperiorDefenseMarkers.where(
      (m) =>
          !character.hasHunterSubclass ||
          character.levelInClass('Ranger') < 15 ||
          !validSuperior.contains(m) ||
          updated.conditionTurns[m] != 1,
    ),
  );
  if (invalid.isNotEmpty) {
    updated = updated.copyWith(
      activeConditions: {...updated.activeConditions}..removeAll(invalid),
    );
  }
  if (!hasDruidicWarrior(character) &&
      updated.druidicWarriorReplacementAvailable) {
    updated = updated.copyWith(druidicWarriorReplacementsRemaining: 0);
  }
  return updated;
}

Character withRangerSpellGrants(Character character) {
  final level = character.levelInClass('Ranger');
  final maximum = favoredEnemyUses(level);
  final tirelessMaximum = character
      .abilityModifierFor(Ability.wisdom)
      .clamp(1, 10);
  final previousTireless = character.resources
      .where((r) => r.id == tirelessResourceId)
      .firstOrNull;
  final previousVeil = character.resources
      .where((r) => r.id == naturesVeilResourceId)
      .firstOrNull;
  final previousPool = character.resources
      .where((r) => r.id == favoredEnemyResourceId)
      .firstOrNull;
  final removedSpells = character.spells.where((s) => s.isRangerGrant).toList();
  final warriorSpells = hasDruidicWarrior(character)
      ? character.druidicWarriorCantrips.map(druidicWarriorSpell).toList()
      : <Spell>[];
  final expectedIds = {
    if (level >= 1) huntersMarkSpellId,
    for (final s in warriorSpells) s.id,
  };
  return character.copyWith(
    spells: [
      for (final spell in character.spells)
        if (!spell.isRangerGrant) spell,
      ...warriorSpells,
      if (level >= 1)
        originSpell(
          'ranger',
          'Hunter’s Mark',
          Ability.wisdom,
          id: huntersMarkSpellId,
          summary:
              'Favored Enemy · Always prepared. Use the free-cast option or spend a spell slot; either casting uses a Bonus Action and Concentration. Mark a creature you can see within 90 feet. Confirm attack-roll hits to roll extra Force damage from the concentration menu. To move the mark, confirm the old target dropped to 0 HP, then use a Bonus Action. Wisdom Perception/Survival rolls ask whether you are finding the marked creature before applying Advantage. At Ranger 17, use the Precise Hunter toolbar control to confirm your next attack targets the mark. Relentless Hunter at Ranger 13 prevents damage from breaking this concentration; Incapacitated still ends it.',
        ),
    ],
    resources: [
      for (final r in character.resources)
        if (r.id != favoredEnemyResourceId &&
            r.id != tirelessResourceId &&
            r.id != naturesVeilResourceId)
          r,
      if (level >= 14)
        CharacterResource(
          id: naturesVeilResourceId,
          name: 'Nature’s Veil',
          maximum: tirelessMaximum,
          initialValue:
              (tirelessMaximum -
                      (previousVeil == null
                          ? 0
                          : previousVeil.maximum - previousVeil.initialValue))
                  .clamp(0, tirelessMaximum),
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (level >= 10)
        CharacterResource(
          id: tirelessResourceId,
          name: 'Tireless',
          maximum: tirelessMaximum,
          initialValue:
              (tirelessMaximum -
                      (previousTireless == null
                          ? 0
                          : previousTireless.maximum -
                                previousTireless.initialValue))
                  .clamp(0, tirelessMaximum),
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (maximum > 0)
        CharacterResource(
          id: favoredEnemyResourceId,
          name: 'Favored Enemy · Hunter’s Mark',
          maximum: maximum,
          initialValue:
              (maximum -
                      (previousPool == null
                          ? 0
                          : previousPool.maximum - previousPool.initialValue))
                  .clamp(0, maximum),
          rechargePeriod: RechargePeriod.longRest,
        ),
    ],
    features: [
      for (final f in character.features)
        if (!f.id.startsWith(rangerFeaturePrefix)) f,
      if (character.hasRangerArchery)
        const Feature(
          id: 'whetstone:ranger:fighting-style-archery',
          name: 'Fighting Style · Archery',
          summary:
              'Adds +2 once to attack rolls with categorized Ranged weapons '
              'and recognized standard Ranged weapon names. Stored base modifiers '
              'stay unchanged and must exclude this bonus. Melee weapons, thrown '
              'Melee weapons, spell attacks and damage are unchanged. Other '
              'Fighting Styles and replacement choices remain manual.',
        ),
      if (warriorSpells.isNotEmpty)
        Feature(
          id: 'whetstone:ranger:druidic-warrior',
          name: 'Druidic Warrior',
          summary:
              '${character.druidicWarriorCantrips.join(', ')} are Ranger cantrips using Wisdom. This is your Ranger Fighting Style choice. After gaining a Ranger level, you may replace one through Profile.',
        ),
      if (level >= 1)
        const Feature(
          id: 'whetstone:ranger:favored-enemy',
          name: 'Favored Enemy',
          summary:
              'Hunter’s Mark is always prepared and has separate free casts that recover on Long Rest. Its concentration menu tracks a target, movement and confirmed-hit damage. Other target effects are resolved at the table.',
        ),
      if (level >= 2)
        const Feature(
          id: 'whetstone:ranger:deft-explorer',
          name: 'Deft Explorer',
          summary:
              'Choose one proficient skill without Expertise and two new languages through Ranger training in Profile. Choices are recorded once and survive edits and exports.',
        ),
      if (character.hasHunterSubclass)
        const Feature(
          id: 'whetstone:ranger:hunters-lore',
          name: 'Hunter’s Lore',
          summary:
              'While your Hunter’s Mark marks a creature, you know its Immunities, Resistances and Vulnerabilities. Ask the DM for these facts; no automatic target statistics or damage adjustments are assumed.',
        ),
      if (character.hasHunterSubclass)
        Feature(
          id: 'whetstone:ranger:hunters-prey',
          name:
              'Hunter’s Prey${character.hunterPrey == null ? '' : ' · ${character.hunterPrey!.label}'}',
          summary: switch (character.hunterPrey) {
            HunterPrey.colossusSlayer =>
              'A confirmed weapon hit against a creature missing HP can add 1d8 of that weapon’s damage type once per turn. The damage workflow asks for its trigger and tracks use through reloads. Critical hits double these dice. You can change Hunter’s Prey after a Short or Long Rest.',
            HunterPrey.hordeBreaker =>
              'After a tracked own-turn weapon attack, confirm a different creature within 5 feet of the original target, within weapon range, and not yet attacked this turn. Make one extra attack with the same weapon without another Action or Reaction; ammunition is required and use is tracked once per own turn. Target restrictions and extra-attack Weapon Mastery effects remain table-managed. You can change Hunter’s Prey after a Short or Long Rest.',
            null =>
              'Choose Colossus Slayer or Horde Breaker in Profile. Existing manual features on older saves need player review before selection. The choice can change after a Short or Long Rest.',
          },
        ),
      if (character.hasDefensiveTactics)
        Feature(
          id: 'whetstone:ranger:defensive-tactics',
          name:
              'Defensive Tactics${character.hunterDefense == null ? '' : ' · ${character.hunterDefense!.label}'}',
          summary: switch (character.hunterDefense) {
            HunterDefense.escapeTheHorde =>
              'Opportunity Attacks against you have Disadvantage. Confirm the attack is an Opportunity Attack and apply its roll mode at the table. Other attacks do not gain Disadvantage from this option.',
            HunterDefense.multiattackDefense =>
              'After a creature hits you with an attack roll, its other attack rolls against you on that same turn have Disadvantage. Use the combat toolbar to record the creature and keep a reminder until that turn ends. Damage is not required. Enemy rolls, target identity and actual turn-end timing remain table-managed.',
            null =>
              'Choose Escape the Horde or Multiattack Defense in Profile. You may replace the option after completing a Short or Long Rest. Review existing manual features on older saves before choosing.',
          },
        ),
      if (character.hasHunterSubclass && level >= 11)
        const Feature(
          id: 'whetstone:ranger:superior-hunters-prey',
          name: 'Superior Hunter’s Prey',
          summary:
              'Once per turn after you damage your Hunter’s Mark target, use the concentration controls to confirm a different visible creature within 30 feet of it and roll the spell’s extra Force damage for that creature. No extra action or casting resource is spent. Target eligibility, HP and resistance remain table-managed.',
        ),
      if (character.hasHunterSubclass && level >= 15)
        const Feature(
          id: 'whetstone:ranger:superior-hunters-defense',
          name: 'Superior Hunter’s Defense',
          summary:
              'When taking damage in tracked combat, use the toolbar control before entering HP damage. Confirm the known damage type and spend your Reaction to gain Resistance to that damage and further damage of that type until the current turn ends. Enter raw damage with its type; Resistance is applied once before temporary HP. Confirm the next creature turn or end the effect explicitly at actual turn end. Mixed types and trigger eligibility remain table-confirmed.',
        ),
      if (level >= 6)
        const Feature(
          id: 'whetstone:ranger:roving',
          name: 'Roving',
          summary:
              'Your Speed increases by 10 feet while you are not wearing Heavy armor. Confirm armor in Profile. Climb and Swim Speeds equal your Speed. Resolve movement and terrain at the table.',
        ),
      if (level >= 9)
        const Feature(
          id: 'whetstone:ranger:expertise',
          name: 'Ranger Expertise',
          summary:
              'Choose two more proficient skills without Expertise through Ranger training in Profile after completing Deft Explorer. These choices do not grant more languages.',
        ),
      if (level >= 10)
        const Feature(
          id: 'whetstone:ranger:tireless',
          name: 'Tireless',
          summary:
              'Tap the Tireless pool to use a Magic action and one use for 1d8 + Wisdom temporary HP (minimum 1), keeping a higher existing pool. Uses recover on Long Rest. Completing a Short Rest reduces Exhaustion by one without spending a use.',
        ),
      if (level >= 13)
        const Feature(
          id: 'whetstone:ranger:relentless-hunter',
          name: 'Relentless Hunter',
          summary:
              'Taking damage cannot break concentration on Hunter’s Mark. Incapacitated, a new concentration spell and other endings still apply.',
        ),
      if (level >= 17)
        const Feature(
          id: 'whetstone:ranger:precise-hunter',
          name: 'Precise Hunter',
          summary:
              'Gain Advantage on attacks against the creature marked by your Hunter’s Mark. In combat, use the Precise Hunter toolbar control to confirm the next attack targets that creature. This combines with other Advantage and cancels Disadvantage; unrelated attacks gain no benefit. Confirm again for each attack.',
        ),
      if (level >= 14)
        const Feature(
          id: 'whetstone:ranger:natures-veil',
          name: 'Nature’s Veil',
          summary:
              'Use the toolbar or resource pool to spend one use and a Bonus Action, becoming Invisible until the end of your next turn. This is not a spell and does not require Concentration. Attacking does not end it. Resolve target sight and roll Advantage/Disadvantage at the table.',
        ),
      if (level >= 18)
        const Feature(
          id: 'whetstone:ranger:feral-senses',
          name: 'Feral Senses',
          summary:
              'Blindsight extends 30 feet. Resolve perception, total cover and target eligibility at the table; this does not automatically change attack rolls.',
        ),
      if (level >= 20)
        const Feature(
          id: 'whetstone:ranger:foe-slayer',
          name: 'Foe Slayer',
          summary:
              'Hunter’s Mark confirmed-hit damage uses a d10 instead of a d6.',
        ),
    ],
    initiallyPinnedActionKeys: character.initiallyPinnedActionKeys.difference({
      for (final s in removedSpells)
        if (!expectedIds.contains(s.id)) s.actionKey,
    }),
  );
}
