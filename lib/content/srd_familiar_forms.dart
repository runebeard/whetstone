import 'wild_shape_forms.dart';

/// Card reference data; recording a familiar does not grant eligibility or cast a spell.
class FamiliarReference {
  final String name;
  final int hitPoints;
  final int armourClass;
  final String size;
  final String creatureType;
  final String speed;
  final String senses;
  final String languages;
  const FamiliarReference({
    required this.name,
    required this.hitPoints,
    required this.armourClass,
    required this.size,
    required this.creatureType,
    required this.speed,
    required this.senses,
    this.languages = 'None',
  });
  String get description => '$size $creatureType';
  factory FamiliarReference.fromBeast(WildShapeForm form) => FamiliarReference(
    name: form.name,
    hitPoints: form.reference!.hitPoints,
    armourClass: form.armourClass,
    size: form.reference!.size,
    creatureType: form.reference!.creatureType,
    speed: form.speed,
    senses: form.senses,
  );
}

const ordinarySrdFamiliarForms = [
  'Bat',
  'Cat',
  'Frog',
  'Hawk',
  'Lizard',
  'Octopus',
  'Owl',
  'Rat',
  'Raven',
  'Spider',
  'Weasel',
];
const srdFamiliarForms = [
  ...ordinarySrdFamiliarForms,
  'Imp',
  'Pseudodragon',
  'Quasit',
  'Skeleton',
  'Sphinx of Wonder',
  'Sprite',
  'Venomous Snake',
];

/// Source card metadata observed in the installed original; no trait automation.
const additionalSrdFamiliarReferences = <String, FamiliarReference>{
  'Imp': FamiliarReference(
    name: 'Imp',
    hitPoints: 21,
    armourClass: 13,
    size: 'Tiny',
    creatureType: 'Fiend (Devil)',
    speed: '20 ft., fly 40 ft.',
    senses:
        'Darkvision 120 ft (unimpeded by magical Darkness); Passive Perception 11',
    languages: 'Common, Infernal',
  ),
  'Pseudodragon': FamiliarReference(
    name: 'Pseudodragon',
    hitPoints: 10,
    armourClass: 14,
    size: 'Tiny',
    creatureType: 'Dragon',
    speed: '15 ft., fly 60 ft.',
    senses: 'Blindsight 10 ft, Darkvision 60 ft; Passive Perception 15',
    languages: 'Understands Common and Draconic but cannot speak',
  ),
  'Quasit': FamiliarReference(
    name: 'Quasit',
    hitPoints: 25,
    armourClass: 13,
    size: 'Tiny',
    creatureType: 'Fiend (Demon)',
    speed: '40 ft.',
    senses: 'Darkvision 120 ft; Passive Perception 10',
    languages: 'Abyssal, Common',
  ),
  'Skeleton': FamiliarReference(
    name: 'Skeleton',
    hitPoints: 13,
    armourClass: 14,
    size: 'Medium',
    creatureType: 'Undead',
    speed: '30 ft.',
    senses: 'Darkvision 60 ft; Passive Perception 9',
    languages: 'Understands Common plus one other language but cannot speak',
  ),
  'Sphinx of Wonder': FamiliarReference(
    name: 'Sphinx of Wonder',
    hitPoints: 24,
    armourClass: 13,
    size: 'Tiny',
    creatureType: 'Celestial',
    speed: '20 ft., fly 40 ft.',
    senses: 'Darkvision 60 ft; Passive Perception 11',
    languages: 'Celestial, Common',
  ),
  'Sprite': FamiliarReference(
    name: 'Sprite',
    hitPoints: 10,
    armourClass: 15,
    size: 'Tiny',
    creatureType: 'Fey',
    speed: '10 ft., fly 40 ft.',
    senses: 'Passive Perception 13',
    languages: 'Common, Elvish, Sylvan',
  ),
  'Venomous Snake': FamiliarReference(
    name: 'Venomous Snake',
    hitPoints: 5,
    armourClass: 12,
    size: 'Tiny',
    creatureType: 'Beast',
    speed: '30 ft., swim 30 ft.',
    senses: 'Blindsight 10 ft; Passive Perception 10',
  ),
};

final Map<String, FamiliarReference> srdFamiliarReferences = Map.unmodifiable({
  for (final name in ordinarySrdFamiliarForms)
    name: FamiliarReference.fromBeast(wildShapeFormNamed(name)!),
  ...additionalSrdFamiliarReferences,
});

FamiliarReference? srdFamiliarReference(String name) =>
    srdFamiliarReferences[name];
