import '../models/ability.dart';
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

bool hasThiefUseMagicDevice(Character character) =>
    character.levelInClass('Rogue') >= 13 &&
    character.subclasses['Rogue'] == 'Thief';

bool isInventoryScrollName(String name) {
  final label = name.trim().toLowerCase();
  return label.startsWith('spell scroll:') ||
      (label.startsWith('spell scroll (') && label.endsWith(')')) ||
      label.endsWith(' spell scroll');
}

Ability scrollCastingAbilityFor(BuiltInClass type) => type == BuiltInClass.rogue
    ? Ability.intelligence
    : quickCastingAbility(type);

int? _scrollClassTier(Character character, BuiltInClass type) {
  final level = character.levelInClass(type.label);
  if (type == BuiltInClass.warlock) {
    final arcanum = warlockArcanumTiers(level).lastOrNull;
    if (arcanum != null) return arcanum;
  }
  return spellSlotsForClass(
    type.label,
    level,
  ).map(spellSlotLevel).nonNulls.lastOrNull;
}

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
      if (classes.contains(type.label))
        if (_scrollClassTier(character, type) case final int tier)
          (type: type, requiresCheck: spell.level > tier),
    if (hasThiefUseMagicDevice(character))
      (type: BuiltInClass.rogue, requiresCheck: spell.level > 1),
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
          (hasThiefUseMagicDevice(character) ||
              (entry.value['classes'] as List).any(classes.contains)))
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
  if (hasThiefUseMagicDevice(character)) eligible.add(BuiltInClass.rogue);
  if (eligible.isEmpty) return null;
  return beta5ReferenceSpell(
    canonical,
    id: '${Spell.inventoryScrollReferencePrefix}$canonical',
    castingAbility: eligible.length == 1
        ? scrollCastingAbilityFor(eligible.single)
        : null,
    castingGuidance:
        'Cast from an inventory scroll. Resolve effects that are not tracked by the app at the table.',
  );
}
