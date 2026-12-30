import 'package:flutter/material.dart';
import '../content/warlock_spells.dart';
import '../content/wizard_signature_spells.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/spell.dart';
import 'class_spell_picker.dart';

/// Keep preview choices separate from the draft. Recheck eligibility when
/// returning from the detailed creator, where class and spellbook can change.
class QuickSpellChoices {
  final Map<int, String> arcana = {};
  final Map<int, String> mastery = {};
  final Set<String> signatures = {};

  bool get isEmpty => arcana.isEmpty && mastery.isEmpty && signatures.isEmpty;

  List<Spell> masteryOptions(Character hero, int tier) => [
    if (hero.levelInClass('Wizard') >= 18)
      for (final spell in hero.spells)
        if (spell.level == tier && spell.isWizardMasteryCandidate) spell,
  ];

  List<Spell> signatureOptions(Character hero) {
    if (hero.levelInClass('Wizard') < 20) return [];
    final names = <String>{};
    return [
      for (final spell in hero.spells)
        if (spell.isWizardSignatureCandidate &&
            names.add(Spell.normalizedName(spell.name)))
          spell,
    ];
  }

  // Older grants and their spent resources belong to the saved character.
  // Advancement may only fill gaps. Existing swaps go through class rules.
  Character? addEarnedChoices(Character hero) {
    if (isEmpty) return hero;
    if (hero.spells.any(
      (spell) => spell.isMysticArcanum && arcana.containsKey(spell.level),
    )) {
      return null;
    }
    final assigned = hero.wizardSignatureSpells.toList();
    final known = hero.spells.where(hero.isWizardMasteredSpell).toList();
    if (mastery.keys.any((tier) => tier != 1 && tier != 2)) return null;
    if (known.any((s) => mastery.containsKey(s.level)) ||
        assigned.length + signatures.length > 2) {
      return null;
    }
    final chosen = applyTo(hero);
    if (chosen == null) return null;
    if (arcana.isNotEmpty) return chosen;
    final combined = hero.copyWith(
      wizardMasteredSpellIds: {...known.map((s) => s.id), ...mastery.values},
      wizardSignatureSpellIds: {...assigned.map((s) => s.id), ...signatures},
    );
    if (combined.wizardSignatureSpells.length !=
        assigned.length + signatures.length) {
      return null;
    }
    return withWizardSignatureResources(combined);
  }

  Character? applyTo(Character hero) {
    if (isEmpty) return hero;
    final tiers = warlockArcanumTiers(hero.levelInClass('Warlock'));
    if (arcana.isNotEmpty) {
      if (mastery.isNotEmpty || signatures.isNotEmpty) return null;
      if (!arcana.entries.every(
        (e) =>
            tiers.contains(e.key) &&
            mysticArcanumOptions(e.key).contains(e.value),
      )) {
        return null;
      }
      return hero.copyWith(
        spells: [
          for (final spell in hero.spells)
            if (!spell.isMysticArcanum || !arcana.containsKey(spell.level))
              spell,
          for (final name in arcana.values) mysticArcanumSpell(name),
        ],
      );
    }
    for (final entry in mastery.entries) {
      if (!masteryOptions(
        hero,
        entry.key,
      ).any((spell) => spell.id == entry.value)) {
        return null;
      }
    }
    if (signatures.isNotEmpty &&
        !signatureOptions(
          hero,
        ).map((s) => s.id).toSet().containsAll(signatures)) {
      return null;
    }
    return withWizardSignatureResources(
      hero.copyWith(
        wizardMasteredSpellIds: mastery.values.toSet(),
        wizardSignatureSpellIds: {...signatures},
      ),
    );
  }
}

class QuickSpellPicker extends StatelessWidget {
  final Character hero;
  final QuickSpellChoices choices;
  final bool advancing;
  final VoidCallback changed;

  const QuickSpellPicker({
    super.key,
    required this.hero,
    required this.choices,
    this.advancing = false,
    required this.changed,
  });

  @override
  Widget build(BuildContext context) {
    final tiers = warlockArcanumTiers(hero.levelInClass('Warlock')).where(
      (tier) =>
          !advancing ||
          !hero.spells.any((s) => s.isMysticArcanum && s.level == tier),
    );
    final wizard = hero.levelInClass('Wizard');
    if (tiers.isEmpty && wizard < 18 && choices.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tiers.isNotEmpty) ...[
          const Text('Mystic Arcanum'),
          for (final tier in tiers)
            OutlinedButton(
              key: ValueKey('quick-arcanum-$tier'),
              onPressed: () async {
                final name = await pickArcanum(context, tier);
                if (!context.mounted || name == null) return;
                choices.arcana[tier] = name;
                changed();
              },
              child: Text(
                'Level $tier · ${choices.arcana[tier] ?? 'Choose spell'}',
              ),
            ),
        ],
        if (wizard >= 18) ...[
          const Text('Spell Mastery'),
          for (final tier in [1, 2])
            if ((advancing
                    ? hero.spells
                          .where(hero.isWizardMasteredSpell)
                          .where((spell) => spell.level == tier)
                          .firstOrNull
                    : null)
                case final retained?)
              Text('Level $tier · ${retained.name} · Retained')
            else if (choices.masteryOptions(hero, tier) case final options
                when options.isNotEmpty)
              OutlinedButton(
                key: ValueKey('quick-mastery-$tier'),
                onPressed: () async {
                  final choice = await pickMasteredSpell(
                    context,
                    tier,
                    options,
                  );
                  if (!context.mounted || choice == null) return;
                  choices.mastery[tier] = choice.id;
                  changed();
                },
                child: Text(
                  'Level $tier · ${options.where((spell) => spell.id == choices.mastery[tier]).firstOrNull?.name ?? 'Choose mastery'}',
                ),
              )
            else
              Text(
                'Add an eligible level $tier action spell to your spellbook for mastery.',
              ),
        ],
        if (wizard >= 20) ...[
          const Text('Signature Spells'),
          for (final spell in hero.wizardSignatureSpells)
            if (advancing && !choices.signatures.contains(spell.id))
              Text('${spell.name} · Retained')
            else
              ListTile(
                title: Text(spell.name),
                trailing: IconButton(
                  tooltip: 'Remove ${spell.name} from Signature Spells',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    choices.signatures.remove(spell.id);
                    changed();
                  },
                ),
              ),
          if ((advancing
                  ? hero.wizardSignatureSpells.length
                  : choices.signatures.length) <
              2)
            OutlinedButton(
              key: const ValueKey('quick-signature'),
              onPressed: () async {
                final choice = await pickSignatureSpell(
                  context,
                  choices
                      .signatureOptions(hero)
                      .where(
                        (s) =>
                            !choices.signatures.contains(s.id) &&
                            (!advancing || !hero.isWizardSignatureSpell(s)),
                      )
                      .toList(),
                );
                if (!context.mounted || choice == null) return;
                choices.signatures.add(choice.id);
                changed();
              },
              child: const Text('Choose a Signature Spell'),
            ),
        ],
        if (!choices.isEmpty)
          TextButton(
            onPressed: () {
              choices.arcana.clear();
              choices.mastery.clear();
              choices.signatures.clear();
              changed();
            },
            child: const Text('Reset class spell choices'),
          ),
        const Text('You can finish these choices later in Profile.'),
      ],
    );
  }
}
