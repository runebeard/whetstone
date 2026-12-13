import '../models/ability.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import 'beta5_spell_reference.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';

const loreBardDiscoveryCount = 2;
const bardPreparedSpellPrefix = 'whetstone:quick:bard:spell:';
const _discoveryClasses = {'Cleric', 'Druid', 'Wizard'};
final _discoveryCatalog = {...beta5SpellReferenceData, ...originSpellMetadata};

int magicalDiscoverySpellLevel(String name) =>
    _discoveryCatalog[name]!['level'] as int;

bool isBardSpell(String name) =>
    (_discoveryCatalog[name]?['classes'] as List?)?.contains('Bard') ?? false;

bool isBardMagicalSecretSource(List<dynamic> classes) =>
    classes.any(_discoveryClasses.contains);

Spell bardAdvancementSpell(String name) {
  final id =
      '$bardPreparedSpellPrefix${name.toLowerCase().replaceAll(' ', '-')}';
  final spell = originSpellMetadata.containsKey(name)
      ? originSpell(
          'bard',
          name,
          Ability.charisma,
          id: id,
          summary:
              'Bard spell · Charisma. Confirm targeting and components at the table.',
        )
      : beta5ReferenceSpell(name, id: id, castingAbility: Ability.charisma);
  return spell.withPrepared(true);
}

List<String> magicalDiscoveryOptions(
  int bardLevel,
  Iterable<String> excludedNames,
) {
  if (bardLevel < 6) return [];
  final highestTier =
      spellSlotsForClass('Bard', bardLevel).map(spellSlotLevel).lastOrNull ?? 0;
  final excluded = excludedNames.map(Spell.normalizedName).toSet();
  return [
    for (final entry in _discoveryCatalog.entries)
      if ((entry.value['level'] as int) <= highestTier &&
          (entry.value['classes'] as List).any(_discoveryClasses.contains) &&
          !excluded.contains(Spell.normalizedName(entry.key)))
        entry.key,
  ]..sort();
}

Spell magicalDiscoverySpell(String name) {
  final id =
      '${Spell.bardDiscoveryPrefix}${name.toLowerCase().replaceAll(' ', '-')}';
  return originSpellMetadata.containsKey(name)
      ? originSpell(
          'discovery',
          name,
          Ability.charisma,
          id: id,
          summary:
              'Magical Discoveries · Charisma. Resolve targeting and effects at the table.',
        )
      : beta5ReferenceSpell(
          name,
          id: id,
          castingAbility: Ability.charisma,
        ).withPrepared(true);
}
