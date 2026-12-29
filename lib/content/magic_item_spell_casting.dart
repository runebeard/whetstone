import '../models/spell.dart';
import 'beta5_spell_reference.dart';

class MagicItemSpellOption {
  final String name;
  final int charges;
  final int saveDc;
  final String? guidance;
  final bool usesOwnerSaveDc;
  final int? castLevel;
  const MagicItemSpellOption(
    this.name,
    this.charges,
    this.saveDc, {
    this.guidance,
    this.usesOwnerSaveDc = false,
    this.castLevel,
  });

  Spell get spell => magicItemReferenceSpell(name, saveDc);
}

const dawnSpellProperties = <String, List<MagicItemSpellOption>>{
  'cloak of arachnida': [
    MagicItemSpellOption(
      'Web',
      0,
      13,
      guidance: 'The Web fills twice its normal area. Confirm its placement.',
    ),
  ],

  'cape of the mountebank': [
    MagicItemSpellOption(
      'Dimension Door',
      0,
      0,
      guidance:
          'Confirm you are wearing the cape. Choose a destination within 500 feet and resolve any passenger or occupied space at the table. Smoke lightly obscures your departure space until the end of your next turn.',
    ),
  ],
  'circlet of blasting': [
    MagicItemSpellOption(
      'Scorching Ray',
      0,
      0,
      guidance:
          'Confirm you are wearing the circlet. Resolve three rays at the table: +5 to hit per ray, 2d6 Fire damage per hit.',
    ),
  ],
};

const magicItemSpellOptions = <String, List<MagicItemSpellOption>>{
  ...dawnSpellProperties,
  'trident of fish command': [
    MagicItemSpellOption(
      'Dominate Beast',
      1,
      15,
      guidance:
          'While carrying the trident, choose a visible Beast with a Swim Speed within 60 feet. Resolve the DC 15 Wisdom save, including Advantage if fighting you or your allies. Repeat the save on damage. A success ends the spell.',
    ),
  ],
  'wand of binding': [
    MagicItemSpellOption('Hold Person', 2, 17),
    MagicItemSpellOption('Hold Monster', 5, 17),
  ],
  'wand of fear': [
    MagicItemSpellOption('Command', 1, 15, guidance: 'Flee or Grovel only.'),
    MagicItemSpellOption('Fear', 3, 15, guidance: '60-foot Cone.'),
  ],
  'wand of polymorph': [MagicItemSpellOption('Polymorph', 1, 15)],
  'wand of web': [MagicItemSpellOption('Web', 1, 13)],
  'wand of magic detection': [MagicItemSpellOption('Detect Magic', 1, 0)],
  'ring of jumping': [
    MagicItemSpellOption('Jump', 0, 0, guidance: 'Self only.'),
  ],
  'ring of water walking': [
    MagicItemSpellOption('Water Walk', 0, 0, guidance: 'Self only.'),
  ],
  'ring of telekinesis': [
    MagicItemSpellOption('Telekinesis', 0, 0, usesOwnerSaveDc: true),
  ],
  'ring of animal influence': [
    MagicItemSpellOption(
      'Animal Friendship',
      1,
      13,
      guidance: 'Choose one eligible Beast within range.',
    ),
    MagicItemSpellOption(
      'Fear',
      1,
      13,
      guidance: 'Affects Beasts only. Confirm only Beast targets.',
    ),
    MagicItemSpellOption('Speak with Animals', 1, 0),
  ],
  'ring of three wishes': [
    MagicItemSpellOption(
      'Wish',
      1,
      0,
      guidance: 'Confirm the chosen Wish and any consequences at the table.',
    ),
  ],
  'ring of shooting stars': [
    MagicItemSpellOption('Dancing Lights', 0, 0),
    MagicItemSpellOption('Light', 0, 0),
    MagicItemSpellOption(
      'Faerie Fire',
      1,
      0,
      guidance: 'Confirm the applicable spell save DC.',
    ),
  ],
  'staff of swarming insects': [
    MagicItemSpellOption('Giant Insect', 4, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Insect Plague', 5, 0, usesOwnerSaveDc: true),
  ],
  'staff of the woodlands': [
    MagicItemSpellOption('Animal Friendship', 1, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption(
      'Awaken',
      5,
      0,
      guidance: 'Confirm the eight-hour casting and eligible target.',
    ),
    MagicItemSpellOption('Barkskin', 2, 0),
    MagicItemSpellOption('Locate Animals or Plants', 2, 0),
    MagicItemSpellOption('Pass without Trace', 2, 0),
    MagicItemSpellOption('Speak with Animals', 1, 0),
    MagicItemSpellOption('Speak with Plants', 3, 0),
    MagicItemSpellOption('Wall of Thorns', 6, 0, usesOwnerSaveDc: true),
  ],
  'staff of fire': [
    MagicItemSpellOption('Burning Hands', 1, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Fireball', 3, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Wall of Fire', 4, 0, usesOwnerSaveDc: true),
  ],
  'staff of frost': [
    MagicItemSpellOption('Cone of Cold', 5, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Ice Storm', 4, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Fog Cloud', 1, 0),
    MagicItemSpellOption('Wall of Ice', 4, 0, usesOwnerSaveDc: true),
  ],
  'staff of healing': [
    MagicItemSpellOption('Cure Wounds', 1, 0, castLevel: 1),
    MagicItemSpellOption('Cure Wounds', 2, 0, castLevel: 2),
    MagicItemSpellOption('Cure Wounds', 3, 0, castLevel: 3),
    MagicItemSpellOption('Cure Wounds', 4, 0, castLevel: 4),
    MagicItemSpellOption('Lesser Restoration', 2, 0),
    MagicItemSpellOption('Mass Cure Wounds', 5, 0),
  ],
  'staff of charming': [
    MagicItemSpellOption('Charm Person', 1, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Command', 1, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Comprehend Languages', 1, 0),
  ],
  'staff of power': [
    MagicItemSpellOption('Cone of Cold', 5, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Fireball', 5, 0, usesOwnerSaveDc: true, castLevel: 5),
    MagicItemSpellOption('Globe of Invulnerability', 6, 0),
    MagicItemSpellOption('Hold Monster', 5, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Levitate', 2, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption(
      'Lightning Bolt',
      5,
      0,
      usesOwnerSaveDc: true,
      castLevel: 5,
    ),
    MagicItemSpellOption('Magic Missile', 1, 0),
    MagicItemSpellOption('Ray of Enfeeblement', 1, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Wall of Force', 5, 0),
  ],
  'staff of the magi': [
    MagicItemSpellOption('Arcane Lock', 0, 0),
    MagicItemSpellOption(
      'Conjure Elemental',
      7,
      0,
      usesOwnerSaveDc: true,
      castLevel: 7,
    ),
    MagicItemSpellOption('Detect Magic', 0, 0),
    MagicItemSpellOption('Dispel Magic', 3, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Enlarge/Reduce', 0, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Fireball', 7, 0, usesOwnerSaveDc: true, castLevel: 7),
    MagicItemSpellOption('Flaming Sphere', 2, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Ice Storm', 4, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Invisibility', 2, 0),
    MagicItemSpellOption('Knock', 2, 0),
    MagicItemSpellOption('Light', 0, 0),
    MagicItemSpellOption(
      'Lightning Bolt',
      7,
      0,
      usesOwnerSaveDc: true,
      castLevel: 7,
    ),
    MagicItemSpellOption('Passwall', 5, 0),
    MagicItemSpellOption('Plane Shift', 7, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Protection from Evil and Good', 0, 0),
    MagicItemSpellOption('Telekinesis', 5, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Wall of Fire', 4, 0, usesOwnerSaveDc: true),
    MagicItemSpellOption('Web', 2, 0, usesOwnerSaveDc: true),
  ],
};

const shootingStarsSpheresSpell = Spell(
  id: '${Spell.magicItemReferencePrefix}15:Lightning Spheres',
  name: 'Lightning Spheres',
  level: 0,
  prepared: true,
  concentration: true,
  duration: 'up to 1 minute',
  castingTime: 'Action',
  summary:
      'Ring of Shooting Stars · Four or fewer spheres last while concentrating.',
);

Spell magicItemReferenceSpell(String name, int saveDc) => beta5ReferenceSpell(
  name,
  id: '${Spell.magicItemReferencePrefix}$saveDc:$name',
  castingGuidance:
      'Cast from a magic item. Confirm the item’s requirements and target at the table.',
);

Spell? magicItemReferenceSpellById(String? id) {
  if (id == shootingStarsSpheresSpell.id) return shootingStarsSpheresSpell;
  if (id == null || !id.startsWith(Spell.magicItemReferencePrefix)) return null;
  final suffix = id.substring(Spell.magicItemReferencePrefix.length);
  final separator = suffix.indexOf(':');
  if (separator <= 0) return null;
  final dc = int.tryParse(suffix.substring(0, separator));
  final name = suffix.substring(separator + 1);
  if (dc == null ||
      dc < 0 ||
      dc > 30 ||
      !beta5SpellReferenceData.containsKey(name)) {
    return null;
  }
  return magicItemReferenceSpell(name, dc);
}
