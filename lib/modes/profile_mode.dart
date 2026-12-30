import 'package:flutter/material.dart';

import '../models/ability.dart';
import '../content/class_equipment_training.dart';
import '../models/character.dart';
import '../models/character_biography.dart';
import '../models/character_action.dart';
import '../models/character_state.dart';
import '../models/feature.dart';
import '../widgets/action_card.dart';
import '../widgets/ability_score_grid.dart';
import '../widgets/origin_summary.dart';

class ProfileModeView extends StatelessWidget {
  final Character character;
  final ValueChanged<Ability>? onAbilityLongPress;
  final VoidCallback onExitCharacter;
  final CharacterState characterState;
  final ValueChanged<CharacterAction> onFeatureTap;
  final ValueChanged<Feature> onManageFeature;
  final VoidCallback onAddFeature;
  final VoidCallback onAdvanceCharacter;
  final VoidCallback? onScholar;
  final VoidCallback? onWizardMastery;
  final VoidCallback? onWizardSignature;
  final VoidCallback? onMysticArcanum;
  final VoidCallback? onWarlockInvocation;
  final VoidCallback? onReplaceWarlockInvocation;
  final VoidCallback? onEpicBoon;
  final VoidCallback? onBoonOfFate;
  final VoidCallback? onStrokeOfLuck;
  final VoidCallback? onPrimalKnowledge;
  final VoidCallback? onElementalFury;
  final VoidCallback? onBlessedStrikes;
  final VoidCallback? onLoreProficiencies;
  final VoidCallback? onBardExpertise;
  final VoidCallback? onRogueExpertise;
  final VoidCallback? onRogueLanguage;
  final VoidCallback? onRangerTraining;
  final VoidCallback? onMovementArmour;
  final VoidCallback? onWeaponMastery;
  final VoidCallback? onHunterPrey;
  final VoidCallback? onHunterDefense;
  final VoidCallback? onDruidicWarrior;
  final VoidCallback? onBlessedWarrior;
  final VoidCallback? onRangerArchery;
  final VoidCallback? onDefenseStyle;
  final VoidCallback? onGreatWeaponStyle;
  final VoidCallback? onTwoWeaponFighting;
  final VoidCallback? onMetamagic;
  final VoidCallback? onEditWalkingSpeed;
  final VoidCallback? onEditBiography;
  final int? giftOfTheDepthsSwimSpeed;

  const ProfileModeView({
    super.key,
    required this.character,
    this.giftOfTheDepthsSwimSpeed,
    this.onAbilityLongPress,
    required this.onExitCharacter,
    required this.characterState,
    required this.onFeatureTap,
    required this.onManageFeature,
    required this.onAddFeature,
    required this.onAdvanceCharacter,
    this.onScholar,
    this.onWizardMastery,
    this.onWizardSignature,
    this.onMysticArcanum,
    this.onWarlockInvocation,
    this.onReplaceWarlockInvocation,
    this.onEpicBoon,
    this.onBoonOfFate,
    this.onStrokeOfLuck,
    this.onPrimalKnowledge,
    this.onElementalFury,
    this.onBlessedStrikes,
    this.onLoreProficiencies,
    this.onBardExpertise,
    this.onRogueExpertise,
    this.onRogueLanguage,
    this.onRangerTraining,
    this.onMovementArmour,
    this.onWeaponMastery,
    this.onHunterPrey,
    this.onHunterDefense,
    this.onDruidicWarrior,
    this.onBlessedWarrior,
    this.onRangerArchery,
    this.onDefenseStyle,
    this.onGreatWeaponStyle,
    this.onTwoWeaponFighting,
    this.onMetamagic,
    this.onEditWalkingSpeed,
    this.onEditBiography,
  });

  String get displayProficiencyBonus {
    final bonus = character.proficiencyBonus;
    return bonus > 0 ? '+$bonus' : '$bonus';
  }

  @override
  Widget build(BuildContext context) {
    final biography = character.biography;
    final bioLine = [
      if (biography.valueOf(BiographyField.age).isNotEmpty)
        'Age ${biography.valueOf(BiographyField.age)}',
      if (biography.valueOf(BiographyField.pronouns).isNotEmpty)
        biography.valueOf(BiographyField.pronouns),
      if (biography.valueOf(BiographyField.alignment).isNotEmpty)
        biography.valueOf(BiographyField.alignment),
    ].join(' · ');
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onMetamagic != null)
            Card(
              child: ListTile(
                key: const ValueKey('choose-metamagic'),
                leading: const Icon(Icons.auto_fix_high),
                title: const Text('Metamagic'),
                subtitle: Text(
                  character.metamagicOptions.isEmpty
                      ? 'Choose your known options'
                      : character.metamagicOptions
                            .map((option) => option.label)
                            .join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onMetamagic,
              ),
            ),
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(
                character.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Level ${character.level} ${character.characterClass}'
                '${character.subclasses.isEmpty ? '' : '\n${character.subclasses.values.join(' · ')}'}'
                '${character.primalOrder == null ? '' : '\nPrimal Order · ${character.primalOrder!.label}'}',
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (character.origin != null)
            OriginSummary(
              origin: character.origin!,
              baseWalkingSpeed: character.baseWalkingSpeed,
              largeForm: characterState.activeConditions.contains(
                largeFormCondition,
              ),
            ),
          if (character.hasWardenTraining)
            const Card(
              child: ListTile(
                title: Text('Warden training'),
                subtitle: Text(
                  'Martial weapon proficiency · Medium armor training',
                ),
              ),
            ),
          if (character.levelInClass('Cleric') > 0 &&
              character.divineOrder != null)
            Card(
              child: ListTile(
                title: Text('Divine Order · ${character.divineOrder!.label}'),
                subtitle: Text(character.divineOrder!.guidance),
              ),
            ),
          if (character.levelInClass('Cleric') >= 7 &&
              character.blessedStrikes != null)
            Card(
              child: ListTile(
                title: Text(
                  'Blessed Strikes · ${character.blessedStrikes!.label}',
                ),
                subtitle: Text(character.blessedStrikes!.guidance),
              ),
            ),
          if (character.elementalFury case final choice?
              when character.levelInClass('Druid') >= 7)
            Card(
              child: ListTile(title: Text('Elemental Fury · ${choice.label}')),
            ),
          if (characterState.divineInterventionRestsRemaining > 0)
            Card(
              child: ListTile(
                title: const Text('Greater Divine Intervention · Cooldown'),
                subtitle: Text(
                  '${characterState.divineInterventionRestsRemaining} Long Rests until Divine Intervention returns. Short Rests do not reduce this Wish cooldown.',
                ),
              ),
            ),
          Card(
            child: ListTile(
              title: const Text('Proficiency Bonus'),
              trailing: Text(
                displayProficiencyBonus,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: const ValueKey('advance-character'),
              leading: const Icon(Icons.trending_up),
              title: const Text('Advance Character'),
              subtitle: Text(
                'Level ${character.level} • Max HP ${character.maxHp} • '
                'Proficiency $displayProficiencyBonus',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onAdvanceCharacter,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Features & Traits',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                key: const ValueKey('add-profile-feature'),
                tooltip: 'Add feature or action',
                onPressed: onAddFeature,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            character.features.isEmpty
                ? 'Use + to add a feature or action.'
                : 'Long press a feature to edit, pin, or remove it.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          if (character.features.isEmpty)
            const Card(
              child: ListTile(
                dense: true,
                leading: Icon(Icons.bolt_outlined),
                title: Text('No features or actions added yet'),
                subtitle: Text('Use the + button above to add one.'),
              ),
            )
          else
            for (final feature in character.features)
              ActionCard(
                action: feature,
                isPinned: characterState.pinnedActionKeys.contains(
                  feature.actionKey,
                ),
                onTap: () => onFeatureTap(feature),
                onLongPress: () => onManageFeature(feature),
              ),
          const SizedBox(height: 20),
          const Text(
            'Ability Scores',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          AbilityScoreGrid(
            character: character,
            onAbilityLongPress: onAbilityLongPress,
          ),
          const SizedBox(height: 28),
          if (onScholar != null)
            OutlinedButton(
              onPressed: onScholar,
              child: const Text('Scholar · Choose Expertise'),
            ),
          if (onWizardMastery != null)
            OutlinedButton(
              onPressed: onWizardMastery,
              child: const Text('Spell Mastery · Choose spells'),
            ),
          if (onWizardSignature != null)
            OutlinedButton(
              onPressed: onWizardSignature,
              child: const Text('Signature Spells · Choose spells'),
            ),
          if (onMysticArcanum != null)
            OutlinedButton(
              onPressed: onMysticArcanum,
              child: const Text('Mystic Arcanum · Choose spell'),
            ),
          if (onWarlockInvocation != null)
            OutlinedButton(
              onPressed: onWarlockInvocation,
              child: const Text('Eldritch Invocations · Choose'),
            ),
          if (onEpicBoon != null)
            OutlinedButton(
              onPressed: onEpicBoon,
              child: const Text('Choose Epic Boon'),
            ),
          if (character.epicBoon case final boon?)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(boon.label),
              subtitle: Text(
                '${character.epicBoonAbility?.label ?? 'Ability score'} +1 · ${boon.guidance}',
              ),
            ),
          if (onBoonOfFate != null)
            OutlinedButton(
              onPressed: onBoonOfFate,
              child: const Text('Improve Fate · Roll 2d4'),
            ),
          if (onStrokeOfLuck != null)
            OutlinedButton(
              onPressed: onStrokeOfLuck,
              child: const Text('Stroke of Luck · Confirm failed test'),
            ),
          if (onPrimalKnowledge != null)
            OutlinedButton(
              onPressed: onPrimalKnowledge,
              child: const Text('Primal Knowledge · Choose skill'),
            ),
          if (onElementalFury != null)
            OutlinedButton(
              onPressed: onElementalFury,
              child: const Text('Elemental Fury · Choose option'),
            ),
          if (onBlessedStrikes != null)
            OutlinedButton(
              onPressed: onBlessedStrikes,
              child: const Text('Blessed Strikes · Choose option'),
            ),
          if (onWeaponMastery != null)
            OutlinedButton(
              onPressed: onWeaponMastery,
              child: const Text('Weapon Mastery · Choose weapon'),
            ),
          if (onRangerTraining != null)
            OutlinedButton(
              onPressed: onRangerTraining,
              child: const Text('Ranger · Choose training'),
            ),
          if (onMovementArmour != null)
            OutlinedButton(
              onPressed: onMovementArmour,
              child: Text(
                '${character.hasRoving || character.hasFastMovement ? character.movementArmourFeature : 'Rage'} · '
                '${character.heavyArmourConfirmed
                    ? 'Heavy armor'
                    : character.rovingWithoutHeavyArmour
                    ? 'No Heavy armor'
                    : 'Review armor'}',
              ),
            ),
          if (onDruidicWarrior != null)
            OutlinedButton(
              onPressed: onDruidicWarrior,
              child: const Text('Druidic Warrior · Choose cantrips'),
            ),
          if (onRangerArchery != null)
            OutlinedButton(
              key: const ValueKey('ranger-archery'),
              onPressed: onRangerArchery,
              child: Text(
                character.hasArchery
                    ? 'Archery · Fighting Style active'
                    : 'Archery · Choose Fighting Style',
              ),
            ),
          if (character.hasTwoWeaponFighting)
            Text('Two-Weapon Fighting · ${character.twoWeaponFightingClass}')
          else if (onTwoWeaponFighting != null)
            OutlinedButton(
              onPressed: onTwoWeaponFighting,
              child: const Text('Choose Two-Weapon Fighting'),
            ),
          if (character.hasDefenseStyle)
            Text(
              'Defense · ${character.defenseStyleClass} · +1 AC while wearing armor',
            )
          else if (onDefenseStyle != null)
            OutlinedButton(
              onPressed: onDefenseStyle,
              child: const Text('Choose Defense'),
            ),
          if (character.hasGreatWeaponStyle)
            Text('Great Weapon Fighting · ${character.greatWeaponStyleClass}')
          else if (onGreatWeaponStyle != null)
            OutlinedButton(
              onPressed: onGreatWeaponStyle,
              child: const Text('Choose Great Weapon Fighting'),
            ),
          if (onHunterPrey != null)
            OutlinedButton(
              onPressed: onHunterPrey,
              child: Text(
                'Hunter’s Prey · ${character.hunterPrey?.label ?? 'Choose option'}',
              ),
            ),
          if (onHunterDefense != null)
            OutlinedButton(
              onPressed: onHunterDefense,
              child: Text(
                'Defensive Tactics · ${character.hunterDefense?.label ?? 'Choose option'}',
              ),
            ),
          if (character.additionalLanguages.isNotEmpty)
            ListTile(
              title: const Text('Additional languages'),
              subtitle: Text(
                (character.additionalLanguages.toList()..sort()).join(', '),
              ),
            ),
          if (onLoreProficiencies != null)
            OutlinedButton(
              onPressed: onLoreProficiencies,
              child: const Text('Lore Bard · Choose three skills'),
            ),
          if (onBardExpertise != null)
            OutlinedButton(
              onPressed: onBardExpertise,
              child: const Text('Bard Expertise · Choose skills'),
            ),
          if (onRogueExpertise != null)
            OutlinedButton(
              onPressed: onRogueExpertise,
              child: const Text('Rogue Expertise · Choose skills'),
            ),
          if (onRogueLanguage != null)
            OutlinedButton(
              onPressed: onRogueLanguage,
              child: const Text('Thieves’ Cant · Choose language'),
            ),
          if (onBlessedWarrior != null)
            OutlinedButton(
              onPressed: onBlessedWarrior,
              child: const Text('Blessed Warrior · Choose cantrips'),
            ),
          if (onReplaceWarlockInvocation != null)
            OutlinedButton(
              onPressed: onReplaceWarlockInvocation,
              child: const Text('Eldritch Invocations · Replace one'),
            ),
          if (onEditWalkingSpeed != null)
            ListTile(
              key: const ValueKey('base-walking-speed'),
              leading: const Icon(Icons.directions_walk),
              title: const Text('Base walking Speed'),
              subtitle: Text('${character.baseWalkingSpeed} ft.'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: onEditWalkingSpeed,
            ),
          if (giftOfTheDepthsSwimSpeed case final speed?)
            ListTile(
              leading: const Icon(Icons.pool),
              title: Text('Swim Speed · $speed ft.'),
              subtitle: const Text('Gift of the Depths · Breathe underwater'),
            ),
          if (onEditBiography != null)
            ListTile(
              key: const ValueKey('character-biography'),
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Biography'),
              subtitle: bioLine.isEmpty
                  ? null
                  : Text(bioLine, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.edit_outlined),
              onTap: onEditBiography,
            ),
          if (ClassEquipmentTraining.of(character) case final training
              when training.simple)
            Card(
              child: ExpansionTile(
                title: const Text('Class equipment training'),
                subtitle: Text(training.weaponSummary),
                children: [
                  ListTile(
                    title: const Text('Armor and shields'),
                    subtitle: Text(
                      training.armour.isEmpty
                          ? 'None granted by class'
                          : training.armourSummary,
                    ),
                  ),
                  for (final weapon in character.weapons)
                    ListTile(
                      title: Text(weapon.name),
                      subtitle: Text(
                        weapon.category == null
                            ? 'Confirm weapon category'
                            : training.trainedWith(weapon)
                            ? 'Proficient from class'
                            : 'Check other proficiency sources',
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Class and order grants only. Confirm additional training at the table. Saved attack bonuses are unchanged.',
                    ),
                  ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: onExitCharacter,
            icon: const Icon(Icons.logout),
            label: const Text('Exit Character'),
          ),
        ],
      ),
    );
  }
}
