import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';

void main() {
  // Review values captured from the original Android app at levels 1 and 5.
  const observed = {
    BuiltInClass.barbarian: ([17, 13, 15, 8, 12, 10], 14, 13, 50, 13),
    BuiltInClass.bard: ([8, 14, 13, 10, 13, 17], 9, 13, 33, 13),
    BuiltInClass.cleric: ([13, 12, 14, 8, 17, 11], 11, 16, 43, 16),
    BuiltInClass.druid: ([8, 14, 13, 13, 17, 10], 10, 15, 38, 15),
    BuiltInClass.fighter: ([17, 13, 15, 8, 12, 10], 13, 16, 49, 16),
    BuiltInClass.monk: ([12, 17, 14, 8, 14, 10], 10, 15, 38, 16),
    BuiltInClass.paladin: ([17, 10, 14, 8, 12, 14], 13, 18, 49, 18),
    BuiltInClass.ranger: ([12, 17, 14, 10, 14, 8], 12, 15, 44, 16),
    BuiltInClass.rogue: ([8, 17, 15, 12, 13, 10], 10, 14, 38, 15),
    // Beta 5 displayed 27 at five. Include the five Draconic Resilience HP.
    BuiltInClass.sorcerer: ([8, 14, 13, 10, 13, 17], 7, 12, 32, 16),
    BuiltInClass.warlock: ([8, 14, 13, 10, 13, 17], 9, 13, 33, 13),
    BuiltInClass.wizard: ([8, 14, 14, 17, 12, 10], 8, 12, 32, 12),
  };
  for (final selected in BuiltInClass.values) {
    for (final level in [1, 5]) {
      test('Original review: ${selected.label} level $level', () {
        final p = quickSuggestions[selected]!;
        final o = p.originFor(selected);
        final expected = observed[selected]!;
        final book = quickDefaultSpells(
          selected,
          o,
          1,
          quickSpellCount(selected, startingLevel: level),
          startingLevel: level,
        );
        final hero = buildQuickCharacter(
          selected: selected,
          origin: o,
          scores: p.baseScores,
          skills: p.skills,
          cantrips: quickDefaultSpells(
            selected,
            o,
            0,
            quickCantripCount(selected, startingLevel: level),
            startingLevel: level,
          ),
          spells: book,
          name: 'Preview',
          id: 'sample',
          startingLevel: level,
          subclass: level == 5 ? selected.basicRulesSubclass : null,
          abilityIncreases: level == 5 ? [p.primary, p.primary] : [],
          savantSpells: p.suggestedSavantSpells(selected, level, o, book),
        );
        expect(Ability.values.map(hero.scoreFor), [
          for (final a in Ability.values)
            expected.$1[a.index] + (level == 5 && a == p.primary ? 2 : 0),
        ]);
        expect(hero.maxHp, level == 1 ? expected.$2 : expected.$4);
        expect(hero.armourClass, level == 1 ? expected.$3 : expected.$5);
        expect(
          hero.skillProficiencies.keys,
          unorderedEquals([...p.skills, ...o.skillIds]),
        );
      });
    }
  }
}
