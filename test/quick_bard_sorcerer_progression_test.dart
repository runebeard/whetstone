import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;

void main() {
  for (final selected in [BuiltInClass.bard, BuiltInClass.sorcerer]) {
    test(
      '${selected.label} prepared counts and class resources track the chosen level',
      () {
        final origin = quickOrigin(selected);
        for (final level in [2, 3]) {
          final ordinary = selected == BuiltInClass.bard
              ? level + 3
              : 2 * level;
          final choices = quickDefaultSpells(
            selected,
            origin,
            1,
            ordinary,
            startingLevel: level,
          );
          if (level == 3) {
            final second = quickSpellOptions(
              selected,
              origin,
              1,
              startingLevel: level,
            ).firstWhere((s) => s == 'Invisibility');
            if (!choices.contains(second)) choices[0] = second;
          }
          final c = buildQuickCharacter(
            selected: selected,
            origin: origin,
            scores: quickScores(selected),
            skills: quickClassSkills(selected, origin),
            cantrips: quickDefaultSpells(
              selected,
              origin,
              0,
              quickCantripCount(selected),
            ),
            spells: choices,
            id: 'quick-test',
            name: 'Quick test',
            startingLevel: level,
            subclass: level == 3 ? selected.basicRulesSubclass : null,
          );
          expect(
            c.spells
                .where(
                  (s) =>
                      s.prepared &&
                      s.level > 0 &&
                      s.id.startsWith('whetstone:quick:'),
                )
                .length,
            ordinary,
          );
          expect(
            c.spells.any((s) => s.name == 'Invisibility' && s.level == 2),
            level == 3,
          );
          if (selected == BuiltInClass.sorcerer) {
            expect(
              c.resources
                  .singleWhere((r) => r.id == sorceryPointsResourceId)
                  .maximum,
              level,
            );
            expect(
              c.spells.where((s) => s.isDraconicGrant).length,
              level == 3 ? 4 : 0,
            );
            expect(c.draconicHpBonus, level == 3 ? 3 : null);
          } else {
            expect(c.bardicInspirationDieSides, 6);
            expect(
              c.resources
                  .singleWhere((r) => r.id == bardicInspirationResourceId)
                  .maximum,
              3,
            );
          }
        }
      },
    );
  }

  testWidgets(
    'third-level Draconic Sorcerer keeps its starting HP and AC through Customize',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Draconic Sorcerer',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Sorcerer').last);
      await three.level(tester, 3, selected: 'sorcerer');
      await three.chooseSubclass(tester, BuiltInClass.sorcerer);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.textContaining('HP 29 · AC 13'), findsOneWidget);
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      for (var i = 0; i < 8; i++) {
        await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$i')));
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      final c = saved!;
      expect(c.draconicHpBonus, 3);
      expect(c.maxHp, 29);
      expect(c.armourClass, 13);
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum, 2);
    },
  );
}
