import '../models/character.dart';
import '../models/character_state.dart';
import 'origin_grants.dart';

class OriginTimedTrait {
  final String species;
  final String resource;
  final String condition;
  final String guidance;
  final int minimumLevel;
  final bool endsWhenIncapacitated;
  final int walkingSpeedBonus;
  const OriginTimedTrait({
    required this.species,
    required this.resource,
    required this.condition,
    required this.guidance,
    this.minimumLevel = 1,
    this.endsWhenIncapacitated = false,
    this.walkingSpeedBonus = 0,
  });

  String get resourceId => '$originGrantPrefix$resource';
  bool availableTo(Character character) =>
      character.origin?.managedGrants == true &&
      character.origin?.speciesId == species &&
      character.level >= minimumLevel &&
      character.resources.any((r) => r.id == resourceId);
}

const originTimedTraits = [
  OriginTimedTrait(
    species: 'goliath',
    resource: 'large-form',
    condition: largeFormCondition,
    minimumLevel: 5,
    walkingSpeedBonus: 10,
    guidance:
        'Confirm you are in a space large enough for this transformation. Become Large for 10 minutes, gain Advantage on Strength checks, and increase Speed by 10 feet. It does not grant Advantage on Strength saves or attack rolls. You may end it without an action. Resolve actual space, movement and reach at the table. One use per Long Rest.',
  ),
  OriginTimedTrait(
    species: 'dwarf',
    resource: 'stonecunning',
    condition: stonecunningCondition,
    guidance:
        'Gain 60-foot Tremorsense for 10 minutes. It works only while you stand on or touch natural or worked stone. Confirm stone contact, sensed creatures and any limits of Tremorsense at the table. It is not sight. Uses recover on a Long Rest.',
  ),
  OriginTimedTrait(
    species: 'dragonborn',
    resource: 'flight',
    condition: draconicFlightCondition,
    minimumLevel: 5,
    endsWhenIncapacitated: true,
    guidance:
        'Sprout spectral wings for 10 minutes, with Fly Speed equal to your current Speed. You may retract them without an action. They end if you are Incapacitated. Resolve movement, Speed changes and falling at the table. One use per Long Rest; this is independent of Sorcerer Dragon Wings.',
  ),
];

int originWalkingSpeedBonusFor(Character character, CharacterState state) =>
    originTimedTraits.fold<int>(
      0,
      (total, trait) =>
          total +
          (trait.availableTo(character) &&
                  state.activeConditions.contains(trait.condition)
              ? trait.walkingSpeedBonus
              : 0),
    );

CharacterState normalizeOriginTimedTraits(
  Character character,
  CharacterState state,
) {
  final removed = {
    for (final trait in originTimedTraits)
      if (state.activeConditions.contains(trait.condition) &&
          (!trait.availableTo(character) ||
              (trait.endsWhenIncapacitated && !state.canConcentrate)))
        trait.condition,
  };
  return removed.isEmpty
      ? state
      : state.copyWith(
          activeConditions: {...state.activeConditions}..removeAll(removed),
        );
}
