import '../models/ability.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import 'beta5_spell_reference.dart';
import 'bard_spells.dart';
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
  return label == 'spell scroll' ||
      label.startsWith('spell scroll:') ||
      (label.startsWith('spell scroll (') && label.endsWith(')')) ||
      label.endsWith(' spell scroll');
}

bool isUntypedScroll(String name) =>
    name.trim().toLowerCase() == 'spell scroll';

String? namedScrollSpell(String itemName) {
  final label = itemName.trim();
  if (genericScrollTier(label) != null) return null;
  return RegExp(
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
}

bool isReferenceScrollSpell(Spell spell) {
  final reference =
      beta5SpellReferenceData[_referenceNames[Spell.normalizedName(
        spell.name,
      )]];
  return reference != null && reference['level'] == spell.level;
}

BuiltInClass? _grantedScrollClass(Character character, Spell spell) {
  if (spell.isCircleGrant) return BuiltInClass.druid;
  if (spell.isDraconicGrant) return BuiltInClass.sorcerer;
  if (spell.isLifeDomainGrant) return BuiltInClass.cleric;
  if (spell.isRangerGrant) return BuiltInClass.ranger;
  if (spell.isPaladinGrant) return BuiltInClass.paladin;
  if (spell.isBardDiscovery || spell.isBardCreationWord) {
    return BuiltInClass.bard;
  }
  if (spell.isFiendGrant ||
      spell.isPactTomeSpell ||
      spell.isMysticArcanum ||
      spell.isPatronContact) {
    return BuiltInClass.warlock;
  }
  if (character.levelInClass('Bard') >= 10 &&
      spell.id.startsWith(bardPreparedSpellPrefix) &&
      !isBardSpell(spell.name)) {
    final data =
        beta5SpellReferenceData[_referenceNames[Spell.normalizedName(
          spell.name,
        )]];
    if (data != null && isBardMagicalSecretSource(data['classes'] as List)) {
      return BuiltInClass.bard;
    }
  }
  return null;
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
  final classes = <BuiltInClass>{
    if (reference != null && reference['level'] == spell.level)
      for (final type in BuiltInClass.values)
        if ((reference['classes'] as List).contains(type.label)) type,
    for (final owned in character.spells)
      if (owned.level == spell.level &&
          Spell.normalizedName(owned.name) == Spell.normalizedName(spell.name))
        ?_grantedScrollClass(character, owned),
  };
  return [
    for (final type in BuiltInClass.values)
      if (classes.contains(type))
        if (_scrollClassTier(character, type) case final int tier)
          (type: type, requiresCheck: spell.level > tier),
    if (hasThiefUseMagicDevice(character))
      (type: BuiltInClass.rogue, requiresCheck: spell.level > 1),
  ];
}

bool canReadScroll(Character character, Spell spell) {
  if (scrollCastingClasses(character, spell).isNotEmpty) return true;
  // For authored spells and custom class sources, retain manual confirmation.
  return !isReferenceScrollSpell(spell) ||
      [character.characterClass, ...character.additionalClassLevels.keys].any(
        (name) => !BuiltInClass.values.any(
          (type) => type.label.toLowerCase() == name.trim().toLowerCase(),
        ),
      );
}

Spell? spellFromNamedScroll(Character character, String itemName) {
  final name = namedScrollSpell(itemName);
  return name == null ? null : referenceSpellOnScroll(character, name);
}

Spell? scrollReferenceSpellById(Character character, String? id) =>
    id != null && id.startsWith(Spell.inventoryScrollReferencePrefix)
    ? referenceSpellOnScroll(
        character,
        id.substring(Spell.inventoryScrollReferencePrefix.length),
        existingCast: true,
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
    for (final spell in character.spells)
      if (spell.level == tier &&
          isReferenceScrollSpell(spell) &&
          scrollCastingClasses(character, spell).isNotEmpty)
        _referenceNames[Spell.normalizedName(spell.name)]!,
  };
}

Spell? referenceSpellOnScroll(
  Character character,
  String name, {
  bool existingCast = false,
}) {
  final canonical = _referenceNames[Spell.normalizedName(name)];
  if (canonical == null) return null;
  final reference = beta5ReferenceSpell(
    canonical,
    id: '${Spell.inventoryScrollReferencePrefix}$canonical',
  );
  final eligible = scrollCastingClasses(
    character,
    reference,
  ).map((entry) => entry.type).toList();
  if (eligible.isEmpty && !existingCast) return null;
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
