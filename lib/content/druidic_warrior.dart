import '../models/ability.dart';
import '../models/character.dart';
import '../models/spell.dart';
import 'origin_grants.dart';
import 'origin_spell_metadata.dart';

final druidicWarriorOptions =
    (originSpellMetadata.entries
        .where(
          (e) =>
              e.value['level'] == 0 &&
              (e.value['classes'] as List).contains('Druid'),
        )
        .map((e) => e.key)
        .toList()
      ..sort());
const druidicWarriorSpellPrefix = '${Spell.rangerGrantPrefix}druidic-warrior:';
String druidicWarriorSpellId(String name) =>
    '$druidicWarriorSpellPrefix${name.toLowerCase().replaceAll(' ', '-')}';
bool hasDruidicWarrior(Character c) =>
    !c.rangerArchery &&
    c.levelInClass('Ranger') >= 2 &&
    c.druidicWarriorCantrips.length == 2 &&
    c.druidicWarriorCantrips.every(druidicWarriorOptions.contains);
bool unlockDruidicWarriorReplacement(Character before, Character after) =>
    earnedDruidicWarriorReplacements(before, after) > 0;
int earnedDruidicWarriorReplacements(Character before, Character after) =>
    hasDruidicWarrior(before) && hasDruidicWarrior(after)
    ? (after.levelInClass('Ranger') - before.levelInClass('Ranger')).clamp(
        0,
        19,
      )
    : 0;
Spell druidicWarriorSpell(String name) => originSpell(
  'Druidic Warrior',
  name,
  Ability.wisdom,
  id: druidicWarriorSpellId(name),
  summary:
      'Druidic Warrior · Ranger cantrip using Wisdom. This replaces the Ranger Fighting Style feat option. Use the published spell’s components, targets, duration and effects; unsupported effects are resolved at the table.',
);

Character chooseDruidicWarrior(
  Character c,
  Set<String> names, {
  required bool confirmedStyle,
  required bool replacementAvailable,
}) {
  if ((!hasDruidicWarrior(c) && !c.unspentStyleGrants.contains('Ranger')) ||
      (c.hasTwoWeaponFighting && c.twoWeaponFightingClass == 'Ranger') ||
      c.levelInClass('Ranger') < 2 ||
      names.length != 2 ||
      !names.every(druidicWarriorOptions.contains) ||
      (!hasDruidicWarrior(c) && !confirmedStyle) ||
      (hasDruidicWarrior(c) &&
          (!replacementAvailable ||
              names.difference(c.druidicWarriorCantrips).length > 1))) {
    throw ArgumentError(
      'Confirm the Ranger Fighting Style choice and select two eligible cantrips; replace at most one after a Ranger level-up.',
    );
  }
  return c.copyWith(druidicWarriorCantrips: {...names});
}
