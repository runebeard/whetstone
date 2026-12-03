import 'form_card_stats.dart';
import 'form_hit_points.dart';
import 'form_condition_state.dart';
import 'form_profile.dart';

enum SteedCreatureType {
  celestial('Celestial'),
  fey('Fey'),
  fiend('Fiend');

  const SteedCreatureType(this.label);
  final String label;
}

/// Manually recorded Find Steed companion, independent from actual spell casting.
class OtherworldlySteed {
  static const maximumCards = 64;
  final String id;
  final int slotLevel;
  final SteedCreatureType creatureType;
  final FormHitPoints hitPoints;
  final Set<String> conditions;
  final FormProfile? profile;
  final FormCardStats? cardStats;
  OtherworldlySteed({
    required this.id,
    required this.slotLevel,
    required this.creatureType,
    required this.hitPoints,
    this.profile,
    this.cardStats,
    Iterable<String> conditions = const [],
  }) : conditions = Set.unmodifiable(conditions);

  String get name => 'Otherworldly Steed (${creatureType.label})';
  int get referenceHitPoints => 5 + 10 * slotLevel;
  int get armourClass => 10 + slotLevel;
  bool get canFly => slotLevel >= 4;
  String get speed => canFly ? '60 ft., fly 60 ft.' : '60 ft.';
  static const lifeBond =
      'Life Bond. When you regain Hit Points from a level 1+ spell, the steed regains the same amount while within 5 feet.';
  static const languages = 'Telepathy 1 mile (works only with you)';
  static const senses = 'Passive Perception 11';
  String get typeFeature => switch (creatureType) {
    SteedCreatureType.celestial =>
      'Healing Touch (1/Long Rest). One creature within 5 feet regains 2d8 + $slotLevel Hit Points.',
    SteedCreatureType.fey =>
      'Fey Step (1/Long Rest). The steed and rider teleport up to 60 feet to an unoccupied space.',
    SteedCreatureType.fiend =>
      'Fell Glare (1/Long Rest). DC 16 Wisdom save within 60 feet or Frightened until the end of your next turn.',
  };

  factory OtherworldlySteed.create(
    String id,
    int slotLevel,
    SteedCreatureType type,
  ) {
    if (slotLevel < 2 || slotLevel > 9) throw ArgumentError.value(slotLevel);
    final name = 'Otherworldly Steed (${type.label})';
    final hp = 5 + 10 * slotLevel;
    return OtherworldlySteed(
      id: id,
      slotLevel: slotLevel,
      creatureType: type,
      hitPoints: FormHitPoints(formName: name, maximum: hp, current: hp),
    );
  }
  OtherworldlySteed withHp(FormHitPoints hp) => OtherworldlySteed(
    id: id,
    slotLevel: slotLevel,
    creatureType: creatureType,
    hitPoints: hp,
    conditions: conditions,
    profile: profile,
    cardStats: cardStats,
  );
  OtherworldlySteed withConditions(Set<String> value) => OtherworldlySteed(
    id: id,
    slotLevel: slotLevel,
    creatureType: creatureType,
    hitPoints: hitPoints,
    conditions: value,
    profile: profile,
    cardStats: cardStats,
  );
  FormProfile get defaultProfile => FormProfile(
    formName: name,
    displayName: name,
    size: 'Large',
    creatureType: creatureType.label,
    senses: senses,
    languages: languages,
  );
  FormProfile get effectiveProfile => profile ?? defaultProfile;
  String get displayName => profile?.displayName ?? name;
  OtherworldlySteed withProfile(FormProfile? value) => OtherworldlySteed(
    id: id,
    slotLevel: slotLevel,
    creatureType: creatureType,
    hitPoints: hitPoints,
    conditions: conditions,
    profile: value,
    cardStats: cardStats,
  );
  FormCardStats get defaultCardStats => FormCardStats.fromMovement(
    formName: name,
    armourClass: armourClass,
    speed: speed,
  );
  FormCardStats get effectiveCardStats =>
      cardStats?.withReferenceMovement(defaultCardStats) ?? defaultCardStats;
  OtherworldlySteed withCardStats(FormCardStats? value) => OtherworldlySteed(
    id: id,
    slotLevel: slotLevel,
    creatureType: creatureType,
    hitPoints: hitPoints,
    conditions: conditions,
    profile: profile,
    cardStats: value,
  );
  Map<String, Object> toJson() => {
    'id': id,
    'slotLevel': slotLevel,
    'creatureType': creatureType.name,
    'hitPoints': hitPoints.toJson(),
    'conditions': conditions.toList()..sort(),
    if (profile != null) 'profile': profile!.toJson(),
    if (cardStats != null) 'cardStats': cardStats!.toJson(),
  };

  factory OtherworldlySteed.fromJson(Object? raw) {
    if (raw is! Map<String, Object?> ||
        raw['id'] is! String ||
        FormProfile.fieldError('formName', raw['id'] as String) != null ||
        raw['slotLevel'] is! int ||
        (raw['slotLevel'] as int) < 2 ||
        (raw['slotLevel'] as int) > 9) {
      throw const FormatException('Invalid saved Otherworldly Steed.');
    }
    final type = SteedCreatureType.values
        .where((t) => t.name == raw['creatureType'])
        .firstOrNull;
    if (type == null) {
      throw const FormatException('Invalid Steed creature type.');
    }
    final name = 'Otherworldly Steed (${type.label})';
    final hp = FormHitPoints.fromJson(raw['hitPoints']);
    if (hp.formName != name) {
      throw const FormatException('Steed HP belongs to a different creature.');
    }
    final conditions = FormConditionState.fromJson({
      'formName': name,
      'conditions': raw['conditions'],
    });
    final profile = raw['profile'] == null
        ? null
        : FormProfile.fromJson(raw['profile']);
    if (profile != null && profile.formName != name) {
      throw const FormatException(
        'Companion description belongs to a different creature.',
      );
    }
    final cardStats = raw['cardStats'] == null
        ? null
        : FormCardStats.fromJson(raw['cardStats']);
    if (cardStats != null && cardStats.formName != name) {
      throw const FormatException(
        'Companion card values belong to a different creature.',
      );
    }
    return OtherworldlySteed(
      id: raw['id'] as String,
      slotLevel: raw['slotLevel'] as int,
      creatureType: type,
      hitPoints: hp,
      conditions: conditions.conditions,
      profile: profile,
      cardStats: cardStats,
    );
  }
  static List<OtherworldlySteed> decodeList(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List || raw.length > maximumCards) {
      throw const FormatException('Invalid Steed list.');
    }
    final result = raw.map(OtherworldlySteed.fromJson).toList();
    if (result.map((s) => s.id).toSet().length != result.length) {
      throw const FormatException('Duplicate Steed identifiers.');
    }
    return List.unmodifiable(result);
  }
}
