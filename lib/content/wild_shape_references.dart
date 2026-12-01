/// Read-only SRD 5.2.1 creature reference (CC BY 4.0).
/// Original Beta 5 Hawk overrides SRD. See recovery/WILD-SHAPE-REFERENCE-CARDS.md.
class WildShapeReference {
  final String size;
  final int hitPoints;
  final int? srdPage;
  final bool capturedOriginal;
  const WildShapeReference(
    this.size,
    this.hitPoints,
    this.srdPage, {
    this.capturedOriginal = false,
  });
  String get creatureType => 'Beast';
  String get description => '$size $creatureType';
}

const wildShapeReferences = <String, WildShapeReference>{
  'Ape': WildShapeReference('Medium', 19, 344),
  'Baboon': WildShapeReference('Small', 3, 345),
  'Badger': WildShapeReference('Tiny', 5, 345),
  'Bat': WildShapeReference('Tiny', 1, 345),
  'Black Bear': WildShapeReference('Medium', 19, 345),
  'Blood Hawk': WildShapeReference('Small', 7, 345),
  'Boar': WildShapeReference('Medium', 13, 346),
  'Brown Bear': WildShapeReference('Large', 22, 346),
  'Camel': WildShapeReference('Large', 17, 346),
  'Cat': WildShapeReference('Tiny', 2, 346),
  'Constrictor Snake': WildShapeReference('Large', 13, 346),
  'Crab': WildShapeReference('Tiny', 3, 347),
  'Crocodile': WildShapeReference('Large', 13, 347),
  'Deer': WildShapeReference('Medium', 4, 347),
  'Dire Wolf': WildShapeReference('Large', 22, 347),
  'Draft Horse': WildShapeReference('Large', 15, 347),
  'Eagle': WildShapeReference('Small', 4, 348),
  'Elk': WildShapeReference('Large', 11, 348),
  'Frog': WildShapeReference('Tiny', 1, 348),
  'Giant Badger': WildShapeReference('Medium', 15, 349),
  'Giant Bat': WildShapeReference('Large', 22, 349),
  'Giant Centipede': WildShapeReference('Small', 9, 349),
  'Giant Crab': WildShapeReference('Medium', 13, 350),
  'Giant Fire Beetle': WildShapeReference('Small', 4, 351),
  'Giant Frog': WildShapeReference('Medium', 18, 351),
  'Giant Goat': WildShapeReference('Large', 19, 351),
  'Giant Hyena': WildShapeReference('Large', 45, 352),
  'Giant Lizard': WildShapeReference('Large', 19, 352),
  'Giant Octopus': WildShapeReference('Large', 45, 352),
  'Giant Rat': WildShapeReference('Small', 7, 353),
  'Giant Seahorse': WildShapeReference('Large', 16, 353),
  'Giant Spider': WildShapeReference('Large', 26, 353),
  'Giant Toad': WildShapeReference('Large', 39, 354),
  'Giant Venomous Snake': WildShapeReference('Medium', 11, 354),
  'Giant Wasp': WildShapeReference('Medium', 22, 354),
  'Giant Weasel': WildShapeReference('Medium', 9, 355),
  'Giant Wolf Spider': WildShapeReference('Medium', 11, 355),
  'Goat': WildShapeReference('Medium', 4, 355),
  'Hawk': WildShapeReference('Tiny', 7, null, capturedOriginal: true),
  'Hyena': WildShapeReference('Medium', 5, 356),
  'Jackal': WildShapeReference('Small', 3, 356),
  'Lion': WildShapeReference('Large', 22, 356),
  'Lizard': WildShapeReference('Tiny', 2, 357),
  'Mastiff': WildShapeReference('Medium', 5, 357),
  'Mule': WildShapeReference('Medium', 11, 357),
  'Octopus': WildShapeReference('Small', 3, 357),
  'Owl': WildShapeReference('Tiny', 1, 358),
  'Panther': WildShapeReference('Medium', 13, 358),
  'Piranha': WildShapeReference('Tiny', 1, 358),
  'Pony': WildShapeReference('Medium', 11, 359),
  'Pteranodon': WildShapeReference('Medium', 13, 359),
  'Rat': WildShapeReference('Tiny', 1, 359),
  'Raven': WildShapeReference('Tiny', 2, 359),
  'Reef Shark': WildShapeReference('Medium', 22, 360),
  'Riding Horse': WildShapeReference('Large', 13, 360),
  'Scorpion': WildShapeReference('Tiny', 1, 360),
  'Seahorse': WildShapeReference('Tiny', 1, 361),
  'Spider': WildShapeReference('Tiny', 1, 361),
  'Tiger': WildShapeReference('Large', 30, 363, capturedOriginal: true),
  'Venomous Snake': WildShapeReference('Tiny', 5, 363),
  'Vulture': WildShapeReference('Medium', 5, 363),
  'Warhorse': WildShapeReference('Large', 19, 364),
  'Weasel': WildShapeReference('Tiny', 1, 364),
  'Wolf': WildShapeReference('Medium', 11, 364),
};
