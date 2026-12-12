part of 'beta5_manual_character.dart';

const _oldWildShape = 'dnd-2024-class-druid-wild-shape';
const _oldNaturalRecovery = 'dnd-2024-class-druid-natural-recovery-spell';
const _oldWildResurgence = 'dnd-2024-class-druid-wild-resurgence-slot';
const _druidCounters = {_oldNaturalRecovery, _oldWildResurgence};
const _druidOriginSpellIds = {
  'dnd-2024-origin-background-dnd-guidance': 'Guidance',
  'dnd-2024-origin-background-dnd-light': 'Light',
  'dnd-2024-origin-background-dnd-cure-wounds': 'Cure Wounds',
};

Map<String, Object?> _druidChoices(
  Map<String, Object?> definition,
  Map<String, Object?> allocation,
  Map<String, Object?> identity,
  Map<String, Object?> session,
) {
  final rules = definition['ruleset'] as Map<String, Object?>;
  final automation = definition['automation'] as Map<String, Object?>;
  final choices = allocation['choices'] as Map<String, Object?>;
  final identityChoices = identity['classChoices'] as Map<String, Object?>;
  final magic = identity['originFeatChoices'] as Map<String, Object?>;
  final backgroundChoices =
      identity['backgroundChoices'] as Map<String, Object?>;
  if (identity['ancestry'] != 'Dwarf' ||
      identity['background'] != 'Acolyte' ||
      identity['subclass'] != 'Circle of the Land' ||
      identity['size'] != 'Medium' ||
      identity['creatureType'] != 'Humanoid' ||
      definition['spellcastingAbility'] != 'wisdom' ||
      definition['hitDieSize'] != 8 ||
      rules['rulesetId'] != 'dnd-2024-srd-5.2.1' ||
      rules['packId'] != 'whetstone-dnd-2024-srd' ||
      automation['moduleId'] != 'whetstone.dnd-2024-srd-5.2.1' ||
      choices['primal-order'] != 'Warden' ||
      identityChoices['primal-order'] != 'Warden' ||
      magic['background.magicAbility'] != 'Wisdom' ||
      magic['background.magicCantrip1'] != 'dnd-guidance' ||
      magic['background.magicCantrip2'] != 'dnd-light' ||
      magic['background.magicSpell'] != 'dnd-cure-wounds') {
    _needsConversion('an unsupported Land Druid build');
  }
  _requireNeutral(allocation, 'Druid class data', {
    'classId',
    'className',
    'level',
    'hitDieSize',
    'subclass',
    'choices',
    'skillIds',
  });
  _requireNeutral(choices, 'additional Druid choices', {'primal-order'});
  _requireNeutral(identityChoices, 'additional Druid identity choices', {
    'primal-order',
  });
  _requireNeutral(magic, 'additional Magic Initiate choices', {
    'background.magicAbility',
    'background.magicCantrip1',
    'background.magicCantrip2',
    'background.magicSpell',
  });
  _requireNeutral(backgroundChoices, 'additional background choices', {
    'equipment',
  });
  _requireNeutral(identity, 'additional Druid origin choices', {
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
    'originFeatChoices',
    'backgroundChoices',
    for (final field in BiographyField.values) field.name,
  });
  final knownIds =
      (session['knownWildShapeFormIds'] as List<Object?>? ?? const [])
          .cast<String>();
  final known = [for (final id in knownIds) _legacyDruidFormName(id)];
  final eligible = eligibleKnownWildShapeForms(known, 8);
  if (known.length != eligible.length) {
    _needsConversion('ineligible Wild Shape choices');
  }

  final legacySpells = _records(definition['spells']).toList();
  final originSpells = legacySpells.where(
    (spell) => spell['castingClassId'] == null,
  );
  if (originSpells.length != _druidOriginSpellIds.length ||
      !originSpells.every(
        (spell) => _druidOriginSpellIds[spell['id']] == spell['name'],
      )) {
    _needsConversion('the Magic Initiate spell grants');
  }
  final features = [
    for (final feature in _records(definition['features']))
      _legacyFeature(feature),
    for (final feat in _records(definition['feats']))
      if (feat['definitionId'] != 'dnd-2024-feat-magic-initiate')
        _legacyFeat(feat),
    {
      'id': 'beta5:class-choices',
      'name': 'Beta 5 Druid choices',
      'summary':
          'Warden · ${backgroundChoices['equipment'] ?? 'Acolyte equipment'}',
    },
  ];
  final languages = (identity['languages'] as List<Object?>).cast<String>();
  return {
    'subclasses': {'Druid': 'Circle of the Land'},
    'primalOrder': 'warden',
    'knownWildShapeForms': known,
    'additionalLanguages': ['Druidic'],
    'origin': {
      'speciesId': 'dwarf',
      'backgroundId': 'acolyte',
      'abilityBonuses': identity['backgroundAbilityBonuses'],
      'choices': {
        'background.ability': 'wisdom',
        'background.spell1': 'Guidance',
        'background.spell2': 'Light',
        'background.spell3': 'Cure Wounds',
      },
      'languages': languages
          .where((name) => name != 'Common' && name != 'Druidic')
          .toList(),
      'equipmentClass': 'Druid',
      'classEquipment': 'A',
      'backgroundEquipment': 'A',
      'recordedOnly': true,
    },
    'features': features,
  };
}

String _legacyDruidFormName(String id) {
  final prefix = const [
    'dnd-2024-familiar-',
    'dnd-2024-wild-shape-',
  ].where(id.startsWith).firstOrNull;
  if (prefix == null) _needsConversion('an unknown Wild Shape form ID');
  final words = id.substring(prefix.length).replaceAll('-', ' ');
  return wildShapeFormNamed(words)?.name ??
      _needsConversion('an unknown Wild Shape form');
}

Map<String, Object?> _activeDruidForm(Map<String, Object?> session) {
  final forms = _records(session['controlledCreatures']).toList();
  if (forms.length != 1 ||
      forms.single['kind'] != 'form' ||
      forms.single['id'] != session['activeWildShapeId']) {
    _needsConversion(
      'additional controlled creatures or an unmatched active form',
    );
  }
  return forms.single;
}

Map<String, Object?> _druidForm(Map<String, Object?> session) {
  if (session['activeWildShapeId'] == null) {
    _requireNeutral(
      session,
      'unlinked controlled creatures',
      session.keys.toSet()..remove('controlledCreatures'),
    );
    return {};
  }
  final form = _activeDruidForm(session);
  final name = form['name'] as String;
  final reference = wildShapeFormNamed(name);
  if (reference == null ||
      !wildShapeFormAvailableAt(reference, 8) ||
      reference.name != name) {
    _needsConversion('unsupported active Wild Shape form');
  }
  _requireNeutral(form, 'unsupported active Wild Shape effects', {
    'id',
    'name',
    'kind',
    'size',
    'creatureType',
    'armourClass',
    'maximumHp',
    'currentHp',
    'speed',
    'flySpeed',
    'swimSpeed',
    'senses',
    'languages',
    'activeConditions',
    'notes',
    'traits',
    'actions',
    'abilityScores',
    'proficiencyBonus',
    'challengeRating',
  });
  final traits = (form['traits'] as List<Object?>).cast<String>();
  final actions = _records(form['actions']);
  return {
    'formHitPoints': {
      'formName': name,
      'maximum': form['maximumHp'],
      'current': form['currentHp'],
    },
    'formCardStats': {
      'formName': name,
      'armourClass': form['armourClass'],
      'walkingSpeed': form['speed'],
      'flyingSpeed': form['flySpeed'],
      'swimmingSpeed': form['swimSpeed'],
    },
    'formConditions': {
      'formName': name,
      'conditions': form['activeConditions'],
    },
    'formProfile': {
      'formName': name,
      'displayName': name,
      'size': form['size'],
      'creatureType': form['creatureType'],
      'senses': form['senses'],
      'languages': form['languages'],
      'notes': [
        if (form['notes'] case final String notes) notes,
        'Imported from Beta 5. Confirm the remaining Wild Shape duration at the table.',
        ...traits,
        for (final action in actions)
          '${action['name']}: ${action['summary']} · ${action['damageFormula'] ?? ''} ${action['damageType'] ?? ''}',
      ].join('\n'),
    },
  };
}

Map<String, Object?> _druidSpell(Map<String, Object?> spell) {
  final converted = _structuredSpell(spell, 'druid');
  if (spell['castingClassId'] != null) return converted;
  final name = _druidOriginSpellIds[spell['id']];
  if (name != spell['name'] || name == null) {
    _needsConversion('an unknown Magic Initiate spell');
  }
  return {...converted, 'id': originSpellId('feat:background', name)};
}

List<String> _druidPins(Object? source) => [
  for (final key in (source as List<Object?>? ?? const []).cast<String>())
    if (key.startsWith('spell:') &&
        _druidOriginSpellIds.containsKey(key.substring(6)))
      'spell:${originSpellId('feat:background', _druidOriginSpellIds[key.substring(6)]!)}'
    else
      key,
];
