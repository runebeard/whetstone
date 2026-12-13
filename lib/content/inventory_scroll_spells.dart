import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import 'beta5_spell_reference.dart';
import 'quick_create.dart' show quickCastingAbility;

final _referenceNames = {
  for (final name in beta5SpellReferenceData.keys)
    Spell.normalizedName(name): name,
};

List<({BuiltInClass type, bool requiresCheck})> scrollCastingClasses(
  Character character,
  Spell spell,
) {
  final reference =
      beta5SpellReferenceData[_referenceNames[Spell.normalizedName(
        spell.name,
      )]];
  if (reference == null || reference['level'] != spell.level) return const [];
  final classes = reference['classes'] as List;
  return [
    for (final type in BuiltInClass.values)
      if (classes.contains(type.label) &&
          (type != BuiltInClass.warlock || spell.level <= 5))
        if (spellSlotsForClass(
              type.label,
              character.levelInClass(type.label),
            ).map(spellSlotLevel).nonNulls.lastOrNull
            case final tier?)
          (type: type, requiresCheck: spell.level > tier),
  ];
}

Spell? spellFromNamedScroll(Character character, String itemName) {
  final label = itemName.trim();
  final name =
      RegExp(
        r'^spell scroll:\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(label)?.group(1) ??
      RegExp(
        r'^spell scroll \((.+)\)$',
        caseSensitive: false,
      ).firstMatch(label)?.group(1) ??
      RegExp(
        r'^(.+) spell scroll$',
        caseSensitive: false,
      ).firstMatch(label)?.group(1);
  return name == null ? null : referenceSpellOnScroll(character, name);
}

Spell? scrollReferenceSpellById(Character character, String? id) =>
    id != null && id.startsWith(Spell.inventoryScrollReferencePrefix)
    ? referenceSpellOnScroll(
        character,
        id.substring(Spell.inventoryScrollReferencePrefix.length),
      )
    : null;

int? genericScrollTier(String name) {
  final key = name.trim().toLowerCase();
  if (key == 'spell scroll (cantrip)') return 0;
  final match = RegExp(r'^spell scroll \(level ([1-9])\)$').firstMatch(key);
  return match == null ? null : int.parse(match.group(1)!);
}

Set<String> scrollReferenceNamesForTier(Character character, int tier) {
  final classes = {
    for (final type in BuiltInClass.values)
      if (character.levelInClass(type.label) > 0) type.label,
  };
  return {
    for (final entry in beta5SpellReferenceData.entries)
      if (entry.value['level'] == tier &&
          (entry.value['classes'] as List).any(classes.contains))
        entry.key,
  };
}

Spell? referenceSpellOnScroll(Character character, String name) {
  final canonical = _referenceNames[Spell.normalizedName(name)];
  if (canonical == null) return null;
  final data = beta5SpellReferenceData[canonical]!;
  final eligible = BuiltInClass.values
      .where(
        (type) =>
            character.levelInClass(type.label) > 0 &&
            (data['classes'] as List).contains(type.label),
      )
      .toList();
  if (eligible.isEmpty) return null;
  return beta5ReferenceSpell(
    canonical,
    id: '${Spell.inventoryScrollReferencePrefix}$canonical',
    castingAbility: eligible.length == 1
        ? quickCastingAbility(eligible.single)
        : null,
    castingGuidance:
        'Cast from an inventory scroll. Resolve effects that are not tracked by the app at the table.',
  );
}
