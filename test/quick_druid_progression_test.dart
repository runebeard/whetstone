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
  test('Druid 2 and 3 use their own prepared counts and spell slots', () {
    const selected = BuiltInClass.druid;
    final origin = quickOrigin(selected);
    for (final level in [2, 3]) {
      final spellCount = quickSpellCount(selected, startingLevel: level);
      final choice = quickDefaultSpells(
        selected,
        origin,
        1,
        spellCount,
        startingLevel: level,
      );
      final character = buildQuickCharacter(
        selected: selected,
        origin: origin,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, origin),
        cantrips: quickDefaultSpells(selected, origin, 0, 2),
        spells: choice,
        name: 'Druid',
        id: 'druid',
        startingLevel: level,
        subclass: level == 3 ? selected.basicRulesSubclass : null,
      );
      expect(choice.length, level + 3);
      expect(character.knownWildShapeForms, isEmpty);
      expect(
        character.resources.singleWhere((r) => r.name == 'Wild Shape').maximum,
        2,
      );
      expect(
        character.resources
            .where((r) => spellSlotLevel(r) != null)
            .map((r) => r.maximum),
        level == 2 ? [3] : [4, 2],
      );
      expect(
        character.spells.where((s) => s.level == 2).isNotEmpty,
        level == 3,
      );
    }
  });

  testWidgets(
    'Level-three Land Druid keeps second-level spells and Wild Shape through Customize',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Third-level Druid',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Druid').last);
      await three.level(tester, 3, selected: 'druid');
      await three.chooseSubclass(tester, BuiltInClass.druid);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      for (var i = 0; i < 8; i++) {
        await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$i')));
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      expect(saved!.level, 3);
      expect(saved!.primalOrder, PrimalOrder.warden);
      expect(saved!.subclasses, {'Druid': 'Circle of the Land'});
      expect(
        saved!.spells.any(
          (s) => s.name == 'Moonbeam' && s.level == 2 && s.prepared,
        ),
        isTrue,
      );
      expect(saved!.knownWildShapeForms, isEmpty);
      expect(
        saved!.resources.singleWhere((r) => r.name == 'Wild Shape').maximum,
        2,
      );
    },
  );
}
