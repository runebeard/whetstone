import '../models/ability.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/feature.dart';
import 'origin_equipment.dart';

const bodyAndMindFeature = Feature(
  id: 'whetstone:class:body-and-mind',
  name: 'Body and Mind',
  summary:
      'Dexterity and Wisdom increased by 4, capped at 25. The score increases have already been applied.',
);
const primalChampionFeature = Feature(
  id: 'whetstone:class:primal-champion',
  name: 'Primal Champion',
  summary:
      'Strength and Constitution increased by 4, capped at 25. The scores and Constitution-based maximum HP increases have already been applied.',
);
const bodyAndMindAbilities = {Ability.dexterity, Ability.wisdom};
const primalChampionAbilities = {Ability.strength, Ability.constitution};

int capstoneAbilityScore(int score) =>
    score >= 25 ? score : (score + 4).clamp(0, 25);

Character applyStartingCapstone(Character character) {
  final (feature, abilities) = switch (character.characterClass) {
    'Barbarian' when character.levelInClass('Barbarian') >= 20 => (
      primalChampionFeature,
      primalChampionAbilities,
    ),
    'Monk' when character.levelInClass('Monk') >= 20 => (
      bodyAndMindFeature,
      bodyAndMindAbilities,
    ),
    _ => (null, const <Ability>{}),
  };
  if (feature == null ||
      character.features.any((added) => added.id == feature.id)) {
    return character;
  }
  final improved = character.copyWith(
    abilityScores: {
      ...character.abilityScores,
      for (final ability in abilities)
        ability: capstoneAbilityScore(character.scoreFor(ability)),
    },
    features: [...character.features, feature],
  );
  final hp =
      character.level *
      (improved.abilityModifierFor(Ability.constitution) -
          character.abilityModifierFor(Ability.constitution));
  final initiative =
      improved.abilityModifierFor(Ability.dexterity) -
      character.abilityModifierFor(Ability.dexterity);
  final monkRecovery = feature == bodyAndMindFeature
      ? BuiltInClass.monk
            .classResources(
              20,
              subclass: improved.subclasses['Monk'],
              charismaModifier: improved.abilityModifierFor(Ability.charisma),
              wisdomModifier: improved.abilityModifierFor(Ability.wisdom),
            )
            .where((pool) => pool.id == wholenessOfBodyResourceId)
            .firstOrNull
      : null;
  return refreshStartingWeaponModifiers(
    character,
    improved.copyWith(
      maxHp: character.maxHp + hp,
      currentHp: character.currentHp + hp,
      initiativeModifier: character.initiativeModifier + initiative,
      armourClass: character.origin?.choices['equipArmour'] == 'no'
          ? character.armourClass
          : startingArmourClass(improved),
      resources: [
        for (final resource in character.resources)
          if (resource.id == monkRecovery?.id) monkRecovery! else resource,
      ],
    ),
  );
}
