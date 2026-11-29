const dragonbornAncestryDamage = {
  'Black': 'acid',
  'Blue': 'lightning',
  'Brass': 'fire',
  'Bronze': 'lightning',
  'Copper': 'acid',
  'Gold': 'fire',
  'Green': 'poison',
  'Red': 'fire',
  'Silver': 'cold',
  'White': 'cold',
};

(String, String)? speciesSaveBenefit(String? species) => switch (species) {
  'dwarf' => ('Dwarven Resilience', 'Poisoned'),
  'elf' => ('Fey Ancestry', 'Charmed'),
  'halfling' => ('Brave', 'Frightened'),
  _ => null,
};

int dragonbornBreathDice(int level) => level >= 17
    ? 4
    : level >= 11
    ? 3
    : level >= 5
    ? 2
    : 1;

const giantAncestryNames = {
  'Cloud': 'Cloud’s Jaunt',
  'Fire': 'Fire’s Burn',
  'Frost': 'Frost’s Chill',
  'Hill': 'Hill’s Tumble',
  'Stone': 'Stone’s Endurance',
  'Storm': 'Storm’s Thunder',
};
const giantAncestryGuidance = {
  'Cloud':
      'Confirm an unoccupied space you can see within 30 feet. Use a Bonus Action to teleport there; resolve position at the table.',
  'Fire':
      'Confirm you hit a target with an attack roll and actually dealt damage to it. Add 1d10 Fire damage to that target, resolving resistance, immunity and any critical-hit adjustments at the table. This control rolls the listed trait die. No additional Action or Reaction is spent.',
  'Frost':
      'Confirm you hit a target with an attack roll and actually dealt damage to it. Add 1d6 Cold damage and reduce its Speed by 10 feet until the start of your next turn. This control rolls the listed trait die. Resolve any critical-hit adjustments, damage, non-stacking and target expiry at the table. No additional Action or Reaction is spent.',
  'Hill':
      'Confirm your attack roll hit a Large or smaller creature and actually dealt damage to it. Give that creature Prone; resolve immunity and the target condition at the table. No additional Action or Reaction is spent.',
  'Stone':
      'When applying incoming HP damage, select Stone’s Endurance in Damage reduction to spend one use and a Reaction, reducing damage by 1d12 plus Constitution. Reduction happens after an entered Evasion outcome and before damage resistance. Long press the pool for a manual adjustment.',
  'Storm':
      'Confirm you just took damage from a creature within 60 feet. Use your Reaction to deal 1d8 Thunder damage to that creature. Resolve the source, range, target resistance and immunity at the table.',
};
