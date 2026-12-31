import '../models/built_in_class.dart';
import '../content/origin_grants.dart';
import '../content/ranger_spells.dart';
import '../content/wild_shape_forms.dart';
import '../models/character.dart';
import '../models/character_biography.dart';
import '../models/character_session.dart';
import '../models/currency_purse.dart';
import '../models/spell_slots.dart';
import '../models/weapon.dart';

part 'beta5_druid_character.dart';

class UnsupportedBeta5CharacterData extends FormatException {
  const UnsupportedBeta5CharacterData(super.message);
}

/// Converts supported single-class exports captured from the Beta 5 APK.
/// Unsupported data must be detected before a converted character can be saved.
(Character, CharacterSession) decodeBeta5Character(
  Map<String, Object?> definition,
  Map<String, Object?> session,
) {
  try {
    return _decode(definition, session);
  } on TypeError {
    throw const FormatException('The original Beta 5 export has invalid data.');
  } on ArgumentError {
    throw const FormatException(
      'The original Beta 5 export has invalid values.',
    );
  }
}

(Character, CharacterSession) _decode(
  Map<String, Object?> definition,
  Map<String, Object?> session,
) {
  final classLevels = definition['classLevels'] as List<Object?>;
  final level = definition['level'] as int;
  final className = definition['characterClass'] as String;
  final characterClass = BuiltInClass.named(className);
  if (classLevels.length != 1 ||
      className.trim().isEmpty ||
      level < 1 ||
      level > 20) {
    _needsConversion('multiclass or custom class data');
  }
  final classLevel = classLevels.single as Map<String, Object?>;
  final classId =
      characterClass?.name ??
      className.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
  if (classLevel['level'] != level ||
      classLevel['classId'] != classId ||
      classLevel['className'] != (characterClass?.label ?? className) ||
      classLevel['hitDieSize'] != characterClass?.hitDie) {
    _needsConversion('a class or Hit Die allocation');
  }
  final hunter =
      characterClass == BuiltInClass.ranger &&
      level == 5 &&
      classLevel['subclass'] == 'Hunter';
  final druid =
      characterClass == BuiltInClass.druid &&
      level == 8 &&
      classLevel['subclass'] == 'Circle of the Land';
  final structured = hunter || druid;
  if (!structured) {
    _requireNeutral(classLevel, 'class choices', {
      'classId',
      'className',
      'level',
      'hitDieSize',
    });
  }
  final identity = definition['identity'] as Map<String, Object?>;
  final structuredFields = hunter
      ? _rangerChoices(definition, classLevel, identity)
      : druid
      ? _druidChoices(definition, classLevel, identity, session)
      : const <String, Object?>{};
  if (!structured) {
    _requireNeutral(identity, 'structured identity and origin choices', {
      if (identity['abilityScoreMethod'] == 'manual') 'abilityScoreMethod',
      if (identity['hitPointMethod'] == 'manual') 'hitPointMethod',
      if (identity['speed'] is int) 'speed',
      for (final field in BiographyField.values)
        if (identity[field.name] is String) field.name,
    });
  }
  _requireNeutral(definition, 'structured character features or feats', {
    'id',
    'name',
    'characterClass',
    'level',
    'classLevels',
    'currentHp',
    'maxHp',
    'armourClass',
    'initiativeModifier',
    'status',
    'abilityScores',
    'proficiencyBonus',
    'skillProficiencies',
    'weapons',
    'spells',
    'initiallyPinnedActionKeys',
    'savingThrowProficiencies',
    'resources',
    'initialInventory',
    'journalEntries',
    'identity',
    if (structured) ...{
      'features',
      'feats',
      'ruleset',
      'automation',
      'hitDieSize',
      'spellcastingAbility',
      'unequippedArmourClass',
    },
  });

  _requireNeutral(session, 'active combat or companion data', {
    'characterState',
    'inventory',
    'archivedInventory',
    'timeline',
    'purse',
    if (druid) ...{
      'controlledCreatures',
      'activeWildShapeId',
      'knownWildShapeFormIds',
    },
  });
  final purse = session['purse'] as Map<String, Object?>? ?? const {};
  _requireNeutral(purse, 'an unknown coin denomination', {
    for (final coin in CoinDenomination.values) coin.name,
  });
  final coins = [
    for (final coin in CoinDenomination.values)
      if (purse.containsKey(coin.name))
        for (final amount in [purse[coin.name] as int])
          if (amount != 0) coin.item(amount).toJson(),
  ];
  final state = session['characterState'] as Map<String, Object?>;
  _requireNeutral(state, 'active turn effects or unsupported live state', {
    'currentHp',
    'maxHp',
    'temporaryHp',
    'armourClass',
    'initiativeModifier',
    'deathSaveSuccesses',
    'deathSaveFailures',
    'activeConditions',
    'pinnedActionKeys',
    'resourceValues',
    'exhaustionLevel',
    'hitDiceRemaining',
    'hitDiceRemainingBySize',
    if (state['combatTurnNumber'] == 1) 'combatTurnNumber',
  });
  if (state['exhaustionLevel'] case final int exhaustion
      when exhaustion < 0 || exhaustion > 6) {
    throw const FormatException(
      'The original Beta 5 export has invalid exhaustion.',
    );
  }
  final available = state['hitDiceRemaining'] as int;
  final bySize = state['hitDiceRemainingBySize'] as Map<String, Object?>;
  final hitDieKey = characterClass?.hitDie.toString();
  if ((hitDieKey == null && (available != 0 || bySize.isNotEmpty)) ||
      available < 0 ||
      available > level ||
      (bySize.isNotEmpty &&
          (bySize.length != 1 || bySize[hitDieKey] != available))) {
    _needsConversion('an inconsistent Hit Dice balance');
  }

  final resourceIds = <String, String>{};
  final resourceMaximums = <String, int>{};
  final resources = _records(definition['resources']).map((resource) {
    _requireNeutral(resource, 'a special resource recovery rule', {
      'id',
      'name',
      'maximum',
      'initialValue',
      'rechargePeriod',
      'spellSlotLevel',
      if (resource['useKind'] == 'counter') 'useKind',
      if (druid &&
          resource['id'] == _oldWildShape &&
          resource['shortRestRecovery'] == 1)
        'shortRestRecovery',
    });
    final oldId = resource['id'] as String;
    final slotId = RegExp(r'^level_([1-9])_slots$').firstMatch(oldId);
    final tier =
        resource['spellSlotLevel'] as int? ??
        (slotId == null ? null : int.parse(slotId.group(1)!));
    if (tier != null &&
        (tier < 1 ||
            tier > 9 ||
            characterClass == null ||
            characterClass == BuiltInClass.warlock)) {
      _needsConversion('a spell slot or Pact Magic pool');
    }
    final newId = tier != null
        ? spellSlotId(tier)
        : hunter
        ? switch (oldId) {
            'dnd-2024-class-ranger-favored-enemy' => favoredEnemyResourceId,
            'dnd-2024-species-adrenaline-rush' =>
              '${originGrantPrefix}adrenaline',
            'dnd-2024-species-relentless-endurance' =>
              '${originGrantPrefix}endurance',
            _ => oldId,
          }
        : druid
        ? switch (oldId) {
            _oldWildShape => wildShapeResourceId,
            'dnd-2024-species-stonecunning' =>
              '${originGrantPrefix}stonecunning',
            _ => oldId,
          }
        : oldId;
    final maximum = resource['maximum'] as int;
    final initial = resource['initialValue'] as int;
    if (oldId.trim().isEmpty ||
        resourceIds.containsKey(oldId) ||
        resourceMaximums.containsKey(newId) ||
        maximum < 0 ||
        initial < 0 ||
        initial > maximum) {
      throw const FormatException(
        'The original Beta 5 export has invalid resources.',
      );
    }
    resourceIds[oldId] = newId;
    resourceMaximums[newId] = maximum;
    return {...resource, 'id': newId};
  }).toList();
  final values = <String, int>{};
  for (final entry
      in (state['resourceValues'] as Map<String, Object?>).entries) {
    final id = resourceIds[entry.key];
    final remaining = entry.value as int;
    if (id == null || remaining < 0 || remaining > resourceMaximums[id]!) {
      throw const FormatException(
        'The original Beta 5 export has an invalid remaining resource count.',
      );
    }
    values[id] = remaining;
  }
  if (druid && values[_oldWildResurgence] == 0) {
    _needsConversion('an already used Wild Resurgence slot');
  }
  final inventory = _inventory;
  final mastered = hunter
      ? {
          for (final entry
              in (classLevel['choices'] as Map<String, Object?>).entries)
            if (entry.key.startsWith('weapon-mastery-')) entry.value,
        }
      : const <Object?>{};
  final character = Character.fromJson(
    {
      ...definition,
      ...structuredFields,
      if (identity['hitPointMethod'] == 'manual') 'hitPointMethod': 'manual',
      if (druid)
        'initiallyPinnedActionKeys': _druidPins(
          definition['initiallyPinnedActionKeys'],
        ),
      'characterClass': characterClass?.label ?? className,
      if (hitDieKey == null) 'tracksHitDice': false,
      if (identity['speed'] is int) 'walkingSpeedOverride': identity['speed'],
      'biography': CharacterBiography.fromJson(identity).toJson(),
      'weapons': _records(definition['weapons'])
          .map(
            (weapon) => structured
                ? _structuredWeapon(weapon, definition, mastered)
                : _weapon(weapon),
          )
          .toList(),
      'spells': _records(definition['spells'])
          .map(
            druid
                ? _druidSpell
                : hunter
                ? _rangerSpell
                : _spell,
          )
          .toList(),
      'resources': resources
          .where((r) => !druid || !_druidCounters.contains(r['id']))
          .toList(),
      'initialInventory': _records(
        definition['initialInventory'],
      ).map(inventory).toList(),
    }..remove('classLevels'),
  );
  return (
    hunter
        ? withRangerSpellGrants(character)
        : druid
        ? withOriginGrants(character)
        : character,
    CharacterSession.fromJson({
      ...session,
      if (druid) ..._druidForm(session),
      'characterState': {
        ...state,
        if (druid) 'pinnedActionKeys': _druidPins(state['pinnedActionKeys']),
        if (druid && session['activeWildShapeId'] != null)
          'wildShapeForm': _activeDruidForm(session)['name'],
        if (druid && values[_oldNaturalRecovery] == 0)
          'naturalRecoveryCastUsed': true,
        'resourceValues': values
          ..removeWhere((id, _) => druid && _druidCounters.contains(id)),
        'hitDiceSpentBySize': {?hitDieKey: level - available},
      },
      'inventory': [..._records(session['inventory']).map(inventory), ...coins],
      'archivedInventory': _records(
        session['archivedInventory'],
      ).map(inventory).toList(),
    }),
  );
}

Map<String, Object?> _rangerChoices(
  Map<String, Object?> definition,
  Map<String, Object?> allocation,
  Map<String, Object?> identity,
) {
  final choices = allocation['choices'] as Map<String, Object?>;
  _requireNeutral(allocation, 'Hunter class data', {
    'classId',
    'className',
    'level',
    'hitDieSize',
    'subclass',
    'choices',
    'skillIds',
  });
  _requireNeutral(choices, 'Hunter class choices', {
    'starting-druidic-focus',
    'weapon-mastery-1',
    'weapon-mastery-2',
    'fighting-style',
    'deft-explorer-expertise',
    'deft-explorer-language-1',
    'deft-explorer-language-2',
    'hunters-prey',
  });
  if (identity['ancestry'] != 'Orc' ||
      identity['background'] != 'Criminal' ||
      identity['subclass'] != 'Hunter' ||
      identity['creatureType'] != 'Humanoid' ||
      identity['size'] != 'Medium' ||
      definition['spellcastingAbility'] != 'wisdom' ||
      definition['hitDieSize'] != 10 ||
      !const {'Archery', null}.contains(choices['fighting-style'])) {
    _needsConversion('an unsupported Hunter origin or Fighting Style');
  }
  _requireNeutral(identity, 'additional origin choices', {
    'ancestry',
    'background',
    'subclass',
    'classSkillIds',
    'classChoices',
    'abilityScoreMethod',
    'hitPointMethod',
    'backgroundAbilityBonuses',
    'creatureType',
    'size',
    'speed',
    'languages',
    'senses',
    'toolProficiencies',
    'weaponTraining',
    'armourTraining',
    for (final field in BiographyField.values) field.name,
  });
  final identityChoices = identity['classChoices'] as Map<String, Object?>;
  if (identityChoices.length != choices.length ||
      choices.entries.any(
        (entry) =>
            entry.value is! String || identityChoices[entry.key] != entry.value,
      )) {
    _needsConversion('inconsistent Hunter class choices');
  }
  final skills = (allocation['skillIds'] as List<Object?>).cast<String>();
  final originSkills = (identity['classSkillIds'] as List<Object?>)
      .cast<String>();
  final proficiencies =
      definition['skillProficiencies'] as Map<String, Object?>;
  if (skills.length != originSkills.length ||
      !skills.toSet().containsAll(originSkills) ||
      skills.any(
        (skill) =>
            !const {'proficient', 'expertise'}.contains(proficiencies[skill]),
      )) {
    _needsConversion('inconsistent Hunter skill training');
  }
  final bonuses = (identity['backgroundAbilityBonuses'] as Map<String, Object?>)
      .cast<String, int>();
  final languages = (identity['languages'] as List<Object?>).cast<String>();
  final trainingLanguages = [
    for (final option in [
      'deft-explorer-language-1',
      'deft-explorer-language-2',
    ])
      if (choices[option] case final String language) language,
  ];
  if (!languages.contains('Common') ||
      !languages.toSet().containsAll(trainingLanguages) ||
      !const {
        'Colossus Slayer',
        'Horde Breaker',
      }.contains(choices['hunters-prey'])) {
    _needsConversion('inconsistent Hunter languages or prey choice');
  }
  final rules = definition['ruleset'] as Map<String, Object?>;
  final automation = definition['automation'] as Map<String, Object?>;
  if (rules['rulesetId'] != 'dnd-2024-srd-5.2.1' ||
      rules['packId'] != 'whetstone-dnd-2024-srd' ||
      automation['moduleId'] != 'whetstone.dnd-2024-srd-5.2.1') {
    _needsConversion('an unknown Hunter ruleset');
  }

  final features = [
    for (final feature in _records(definition['features']))
      _legacyFeature(feature),
    for (final feat in _records(definition['feats'])) _legacyFeat(feat),
    {
      'id': 'beta5:class-choices',
      'name': 'Beta 5 class choices',
      'summary': choices.values.join(' · '),
    },
  ];
  return {
    'subclasses': {'Ranger': 'Hunter'},
    'rangerArchery': choices['fighting-style'] == 'Archery',
    'hunterPrey': choices['hunters-prey'] == 'Colossus Slayer'
        ? 'colossusSlayer'
        : 'hordeBreaker',
    'additionalLanguages': trainingLanguages,
    'origin': {
      'speciesId': 'orc',
      'backgroundId': 'criminal',
      'abilityBonuses': bonuses,
      'choices': <String, String>{},
      'languages': languages
          .where(
            (language) =>
                language != 'Common' && !trainingLanguages.contains(language),
          )
          .toList(),
      'equipmentClass': 'Ranger',
      'classEquipment': 'A',
      'backgroundEquipment': 'A',
      'recordedOnly': true,
    },
    'features': features,
  };
}

Map<String, Object?> _legacyFeature(Map<String, Object?> feature) {
  _requireNeutral(feature, 'extended feature effects', {
    'id',
    'name',
    'summary',
    'rollModifier',
  });
  return feature;
}

Map<String, Object?> _legacyFeat(Map<String, Object?> feat) {
  final id = feat['definitionId'];
  if (!const {
    'dnd-2024-feat-ability-score-improvement',
    'dnd-2024-feat-alert',
    'dnd-2024-feat-archery',
  }.contains(id)) {
    _needsConversion('an unsupported recorded feat');
  }
  final choices = (feat['choices'] as Map<String, Object?>).values
      .cast<String>();
  return {
    'id': feat['id'],
    'name': feat['name'],
    'summary': [feat['summary'], ...choices].join(' · '),
  };
}

Map<String, Object?> _structuredWeapon(
  Map<String, Object?> weapon,
  Map<String, Object?> definition,
  Set<Object?> mastered,
) {
  final ability = weapon['attackAbility'];
  if (!const {'strength', 'dexterity'}.contains(ability)) {
    _needsConversion('an unsupported weapon attack ability');
  }
  _requireNeutral(weapon, 'extended weapon effects', {
    'id',
    'name',
    'attackModifier',
    'damage',
    'damageFormula',
    'damageType',
    'range',
    'attackAbility',
    'finesse',
    'addProficiencyBonus',
    'addAbilityToDamage',
    'damageDice',
    'attackBonus',
    'damageBonus',
    'masteryProperty',
    'category',
    'properties',
    'normalRange',
    'longRange',
    'ammunitionType',
    'versatileDamageDice',
  });
  final scores = definition['abilityScores'] as Map<String, Object?>;
  int modifier(Object? key) =>
      ((scores[key] as int) - 10) ~/ 2 -
      ((scores[key] as int) < 10 && (scores[key] as int).isOdd ? 1 : 0);
  final strength = modifier('strength');
  final dexterity = modifier('dexterity');
  final usesDexterity =
      ability == 'dexterity' ||
      weapon['finesse'] == true && dexterity > strength;
  final bonus = usesDexterity ? dexterity : strength;
  final damageBonus =
      (weapon['damageBonus'] as int? ?? 0) +
      (weapon['addAbilityToDamage'] == true ? bonus : 0);
  String damage(String dice) =>
      dice +
      (damageBonus == 0
          ? ''
          : damageBonus > 0
          ? '+$damageBonus'
          : '$damageBonus');
  return {
    ...weapon,
    'attackModifier':
        bonus +
        (weapon['attackBonus'] as int? ?? 0) +
        (weapon['addProficiencyBonus'] == true
            ? definition['proficiencyBonus'] as int
            : 0),
    'damageFormula': damage(weapon['damageDice'] as String),
    if (weapon['versatileDamageDice'] case final String versatile)
      'versatileDamageFormula': damage(versatile),
    'usesStrength': !usesDexterity,
    'ammunitionName': weapon['ammunitionType'],
    if (mastered.contains(weapon['name'])) 'mastery': weapon['masteryProperty'],
  };
}

Map<String, Object?> _rangerSpell(Map<String, Object?> spell) =>
    _structuredSpell(spell, 'ranger');

Map<String, Object?> _structuredSpell(
  Map<String, Object?> spell,
  String classId,
) {
  _requireNeutral(spell, 'extended spell effects', {
    'id',
    'name',
    'level',
    'prepared',
    'summary',
    'classIds',
    if (spell['castingClassId'] == classId) 'castingClassId',
    if (spell['castingAbility'] == 'wisdom') 'castingAbility',
    'rollModifier',
    'damageFormula',
    'damageType',
    'rollEffectOnCast',
    'repeatableEffect',
    'castingTime',
    'range',
    'duration',
    'components',
    'concentration',
    'ritual',
    'savingThrowAbility',
    'halfDamageOnSuccessfulSave',
    'additionalDicePerSlotLevel',
    if (spell['material'] is String) 'material',
    'school',
    'description',
    'higherLevelDescription',
    'cantripUpgradeDescription',
    if (spell['baseProjectiles'] == 1) 'baseProjectiles',
    if (spell['requiresAttackRoll'] == true && classId == 'druid')
      'requiresAttackRoll',
    if (classId == 'druid' && spell['additionalDicePerCantripTier'] == 1)
      'additionalDicePerCantripTier',
    if ((spell['name'], spell['healingFormula']) == ('Cure Wounds', '2d8') ||
        (spell['name'], spell['healingFormula']) ==
            ('Healing Word', '2d4')) ...{
      'healingFormula',
      'addSpellcastingModifierToEffect',
    },
  });
  final components = (spell['components'] as List<Object?>? ?? const [])
      .cast<String>();
  return {
    ...spell,
    'castingAbility': 'wisdom',
    if (spell['savingThrowAbility'] case final String ability)
      'savingThrowAbility': ability.toLowerCase(),
    if (classId == 'druid' && spell['requiresAttackRoll'] == true)
      'deriveAttackModifier': true,
    if (classId == 'druid' && spell['additionalDicePerCantripTier'] == 1)
      'scaleCantripDamage': true,
    'summary': [
      spell['summary'],
      if (spell['material'] case final String component) 'Material: $component',
      if (spell['description'] case final String description) description,
      if (spell['higherLevelDescription'] case final String higher) higher,
      if (spell['cantripUpgradeDescription'] case final String upgrade) upgrade,
    ].join('\n\n'),
    'components': components.isEmpty ? null : components.join(', '),
    'halfDamageOnSave': spell['halfDamageOnSuccessfulSave'],
  };
}

Iterable<Map<String, Object?>> _records(Object? source) =>
    (source as List<Object?>).cast<Map<String, Object?>>();

Map<String, Object?> _weapon(Map<String, Object?> weapon) {
  _requireNeutral(weapon, 'calculated weapon modifiers', {
    'id',
    'name',
    'attackModifier',
    'damage',
    'damageFormula',
    'damageType',
    'range',
    'versatileDamageFormula',
    'category',
    'properties',
    'normalRange',
    'longRange',
    'ammunitionName',
    if (const {'strength', 'dexterity'}.contains(weapon['attackAbility']))
      'attackAbility',
  });
  if (weapon['category'] != null &&
      !WeaponCategory.values.asNameMap().containsKey(weapon['category'])) {
    _needsConversion('a weapon classification');
  }
  return {...weapon, 'usesStrength': weapon['attackAbility'] == 'strength'};
}

Map<String, Object?> _spell(Map<String, Object?> spell) {
  _requireNeutral(spell, 'extended spell descriptions or effects', {
    'id',
    'name',
    'level',
    'prepared',
    'summary',
    'castingAbility',
    'rollModifier',
    'damageFormula',
    'damageType',
    'rollEffectOnCast',
    'repeatableEffect',
    'castingTime',
    'range',
    'duration',
    'components',
    'concentration',
    'ritual',
    'savingThrowAbility',
    'halfDamageOnSuccessfulSave',
    'additionalDicePerSlotLevel',
    if (spell['baseProjectiles'] == 1) 'baseProjectiles',
    if (spell['requiresAttackRoll'] == true && spell['rollModifier'] is int)
      'requiresAttackRoll',
  });
  final components = (spell['components'] as List<Object?>? ?? const [])
      .cast<String>();
  return {
    ...spell,
    'components': components.isEmpty ? null : components.join(', '),
    'halfDamageOnSave': spell['halfDamageOnSuccessfulSave'],
  };
}

Map<String, Object?> _inventory(Map<String, Object?> item) {
  if ((item['armourDetails'] != null &&
          item['armourDetails'] is! Map<String, Object?>) ||
      (item['magicItemDetails'] != null &&
          item['magicItemDetails'] is! Map<String, Object?>)) {
    _needsConversion('invalid equipment details');
  }
  if (item['armourDetails'] case final Map<String, Object?> details) {
    _requireNeutral(details, 'extra armour effects', {
      'slot',
      'category',
      'baseArmourClass',
      'armourClassBonus',
      'dexterityModifierCap',
      'strengthRequirement',
      'stealthDisadvantage',
    });
    final category = details['category'];
    if (!const {'light', 'medium', 'heavy', 'shield'}.contains(category) ||
        details['slot'] != (category == 'shield' ? 'shield' : 'body')) {
      _needsConversion('unsupported armour');
    }
  }
  if (item['magicItemDetails'] case final Map<String, Object?> details) {
    _requireNeutral(details, 'extra magic item effects', {
      'rarity',
      'requiresAttunement',
      'attuned',
      'maximumCharges',
      'currentCharges',
      'rechargeTrigger',
      'rechargeAmount',
      'rechargeFormula',
      'useActionCost',
      'useReminder',
      'healingFormula',
      'armourClassBonus',
      'attackBonus',
      'damageBonus',
      'savingThrowBonus',
      'spellAttackBonus',
      'spellSaveDcBonus',
      'temporaryHitPoints',
    });
    final maximum = details['maximumCharges'] as int? ?? 0;
    final current = details['currentCharges'] as int? ?? maximum;
    if (maximum < 0 || maximum > 999999 || current < 0 || current > maximum) {
      _needsConversion('invalid magic item charges');
    }
  }
  _requireNeutral(item, 'unsupported inventory data', {
    'id',
    'name',
    'quantity',
    'weightPerItem',
    'category',
    'equipped',
    'linkedWeaponId',
    'description',
    'cost',
    'armourDetails',
    'magicItemDetails',
  });
  return item;
}

void _requireNeutral(
  Map<String, Object?> source,
  String portion,
  Set<String> converted,
) {
  for (final entry in source.entries) {
    if (converted.contains(entry.key)) continue;
    final value = entry.value;
    if (value == null ||
        value == false ||
        value == 0 ||
        value == '' ||
        (value is List && value.isEmpty) ||
        (value is Map && value.isEmpty)) {
      continue;
    }
    _needsConversion(portion);
  }
}

Never _needsConversion(String portion) => throw UnsupportedBeta5CharacterData(
  'This Beta 5 character needs conversion for $portion. Keep the original export.',
);
