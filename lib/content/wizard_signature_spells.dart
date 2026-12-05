import '../models/character.dart';
import '../models/character_resource.dart';
import '../models/spell.dart';

const _signatureResourcePrefix = 'whetstone:wizard-signature:';
String signatureSpellResourceId(Spell spell) =>
    '$_signatureResourcePrefix${spell.id}';

Character withWizardSignatureResources(Character character) {
  final spells = character.wizardSignatureSpells;
  if (spells.isEmpty &&
      !character.resources.any(
        (resource) => resource.id.startsWith(_signatureResourcePrefix),
      )) {
    return character;
  }
  return character.copyWith(
    resources: [
      for (final resource in character.resources)
        if (!resource.id.startsWith(_signatureResourcePrefix)) resource,
      for (final spell in spells)
        CharacterResource(
          id: signatureSpellResourceId(spell),
          name: '${spell.name} · Signature Spell',
          maximum: 1,
          initialValue: 1,
          rechargePeriod: RechargePeriod.shortRest,
        ),
    ],
  );
}
