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
  'Slaad Tadpole',
  'Sphinx of Wonder',
  'Sprite',
  'Venomous Snake',
];

/// Ordinary familiar cards observed in the original; independent from Wild Shape.
const ordinarySrdFamiliarReferences = <String, FamiliarReference>{
  "Bat": FamiliarReference(
    name: "Bat",
    hitPoints: 1,
    armourClass: 12,
    size: "Tiny",
    creatureType: "Beast",
    speed: "5 ft., fly 30 ft.",
    senses: "Blindsight 60 ft; Passive Perception 11",
    languages: "None",
    referenceNotes: [],
    referenceActions: ["Bite\nMelee attack • reach 5 ft"],
  ),
  "Cat": FamiliarReference(
    name: "Cat",
    hitPoints: 2,
    armourClass: 12,
    size: "Tiny",
    creatureType: "Beast",
    speed: "40 ft.",
    senses: "Darkvision 60 ft; Passive Perception 13",
    languages: "None",
    referenceNotes: [
      "Climb 40 ft.",
      "Jumper. Jump distance uses Dexterity rather than Strength.",
      "Skills: Perception +3, Stealth +4.",
    ],
    referenceActions: ["Scratch\nMelee attack • reach 5 ft"],
  ),
  "Frog": FamiliarReference(
    name: "Frog",
    hitPoints: 1,
    armourClass: 11,
    size: "Tiny",
    creatureType: "Beast",
    speed: "20 ft., swim 20 ft.",
    senses: "Darkvision 30 ft; Passive Perception 11",
    languages: "None",
    referenceNotes: [
      "Amphibious. The frog can breathe air and water.",
      "Standing Leap. Long Jump 10 ft and High Jump 5 ft, with or without a running start.",
      "Skills: Perception +1, Stealth +3.",
    ],
    referenceActions: ["Bite\nMelee attack • reach 5 ft"],
  ),
  "Hawk": FamiliarReference(
    name: "Hawk",
    hitPoints: 7,
    armourClass: 12,
    size: "Tiny",
    creatureType: "Beast",
    speed: "10 ft., fly 60 ft.",
    senses: "Passive Perception 16",
    languages: "None",
    referenceNotes: [
      "Pack Tactics. Advantage when an able ally is within 5 feet of the target.",
      "Skills: Perception +6.",
    ],
    referenceActions: [
      "Beak\nMelee attack • 1d8 + 2 damage instead if the target is Bloodied",
    ],
  ),
  "Lizard": FamiliarReference(
    name: "Lizard",
    hitPoints: 2,
    armourClass: 10,
    size: "Tiny",
    creatureType: "Beast",
    speed: "20 ft.",
    senses: "Darkvision 30 ft; Passive Perception 9",
    languages: "None",
    referenceNotes: [
      "Climb 20 ft.",
      "Spider Climb. The lizard can climb difficult surfaces and ceilings without a check.",
    ],
    referenceActions: ["Bite\nMelee attack • reach 5 ft"],
  ),
  "Octopus": FamiliarReference(
    name: "Octopus",
    hitPoints: 3,
    armourClass: 12,
    size: "Tiny",
    creatureType: "Beast",
    speed: "5 ft., swim 30 ft.",
    senses: "Darkvision 30 ft; Passive Perception 12",
    languages: "None",
    referenceNotes: [
      "Compression. The octopus can move through a space as narrow as 1 inch.",
      "Water Breathing. The octopus can breathe only underwater.",
      "Ink Cloud (1/Day). Reaction when a creature ends its turn nearby underwater.",
      "Skills: Perception +2, Stealth +6.",
    ],
    referenceActions: ["Tentacles\nMelee attack • reach 5 ft"],
  ),
  "Owl": FamiliarReference(
    name: "Owl",
    hitPoints: 1,
    armourClass: 11,
    size: "Tiny",
    creatureType: "Beast",
    speed: "5 ft., fly 60 ft.",
    senses: "Darkvision 120 ft; Passive Perception 15",
    languages: "None",
    referenceNotes: [
      "Flyby. The owl does not provoke an Opportunity Attack when it flies out of reach.",
      "Skills: Perception +5, Stealth +5.",
    ],
    referenceActions: ["Talons\nMelee attack • reach 5 ft"],
  ),
  "Rat": FamiliarReference(
    name: "Rat",
    hitPoints: 1,
    armourClass: 10,
    size: "Tiny",
    creatureType: "Beast",
    speed: "20 ft.",
    senses: "Darkvision 30 ft; Passive Perception 12",
    languages: "None",
    referenceNotes: [
      "Climb 20 ft.",
      "Agile. The rat does not provoke an Opportunity Attack when it moves out of reach.",
      "Skills: Perception +2.",
    ],
    referenceActions: ["Bite\nMelee attack • reach 5 ft"],
  ),
  "Raven": FamiliarReference(
    name: "Raven",
    hitPoints: 2,
    armourClass: 12,
    size: "Tiny",
    creatureType: "Beast",
    speed: "10 ft., fly 50 ft.",
    senses: "Passive Perception 13",
    languages: "None",
    referenceNotes: [
      "Mimicry. The raven can mimic simple sounds it has heard.",
      "Skills: Perception +3.",
    ],
    referenceActions: ["Beak\nMelee attack • reach 5 ft"],
  ),
  "Spider": FamiliarReference(
    name: "Spider",
    hitPoints: 1,
    armourClass: 12,
    size: "Tiny",
    creatureType: "Beast",
    speed: "20 ft.",
    senses: "Darkvision 30 ft; Passive Perception 10",
    languages: "None",
    referenceNotes: [
      "Climb 20 ft.",
      "Spider Climb. The spider can climb difficult surfaces and ceilings without a check.",
      "Web Walker. The spider ignores movement restrictions from webs and senses creatures on the same web.",
      "Skills: Stealth +4.",
    ],
    referenceActions: ["Bite\nMelee attack • includes 1 Piercing damage"],
  ),
  "Weasel": FamiliarReference(
    name: "Weasel",
    hitPoints: 1,
    armourClass: 13,
    size: "Tiny",
    creatureType: "Beast",
    speed: "30 ft.",
    senses: "Darkvision 60 ft; Passive Perception 13",
    languages: "None",
    referenceNotes: [
      "Climb 30 ft.",
      "Skills: Acrobatics +5, Perception +3, Stealth +5.",
    ],
    referenceActions: ["Bite\nMelee attack • reach 5 ft"],
  ),
};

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
  'Slaad Tadpole': FamiliarReference(
    name: 'Slaad Tadpole',
    hitPoints: 7,
    armourClass: 12,
    size: 'Tiny',
    creatureType: 'Aberration',
    speed: '30 ft., burrow 10 ft.',
    senses: 'Darkvision 60 ft.; Passive Perception 7',
    languages: 'Understands Slaad without speaking it',
    referenceNotes: [
      'Magic Resistance grants Advantage on saves against magical effects.',
      'Resists Acid, Cold, Fire, Lightning and Thunder.',
    ],
    referenceActions: ['Bite · +4 to hit · Reach 5 ft. · 1d6 + 2 Piercing'],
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
  ...ordinarySrdFamiliarReferences,
  ...additionalSrdFamiliarReferences,
});

FamiliarReference? srdFamiliarReference(String name) =>
    srdFamiliarReferences[name];
