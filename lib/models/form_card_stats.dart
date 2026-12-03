import 'form_profile.dart';
import '../content/wild_shape_forms.dart';

/// Manual card values, separate from the owner and canonical Beast statistics.
class FormCardStats {
  final String formName;
  final int armourClass;
  final int walkingSpeed;
  // Older records omit both keys and inherit the selected Beast's movement.
  final bool hasAdditionalMovement;
  final int? flyingSpeed;
  final int? swimmingSpeed;
  const FormCardStats({
    required this.formName,
    required this.armourClass,
    required this.walkingSpeed,
    this.hasAdditionalMovement = false,
    this.flyingSpeed,
    this.swimmingSpeed,
  });
  static const limit = 10000;
  Map<String, Object?> toJson() => {
    'formName': formName,
    'armourClass': armourClass,
    'walkingSpeed': walkingSpeed,
    if (hasAdditionalMovement) 'flyingSpeed': flyingSpeed,
    if (hasAdditionalMovement) 'swimmingSpeed': swimmingSpeed,
  };
  bool sameValues(FormCardStats other) =>
      formName == other.formName &&
      armourClass == other.armourClass &&
      walkingSpeed == other.walkingSpeed &&
      hasAdditionalMovement == other.hasAdditionalMovement &&
      flyingSpeed == other.flyingSpeed &&
      swimmingSpeed == other.swimmingSpeed;

  factory FormCardStats.fromReference(WildShapeForm form) =>
      FormCardStats.fromMovement(
        formName: form.name,
        armourClass: form.armourClass,
        speed: form.speed,
      );
  factory FormCardStats.fromMovement({
    required String formName,
    required int armourClass,
    required String speed,
  }) => FormCardStats(
    formName: formName,
    armourClass: armourClass,
    walkingSpeed: int.parse(RegExp(r'^(\d+) ft').firstMatch(speed)!.group(1)!),
    hasAdditionalMovement: true,
    flyingSpeed: int.tryParse(
      RegExp(r'fly (\d+) ft').firstMatch(speed)?.group(1) ?? '',
    ),
    swimmingSpeed: int.tryParse(
      RegExp(r'swim (\d+) ft').firstMatch(speed)?.group(1) ?? '',
    ),
  );

  FormCardStats withReferenceMovement(FormCardStats reference) =>
      hasAdditionalMovement
      ? this
      : FormCardStats(
          formName: formName,
          armourClass: armourClass,
          walkingSpeed: walkingSpeed,
          hasAdditionalMovement: true,
          flyingSpeed: reference.flyingSpeed,
          swimmingSpeed: reference.swimmingSpeed,
        );
  factory FormCardStats.fromJson(Object? raw) {
    bool optionalSpeed(Object? value) =>
        value == null || (value is int && value >= 0 && value <= limit);
    if (raw is! Map<String, Object?> ||
        raw['formName'] is! String ||
        FormProfile.fieldError('formName', raw['formName'] as String) != null ||
        raw['armourClass'] is! int ||
        (raw['armourClass'] as int) < 1 ||
        (raw['armourClass'] as int) > limit ||
        raw['walkingSpeed'] is! int ||
        (raw['walkingSpeed'] as int) < 0 ||
        (raw['walkingSpeed'] as int) > limit ||
        raw.containsKey('flyingSpeed') != raw.containsKey('swimmingSpeed') ||
        !optionalSpeed(raw['flyingSpeed']) ||
        !optionalSpeed(raw['swimmingSpeed'])) {
      throw const FormatException('Invalid saved form card statistics.');
    }
    return FormCardStats(
      formName: raw['formName'] as String,
      armourClass: raw['armourClass'] as int,
      walkingSpeed: raw['walkingSpeed'] as int,
      hasAdditionalMovement: raw.containsKey('flyingSpeed'),
      flyingSpeed: raw['flyingSpeed'] as int?,
      swimmingSpeed: raw['swimmingSpeed'] as int?,
    );
  }
}
