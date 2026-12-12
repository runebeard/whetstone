import 'form_card_stats.dart';
import '../content/srd_familiar_forms.dart';
export '../content/srd_familiar_forms.dart';
import 'form_hit_points.dart';
import 'form_condition_state.dart';
import 'form_profile.dart';

enum PactFamiliarMovement {
  flying('Fly'),
  swimming('Swim');

  const PactFamiliarMovement(this.label);
  final String label;
}

/// A familiar card, independent from the owner’s HP and Wild Shape state.
class SrdFamiliar {
  static const maximumCards = 64;
  static const pactId = 'pact-of-the-chain';
  final String id;
  final String formName;
  final FormHitPoints hitPoints;
  final Set<String> conditions;
  final FormProfile? profile;
  final FormCardStats? cardStats;
  final PactFamiliarMovement? pactMovement;
  SrdFamiliar({
    required this.id,
    required this.formName,
    required this.hitPoints,
    this.profile,
    this.cardStats,
    this.pactMovement,
    Iterable<String> conditions = const [],
  }) : conditions = Set.unmodifiable(conditions);

  factory SrdFamiliar.create(String id, String name) {
    if (!srdFamiliarForms.contains(name)) throw ArgumentError.value(name);
    final hp = srdFamiliarReference(name)!.hitPoints;
    return SrdFamiliar(
      id: id,
      formName: name,
      hitPoints: FormHitPoints(formName: name, maximum: hp, current: hp),
    );
  }
  FamiliarReference get reference => srdFamiliarReference(formName)!;
  SrdFamiliar withHp(FormHitPoints value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: value,
    conditions: conditions,
    profile: profile,
    cardStats: cardStats,
    pactMovement: pactMovement,
  );
  SrdFamiliar withConditions(Set<String> value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: hitPoints,
    conditions: value,
    profile: profile,
    cardStats: cardStats,
    pactMovement: pactMovement,
  );
  FormProfile get defaultProfile => FormProfile(
    formName: formName,
    displayName: formName,
    size: reference.size,
    creatureType: reference.creatureType,
    senses: reference.senses,
    languages: reference.languages,
  );
  FormProfile get effectiveProfile => profile ?? defaultProfile;
  String get displayName => profile?.displayName ?? formName;
  SrdFamiliar withProfile(FormProfile? value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: hitPoints,
    conditions: conditions,
    profile: value,
    cardStats: cardStats,
    pactMovement: pactMovement,
  );
  FormCardStats get defaultCardStats => FormCardStats.fromMovement(
    formName: formName,
    armourClass: reference.armourClass,
    speed: reference.speed,
  );
  FormCardStats get effectiveCardStats =>
      cardStats?.withReferenceMovement(defaultCardStats) ?? defaultCardStats;
  SrdFamiliar withCardStats(FormCardStats? value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: hitPoints,
    conditions: conditions,
    profile: profile,
    cardStats: value,
    pactMovement: pactMovement,
  );
  SrdFamiliar withPactMovement(PactFamiliarMovement? value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: hitPoints,
    conditions: conditions,
    profile: profile,
    cardStats: cardStats,
    pactMovement: value,
  );
  Map<String, Object> toJson() => {
    'id': id,
    'formName': formName,
    'hitPoints': hitPoints.toJson(),
    'conditions': conditions.toList()..sort(),
    if (profile != null) 'profile': profile!.toJson(),
    if (cardStats != null) 'cardStats': cardStats!.toJson(),
    if (id == pactId && pactMovement != null)
      'pactMovement': pactMovement!.name,
  };
  factory SrdFamiliar.fromJson(Object? raw) {
    if (raw is! Map<String, Object?> ||
        raw['id'] is! String ||
        FormProfile.fieldError('formName', raw['id'] as String) != null ||
        !srdFamiliarForms.contains(raw['formName'])) {
      throw const FormatException('Invalid saved familiar.');
    }
    final name = raw['formName'] as String;
    final hp = FormHitPoints.fromJson(raw['hitPoints']);
    final conditions = FormConditionState.fromJson({
      'formName': name,
      'conditions': raw['conditions'],
    });
    if (hp.formName != name) {
      throw const FormatException('Familiar HP belongs to a different form.');
    }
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
    return SrdFamiliar(
      id: raw['id'] as String,
      formName: name,
      hitPoints: hp,
      conditions: conditions.conditions,
      profile: profile,
      cardStats: cardStats,
      pactMovement: raw['id'] == pactId
          ? PactFamiliarMovement.values
                .where((movement) => movement.name == raw['pactMovement'])
                .firstOrNull
          : null,
    );
  }
  static List<SrdFamiliar> decodeList(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List || raw.length > maximumCards) {
      throw const FormatException('Invalid familiar list.');
    }
    final result = raw.map(SrdFamiliar.fromJson).toList();
    if (result.map((f) => f.id).toSet().length != result.length) {
      throw const FormatException('Duplicate familiar identifiers.');
    }
    return List.unmodifiable(result);
  }
}
