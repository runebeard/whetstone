import '../models/ability.dart';
import '../models/character.dart';
import '../models/character_resource.dart';
import '../models/spell.dart';
import 'beta5_spell_reference.dart';

const divineSmiteSpellId = '${Spell.paladinGrantPrefix}divine-smite';
const divineSmiteFreeCastId = 'whetstone:free-cast:$divineSmiteSpellId';
const faithfulSteedSpellId = '${Spell.paladinGrantPrefix}find-steed';
const faithfulSteedFreeCastId = 'whetstone:free-cast:$faithfulSteedSpellId';
const _freeCastIds = {divineSmiteFreeCastId, faithfulSteedFreeCastId};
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

Character withPaladinSpellGrants(Character character) {
  final level = character.levelInClass('Paladin');
  final ownsSmite = level >= 2;
  final grants = [
    if (ownsSmite) 'Divine Smite',
    if (level >= 5) 'Find Steed',
    if (character.subclasses['Paladin'] == 'Oath of Devotion')
      for (final entry in devotionSpellLevels.entries)
        if (level >= entry.value) entry.key,
  ];
  if (grants.isEmpty &&
      !character.spells.any((spell) => spell.isPaladinGrant) &&
      !character.resources.any(
        (resource) => _freeCastIds.contains(resource.id),
      )) {
    return character;
  }
  final spells = [
    for (final name in grants)
      beta5ReferenceSpell(
        name,
        id: '${Spell.paladinGrantPrefix}${name.toLowerCase().replaceAll(' ', '-')}',
        castingAbility: Ability.charisma,
      ).withPrepared(true),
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
        if (!_freeCastIds.contains(resource.id)) resource,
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
    ],
    initiallyPinnedActionKeys: character.initiallyPinnedActionKeys.difference(
      removedKeys,
    ),
  );
}
