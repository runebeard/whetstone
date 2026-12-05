import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/spell_slots.dart';

void main() {
  for (final selected in [
    BuiltInClass.cleric,
    BuiltInClass.paladin,
    BuiltInClass.sorcerer,
  ]) {
    test('${selected.label} Quick Create levels nine to eighteen', () {
      final origin = quickOrigin(selected);
      final priority = quickPriority(selected);
      final paladin = selected == BuiltInClass.paladin;
      for (final level in List.generate(10, (index) => index + 9)) {
        final prepared = (paladin
            ? const [9, 9, 10, 10, 11, 11, 12, 12, 14, 14]
            : const [14, 15, 16, 16, 17, 17, 18, 18, 19, 20])[level - 9];
        final cantrips = switch (selected) {
          BuiltInClass.cleric => level >= 10 ? 5 : 4,
          BuiltInClass.sorcerer => level >= 10 ? 6 : 5,
          _ => 0,
        };
        final tier = paladin ? (level + 3) ~/ 4 : (level + 1) ~/ 2;
        final c = buildQuickCharacter(
          selected: selected,
          origin: origin,
          scores: quickScores(selected),
          skills: quickClassSkills(selected, origin),
          cantrips: quickDefaultSpells(selected, origin, 0, cantrips),
          spells: quickDefaultSpells(
            selected,
            origin,
            1,
            prepared,
            startingLevel: level,
          ),
          startingLevel: level,
          subclass: selected.basicRulesSubclass,
          abilityIncreases: [
            priority[0],
            priority[0],
            priority[1],
            priority[1],
            if (level >= 12) ...[priority[2], priority[2]],
            if (level >= 16) ...[priority[3], priority[3]],
          ],
          name: '${selected.label} $level',
          id: '${selected.name}-$level',
        );
        final reopened = Character.fromJson(c.toJson());
        final spells = reopened.spells.where(
          (s) => s.id.startsWith('whetstone:quick:'),
        );
        expect(spells.where((s) => s.isCantrip).length, cantrips);
        expect(
          spells.where((s) => !s.isCantrip && s.prepared).length,
          prepared,
        );
        expect(
          spells.where((s) => s.level == tier),
          isNotEmpty,
          reason: 'Level $level',
        );
        expect(reopened.resources.map(spellSlotLevel).nonNulls.last, tier);
        switch (selected) {
          case BuiltInClass.cleric:
            expect(
              reopened.spells.where((s) => s.isLifeDomainGrant).length,
              10,
            );
            expect(
              reopened.abilityModifierFor(Ability.wisdom),
              greaterThanOrEqualTo(3),
            );
          case BuiltInClass.paladin:
            expect(
              reopened.resources.map((r) => r.id),
              contains(faithfulSteedFreeCastId),
            );
            expect(
              reopened.spells.where((s) => s.isPaladinGrant).length,
              2 + tier * 2,
            );
          default:
            expect(reopened.spells.where((s) => s.isDraconicGrant).length, 10);
            expect(reopened.draconicHpBonus, level);
        }
      }
    });
  }
}
