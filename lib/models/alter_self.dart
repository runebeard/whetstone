import 'ability.dart';

enum AlterSelfForm {
  aquatic('Aquatic Adaptation'),
  appearance('Change Appearance'),
  claws('Claws', 'slashing'),
  fangs('Fangs', 'piercing'),
  horns('Horns', 'piercing'),
  hooves('Hooves', 'bludgeoning');

  const AlterSelfForm(this.label, [this.damageType]);

  final String label;
  final String? damageType;

  String target(Ability ability) => 'Self · $label · ${ability.label}';

  static (AlterSelfForm, Ability)? fromTarget(String? target) {
    for (final form in values) {
      for (final ability in Ability.values) {
        if (target == form.target(ability)) return (form, ability);
      }
    }
    return null;
  }
}
