import '../models/ability.dart';
import '../models/spell.dart';
import 'beta5_spell_reference.dart';

List<String> mysticArcanumOptions(int tier) => [
  for (final entry in beta5SpellReferenceData.entries)
    if (entry.value['level'] == tier &&
        (entry.value['classes'] as List).contains('Warlock'))
      entry.key,
]..sort();

Spell mysticArcanumSpell(String name) => beta5ReferenceSpell(
  name,
  id: '${Spell.mysticArcanumPrefix}${name.toLowerCase().replaceAll(' ', '-')}',
  castingAbility: Ability.charisma,
).withPrepared(true);
