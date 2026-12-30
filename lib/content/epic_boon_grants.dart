import '../models/ability.dart';
import '../models/character.dart';
import '../models/epic_boon.dart';
import 'origin_equipment.dart';

List<EpicBoon> availableEpicBoons(Character character) => [
  if (character.canChooseEpicBoon)
    for (final boon in EpicBoon.values)
      if ((boon != EpicBoon.spellRecall || character.qualifiesForSpellRecall) &&
          eligibleEpicBoonAbilities(character, boon).isNotEmpty)
        boon,
];

List<Ability> eligibleEpicBoonAbilities(Character character, EpicBoon boon) =>
    boon.abilities
        .where((ability) => character.scoreFor(ability) < 30)
        .toList();

Character applyEpicBoon(Character character, EpicBoon boon, Ability ability) {
  if (!availableEpicBoons(character).contains(boon) ||
      !eligibleEpicBoonAbilities(character, boon).contains(ability)) {
    throw ArgumentError('Choose an eligible Epic Boon and ability score.');
  }
  final improved = character.copyWith(
    abilityScores: {
      ...character.abilityScores,
      ability: character.scoreFor(ability) + 1,
    },
    pendingImprovements: {
      for (final key in character.pendingImprovements)
        if (!key.endsWith(' 19')) key,
    },
    epicBoon: boon,
    epicBoonAbility: ability,
    resources: [
      ...character.resources,
      if (boon == EpicBoon.fate) boonOfFateResource,
    ],
  );
  final hpIncrease =
      character.level *
      (improved.abilityModifierFor(Ability.constitution) -
          character.abilityModifierFor(Ability.constitution));
  final initiativeIncrease =
      improved.abilityModifierFor(Ability.dexterity) -
      character.abilityModifierFor(Ability.dexterity);
  return refreshStartingWeaponModifiers(
    character,
    improved.copyWith(
      maxHp: character.maxHp + hpIncrease,
      currentHp:
          character.currentHp + (character.currentHp > 0 ? hpIncrease : 0),
      initiativeModifier: character.initiativeModifier + initiativeIncrease,
    ),
  );
}
