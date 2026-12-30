import '../models/ability.dart';
import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/character_resource.dart';
import '../models/feature.dart';
import '../models/skill.dart';
import '../models/spell.dart';
import 'beta5_spell_reference.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';

enum WarlockInvocation {
  agonizingBlast(
    'Agonizing Blast',
    2,
    'Add Charisma to the damage rolls of your chosen damaging Warlock cantrip.',
  ),
  eldritchSpear(
    'Eldritch Spear',
    2,
    'Increase the chosen damaging Warlock cantrip’s range by 30 feet per Warlock level.',
  ),
  repellingBlast(
    'Repelling Blast',
    2,
    'When the chosen Warlock cantrip hits a Large or smaller creature, you may push it up to 10 feet away.',
  ),
  eldritchMind(
    'Eldritch Mind',
    1,
    'You have Advantage on Constitution saves to maintain Concentration.',
  ),
  armorOfShadows(
    'Armor of Shadows',
    1,
    'Cast Mage Armor on yourself at will. Confirm you are wearing no armor and whether you wield a Shield.',
    spellName: 'Mage Armor',
    selfOnly: true,
  ),
  pactOfTheChain(
    'Pact of the Chain',
    1,
    'Cast Find Familiar as a Magic action without a spell slot. Choose a normal or Pact familiar. You can replace one attack on your turn with an attack using the familiar’s Reaction.',
    spellName: 'Find Familiar',
  ),
  pactOfTheBlade(
    'Pact of the Blade',
    1,
    'Conjure a Simple or Martial Melee weapon, or bond with an eligible magic weapon, as a Bonus Action. You are proficient and can use it as your Spellcasting Focus. You may use Charisma and choose its normal, Necrotic, Psychic or Radiant damage. The bond ends when replaced, after separation for one minute, or on death.',
  ),
  pactOfTheTome(
    'Pact of the Tome',
    1,
    'After a Short or Long Rest, you can conjure a Book of Shadows with three cantrips and two level 1 Ritual spells from any class. While carrying the book, the spells are prepared as Warlock spells, and the book can serve as your Spellcasting Focus. The book disappears if you conjure another or die.',
  ),
  devilsSight(
    'Devil’s Sight',
    2,
    'You see normally in Dim Light and magical or nonmagical Darkness within 120 feet.',
  ),
  fiendishVigor(
    'Fiendish Vigor',
    2,
    'Cast False Life on yourself without a spell slot. Gain 12 temporary HP from the maximum dice result, or keep a higher existing amount.',
    spellName: 'False Life',
    selfOnly: true,
  ),
  lessonsOfTheFirstOnes(
    'Lessons of the First Ones',
    2,
    'Gain an Origin feat. You may take this invocation again, choosing a different feat each time.',
  ),
  maskOfManyFaces(
    'Mask of Many Faces',
    2,
    'Cast Disguise Self at will. Record the disguise and its one-hour duration. Physical inspection and Study checks reveal the illusion.',
    spellName: 'Disguise Self',
  ),
  mistyVisions(
    'Misty Visions',
    2,
    'Cast Silent Image at will. Track the image during concentration and move it with a Magic action. Resolve inspections at the table.',
    spellName: 'Silent Image',
  ),
  otherworldlyLeap(
    'Otherworldly Leap',
    2,
    'Cast Jump on yourself at will. Track its movement cost and resolve the jump distance at the table.',
    spellName: 'Jump',
    selfOnly: true,
  ),
  ascendantStep(
    'Ascendant Step',
    5,
    'Cast Levitate on yourself without spending a spell slot. Confirm movement and height at the table.',
    spellName: 'Levitate',
    selfOnly: true,
  ),
  thirstingBlade(
    'Thirsting Blade',
    5,
    'Your Attack action can make two attacks with the pact weapon. Ordinary Extra Attack and this feature do not stack.',
    prerequisite: pactOfTheBlade,
  ),
  eldritchSmite(
    'Eldritch Smite',
    5,
    'Once per turn after you hit with your pact weapon, expend a Pact Magic slot for 1d8 Force damage plus 1d8 per slot level. You can knock the target Prone if it is Huge or smaller.',
    prerequisite: pactOfTheBlade,
  ),
  gazeOfTwoMinds(
    'Gaze of Two Minds',
    5,
    'Touch a willing creature as a Bonus Action to perceive through its senses until the end of your next turn. Maintain the connection on later turns with a Bonus Action while on the same plane. Confirm special senses and the spell’s origin at the table. Choose either space for spellcasting while within 60 feet.',
  ),
  giftOfTheDepths(
    'Gift of the Depths',
    5,
    'Breathe underwater and gain a Swim Speed equal to your Speed. Cast Water Breathing once per Long Rest without a spell slot. Confirm the willing targets at the table.',
    spellName: 'Water Breathing',
    limitedSpell: true,
  ),
  investmentOfTheChainMaster(
    'Investment of the Chain Master',
    5,
    'When summoned, choose a 40-foot Fly or Swim Speed for your Pact familiar. Command its Attack action with a Bonus Action. Its saves use your spell save DC, and it can substitute Necrotic or Radiant damage for physical damage. You can use a Reaction to give it Resistance to an instance of damage.',
    prerequisite: pactOfTheChain,
  ),
  masterOfMyriadForms(
    'Master of Myriad Forms',
    5,
    'Cast Alter Self without spending a spell slot. Choose Aquatic Adaptation, Change Appearance or Natural Weapons. Switch transformations with a Magic action while concentrating.',
    spellName: 'Alter Self',
  ),
  oneWithShadows(
    'One with Shadows',
    5,
    'Cast Invisibility on yourself without a spell slot while in Dim Light or Darkness. Confirm target sight and roll adjustments at the table.',
    spellName: 'Invisibility',
    selfOnly: true,
    selfCastConfirmation: 'Confirm Dim Light or Darkness',
  ),
  whispersOfTheGrave(
    'Whispers of the Grave',
    7,
    'Cast Speak with Dead without spending a spell slot. Track five questions per conversation and the ten-day repeat-casting restriction; resolve the answers at the table.',
    spellName: 'Speak with Dead',
  ),
  lifedrinker(
    'Lifedrinker',
    9,
    'Once per turn when your pact weapon hits, add 1d6 Necrotic, Psychic or Radiant damage. You can spend one Hit Die to heal by its roll plus your Constitution modifier, with a minimum of 1 HP.',
    prerequisite: pactOfTheBlade,
  ),
  giftOfTheProtectors(
    'Gift of the Protectors',
    9,
    'A willing creature can use its action to sign the Book of Shadows. The shared protection lets one signer drop to 1 HP instead of 0 once per Long Rest, unless killed outright. Erase a name with a Magic action.',
    prerequisite: pactOfTheTome,
  ),
  visionsOfDistantRealms(
    'Visions of Distant Realms',
    9,
    'Cast Arcane Eye without spending a spell slot. Track its location and spend a Bonus Action to move it up to 30 feet. Confirm obstacles and what it sees at the table.',
    spellName: 'Arcane Eye',
  ),
  devouringBlade(
    'Devouring Blade',
    12,
    'Thirsting Blade allows three pact weapon attacks with your Attack action.',
    prerequisite: thirstingBlade,
  ),
  witchSight(
    'Witch Sight',
    15,
    'You have Truesight within 30 feet. Resolve what you can see at the table.',
  );

  const WarlockInvocation(
    this.label,
    this.minimumLevel,
    this.guidance, {
    this.spellName,
    this.selfOnly = false,
    this.selfCastConfirmation,
    this.limitedSpell = false,
    this.prerequisite,
  });
  final String label;
  final int minimumLevel;
  final String guidance;
  final String? spellName;
  final bool selfOnly;
  final String? selfCastConfirmation;
  final bool limitedSpell;
  final WarlockInvocation? prerequisite;

  bool get requiresCantrip =>
      const {agonizingBlast, eldritchSpear, repellingBlast}.contains(this);

  bool get requiresOriginFeat => this == lessonsOfTheFirstOnes;

  String get featureId => 'whetstone:warlock-invocation:$name';
  String get spellId => '${Spell.invocationSpellPrefix}$name';
  Feature get feature => Feature(id: featureId, name: label, summary: guidance);

  Feature forCantrip(Spell spell) => Feature(
    id: '$featureId/${spell.id}',
    name: '$label · ${spell.name}',
    summary: guidance,
  );
}

const warlockLessonFeats = {
  'alert',
  'crafter',
  'healer',
  'lucky',
  'magicInitiate',
  'musician',
  'savageAttacker',
  'skilled',
  'tavernBrawler',
  'tough',
};

const warlockLessonTrainingFeats = {'crafter', 'musician', 'skilled'};

Map<String, String> warlockLessonTrainingCatalog(String feat) => {
  if (feat == 'skilled')
    for (final skill in standardSkills) 'skill:${skill.id}': skill.name,
  for (final tool in switch (feat) {
    'crafter' => artisanTools,
    'musician' => musicalInstruments,
    'skilled' => originToolChoices,
    _ => const <String>[],
  })
    'tool:$tool': tool,
};

bool validLessonChoices(String feat, List<String> choices) {
  if (!warlockLessonFeats.contains(feat)) return false;
  if (feat == 'magicInitiate') {
    if (choices.length != 5 ||
        !const ['Cleric', 'Druid', 'Wizard'].contains(choices[0]) ||
        !const ['intelligence', 'wisdom', 'charisma'].contains(choices[1]) ||
        choices.skip(2).toSet().length != 3) {
      return false;
    }
    for (var i = 2; i < 5; i++) {
      final spell = originSpellMetadata[choices[i]];
      if (spell == null ||
          spell['level'] != (i == 4 ? 1 : 0) ||
          !(spell['classes'] as List).contains(choices[0])) {
        return false;
      }
    }
    return true;
  }
  if (!warlockLessonTrainingFeats.contains(feat)) return choices.isEmpty;
  final catalog = warlockLessonTrainingCatalog(feat);
  return choices.length == 3 &&
      choices.toSet().length == 3 &&
      choices.every(catalog.containsKey);
}

({String feat, List<String> choices})? parseWarlockLesson(Feature feature) {
  final prefix = '${WarlockInvocation.lessonsOfTheFirstOnes.featureId}/';
  if (!feature.id.startsWith(prefix)) return null;
  final parts = feature.id.substring(prefix.length).split('/');
  try {
    final choices = parts.skip(1).map(Uri.decodeComponent).toList();
    if (validLessonChoices(parts.first, choices)) {
      return (feat: parts.first, choices: choices);
    }
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
  return null;
}

String? warlockLessonFeat(Feature feature) => parseWarlockLesson(feature)?.feat;

Feature warlockLessonFeature(String feat, {List<String> choices = const []}) {
  if (!validLessonChoices(feat, choices)) {
    throw ArgumentError('Choose valid Origin feat options.');
  }
  final invocation = WarlockInvocation.lessonsOfTheFirstOnes;
  final training = warlockLessonTrainingCatalog(feat);
  final summary = [
    originFeatGuidance[feat]!,
    if (feat == 'magicInitiate')
      '${choices[0]} · ${Ability.values.byName(choices[1]).label}: ${choices.skip(2).join(', ')}.',
    if (warlockLessonTrainingFeats.contains(feat))
      'Proficiencies: ${choices.map((choice) => training[choice]!).join(', ')}.',
  ].join('\n');
  return Feature(
    id: [
      invocation.featureId,
      feat,
      ...choices.map(Uri.encodeComponent),
    ].join('/'),
    name:
        '${invocation.label} · ${originFeats[feat]}${feat == 'magicInitiate' ? ' (${choices[0]})' : ''}',
    summary: summary,
  );
}

Set<String> warlockLessonTraining(Character character) => {
  for (final selection in selectedWarlockInvocations(character))
    if (parseWarlockLesson(selection.feature) case final lesson?
        when warlockLessonTrainingFeats.contains(lesson.feat))
      ...lesson.choices,
};

Map<String, String> warlockLessonTrainingOptions(
  Character character,
  String feat,
) {
  final trained = {
    for (final skill in standardSkills)
      if (character.proficiencyFor(skill) != SkillProficiency.none ||
          character.origin?.skillIds.contains(skill.id) == true)
        'skill:${skill.id}',
    for (final tool in character.toolProficiencies) 'tool:$tool',
  };
  return {
    for (final option in warlockLessonTrainingCatalog(feat).entries)
      if (!trained.contains(option.key)) option.key: option.value,
  };
}

Set<String> availableLessonMagicClasses(Character character) {
  final origin = character.origin;
  return {'Cleric', 'Druid', 'Wizard'}.difference({
    for (final choices in advancementMagicChoices(character).values)
      choices.first,
    if (origin != null)
      for (final slot in origin.featSlots.entries)
        if (slot.value == 'magicInitiate') ?origin.magicClassFor(slot.key),
  });
}

Feature? selectedLessonMagicFeature(Character character) =>
    selectedWarlockInvocations(character)
        .where((s) => warlockLessonFeat(s.feature) == 'magicInitiate')
        .firstOrNull
        ?.feature;

Feature replaceLessonMagicSpells(
  Feature feature,
  Map<String, String> changes,
  int gainedLevels,
) {
  final lesson = parseWarlockLesson(feature);
  if (lesson == null ||
      lesson.feat != 'magicInitiate' ||
      gainedLevels < 1 ||
      changes.keys.any(
        (key) => !const [
          'lesson.spell1',
          'lesson.spell2',
          'lesson.spell3',
        ].contains(key),
      )) {
    throw ArgumentError('Choose spells belonging to this Magic Initiate feat.');
  }
  final choices = [
    ...lesson.choices.take(2),
    for (var n = 1; n <= 3; n++)
      changes['lesson.spell$n'] ?? lesson.choices[n + 1],
  ];
  var count = 0;
  for (var i = 2; i < choices.length; i++) {
    if (choices[i] != lesson.choices[i]) count++;
  }
  if (count > gainedLevels) {
    throw ArgumentError(
      'Replace at most one Magic Initiate spell per gained level.',
    );
  }
  return warlockLessonFeature('magicInitiate', choices: choices);
}

Set<String> selectedWarlockLessonFeats(Character character) => {
  for (final selection in selectedWarlockInvocations(character))
    if (warlockLessonFeat(selection.feature) case final String feat) feat,
};

Set<String> availableWarlockLessonFeats(Character character) {
  if (character.levelInClass('Warlock') < 2) return {};
  final existing = selectedWarlockLessonFeats(character);
  return {
    for (final feat in warlockLessonFeats)
      if (!existing.contains(feat) &&
          (feat == 'skilled' ||
              feat == 'magicInitiate' ||
              !character.hasOriginFeat(feat)) &&
          (feat != 'magicInitiate' ||
              availableLessonMagicClasses(character).isNotEmpty) &&
          (!warlockLessonTrainingFeats.contains(feat) ||
              warlockLessonTrainingOptions(character, feat).length >= 3))
        feat,
  };
}

bool eligibleWarlockLessonFeature(Character character, Feature feature) {
  final lesson = parseWarlockLesson(feature);
  return lesson != null &&
      availableWarlockLessonFeats(character).contains(lesson.feat) &&
      (lesson.feat != 'magicInitiate' ||
          availableLessonMagicClasses(
            character,
          ).contains(lesson.choices.first)) &&
      (!warlockLessonTrainingFeats.contains(lesson.feat) ||
          lesson.choices.every(
            warlockLessonTrainingOptions(character, lesson.feat).containsKey,
          ));
}

/// Adjust permanent HP and initiative when changing the invocation loadout.
Character applyWarlockLessonChanges(Character before, Character after) {
  final hpDelta =
      after.level *
      2 *
      ((after.hasOriginFeat('tough') ? 1 : 0) -
          (before.hasOriginFeat('tough') ? 1 : 0));
  final initiativeDelta =
      after.proficiencyBonus *
      ((after.hasOriginFeat('alert') ? 1 : 0) -
          (before.hasOriginFeat('alert') ? 1 : 0));
  final maxHp = (after.maxHp + hpDelta).clamp(1, 99999);
  return after.copyWith(
    maxHp: maxHp,
    currentHp: after.currentHp == 0
        ? 0
        : (after.currentHp + hpDelta).clamp(1, maxHp),
    initiativeModifier: after.initiativeModifier + initiativeDelta,
  );
}

int warlockInvocationLimit(int level) => const [
  0,
  1,
  3,
  3,
  3,
  5,
  5,
  6,
  6,
  7,
  7,
  7,
  8,
  8,
  8,
  9,
  9,
  9,
  10,
  10,
  10,
][level.clamp(0, 20)];

typedef SelectedWarlockInvocation = ({
  WarlockInvocation choice,
  Feature feature,
});

WarlockInvocation? invocationForFeature(Feature feature) => WarlockInvocation
    .values
    .where(
      (choice) => choice.requiresCantrip
          ? feature.id.startsWith('${choice.featureId}/') &&
                feature.id.length > choice.featureId.length + 1
          : choice.requiresOriginFeat
          ? warlockLessonFeat(feature) != null
          : feature.id == choice.featureId,
    )
    .firstOrNull;

List<SelectedWarlockInvocation> selectedWarlockInvocations(
  Character character,
) {
  final level = character.levelInClass('Warlock');
  final distinct = <String, SelectedWarlockInvocation>{};
  for (final feature in character.features) {
    final choice = invocationForFeature(feature);
    final lessonData = parseWarlockLesson(feature);
    final lesson = lessonData?.feat;
    if (lesson != null &&
        lesson != 'skilled' &&
        lesson != 'magicInitiate' &&
        character.origin?.hasFeat(lesson) == true) {
      continue;
    }
    if (lesson == 'magicInitiate' &&
        !availableLessonMagicClasses(
          character,
        ).contains(lessonData!.choices.first)) {
      continue;
    }
    if (choice != null && level >= choice.minimumLevel) {
      distinct.putIfAbsent(
        lesson == null ? feature.id : '${choice.featureId}/$lesson',
        () => (choice: choice, feature: feature),
      );
    }
  }
  final selections = distinct.values;
  final choices = selections.map((selection) => selection.choice).toSet();
  bool meetsRequirements(
    WarlockInvocation choice,
    Set<WarlockInvocation> selected,
  ) {
    final required = choice.prerequisite;
    return required == null ||
        (selected.contains(required) && meetsRequirements(required, selected));
  }

  final limited = selections
      .where((selection) => meetsRequirements(selection.choice, choices))
      .take(warlockInvocationLimit(level))
      .toList();
  final types = limited.map((selection) => selection.choice).toSet();
  return limited
      .where((selection) => meetsRequirements(selection.choice, types))
      .toList();
}

Set<WarlockInvocation> knownWarlockInvocations(Character character) =>
    selectedWarlockInvocations(
      character,
    ).map((selection) => selection.choice).toSet();

int? invocationCantripRange(Spell spell) {
  final match = RegExp(
    r'^(\d+)\s*(?:feet|ft\.?)$',
    caseSensitive: false,
  ).firstMatch(spell.range?.trim() ?? '');
  return int.tryParse(match?.group(1) ?? '');
}

bool eligibleInvocationCantrip(
  Character character,
  WarlockInvocation invocation,
  Spell spell,
) {
  if (!invocation.requiresCantrip ||
      character.levelInClass('Warlock') < invocation.minimumLevel ||
      !spell.isCantrip ||
      (!spell.isEldritchBlast &&
          !spell.isTrueStrike &&
          spell.damageFormula == null)) {
    return false;
  }
  final reference = beta5SpellReferenceData[spell.name];
  if (!spell.isPactTomeSpell &&
      (!(reference?['classes'] as List? ?? const []).contains('Warlock') ||
          spell.isClassGrant ||
          spell.isOriginGrant ||
          (spell.id.startsWith('whetstone:quick:') &&
              !spell.id.startsWith('whetstone:quick:warlock:')))) {
    return false;
  }
  if (spell.castingAbility != null &&
      spell.castingAbility != Ability.charisma) {
    return false;
  }
  if (spell.castingAbility == null &&
      !spell.isEldritchBlast &&
      character.characterClass != 'Warlock') {
    return false;
  }
  if (invocation == WarlockInvocation.repellingBlast) {
    return spell.isTrueStrike || character.attackModifierFor(spell) != null;
  }
  return invocation != WarlockInvocation.eldritchSpear ||
      (invocationCantripRange(spell) ?? 0) >= 10;
}

List<Spell> invocationCantripOptions(
  Character character,
  WarlockInvocation invocation,
) {
  final selected = selectedWarlockInvocations(
    character,
  ).map((selection) => selection.feature.id).toSet();
  return [
    for (final spell in character.spells)
      if (eligibleInvocationCantrip(character, invocation, spell) &&
          !selected.contains(invocation.forCantrip(spell).id))
        spell,
  ];
}

bool hasCantripInvocation(
  Character character,
  WarlockInvocation invocation,
  Spell spell,
) =>
    eligibleInvocationCantrip(character, invocation, spell) &&
    selectedWarlockInvocations(character).any(
      (selection) => selection.feature.id == invocation.forCantrip(spell).id,
    );

List<WarlockInvocation> availableWarlockInvocations(Character character) {
  final level = character.levelInClass('Warlock');
  if (selectedWarlockInvocations(character).length >=
      warlockInvocationLimit(level)) {
    return [];
  }
  return warlockInvocationAlternatives(character);
}

List<WarlockInvocation> warlockInvocationAlternatives(
  Character character, {
  WarlockInvocation? replacing,
}) {
  final level = character.levelInClass('Warlock');
  final known = knownWarlockInvocations(character);
  return [
    for (final choice in WarlockInvocation.values)
      if (level >= choice.minimumLevel &&
          (choice.requiresCantrip
              ? invocationCantripOptions(character, choice).isNotEmpty
              : choice.requiresOriginFeat
              ? availableWarlockLessonFeats(character).isNotEmpty
              : !known.contains(choice)) &&
          (choice.prerequisite == null ||
              (choice.prerequisite != replacing &&
                  known.contains(choice.prerequisite))))
        choice,
  ];
}

Set<WarlockInvocation> replaceableWarlockInvocations(Character character) {
  final known = knownWarlockInvocations(character);
  return known.difference(
    known.map((choice) => choice.prerequisite).nonNulls.toSet(),
  );
}

int warlockInvocationReplacements(Character character) {
  if (knownWarlockInvocations(character).isEmpty) return 0;
  final level = character.levelInClass('Warlock');
  return level -
      (character.warlockInvocationThroughLevel ?? level).clamp(1, level);
}

List<SelectedWarlockInvocation> replaceableWarlockInvocationSelections(
  Character character,
) {
  final replaceable = replaceableWarlockInvocations(character);
  return selectedWarlockInvocations(
    character,
  ).where((selection) => replaceable.contains(selection.choice)).toList();
}

Character replaceSelectedWarlockInvocation(
  Character character,
  SelectedWarlockInvocation before,
  Feature after,
) {
  final next = invocationForFeature(after);
  if (warlockInvocationReplacements(character) == 0 ||
      !replaceableWarlockInvocationSelections(
        character,
      ).any((selection) => selection.feature.id == before.feature.id) ||
      next == null ||
      !warlockInvocationAlternatives(
        character,
        replacing: before.choice,
      ).contains(next) ||
      (next.requiresCantrip &&
          !invocationCantripOptions(
            character,
            next,
          ).any((spell) => next.forCantrip(spell).id == after.id)) ||
      (next.requiresOriginFeat &&
          !eligibleWarlockLessonFeature(character, after))) {
    throw ArgumentError(
      'Choose an eligible new invocation after gaining a Warlock level.',
    );
  }
  return character.copyWith(
    features: [
      for (final feature in character.features)
        if (feature.id == before.feature.id) after else feature,
    ],
    warlockInvocationThroughLevel:
        character.levelInClass('Warlock') -
        warlockInvocationReplacements(character) +
        1,
  );
}

Character replaceWarlockInvocation(
  Character character,
  WarlockInvocation before,
  WarlockInvocation after,
) {
  final selected = selectedWarlockInvocations(
    character,
  ).where((selection) => selection.feature.id == before.featureId).firstOrNull;
  if (selected == null || after.requiresCantrip || after.requiresOriginFeat) {
    throw ArgumentError(
      'Choose an eligible new invocation after gaining a Warlock level.',
    );
  }
  return replaceSelectedWarlockInvocation(character, selected, after.feature);
}

List<Spell> warlockInvocationSpells(Character character) => [
  for (final choice in knownWarlockInvocations(character))
    if (choice.spellName case final String name)
      beta5ReferenceSpell(
        name,
        id: choice.spellId,
        castingAbility: Ability.charisma,
        castingTime: choice == WarlockInvocation.pactOfTheChain
            ? 'Action'
            : null,
        castingGuidance: choice.guidance,
        ritual: false,
      ).withPrepared(true),
];

bool hasPactOfTheTome(Character character) => knownWarlockInvocations(
  character,
).contains(WarlockInvocation.pactOfTheTome);

int? _pactTomeSpellLevel(String name) {
  final data = beta5SpellReferenceData[name];
  final level = data?['level'];
  if (level == 0) return 0;
  if (level == 1 && data?['ritual'] == true) return 1;
  return null;
}

Map<String, int> pactTomeSpellOptions(Character character) {
  if (!hasPactOfTheTome(character)) return {};
  final prepared = {
    for (final spell in character.spells)
      if (!spell.isPactTomeSpell &&
          (spell.prepared || character.isAlwaysPreparedSpell(spell)))
        Spell.normalizedName(spell.name),
  };
  return {
    for (final name in beta5SpellReferenceData.keys)
      if (!prepared.contains(Spell.normalizedName(name)))
        if (_pactTomeSpellLevel(name) case final int level) name: level,
  };
}

bool isCompletePactTomeSelection(Map<String, int> options, Set<String> names) =>
    names.length == 5 &&
    names.where((name) => options[name] == 0).length == 3 &&
    names.where((name) => options[name] == 1).length == 2;

Spell pactTomeSpell(String name) {
  final reference = beta5ReferenceSpell(
    name,
    id: '${Spell.pactTomeSpellPrefix}${Spell.normalizedName(name)}',
    castingAbility: Ability.charisma,
    castingGuidance:
        'Prepared as a Warlock spell while you carry your Book of Shadows.',
  );
  if (reference.isCantrip && originSpellMetadata.containsKey(name)) {
    return originSpell(
      'pact-tome',
      name,
      Ability.charisma,
      id: reference.id,
      summary: reference.summary,
    );
  }
  return reference.withPrepared(true);
}

List<Spell> pactTomeSpells(Character character) {
  if (!hasPactOfTheTome(character)) return [];
  final names = {
    for (final spell in character.spells)
      if (spell.isPactTomeSpell) spell.name,
  };
  final levels = {
    for (final name in names)
      if (_pactTomeSpellLevel(name) case final int level) name: level,
  };
  if (!isCompletePactTomeSelection(levels, names)) return [];
  return [for (final name in names) pactTomeSpell(name)];
}

const giftOfTheProtectorsId = 'whetstone:warlock:gift-protectors';
const giftOfTheProtectorsSelf = 'whetstone:gift-protectors:self';

bool hasGiftOfTheProtectors(Character character) => knownWarlockInvocations(
  character,
).contains(WarlockInvocation.giftOfTheProtectors);

bool hasBookOfShadows(Character character) =>
    hasPactOfTheTome(character) &&
    character.spells.where((spell) => spell.isPactTomeSpell).length == 5;

int giftOfTheProtectorsCapacity(Character character) =>
    character.abilityModifierFor(Ability.charisma).clamp(1, 10);

Character withWarlockLessonLuck(Character character) {
  final luckId = '${originGrantPrefix}luck';
  final lessonLuck = selectedWarlockLessonFeats(character).contains('lucky');
  final advancedLuck = character.features.any(
    (f) => f.id == Character.advancementFeatId('lucky'),
  );
  final originLuck = character.origin?.hasFeat('lucky') == true;
  if (!lessonLuck && originLuck) return character;
  return character.copyWith(
    resources: [
      for (final resource in character.resources)
        if (resource.id != luckId) resource,
      if (lessonLuck || advancedLuck)
        CharacterResource(
          id: luckId,
          name: 'Luck Points',
          maximum: character.proficiencyBonus,
          initialValue: character.proficiencyBonus,
          rechargePeriod: RechargePeriod.longRest,
        ),
    ],
  );
}

Character withWarlockInvocationResources(Character character) {
  final id = 'whetstone:free-cast:${WarlockInvocation.giftOfTheDepths.spellId}';
  final hasGift = knownWarlockInvocations(
    character,
  ).contains(WarlockInvocation.giftOfTheDepths);
  return withWarlockLessonSpellGrants(
    withWarlockLessonLuck(
      character.copyWith(
        resources: [
          for (final resource in character.resources)
            if (resource.id != id && resource.id != giftOfTheProtectorsId)
              resource,
          if (hasGiftOfTheProtectors(character))
            const CharacterResource(
              id: giftOfTheProtectorsId,
              name: 'Gift of the Protectors',
              maximum: 1,
              initialValue: 1,
              rechargePeriod: RechargePeriod.longRest,
            ),
          if (hasGift)
            CharacterResource(
              id: id,
              name: 'Gift of the Depths · Water Breathing',
              maximum: 1,
              initialValue: 1,
              rechargePeriod: RechargePeriod.longRest,
            ),
        ],
      ),
    ),
  );
}
