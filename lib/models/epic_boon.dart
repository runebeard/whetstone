import 'ability.dart';
import 'character_resource.dart';

const boonOfFateResource = CharacterResource(
  id: 'whetstone:feat:boon-of-fate',
  name: 'Boon of Fate',
  maximum: 1,
  initialValue: 1,
  rechargePeriod: RechargePeriod.shortRest,
);

enum EpicBoon {
  combatProwess(
    'Boon of Combat Prowess',
    'Turn a missed attack into a hit. Recover this benefit at the start of your next turn. Confirm the miss and apply the hit at the table.',
  ),
  dimensionalTravel(
    'Boon of Dimensional Travel',
    'After the Attack or Magic action, you can teleport up to 30 feet to an unoccupied space you can see. Resolve position at the table.',
  ),
  fate(
    'Boon of Fate',
    'Roll 2d4 as a bonus or penalty to a D20 Test within 60 feet. Recover the use on Initiative or a rest.',
  ),
  irresistibleOffense(
    'Boon of Irresistible Offense',
    'Your Bludgeoning, Piercing and Slashing damage ignores Resistance. On a natural 20 attack, optionally add the score increased by this feat as damage of the same type. Resolve those effects at the table.',
    abilities: [Ability.strength, Ability.dexterity],
  ),
  nightSpirit(
    'Boon of the Night Spirit',
    'In Dim Light or Darkness, take a Bonus Action to become Invisible until you next act. You have Resistance to damage other than Psychic and Radiant in those conditions. Resolve lighting and effects at the table.',
  ),
  spellRecall(
    'Boon of Spell Recall',
    'When you cast with a level 1–4 spell slot, roll a d4. If it matches the slot level, you retain that slot.',
    abilities: [Ability.intelligence, Ability.wisdom, Ability.charisma],
  ),
  truesight('Boon of Truesight', 'Truesight to 60 feet.');

  const EpicBoon(this.label, this.guidance, {this.abilities = Ability.values});
  final String label;
  final String guidance;
  final List<Ability> abilities;
}
