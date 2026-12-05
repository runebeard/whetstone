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
  testWidgets(
    'Druid five preserves a custom cantrip and learns third-level spells',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Druid Five',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Druid').last);
      final cantripField = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('quick-cantrip-0-'),
      );
      await quick.scrollTap(tester, cantripField);
      await helpers.tap(tester, find.text('Poison Spray').last);
      await three.level(tester, 5, selected: 'druid');
      await three.chooseSubclass(tester, BuiltInClass.druid);
      for (var i = 0; i < 2; i++) {
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-increase-$i')),
        );
        await helpers.tap(tester, find.text('Wisdom').last);
      }
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      final character = saved!;
      expect(character.level, 5);
      expect(character.proficiencyBonus, 3);
      final spells = character.spells.where(
        (s) => s.id.startsWith('whetstone:quick:druid:'),
      );
      expect(spells.where((s) => s.level == 0).length, 3);
      expect(spells.where((s) => s.level > 0 && s.prepared).length, 9);
      expect(
        spells.any((s) => s.name == 'Poison Spray' && s.level == 0),
        isTrue,
      );
      expect(
        spells.any((s) => s.name == 'Call Lightning' && s.level == 3),
        isTrue,
      );
      expect(
        character.resources.singleWhere((r) => spellSlotLevel(r) == 3).maximum,
        2,
      );
    },
  );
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
