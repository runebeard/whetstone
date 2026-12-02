import '../content/wild_shape_forms.dart';
import 'form_hit_points.dart';
import 'form_condition_state.dart';
import 'form_profile.dart';

/// Names and reference profiles corroborated by the original SRD familiar picker.
const srdFamiliarForms = [
  'Bat',
  'Cat',
  'Frog',
  'Hawk',
  'Lizard',
  'Octopus',
  'Owl',
  'Rat',
  'Raven',
  'Spider',
  'Weasel',
];

/// A manual familiar card, independent from character and Wild Shape state.
class SrdFamiliar {
  static const maximumCards = 64;
  final String id;
  final String formName;
  final FormHitPoints hitPoints;
  final Set<String> conditions;
  SrdFamiliar({
    required this.id,
    required this.formName,
    required this.hitPoints,
    Iterable<String> conditions = const [],
  }) : conditions = Set.unmodifiable(conditions);

  factory SrdFamiliar.create(String id, String name) {
    if (!srdFamiliarForms.contains(name)) throw ArgumentError.value(name);
    final hp = wildShapeFormNamed(name)!.reference!.hitPoints;
    return SrdFamiliar(
      id: id,
      formName: name,
      hitPoints: FormHitPoints(formName: name, maximum: hp, current: hp),
    );
  }
  WildShapeForm get reference => wildShapeFormNamed(formName)!;
  SrdFamiliar withHp(FormHitPoints value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: value,
    conditions: conditions,
  );
  SrdFamiliar withConditions(Set<String> value) => SrdFamiliar(
    id: id,
    formName: formName,
    hitPoints: hitPoints,
    conditions: value,
  );
  Map<String, Object> toJson() => {
    'id': id,
    'formName': formName,
    'hitPoints': hitPoints.toJson(),
    'conditions': conditions.toList()..sort(),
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
    return SrdFamiliar(
      id: raw['id'] as String,
      formName: name,
      hitPoints: hp,
      conditions: conditions.conditions,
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
