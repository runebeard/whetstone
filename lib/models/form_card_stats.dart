import 'form_profile.dart';

/// Manual card values, separate from the owner and canonical Beast statistics.
class FormCardStats {
  final String formName;
  final int armourClass;
  final int walkingSpeed;
  const FormCardStats({
    required this.formName,
    required this.armourClass,
    required this.walkingSpeed,
  });
  static const limit = 10000;
  Map<String, Object> toJson() => {
    'formName': formName,
    'armourClass': armourClass,
    'walkingSpeed': walkingSpeed,
  };
  bool sameValues(FormCardStats other) =>
      formName == other.formName &&
      armourClass == other.armourClass &&
      walkingSpeed == other.walkingSpeed;
  factory FormCardStats.fromJson(Object? raw) {
    if (raw is! Map<String, Object?> ||
        raw['formName'] is! String ||
        FormProfile.fieldError('formName', raw['formName'] as String) != null ||
        raw['armourClass'] is! int ||
        (raw['armourClass'] as int) < 1 ||
        (raw['armourClass'] as int) > limit ||
        raw['walkingSpeed'] is! int ||
        (raw['walkingSpeed'] as int) < 0 ||
        (raw['walkingSpeed'] as int) > limit) {
      throw const FormatException('Invalid saved form card statistics.');
    }
    return FormCardStats(
      formName: raw['formName'] as String,
      armourClass: raw['armourClass'] as int,
      walkingSpeed: raw['walkingSpeed'] as int,
    );
  }
}
