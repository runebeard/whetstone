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
  final List<String> referenceNotes;
  final List<String> referenceActions;
  const FamiliarReference({
    required this.name,
    required this.hitPoints,
    required this.armourClass,
    required this.size,
    required this.creatureType,
    required this.speed,
    required this.senses,
    this.languages = 'None',
    this.referenceNotes = const [],
    this.referenceActions = const [],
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
    referenceNotes: [
      "Resistances: Cold.",
      "Immunities: Fire, Poison; Poisoned.",
      "Magic Resistance. Advantage on saves against spells and other magical effects.",
      "Invisibility. Casts Invisibility on itself without components.",
      "Shape-Shift. Can resemble a rat, raven, or spider without changing statistics except Speed.",
      "Skills: Deception +4, Insight +3, Stealth +5.",
    ],
    referenceActions: [
      "Sting\nMelee attack • 1d6 + 3 Piercing plus 2d6 Poison",
    ],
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
    referenceNotes: [
      "Magic Resistance. Advantage on saves against spells and other magical effects.",
      "Multiattack. Makes two Bite attacks.",
      "Skills: Perception +5, Stealth +4.",
    ],
    referenceActions: [
      "Bite\nMelee attack • reach 5 ft",
      "Sting\nDC 12 Constitution save • 2d4 Poison and Poisoned for 1 hour; failure by 5+ also Unconscious",
    ],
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
    referenceNotes: [
      "Resistances: Cold, Fire, Lightning.",
      "Immunities: Poison; Poisoned.",
      "Magic Resistance. Advantage on saves against spells and other magical effects.",
      "Invisibility. Casts Invisibility on itself without components.",
      "Scare (1/Day). DC 10 Wisdom save or Frightened.",
      "Shape-Shift. Can resemble a bat, centipede, or toad without changing statistics except Speed.",
      "Skills: Stealth +5.",
    ],
    referenceActions: [
      "Rend\nMelee attack • target is Poisoned until the start of the quasit’s next turn",
    ],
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
    referenceNotes: [
      "Vulnerability: Bludgeoning.",
      "Immunities: Poison; Exhaustion, Poisoned.",
      "Gear: Shortbow, Shortsword.",
    ],
    referenceActions: [
      "Shortsword\nMelee attack • reach 5 ft",
      "Shortbow\nRanged attack • range 80/320 ft",
    ],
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
    referenceNotes: [
      "Resistances: Necrotic, Psychic, Radiant.",
      "Magic Resistance. Advantage on saves against spells and other magical effects.",
      "Burst of Ingenuity (2/Day). Reaction to add 2 to a nearby ability check or saving throw.",
      "Skills: Arcana +4, Religion +4, Stealth +5.",
    ],
    referenceActions: [
      "Rend\nMelee attack • 1d4 + 3 Slashing plus 2d6 Radiant",
    ],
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
    referenceNotes: [
      "Heart Sight. DC 10 Charisma save to learn a nearby creature’s emotions and alignment.",
      "Invisibility. Casts Invisibility on itself without components.",
      "Skills: Perception +3, Stealth +8.",
    ],
    referenceActions: [
      "Needle Sword\nMelee attack • reach 5 ft",
      "Enchanting Bow\nRanged attack • target is Charmed until the start of the sprite’s next turn",
    ],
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
    referenceNotes: [],
    referenceActions: ["Bite\nMelee attack • 1d4 + 2 Piercing plus 1d6 Poison"],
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
