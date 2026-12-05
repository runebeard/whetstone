import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/spell_slots.dart';

void main() {
  for (final (selected, maximums, prepared) in [
    (
      BuiltInClass.druid,
      [6, 6, 7, 7, 8, 8, 9, 9],
      [16, 16, 17, 17, 18, 18, 19, 20],
    ),
    (
      BuiltInClass.ranger,
      [3, 3, 4, 4, 4, 4, 5, 5],
      [10, 10, 11, 11, 12, 12, 14, 14],
    ),
  ]) {
    test(
      '${selected.label} levels 11 to 18 grant the right slots, preparations and improvements',
      () {
        for (var level = 11; level <= 18; level++) {
          final origin = quickOrigin(selected);
          final cantrips = quickCantripCount(selected, startingLevel: level);
          final count = quickSpellCount(selected, startingLevel: level);
          const increases = [
            Ability.constitution,
            Ability.charisma,
            Ability.constitution,
            Ability.intelligence,
            Ability.dexterity,
            Ability.wisdom,
            Ability.strength,
            Ability.strength,
          ];
          final expectedImprovements = level < 12
              ? 2
              : level < 16
              ? 3
              : 4;
          final c = buildQuickCharacter(
            selected: selected,
            origin: origin,
            scores: quickScores(selected, startingLevel: level),
            skills: quickClassSkills(selected, origin, startingLevel: level),
            cantrips: quickDefaultSpells(selected, origin, 0, cantrips),
            spells: quickDefaultSpells(
              selected,
              origin,
              1,
              count,
              startingLevel: level,
            ),
            startingLevel: level,
            subclass: selected.basicRulesSubclass,
            abilityIncreases: increases.take(2 * expectedImprovements).toList(),
            id: 'upper-primal',
            name: 'Upper Primal',
          );
          final chosen = c.spells.where(
            (s) =>
                s.level > 0 &&
                s.prepared &&
                s.id.startsWith('whetstone:quick:'),
          );
          final tiers = c.resources.map(spellSlotLevel).nonNulls;
          expect(tiers.last, maximums[level - 11], reason: 'level $level');
          expect(chosen.length, prepared[level - 11], reason: 'level $level');
          expect(chosen.every((s) => s.level <= tiers.last), isTrue);
          expect(chosen.any((s) => s.level == tiers.last), isTrue);
          expect(
            c.features
                .where((f) => f.name == 'Ability Score Improvement')
                .length,
            expectedImprovements,
          );
          expect(c.proficiencyBonus, 2 + (level - 1) ~/ 4);
        }
      },
    );
  }
}
