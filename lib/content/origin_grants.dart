import '../models/ability.dart';
import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/character_resource.dart';
import '../models/feature.dart';
import '../models/inventory_item.dart';
import '../models/skill.dart';
import '../models/spell.dart';
import 'origin_equipment.dart';
import 'origin_spell_metadata.dart';
import 'warlock_invocations.dart';

const originGrantPrefix = 'whetstone:origin:';

int? originSpellConcentrationTurns(Spell spell) {
  if (!spell.concentration) return null;
  final match = RegExp(
    r'(\d+)\s+(minute|hour)',
    caseSensitive: false,
  ).firstMatch(spell.duration ?? '');
  return match == null
      ? null
      : int.parse(match.group(1)!) *
            (match.group(2)!.toLowerCase() == 'hour' ? 600 : 10);
}

const speciesTraitGuidance = {
  'dragonborn':
      'Draconic ancestry supplies its damage resistance and 60-foot Darkvision. Use Breath Weapon or its pool to confirm your own-turn Attack action and replace one attack with a Cone or Line, preserving remaining Extra Attacks. The app rolls one area-damage result, scaling at levels 5/11/17, with Constitution-based Dexterity DC and half damage on success. Uses equal Proficiency Bonus per Long Rest; target saves and damage are table-managed. From level 5, Draconic Flight tracks a Bonus Action activation once per Long Rest and a 10-minute duration through combat turns or Advance minutes. Retract without an action; Incapacitated ends it. Fly Speed equals current Speed; movement and falling remain at the table.',
  'dwarf':
      '120-foot Darkvision. Poison Resistance is applied to typed incoming damage. Dwarven Toughness adds 1 maximum HP per character level. When rolling a save, choose Avoid/end Poisoned for Dwarven Resilience Advantage. Use Stonecunning or its pool for a Bonus Action and a tracked use: 60-foot Tremorsense for 10 minutes while on or touching natural/worked stone. Track combat turns or Advance minutes, or end early without a refund. Resolve stone contact and sensed creatures at the table. Uses recover on Long Rest.',
  'elf':
      'Keen Senses grants the selected skill. When rolling a save, choose Avoid/end Charmed for Fey Ancestry Advantage. Trance permits a four-hour Long Rest and magic cannot put you to sleep; rest eligibility and these conditional defenses are table-managed. Lineage spells unlock at levels 1/3/5 with the chosen casting ability.',
  'gnome':
      '60-foot Darkvision. Gnomish Cunning gives Advantage on Intelligence, Wisdom and Charisma saving throws. Lineage spells use the chosen ability. Rock Gnome devices and other spell effects are resolved at the table.',
  'goliath':
      '35-foot Speed. Use Giant Ancestry or its pool to confirm the chosen Cloud/Fire/Frost/Hill/Storm trigger, track its uses and any Bonus Action/Reaction, and roll applicable damage. Stone’s Endurance is selected while applying incoming HP damage, sharing the Reaction limit with other reductions. All ancestry uses recover on Long Rest. Target effects, Frost expiry, teleport position and eligibility stay at the table. From level 5, Large Form tracks a Bonus Action, 10-minute duration, Large size and +10-foot origin Speed on Profile, and Advantage on tracked Strength skill checks (not saves/attacks), once per Long Rest. Confirm enough space. Powerful Build grants Advantage with either Athletics or Acrobatics in Escape Grapple. Carrying capacity remains table-managed.',
  'halfling':
      'Small size, 30-foot Speed. Luck automatically rerolls a natural 1 once on D20 Tests; the new roll stands. When rolling a save, choose Avoid/end Frightened for Brave Advantage. Halfling Nimbleness and Naturally Stealthy apply when their tabletop positioning and hiding requirements are met.',
  'human':
      'Choose Small or Medium size. Skillful grants the selected skill; Versatile grants the selected additional Origin feat. Resourceful grants Heroic Inspiration on Long Rest; its use is tracked but the player applies its reroll benefit at the table.',
  'orc':
      '120-foot Darkvision. Use Adrenaline Rush or its resource pool to confirm a Bonus Action Dash and gain temporary HP equal to Proficiency Bonus, retaining higher existing temporary HP. Its pool recovers on Short or Long Rest. Combat tracks the Bonus Action and Dash until the next turn; actual movement and Speed restrictions stay at the table. Tracked damage to 0 HP offers optional Relentless Endurance to remain at 1 HP once per Long Rest, without an Action or Reaction. Massive damage bypasses it; confirm special death effects at the table. Retained concentration still needs its damage save.',
  'tiefling':
      'Choose Small or Medium size. 60-foot Darkvision, Thaumaturgy and the selected Fiendish Legacy’s resistance. Legacy spells unlock at levels 1/3/5 with the chosen casting ability. Levelled legacy spells have one free cast per Long Rest and can also use slots.',
};

const warlockLessonSpellSource = 'feat:lesson';

const advancementMagicSource = 'feat:advancement:';

Feature advancementMagicFeature(List<String> choices) {
  if (!validLessonChoices('magicInitiate', choices)) {
    throw ArgumentError(
      'Choose a casting ability, two different cantrips and one level 1 spell from one eligible list.',
    );
  }
  final list = choices.first;
  final ability = Ability.values.byName(choices[1]);
  return Feature(
    id: [
      Character.advancementFeatId('magicInitiate'),
      ...choices.map(Uri.encodeComponent),
    ].join('/'),
    name: 'Magic Initiate · $list',
    summary:
        '${ability.label} · ${choices.skip(2).join(', ')}. ${originFeatGuidance["magicInitiate"]}',
  );
}

Map<String, List<String>> advancementMagicChoices(Character character) {
  final prefix = '${Character.advancementFeatId('magicInitiate')}/';
  final result = <String, List<String>>{};
  for (final feature in character.features) {
    if (!feature.id.startsWith(prefix)) continue;
    try {
      final choices = feature.id
          .substring(prefix.length)
          .split('/')
          .map(Uri.decodeComponent)
          .toList();
      if (validLessonChoices('magicInitiate', choices)) {
        result[choices.first] = choices;
      }
    } on FormatException {
      continue;
    } on ArgumentError {
      continue;
    }
  }
  return result;
}

List<(String, String, Ability, int)> featSpellGrants(Character character) => [
  ...warlockLessonSpellGrants(character),
  for (final choices in advancementMagicChoices(character).values)
    for (var i = 2; i < 5; i++)
      (
        '$advancementMagicSource${choices.first}',
        choices[i],
        Ability.values.byName(choices[1]),
        i == 4 ? 1 : 0,
      ),
];

List<(String, String, Ability, int)> warlockLessonSpellGrants(
  Character character,
) {
  final feature = selectedLessonMagicFeature(character);
  final lesson = feature == null ? null : parseWarlockLesson(feature);
  if (lesson == null) return [];
  final choices = lesson.choices;
  final ability = Ability.values.byName(choices[1]);
  return [
    for (var i = 2; i < 5; i++)
      (warlockLessonSpellSource, choices[i], ability, i == 4 ? 1 : 0),
  ];
}

List<(String, String, Ability, int)> originSpellGrants(Character character) {
  final origin = character.origin;
  final result = featSpellGrants(character);
  if (origin == null || !origin.managedGrants) return result;
  void add(String source, String name, Ability ability, [int uses = 0]) {
    if (originSpellMetadata.containsKey(name)) {
      result.add((source, name, ability, uses));
    }
  }

  final speciesAbility =
      Ability.values
          .where((a) => a.name == origin.choices['speciesAbility'])
          .firstOrNull ??
      Ability.charisma;
  if (origin.speciesId == 'elf') {
    final names = switch (origin.lineage) {
      'Drow' => ['Dancing Lights', 'Faerie Fire', 'Darkness'],
      'Wood Elf' => ['Druidcraft', 'Longstrider', 'Pass without Trace'],
      _ => [origin.highElfCantrip, 'Detect Magic', 'Misty Step'],
    };
    for (var i = 0; i < 3; i++) {
      if (character.level >= [1, 3, 5][i]) {
        add('species', names[i], speciesAbility, i == 0 ? 0 : 1);
      }
    }
  }
  if (origin.speciesId == 'gnome') {
    if (origin.lineage == 'Forest Gnome') {
      add('species', 'Minor Illusion', speciesAbility);
      add(
        'species',
        'Speak with Animals',
        speciesAbility,
        character.proficiencyBonus,
      );
    } else {
      add('species', 'Mending', speciesAbility);
      add('species', 'Prestidigitation', speciesAbility);
    }
  }
  if (origin.speciesId == 'tiefling') {
    add('species', 'Thaumaturgy', speciesAbility);
    final names = switch (origin.lineage) {
      'Abyssal' => ['Poison Spray', 'Ray of Sickness', 'Hold Person'],
      'Chthonic' => ['Chill Touch', 'False Life', 'Ray of Enfeeblement'],
      _ => ['Fire Bolt', 'Hellish Rebuke', 'Darkness'],
    };
    for (var i = 0; i < 3; i++) {
      if (character.level >= [1, 3, 5][i]) {
        add('species', names[i], speciesAbility, i == 0 ? 0 : 1);
      }
    }
  }
  for (final slot in origin.featSlots.entries.where(
    (s) => s.value == 'magicInitiate',
  )) {
    final ability = Ability.values
        .where((a) => a.name == origin.choices['${slot.key}.ability'])
        .firstOrNull;
    if (ability == null) continue;
    for (var i = 1; i <= 3; i++) {
      final name = origin.choices['${slot.key}.spell$i'];
      final metadata = originSpellMetadata[name];
      if (name != null &&
          metadata != null &&
          metadata['level'] == (i == 3 ? 1 : 0) &&
          (metadata['classes'] as List).contains(
            origin.magicClassFor(slot.key),
          )) {
        add('feat:${slot.key}', name, ability, i == 3 ? 1 : 0);
      }
    }
  }
  return result;
}

String originSpellId(String source, String name) =>
    '$originGrantPrefix$source:spell:${name.toLowerCase().replaceAll(' ', '-')}';

Character replaceHighElfCantrip(Character character, String name) {
  final origin = character.origin;
  final spell = originSpellMetadata[name];
  if (origin == null ||
      !origin.managedGrants ||
      origin.speciesId != 'elf' ||
      origin.lineage != 'High Elf' ||
      spell == null ||
      spell['level'] != 0 ||
      !(spell['classes'] as List).contains('Wizard')) {
    throw ArgumentError(
      'Only a managed High Elf can replace its lineage cantrip with a Wizard cantrip.',
    );
  }
  final updated = CharacterOrigin.fromJson({
    ...origin.toJson(),
    'choices': {...origin.choices, 'highElfCantrip': name},
  });
  return withOriginGrants(character.copyWith(origin: updated));
}

Character replaceMagicInitiateSpells(
  Character character,
  Map<String, String> changes,
  int gainedLevels,
) {
  if (changes.isEmpty) return character;
  final origin = character.origin;
  if (origin == null || !origin.managedGrants || gainedLevels < 1) {
    throw ArgumentError(
      'Magic Initiate spell changes require a gained character level and managed origin spells.',
    );
  }
  final slots = origin.featSlots.entries
      .where((s) => s.value == 'magicInitiate')
      .map((s) => s.key)
      .toList();
  final allowed = {
    for (final slot in slots)
      for (var n = 1; n <= 3; n++) '$slot.spell$n',
  };
  if (changes.keys.any((key) => !allowed.contains(key))) {
    throw ArgumentError(
      'Choose a spell belonging to this Magic Initiate feat.',
    );
  }
  for (final slot in slots) {
    final count = changes.entries
        .where(
          (e) => e.key.startsWith('$slot.') && origin.choices[e.key] != e.value,
        )
        .length;
    if (count > gainedLevels) {
      throw ArgumentError(
        'Replace at most one spell per Magic Initiate feat for each character level gained.',
      );
    }
  }
  final updated = CharacterOrigin.fromJson({
    ...origin.toJson(),
    'choices': {...origin.choices, ...changes},
  });
  final error = updated.validate();
  if (error != null) throw ArgumentError(error);
  return withOriginGrants(character.copyWith(origin: updated));
}

String previousOriginFreeCastId(
  Character previous,
  Character next,
  String resourceId,
) {
  final oldChoices = advancementMagicChoices(previous);
  for (final entry in advancementMagicChoices(next).entries) {
    final source = '$advancementMagicSource${entry.key}';
    final old = oldChoices[entry.key];
    if (old != null &&
        resourceId ==
            'whetstone:free-cast:${originSpellId(source, entry.value.last)}') {
      return 'whetstone:free-cast:${originSpellId(source, old.last)}';
    }
  }
  final previousLesson = selectedLessonMagicFeature(previous);
  final nextLesson = selectedLessonMagicFeature(next);
  final oldLesson = previousLesson == null
      ? null
      : parseWarlockLesson(previousLesson);
  final newLesson = nextLesson == null ? null : parseWarlockLesson(nextLesson);
  if (oldLesson != null &&
      newLesson != null &&
      oldLesson.choices[0] == newLesson.choices[0] &&
      resourceId ==
          'whetstone:free-cast:${originSpellId(warlockLessonSpellSource, newLesson.choices[4])}') {
    return 'whetstone:free-cast:${originSpellId(warlockLessonSpellSource, oldLesson.choices[4])}';
  }
  final before = previous.origin;
  final after = next.origin;
  if (before == null || after == null) return resourceId;
  for (final slot in after.featSlots.entries.where(
    (s) => s.value == 'magicInitiate',
  )) {
    if (before.featSlots[slot.key] != 'magicInitiate' ||
        before.magicClassFor(slot.key) != after.magicClassFor(slot.key)) {
      continue;
    }
    final oldName = before.choices['${slot.key}.spell3'];
    final newName = after.choices['${slot.key}.spell3'];
    if (oldName != null &&
        newName != null &&
        resourceId ==
            'whetstone:free-cast:${originSpellId('feat:${slot.key}', newName)}') {
      return 'whetstone:free-cast:${originSpellId('feat:${slot.key}', oldName)}';
    }
  }
  return resourceId;
}

Spell originSpell(
  String source,
  String name,
  Ability ability, {
  String? id,
  String? summary,
}) {
  final data = originSpellMetadata[name]!;
  final casting = data['castingTime']! as String;
  final duration = data['duration']! as String;
  final time = casting.replaceAll(
    RegExp(r'\s+or Ritual', caseSensitive: false),
    '',
  );
  final dice = const {
    'Acid Splash': '1d6',
    'Chill Touch': '1d10',
    'Eldritch Blast': '1d10',
    'Fire Bolt': '1d10',
    'Poison Spray': '1d12',
    'Ray of Frost': '1d8',
    'Sacred Flame': '1d8',
    'Shocking Grasp': '1d8',
    'Starry Wisp': '1d8',
    'Thorn Whip': '1d6',
    'Vicious Mockery': '1d6',
  }[name];
  final save = switch (name) {
    'Acid Splash' || 'Sacred Flame' => Ability.dexterity,
    'Vicious Mockery' => Ability.wisdom,
    _ => null,
  };
  return Spell(
    id: id ?? originSpellId(source, name),
    name: name,
    level: data['level'] as int,
    prepared: true,
    castingAbility: ability,
    castingTime: time.startsWith('Reaction')
        ? 'Reaction'
        : time.startsWith('Bonus Action')
        ? 'Bonus Action'
        : time.startsWith('Action')
        ? 'Action'
        : time,
    ritual: casting.toLowerCase().contains('ritual'),
    range: data['range'] as String,
    components: data['components'] as String,
    duration: duration,
    concentration: duration.startsWith('Concentration'),
    damageFormula: dice,
    scaleCantripDamage: dice != null && name != 'Eldritch Blast',
    deriveAttackModifier: dice != null && save == null,
    savingThrowAbility: save,
    rollEffectOnCast: save != null,
    damageType: const {
      'Acid Splash': 'Acid',
      'Chill Touch': 'Necrotic',
      'Eldritch Blast': 'Force',
      'Fire Bolt': 'Fire',
      'Poison Spray': 'Poison',
      'Produce Flame': 'Fire',
      'Ray of Frost': 'Cold',
      'Sacred Flame': 'Radiant',
      'Shocking Grasp': 'Lightning',
      'Starry Wisp': 'Radiant',
      'Thorn Whip': 'Piercing',
      'Vicious Mockery': 'Psychic',
    }[name],
    summary:
        summary ??
        '${source == 'species' ? 'Species spell' : 'Magic Initiate'} · ${ability.label}. Use the published spell’s targeting, components and effects. Effects not represented by this entry are resolved at the table.',
  ).recoverReferenceDamage();
}

const heroicInspirationResourceId = '${originGrantPrefix}inspiration';

Character withHeroicWarriorResource(Character character) {
  final existing = character.resources
      .where((resource) => resource.id == heroicInspirationResourceId)
      .firstOrNull;
  if (character.championLevel >= 10 && existing == null) {
    return character.copyWith(
      resources: [
        ...character.resources,
        const CharacterResource(
          id: heroicInspirationResourceId,
          name: 'Heroic Inspiration',
          maximum: 1,
          initialValue: 0,
          rechargePeriod: RechargePeriod.manual,
        ),
      ],
    );
  }
  if (character.championLevel < 10 &&
      existing?.rechargePeriod == RechargePeriod.manual) {
    return character.copyWith(
      resources: character.resources
          .where((resource) => resource.id != heroicInspirationResourceId)
          .toList(),
    );
  }
  return character;
}

Character withWarlockLessonSpellGrants(Character character) {
  bool managed(String id) =>
      id.startsWith('$originGrantPrefix$warlockLessonSpellSource:spell:') ||
      id.startsWith('$originGrantPrefix$advancementMagicSource');
  bool managedPool(String id) =>
      id.startsWith('whetstone:free-cast:') &&
      managed(id.substring('whetstone:free-cast:'.length));
  final grants = featSpellGrants(character);
  final expected = {
    for (final grant in grants) originSpellId(grant.$1, grant.$2),
  };
  final removed = {
    for (final spell in character.spells)
      if (managed(spell.id) && !expected.contains(spell.id)) spell.actionKey,
  };
  if (grants.isEmpty &&
      removed.isEmpty &&
      !character.resources.any((r) => managedPool(r.id))) {
    return character;
  }
  return character.copyWith(
    spells: [
      for (final spell in character.spells)
        if (!managed(spell.id)) spell,
      for (final grant in grants) originSpell(grant.$1, grant.$2, grant.$3),
    ],
    resources: [
      for (final resource in character.resources)
        if (!managedPool(resource.id)) resource,
      for (final grant in grants)
        if (grant.$4 > 0)
          CharacterResource(
            id: 'whetstone:free-cast:${originSpellId(grant.$1, grant.$2)}',
            name: '${grant.$2} · Magic Initiate free cast',
            maximum: grant.$4,
            initialValue: grant.$4,
            rechargePeriod: RechargePeriod.longRest,
          ),
    ],
    initiallyPinnedActionKeys: character.initiallyPinnedActionKeys.difference(
      removed,
    ),
  );
}

Character withOriginGrants(Character character) {
  final origin = character.origin;
  if (origin == null) {
    return withHeroicWarriorResource(
      withWarlockLessonSpellGrants(withWarlockLessonLuck(character)),
    );
  }
  final grants = originSpellGrants(character);
  final expected = {for (final g in grants) originSpellId(g.$1, g.$2)};
  final spells = [
    for (final s in character.spells)
      if (!s.id.startsWith(originGrantPrefix)) s,
    for (final g in grants) originSpell(g.$1, g.$2, g.$3),
  ];
  final resources = <CharacterResource>[];
  void resource(
    String id,
    String name,
    int uses, [
    RechargePeriod recharge = RechargePeriod.longRest,
  ]) {
    if (uses < 1) return;
    resources.add(
      CharacterResource(
        id: id,
        name: name,
        maximum: uses,
        initialValue: uses,
        rechargePeriod: recharge,
      ),
    );
  }

  if (origin.managedGrants) {
    for (final g in grants.where((g) => g.$4 > 0)) {
      resource(
        'whetstone:free-cast:${originSpellId(g.$1, g.$2)}',
        '${g.$2} · ${g.$1 == 'species' ? origin.speciesName : 'Magic Initiate'} free cast',
        g.$4,
      );
    }
    if (origin.hasFeat('lucky')) {
      resource(
        '${originGrantPrefix}luck',
        'Luck Points',
        character.proficiencyBonus,
      );
    }
    if (origin.speciesId == 'dwarf') {
      resource(
        '${originGrantPrefix}stonecunning',
        'Stonecunning',
        character.proficiencyBonus,
      );
    }
    if (origin.speciesId == 'dragonborn') {
      resource(
        '${originGrantPrefix}breath',
        'Breath Weapon',
        character.proficiencyBonus,
      );
      if (character.level >= 5) {
        resource('${originGrantPrefix}flight', 'Draconic Flight', 1);
      }
    }
    if (origin.speciesId == 'goliath') {
      resource(
        '${originGrantPrefix}giant-ancestry',
        '${origin.lineage} Giant Ancestry',
        character.proficiencyBonus,
      );
      if (character.level >= 5) {
        resource('${originGrantPrefix}large-form', 'Large Form', 1);
      }
    }
    if (origin.speciesId == 'human') {
      resource(heroicInspirationResourceId, 'Heroic Inspiration', 1);
    }
    if (origin.speciesId == 'orc') {
      resource(
        '${originGrantPrefix}adrenaline',
        'Adrenaline Rush',
        character.proficiencyBonus,
        RechargePeriod.shortRest,
      );
      resource('${originGrantPrefix}endurance', 'Relentless Endurance', 1);
    }
  }
  final removed = {
    for (final s in character.spells)
      if (s.id.startsWith(originGrantPrefix) && !expected.contains(s.id))
        s.actionKey,
  };
  final removedIds = {
    for (final s in character.spells)
      if (removed.contains(s.actionKey)) s.id,
  };
  return withHeroicWarriorResource(
    withWarlockLessonSpellGrants(
      withWarlockLessonLuck(
        character.copyWith(
          spells: spells,
          clericCantripIds: character.clericCantripIds.difference(removedIds),
          druidCantripIds: character.druidCantripIds.difference(removedIds),
          sorcererSpellIds: character.sorcererSpellIds.difference(removedIds),
          resources: [
            for (final r in character.resources)
              if (!r.id.startsWith(originGrantPrefix) &&
                  !r.id.startsWith('whetstone:free-cast:$originGrantPrefix'))
                r,
            ...resources,
          ],
          features: [
            for (final f in character.features)
              if (!f.id.startsWith(originGrantPrefix)) f,
            Feature(
              id: '${originGrantPrefix}species',
              name:
                  '${origin.speciesName}${origin.lineage.isEmpty ? '' : ' · ${origin.lineage}'}',
              summary:
                  speciesTraitGuidance[origin.speciesId] ??
                  'Use the selected species rules at the table.',
            ),
            for (final feat in origin.featSlots.entries)
              Feature(
                id: '${originGrantPrefix}feat:${feat.key}',
                name:
                    '${originFeats[feat.value] ?? feat.value}${feat.value == 'magicInitiate' ? ' (${origin.magicClassFor(feat.key)})' : ''}',
                summary:
                    originFeatGuidance[feat.value] ??
                    'Resolve this feat at the table.',
              ),
          ],
          initiallyPinnedActionKeys: character.initiallyPinnedActionKeys
              .difference(removed),
        ),
      ),
    ),
  );
}

Character applyNewCharacterOrigin(Character character) {
  final origin = character.origin;
  if (origin == null) return character;
  if (origin.recordedOnly) return withOriginGrants(character);
  final error = origin.validate();
  if (error != null) throw ArgumentError(error);
  if (origin.skillIds.any(
    (id) =>
        (character.skillProficiencies[id] ?? SkillProficiency.none) !=
        SkillProficiency.none,
  )) {
    throw ArgumentError(
      'Choose class skills that are not already supplied by the origin.',
    );
  }
  final scores = {
    for (final a in Ability.values)
      a: character.scoreFor(a) + (origin.abilityBonuses[a] ?? 0),
  };
  if (scores.values.any((v) => v > 20)) {
    throw ArgumentError(
      'Background ability bonuses cannot raise a score above 20.',
    );
  }
  final conDelta =
      ((scores[Ability.constitution]! - 10) / 2).floor() -
      character.abilityModifierFor(Ability.constitution);
  final dexDelta =
      ((scores[Ability.dexterity]! - 10) / 2).floor() -
      character.abilityModifierFor(Ability.dexterity);
  final hp = character.maxHp + character.level * (origin.hpPerLevel + conDelta);
  final skills = {...character.skillProficiencies};
  for (final id in origin.skillIds) {
    skills.putIfAbsent(id, () => SkillProficiency.proficient);
  }
  final items = <String, InventoryItem>{
    for (final i in character.initialInventory) i.name: i,
  };
  for (final item in startingInventory(origin)) {
    final previous = items[item.name];
    items[item.name] = previous == null
        ? item
        : previous.copyWith(quantity: previous.quantity + item.quantity);
  }
  var updated = character.copyWith(
    abilityScores: scores,
    maxHp: hp,
    currentHp: hp,
    initiativeModifier:
        character.initiativeModifier +
        dexDelta +
        (origin.hasFeat('alert') ? character.proficiencyBonus : 0),
    skillProficiencies: skills,
    initialInventory: items.values.toList(),
  );
  updated = updated.copyWith(
    armourClass: origin.choices['equipArmour'] == 'no'
        ? character.armourClass
        : startingArmourClass(updated),
    weapons: [
      ...character.weapons,
      for (final w in startingWeapons(updated))
        if (!character.weapons.any(
          (old) => old.name.toLowerCase() == w.name.toLowerCase(),
        ))
          w,
    ],
  );
  return withOriginGrants(updated);
}
