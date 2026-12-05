import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'quick_ranger_five_test.dart' as ranger;

void main() {
  test(
    'Ranger class levels set spell tiers independently of multiclass slots',
    () {
      const selected = BuiltInClass.ranger;
      final base = ranger.build(
        4,
        origin: quickOrigin(selected, species: 'elf'),
      );
      final projected = base.copyWith(level: 5);
      final tierOne = rangerAdvancementSpellOptions(projected, 4, []);
      final tierTwo = rangerAdvancementSpellOptions(projected, 5, base.spells);
      expect(tierOne, isNot(contains('Spike Growth')));
      expect(tierTwo, contains('Spike Growth'));
      expect(tierTwo, isNot(contains('Cure Wounds')));
      expect(
        tierTwo.map((s) => s.toLowerCase()),
        isNot(contains('hunter’s mark')),
      );
      expect(rangerPreparedSpellCount(5), 6);
      expect(rangerPreparedSpellCount(6), 6);
      expect(rangerPreparedSpellCount(9), 9);
      expect(rangerPreparedSpellCount(20), 15);
      final higher = rangerAdvancementSpellOptions(projected, 17, []);
      expect(higher, contains('Greater Restoration'));
      expect(rangerSpellLevel('Greater Restoration'), 5);
      expect(rangerAdvancementSpell('Greater Restoration').prepared, isTrue);
    },
  );

  testWidgets('level four Hunter can add a second-level spell in advancement', (
    tester,
  ) async {
    final before = ranger.build(4);
    Character? saved;
    await routes.open(
      tester,
      CharacterAdvancement(character: before),
      (v) => saved = v,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '5',
    );
    await quick.scrollTap(
      tester,
      find.text('Apply level-up HP and proficiency'),
    );
    final choose = find.text('Choose Ranger spell');
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text('Cancel'));
    expect(find.text('Ranger spell choices · 0/1'), findsOneWidget);
    await quick.scrollTap(tester, choose);
    final spell = find.text('Spike Growth · Level 2');
    await tester.scrollUntilVisible(
      spell,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await helpers.tap(tester, spell);
    expect(find.text('Ranger spell choices · 1/1'), findsOneWidget);
    expect(choose, findsNothing);
    await quick.scrollTap(tester, find.text('Save Advancement'));
    final result = saved!;
    final added = result.spells.singleWhere((s) => s.name == 'Spike Growth');
    expect(added.prepared, isTrue);
    expect(added.level, 2);
    expect(
      result.spells.map((s) => s.id),
      containsAll(before.spells.map((s) => s.id)),
    );
    expect(
      result.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum,
      2,
    );
    expect(result.currentHp, before.currentHp);
  });
}
