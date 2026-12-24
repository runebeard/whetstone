import '../models/ability.dart';
import '../models/character.dart';
import '../models/character_resource.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import 'beta5_spell_reference.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';

const divineSmiteSpellId = '${Spell.paladinGrantPrefix}divine-smite';
const divineSmiteFreeCastId = 'whetstone:free-cast:$divineSmiteSpellId';
const faithfulSteedSpellId = '${Spell.paladinGrantPrefix}find-steed';
const faithfulSteedFreeCastId = 'whetstone:free-cast:$faithfulSteedSpellId';
const holyNimbusResourceId = 'whetstone:class:holy-nimbus';
const blessedWarriorSpellPrefix = '${Spell.paladinGrantPrefix}blessed-warrior:';
const paladinAdvancementSpellPrefix = 'whetstone:advancement:paladin:';
const _managedResourceIds = {
  divineSmiteFreeCastId,
  faithfulSteedFreeCastId,
  holyNimbusResourceId,
};
const devotionSpellLevels = {
  'Protection from Evil and Good': 3,
  'Shield of Faith': 3,
  'Aid': 5,
  'Zone of Truth': 5,
  'Beacon of Hope': 9,
  'Dispel Magic': 9,
  'Freedom of Movement': 13,
  'Guardian of Faith': 13,
  'Commune': 17,
  'Flame Strike': 17,
};

final blessedWarriorOptions = [
  for (final entry in originSpellMetadata.entries)
    if (entry.value['level'] == 0 &&
        (entry.value['classes'] as List).contains('Cleric'))
      entry.key,
]..sort();

bool hasBlessedWarrior(Character character) =>
    character.levelInClass('Paladin') >= 2 &&
    character.blessedWarriorCantrips.length == 2 &&
    character.blessedWarriorCantrips.every(blessedWarriorOptions.contains);

int blessedWarriorReplacements(Character character) {
  if (!hasBlessedWarrior(character)) return 0;
  final level = character.levelInClass('Paladin');
  return level -
      (character.blessedWarriorThroughLevel ?? level).clamp(2, level);
}

Character chooseBlessedWarrior(Character character, Set<String> choices) {
  final level = character.levelInClass('Paladin');
  final existing = hasBlessedWarrior(character);
  final changed = choices.difference(character.blessedWarriorCantrips).length;
  final replacements = blessedWarriorReplacements(character);
  if (level < 2 ||
      (!existing && !character.unspentStyleGrants.contains('Paladin')) ||
      (character.hasTwoWeaponFighting &&
          character.twoWeaponFightingClass == 'Paladin') ||
      choices.length != 2 ||
      !choices.every(blessedWarriorOptions.contains) ||
      (existing && (changed > 1 || (changed == 1 && replacements == 0)))) {
    throw ArgumentError(
      'Select two Cleric cantrips and replace at most one per Paladin level gained.',
    );
  }
  if (existing && changed == 0) return character;
  return withPaladinSpellGrants(
    character.copyWith(
      blessedWarriorCantrips: {...choices},
      blessedWarriorThroughLevel: existing ? level - replacements + 1 : level,
    ),
  );
}

int paladinPreparedSpellCount(int level) => const [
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

final _paladinSpellCatalog = {
  ...beta5SpellReferenceData,
  ...originSpellMetadata,
};

int paladinSpellLevel(String name) =>
    _paladinSpellCatalog[name]!['level'] as int;

Set<String> paladinGrantedSpellNames(int level, {required bool devotion}) => {
  if (level >= 2) 'Divine Smite',
  if (level >= 5) 'Find Steed',
  if (devotion)
    for (final entry in devotionSpellLevels.entries)
      if (level >= entry.value) entry.key,
};

List<String> paladinAdvancementSpellOptions(
  Character projected,
  List<Spell> spells,
) {
  final level = projected.levelInClass('Paladin');
  final highestTier =
      spellSlotsForClass('Paladin', level).map(spellSlotLevel).lastOrNull ?? 0;
  final excluded = {
    ...paladinGrantedSpellNames(
      level,
      devotion: projected.subclasses['Paladin'] == 'Oath of Devotion',
    ).map(Spell.normalizedName),
    for (final spell in spells) Spell.normalizedName(spell.name),
    for (final grant in originSpellGrants(projected))
      Spell.normalizedName(grant.$2),
  };
  return [
    for (final entry in _paladinSpellCatalog.entries)
      if ((entry.value['level'] as int) > 0 &&
          (entry.value['level'] as int) <= highestTier &&
          (entry.value['classes'] as List).contains('Paladin') &&
          !excluded.contains(Spell.normalizedName(entry.key)))
        entry.key,
  ]..sort();
}

Spell paladinAdvancementSpell(String name) {
  final id =
      '$paladinAdvancementSpellPrefix${name.toLowerCase().replaceAll(' ', '-')}';
  return originSpellMetadata.containsKey(name)
      ? originSpell(
          'advancement',
          name,
          Ability.charisma,
          id: id,
          summary:
              'Paladin spell · Charisma. Resolve targeting and effects at the table.',
        )
      : beta5ReferenceSpell(
          name,
          id: id,
          castingAbility: Ability.charisma,
        ).withPrepared(true);
}

List<Spell> paladinPreparedChoices(Character character) => [
  for (final spell in character.spells)
    if (spell.prepared &&
        spell.level > 0 &&
        (spell.id.startsWith('whetstone:quick:paladin:spell:') ||
            spell.id.startsWith(paladinAdvancementSpellPrefix)))
      spell,
];

Character withPaladinSpellGrants(Character character) {
  final level = character.levelInClass('Paladin');
  final ownsSmite = level >= 2;
  final devotion = character.subclasses['Paladin'] == 'Oath of Devotion';
  final grants = paladinGrantedSpellNames(level, devotion: devotion);
  if (grants.isEmpty &&
      !character.spells.any((spell) => spell.isPaladinGrant) &&
      !character.resources.any(
        (resource) => _managedResourceIds.contains(resource.id),
      )) {
    return character;
  }
  final spells = [
    for (final name in grants)
      beta5ReferenceSpell(
        name,
        id: '${Spell.paladinGrantPrefix}${name.toLowerCase().replaceAll(' ', '-')}',
        castingAbility: Ability.charisma,
        castingGuidance: switch (name) {
          'Divine Smite' =>
            'Confirm the melee hit, creature type and critical status. Soulsmith rolls Radiant damage and tracks the casting cost.',
          'Find Steed' =>
            'Choose a creature type and confirm an open space. Soulsmith records the steed and tracks the casting cost.',
          _ => null,
        },
      ).withPrepared(true),
    if (hasBlessedWarrior(character))
      for (final name in character.blessedWarriorCantrips)
        originSpell(
          'Blessed Warrior',
          name,
          Ability.charisma,
          id: '$blessedWarriorSpellPrefix${name.toLowerCase().replaceAll(' ', '-')}',
          summary: 'Blessed Warrior · Paladin cantrip using Charisma.',
        ),
  ];
  final removedKeys = {
    for (final old in character.spells)
      if (old.isPaladinGrant && !spells.any((spell) => spell.id == old.id))
        old.actionKey,
  };
  return character.copyWith(
    spells: [
      for (final spell in character.spells)
        if (!spell.isPaladinGrant) spell,
      ...spells,
    ],
    resources: [
      for (final resource in character.resources)
        if (!_managedResourceIds.contains(resource.id)) resource,
      if (ownsSmite)
        const CharacterResource(
          id: divineSmiteFreeCastId,
          name: 'Paladin’s Smite · Free Cast',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (level >= 5)
        const CharacterResource(
          id: faithfulSteedFreeCastId,
          name: 'Faithful Steed · Free Cast',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
      if (level >= 20 && devotion)
        const CharacterResource(
          id: holyNimbusResourceId,
          name: 'Holy Nimbus',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.longRest,
        ),
    ],
    initiallyPinnedActionKeys: character.initiallyPinnedActionKeys.difference(
      removedKeys,
    ),
  );
}
