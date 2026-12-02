import 'package:flutter/material.dart';
import '../content/wild_shape_forms.dart';
import '../models/skill.dart';
import '../models/form_hit_points.dart';
import '../models/form_condition_state.dart';
import '../models/form_profile.dart';
import '../models/form_card_stats.dart';

Future<void> showWildShapeReferenceDialog(
  BuildContext context,
  WildShapeForm form,
) {
  // Do not restore the search field/keyboard when the preview closes.
  FocusManager.instance.primaryFocus?.unfocus();
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(form.name),
      scrollable: true,
      content: WildShapeStatBlock(form: form),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// Creature reference and manual form HP, separate from character HP controls.
class WildShapeReferenceCard extends StatelessWidget {
  final WildShapeForm form;
  final VoidCallback onDetails;
  final FormHitPoints? hitPoints;
  final ValueChanged<int>? onAdjustHp;
  final VoidCallback? onTrackHp;
  final FormConditionState? conditions;
  final VoidCallback? onConditions;
  final VoidCallback? onEditMaximum;
  final FormProfile? profile;
  final VoidCallback? onEditProfile;
  final FormCardStats? cardStats;
  final VoidCallback? onEditCardStats;
  const WildShapeReferenceCard({
    super.key,
    required this.form,
    required this.onDetails,
    this.hitPoints,
    this.onAdjustHp,
    this.onTrackHp,
    this.conditions,
    this.onConditions,
    this.onEditMaximum,
    this.profile,
    this.onEditProfile,
    this.cardStats,
    this.onEditCardStats,
  });

  @override
  Widget build(BuildContext context) {
    final reference = form.reference;
    return Card(
      key: const ValueKey('wild-shape-reference-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wild Shape · ${profile?.displayName ?? form.name}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (profile case final description?) ...[
              Text('Base form: ${form.name}'),
              Text(
                '${description.size} ${description.creatureType} · Descriptive',
              ),
              if (description.senses.isNotEmpty)
                Text('Senses: ${description.senses}'),
              if (description.languages.isNotEmpty)
                Text('Languages: ${description.languages}'),
              if (description.notes.isNotEmpty)
                Text('Notes: ${description.notes}'),
            ],
            if (reference != null) ...[
              if (profile == null) Text(reference.description),
              Text(
                'Stat-block HP ${reference.hitPoints} · AC ${form.armourClass}',
              ),
            ],
            Text('Speed ${form.speed}'),
            if (cardStats case final stats?)
              Text(
                'Manual form card: AC ${stats.armourClass} · Walking speed ${stats.walkingSpeed} ft.',
              ),
            if (cardStats?.hasAdditionalMovement == true)
              Text(
                'Manual movement: Flying ${cardStats!.flyingSpeed == null ? 'None' : '${cardStats!.flyingSpeed} ft.'} · Swimming ${cardStats!.swimmingSpeed == null ? 'None' : '${cardStats!.swimmingSpeed} ft.'}',
              ),
            const Text(
              'Character HP and temporary HP are separate from this form card.',
            ),
            if (hitPoints case final hp?)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Lose 1 form HP',
                    onPressed: hp.current > 0 && onAdjustHp != null
                        ? () => onAdjustHp!(-1)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text('Form HP ${hp.current}/${hp.maximum}'),
                  IconButton(
                    tooltip: 'Restore 1 form HP',
                    onPressed: hp.current < hp.maximum && onAdjustHp != null
                        ? () => onAdjustHp!(1)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              )
            else if (onTrackHp != null)
              TextButton(
                onPressed: onTrackHp,
                child: const Text('Track form HP'),
              ),
            if (hitPoints != null && onEditMaximum != null)
              TextButton(
                onPressed: onEditMaximum,
                child: const Text('Edit form HP maximum'),
              ),
            if (onConditions != null) ...[
              Text(
                'Form conditions: ${conditions == null
                    ? 'None recorded'
                    : conditions!.conditions.isEmpty
                    ? 'None'
                    : (conditions!.conditions.toList()..sort()).join(', ')}',
              ),
              TextButton(
                onPressed: onConditions,
                child: const Text('Form conditions'),
              ),
            ],
            if (onEditProfile != null)
              TextButton(
                onPressed: onEditProfile,
                child: const Text('Edit form description'),
              ),
            if (onEditCardStats != null)
              TextButton(
                onPressed: onEditCardStats,
                child: const Text('Edit form card AC and speed'),
              ),
            TextButton(onPressed: onDetails, child: const Text('Form details')),
          ],
        ),
      ),
    );
  }
}

class WildShapeStatBlock extends StatelessWidget {
  final WildShapeForm form;
  const WildShapeStatBlock({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    final reference = form.reference;
    String signed(int value) => value >= 0 ? '+$value' : '$value';
    final additionalRules = <String>[
      if (form.skillModifiers.isNotEmpty)
        'Beast skills: ${form.skillModifiers.entries.map((entry) {
          final label = standardSkills.where((skill) => skill.id == entry.key).firstOrNull?.name ?? entry.key;
          return '$label ${signed(entry.value)}';
        }).join(', ')}',
      if (form.saveModifiers.isNotEmpty)
        'Beast saving throws: ${form.saveModifiers.entries.map((entry) => '${entry.key.label} ${signed(entry.value)}').join(', ')}',
      if (form.resistances.isNotEmpty)
        'Damage Resistances: ${form.resistances.join(', ')}',
      if (form.onHitEffect case final effect?) 'On hit: $effect',
      if (form.saveAction case final action?)
        '${action.name}: DC ${action.dc} ${action.saveAbility.label} saving throw · ${action.target}. '
            '${action.damageFormula == null ? '' : '${action.damageFormula} ${action.damageType} damage. '}'
            '${action.failureEffect}',
      if (form.swallow case final swallow?) 'Swallow: ${swallow.rules}',
    ];
    return Text(
      '${reference == null ? '' : '${reference.description}\nStat-block HP ${reference.hitPoints} · '}'
      'AC ${form.armourClass} · Speed ${form.speed}\n'
      'STR ${form.strength} · DEX ${form.dexterity} · CON ${form.constitution}\n\n'
      '${form.senses.isEmpty ? '' : '${form.senses}\n\n'}'
      '${form.attack}${form.trait == null ? '' : '\n\n${form.trait}'}\n\n'
      '${additionalRules.isEmpty ? '' : '${additionalRules.join('\n\n')}\n\n'}'
      'Stat-block HP is a reference. Keep using your character’s HP and temporary HP.',
    );
  }
}
