import '../models/spell.dart';
import '../models/ability.dart';
import 'beta5_spell_reference_data.dart';

export 'beta5_spell_reference_data.dart';

/// A text-and-casting-details template, with no inferred damage automation.
/// Preserve the original rules text rather than approximating unsupported
/// projectile, healing, delayed, or additional effects with one damage roll.
Spell beta5ReferenceSpell(
  String name, {
  String? id,
  Ability? castingAbility,
  String? castingGuidance,
  String? castingTime,
  bool? ritual,
}) {
  final data = beta5SpellReferenceData[name];
  if (data == null) throw ArgumentError.value(name, 'name', 'Unknown spell');
  return Spell(
    id: id ?? 'spell-${DateTime.now().microsecondsSinceEpoch}',
    name: name,
    level: data['level'] as int,
    prepared: false,
    castingAbility: castingAbility,
    savingThrowAbility: Spell.areaControlSaveFor(name),
    concentration: data['concentration'] as bool,
    ritual: ritual ?? data['ritual'] as bool,
    castingTime: castingTime ?? data['castingTime'] as String,
    range: data['range'] as String,
    components: data['components'] as String,
    duration: data['duration'] as String,
    summary: [
      '${data['school']} · ${(data['classes'] as List).join(', ')}',
      data['description'] as String,
      if (data['higherLevelDescription'] case final String text)
        'At higher levels: $text',
      if (data['cantripUpgradeDescription'] case final String text)
        'Cantrip upgrade: $text',
      castingGuidance ??
          'Reference details from the Beta 5 SRD. Resolve effects at the table; '
              'this template does not add automatic damage or healing.',
      'SRD 5.2.1 · Wizards of the Coast LLC · CC BY 4.0 · '
          'https://www.dndbeyond.com/srd · '
          'https://creativecommons.org/licenses/by/4.0/',
    ].join('\n\n'),
  );
}
