import '../models/spell.dart';
import 'beta5_spell_reference.dart';

class MagicItemSpellOption {
  final String name;
  final int charges;
  final int saveDc;
  final String? guidance;
  const MagicItemSpellOption(
    this.name,
    this.charges,
    this.saveDc, {
    this.guidance,
  });

  Spell get spell => magicItemReferenceSpell(name, saveDc);
}

const magicItemSpellOptions = <String, List<MagicItemSpellOption>>{
  'wand of binding': [
    MagicItemSpellOption('Hold Person', 2, 17),
    MagicItemSpellOption('Hold Monster', 5, 17),
  ],
  'wand of fear': [
    MagicItemSpellOption('Command', 1, 15, guidance: 'Flee or Grovel only.'),
    MagicItemSpellOption('Fear', 3, 15, guidance: '60-foot Cone.'),
  ],
  'wand of polymorph': [MagicItemSpellOption('Polymorph', 1, 15)],
  'wand of web': [MagicItemSpellOption('Web', 1, 13)],
};

Spell magicItemReferenceSpell(String name, int saveDc) => beta5ReferenceSpell(
  name,
  id: '${Spell.magicItemReferencePrefix}$saveDc:$name',
  castingGuidance:
      'Cast from a magic item. Confirm the item’s requirements and target at the table.',
);

Spell? magicItemReferenceSpellById(String? id) {
  if (id == null || !id.startsWith(Spell.magicItemReferencePrefix)) return null;
  final suffix = id.substring(Spell.magicItemReferencePrefix.length);
  final separator = suffix.indexOf(':');
  if (separator <= 0) return null;
  final dc = int.tryParse(suffix.substring(0, separator));
  final name = suffix.substring(separator + 1);
  if (dc == null ||
      dc < 0 ||
      dc > 30 ||
      !beta5SpellReferenceData.containsKey(name)) {
    return null;
  }
  return magicItemReferenceSpell(name, dc);
}
