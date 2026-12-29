import 'dart:io';
import 'package:whetstone/models/skill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/epic_boon_grants.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/epic_boon.dart';
import 'quick_beta_suggestions_test.dart' as suggestions;

// Review-only stats transcribed from the original APK on the isolated AVD.
// Choose a universally eligible boon for the displayed +1 at 19 and 20.
// Its name isn't shown on the collapsed review.
void main() {
  const profiles = {
    BuiltInClass.barbarian: (
      species: 'Orc',
      background: 'Soldier',
      subclass: 'Path of the Berserker',
      skills: ["Athletics", "Intimidation", "Perception", "Survival"],
      equipment: ["Spear", "Shortbow", "Greataxe", "Handaxe"],
    ),
    BuiltInClass.bard: (
      species: 'Halfling',
      background: 'Acolyte',
      subclass: 'College of Lore',
      skills: [
        "Insight",
        "Perception",
        "Performance",
        "Persuasion",
        "Religion",
      ],
      equipment: ["Leather Armor", "Dagger"],
    ),
    BuiltInClass.cleric: (
      species: 'Dwarf',
      background: 'Acolyte',
      subclass: 'Life Domain',
      skills: ["Insight", "Medicine", "Persuasion", "Religion"],
      equipment: ["Chain Shirt", "Shield", "Mace"],
    ),
    BuiltInClass.druid: (
      species: 'Dwarf',
      background: 'Acolyte',
      subclass: 'Circle of the Land',
      skills: ["Insight", "Nature", "Perception", "Religion"],
      equipment: [
        "Leather Armor",
        "Shield",
        "Sickle",
        "Druidic Focus (Quarterstaff)",
      ],
    ),
    BuiltInClass.fighter: (
      species: 'Dwarf',
      background: 'Soldier',
      subclass: 'Champion',
      skills: ["Athletics", "Insight", "Intimidation", "Perception"],
      equipment: [
        "Spear",
        "Shortbow",
        "Chain Mail",
        "Greatsword",
        "Flail",
        "Javelin",
      ],
    ),
    BuiltInClass.monk: (
      species: 'Halfling',
      background: 'Criminal',
      subclass: 'Warrior of the Open Hand',
      skills: ["Acrobatics", "Athletics", "Sleight of Hand", "Stealth"],
      equipment: ["Dagger", "Spear"],
    ),
    BuiltInClass.paladin: (
      species: 'Dwarf',
      background: 'Soldier',
      subclass: 'Oath of Devotion',
      skills: ["Athletics", "Insight", "Intimidation", "Persuasion"],
      equipment: [
        "Spear",
        "Shortbow",
        "Chain Mail",
        "Shield",
        "Longsword",
        "Javelin",
      ],
    ),
    BuiltInClass.ranger: (
      species: 'Orc',
      background: 'Criminal',
      subclass: 'Hunter',
      skills: [
        "Nature",
        "Perception",
        "Sleight of Hand",
        "Stealth",
        "Survival",
      ],
      equipment: [
        "Dagger",
        "Studded Leather Armor",
        "Scimitar",
        "Shortsword",
        "Longbow",
      ],
    ),
    BuiltInClass.rogue: (
      species: 'Halfling',
      background: 'Criminal',
      subclass: 'Thief',
      skills: [
        "Acrobatics",
        "Deception",
        "Investigation",
        "Perception",
        "Sleight of Hand",
        "Stealth",
      ],
      equipment: ["Dagger", "Leather Armor", "Shortsword", "Shortbow"],
    ),
    BuiltInClass.sorcerer: (
      species: 'Halfling',
      background: 'Acolyte',
      subclass: 'Draconic Sorcery',
      skills: ["Arcana", "Insight", "Persuasion", "Religion"],
      equipment: ["Spear", "Dagger"],
    ),
    BuiltInClass.warlock: (
      species: 'Orc',
      background: 'Acolyte',
      subclass: 'Fiend Patron',
      skills: ["Arcana", "Deception", "Insight", "Religion"],
      equipment: ["Leather Armor", "Sickle", "Dagger"],
    ),
    BuiltInClass.wizard: (
      species: 'Halfling',
      background: 'Sage',
      subclass: 'Evoker',
      skills: ["Arcana", "History", "Insight", "Investigation"],
      equipment: ["Quarterstaff", "Dagger", "Arcane Focus (Quarterstaff)"],
    ),
  };
  final rows = File('test/support/quick_beta5_stats.csv').readAsLinesSync();
  test('One original starting review per class and level', () {
    expect(rows.first, 'class,level,str,dex,con,int,wis,cha,hp,ac,proficiency');
    expect(
      rows.skip(1).map((row) => row.split(',').take(2).join(',')),
      unorderedEquals([
        for (final selected in BuiltInClass.values)
          for (var level = 1; level <= 20; level++) '${selected.name},$level',
      ]),
    );
  });
  for (final line in rows.skip(1)) {
    final columns = line.trim().split(',');
    final selected = BuiltInClass.values.byName(columns.first);
    final level = int.parse(columns[1]);
    test('Beta 5 Android: ${selected.label} level $level', () {
      final observed = columns.skip(2).map(int.parse).toList();
      final base = suggestions.buildSuggestion(selected, level);
      final hero = level >= 19
          ? applyEpicBoon(
              base,
              EpicBoon.combatProwess,
              quickSuggestions[selected]!.primary,
            )
          : base;
      final profile = profiles[selected]!;
      expect(hero.origin!.speciesName, profile.species);
      expect(hero.origin!.backgroundName, profile.background);
      expect(
        hero.subclasses[selected.label],
        level >= 3 ? profile.subclass : null,
      );
      expect([
        for (final skill in standardSkills)
          if (hero.skillProficiencies.containsKey(skill.id)) skill.name,
      ], unorderedEquals(profile.skills));
      expect(
        hero.initialInventory.map((item) => item.name),
        containsAll(profile.equipment),
      );
      final expected = observed.take(6).toList();
      var hp = observed[6];
      var ac = observed[7];
      // The APK review used base class HP and didn't show the level 20
      // Barbarian/Monk capstone boosts. The rebuild applies these at creation.
      if (selected == BuiltInClass.sorcerer && level >= 3) hp += level;
      if (level == 20 && selected == BuiltInClass.barbarian) {
        expected[Ability.strength.index] += 4;
        expected[Ability.constitution.index] += 4;
        hp += 40;
        ac += 2;
      }
      if (level == 20 && selected == BuiltInClass.monk) {
        expected[Ability.dexterity.index] += 4;
        expected[Ability.wisdom.index] += 4;
        ac += 4;
      }
      expect(
        [
          ...Ability.values.map(hero.scoreFor),
          hero.maxHp,
          hero.armourClass,
          hero.proficiencyBonus,
        ],
        [...expected, hp, ac, observed[8]],
      );
    });
  }
}
