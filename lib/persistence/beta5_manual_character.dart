import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/character_biography.dart';
import '../models/character_session.dart';
import '../models/currency_purse.dart';
import '../models/spell_slots.dart';
import '../models/weapon.dart';

class UnsupportedBeta5CharacterData extends FormatException {
  const UnsupportedBeta5CharacterData(super.message);
}

/// Converts the manual, single-class export shape captured from the Beta 5 APK.
/// Unsupported data must be detected before a converted character can be saved.
(Character, CharacterSession) decodeBeta5ManualCharacter(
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
  final characterClass = BuiltInClass.named(
    definition['characterClass'] as String,
  );
  if (classLevels.length != 1 ||
      characterClass == null ||
      level < 1 ||
      level > 20) {
    _needsConversion('multiclass or custom class data');
  }
  final classLevel = classLevels.single as Map<String, Object?>;
  if (classLevel['level'] != level ||
      classLevel['classId'] != characterClass.name ||
      classLevel['className'] != characterClass.label ||
      classLevel['hitDieSize'] != characterClass.hitDie) {
    _needsConversion('a class or Hit Die allocation');
  }
  _requireNeutral(classLevel, 'class choices', {
    'classId',
    'className',
    'level',
    'hitDieSize',
  });
  final identity = definition['identity'] as Map<String, Object?>;
  _requireNeutral(identity, 'structured identity and origin choices', {
    if (identity['abilityScoreMethod'] == 'manual') 'abilityScoreMethod',
    if (identity['hitPointMethod'] == 'manual') 'hitPointMethod',
    if (identity['speed'] is int) 'speed',
    for (final field in BiographyField.values)
      if (identity[field.name] is String) field.name,
  });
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
  });

  _requireNeutral(session, 'active combat or companion data', {
    'characterState',
    'inventory',
    'archivedInventory',
    'timeline',
    'purse',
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
  final hitDieKey = characterClass.hitDie.toString();
  if (available < 0 ||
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
    });
    final oldId = resource['id'] as String;
    final slotId = RegExp(r'^level_([1-9])_slots$').firstMatch(oldId);
    final tier =
        resource['spellSlotLevel'] as int? ??
        (slotId == null ? null : int.parse(slotId.group(1)!));
    if (tier != null &&
        (tier < 1 || tier > 9 || characterClass == BuiltInClass.warlock)) {
      _needsConversion('a spell slot or Pact Magic pool');
    }
    final newId = tier == null ? oldId : spellSlotId(tier);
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
  return (
    Character.fromJson(
      {
        ...definition,
        'characterClass': characterClass.label,
        if (identity['speed'] is int) 'walkingSpeedOverride': identity['speed'],
        'biography': CharacterBiography.fromJson(identity).toJson(),
        'weapons': _records(definition['weapons']).map(_weapon).toList(),
        'spells': _records(definition['spells']).map(_spell).toList(),
        'resources': resources,
        'initialInventory': _records(
          definition['initialInventory'],
        ).map(_inventory).toList(),
      }..remove('classLevels'),
    ),
    CharacterSession.fromJson({
      ...session,
      'characterState': {
        ...state,
        'resourceValues': values,
        'hitDiceSpentBySize': {hitDieKey: level - available},
      },
      'inventory': [
        ..._records(session['inventory']).map(_inventory),
        ...coins,
      ],
      'archivedInventory': _records(
        session['archivedInventory'],
      ).map(_inventory).toList(),
    }),
  );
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
