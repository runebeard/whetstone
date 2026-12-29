import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:whetstone/models/epic_boon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_level_three_test.dart' as levels;
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';

Character buildSuggestion(BuiltInClass selected, int level) =>
    quickSuggestions[selected]!.build(
      selected: selected,
      level: level,
      name: 'Preview',
      id: 'sample',
    );

void main() {
  for (final level in [2, 3]) {
    testWidgets(
      'Guided level $level follows the original subclass gate and naming step',
      (tester) async {
        Character? saved;
        await routes.open(
          tester,
          const QuickCharacterCreator(),
          (hero) => saved = hero,
        );
        await helpers.tap(tester, find.byKey(const ValueKey('quick-guide')));
        final next = find.byKey(const ValueKey('quick-guide-next'));
        expect(find.text('Choose your starting level'), findsOneWidget);
        for (var i = 1; i < level; i++) {
          await helpers.tap(tester, find.byTooltip('Raise starting level'));
        }
        await helpers.tap(tester, next);
        expect(find.byType(ChoiceChip), findsNWidgets(12));
        expect(tester.widget<FilledButton>(next).onPressed, isNull);
        await helpers.tap(tester, find.text('Bard'));
        await helpers.tap(tester, next);
        if (level >= 3) {
          expect(find.text('Choose your subclass'), findsOneWidget);
          expect(tester.widget<FilledButton>(next).onPressed, isNull);
          await helpers.tap(tester, find.text('College of Lore'));
          await helpers.tap(tester, next);
        }
        expect(find.text('Level $level Bard'), findsOneWidget);
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-final-name')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('quick-final-name')),
          'Reed',
        );
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-create')),
        );
        expect(saved!.name, 'Reed');
        expect(saved!.level, level);
        expect(
          saved!.subclasses['Bard'],
          level == 3 ? 'College of Lore' : null,
        );
      },
    );
  }

  testWidgets('Leaving guided setup retains manual name and score choices', (
    tester,
  ) async {
    await routes.open(tester, const QuickCharacterCreator(), (_) {});
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Ada');
    await helpers.tap(tester, find.byKey(const ValueKey('quick-guide')));
    await helpers.tap(tester, find.byKey(const ValueKey('quick-guide-next')));
    await helpers.tap(tester, find.text('Cleric'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Choose your starting level'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Fighter'), findsWidgets);
  });

  testWidgets('Validate the final name on the suggested review before saving', (
    tester,
  ) async {
    Character? saved;
    await routes.open(
      tester,
      const QuickCharacterCreator(),
      (value) => saved = value,
    );
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-fighter-suggestion')),
    );
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-suggested-review')),
    );
    expect(find.text('Level 1 Fighter'), findsOneWidget);
    final create = find.byKey(const ValueKey('quick-create'));
    final name = find.byKey(const ValueKey('quick-final-name'));
    await tester.scrollUntilVisible(
      name,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(name, '   ');
    await quick.scrollTap(tester, create);
    expect(find.text('Enter a name to start playing.'), findsOneWidget);
    expect(saved, isNull);
    await tester.enterText(name, '   Rowan   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(saved!.name, 'Rowan');
    expect(saved!.characterClass, 'Fighter');
  });

  for (final (selected, level) in [
    (BuiltInClass.barbarian, 6),
    (BuiltInClass.bard, 10),
    (BuiltInClass.cleric, 14),
    (BuiltInClass.druid, 8),
    (BuiltInClass.fighter, 20),
    (BuiltInClass.monk, 20),
    (BuiltInClass.paladin, 7),
    (BuiltInClass.ranger, 11),
    (BuiltInClass.rogue, 10),
    (BuiltInClass.sorcerer, 13),
    (BuiltInClass.warlock, 16),
    (BuiltInClass.wizard, 20),
  ]) {
    testWidgets(
      'Apply and save a suggested level $level ${selected.label} through the form',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(900, 1850);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        Character? saved;
        await routes.open(
          tester,
          const QuickCharacterCreator(),
          (hero) => saved = hero,
        );
        await tester.enterText(
          find.byKey(const ValueKey('quick-name')),
          'River',
        );
        if (selected != BuiltInClass.fighter) {
          await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
          await helpers.tap(tester, find.text(selected.label).last);
        }
        await levels.level(tester, level, selected: selected.name);
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-${selected.name}-suggestion')),
        );
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-review')),
        );
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-create')),
        );
        final expected = buildSuggestion(selected, level);
        expect(saved!.level, level);
        expect(saved!.name, 'River');
        expect(saved!.subclasses, expected.subclasses);
        expect(saved!.abilityScores, expected.abilityScores);
        expect(saved!.maxHp, expected.maxHp);
        expect(
          saved!.spells.map((s) => s.id),
          expected.spells.map((s) => s.id),
        );
        expect(saved!.epicBoon, isNull);
      },
    );
  }
  testWidgets('Level 19 can change, defer and commit a single Epic Boon', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(950, 1850);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    Character? saved;
    await routes.open(
      tester,
      const QuickCharacterCreator(),
      (hero) => saved = hero,
    );
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Cairn');
    await levels.level(tester, 19);
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-fighter-suggestion')),
    );
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    final boon = find.byKey(const ValueKey('quick-boon'));
    await quick.scrollTap(tester, boon);
    expect(find.text('Boon of Spell Recall'), findsNothing);
    await helpers.tap(tester, find.text('Boon of Combat Prowess'));
    await helpers.tap(tester, find.text('Strength · 20 → 21'));
    expect(find.text('Boon of Combat Prowess · Strength +1'), findsOneWidget);
    await helpers.tap(tester, find.text('Remove Epic Boon'));
    await helpers.tap(tester, boon);
    await helpers.tap(tester, find.text('Boon of Fate'));
    await helpers.tap(tester, find.text('Strength · 20 → 21'));
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
    expect(saved!.epicBoon, EpicBoon.fate);
    expect(saved!.scoreFor(Ability.strength), 21);
    expect(
      saved!.resources.where(
        (resource) => resource.id == boonOfFateResource.id,
      ),
      hasLength(1),
    );
  });

  for (final selected in BuiltInClass.values) {
    test(
      'Suggestions are legal at every supported starting level: ${selected.label}',
      () {
        for (final level in quickStartingLevels(selected)) {
          final hero = buildSuggestion(selected, level);
          expect(hero.level, level);
          expect(hero.currentHp, hero.maxHp);
          expect(
            hero.features
                .where((feat) => feat.name == 'Ability Score Improvement')
                .length,
            selected.abilityImprovementLevels.where((n) => n <= level).length,
          );
        }
      },
    );
  }
  testWidgets('Fighter can apply the full suggested Champion then save', (
    tester,
  ) async {
    Character? saved;
    await routes.open(
      tester,
      const QuickCharacterCreator(),
      (hero) => saved = hero,
    );
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Cairn');
    await levels.level(tester, 4);
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-fighter-suggestion')),
    );
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
    expect(saved!.name, 'Cairn');
    expect(saved!.subclasses, {'Fighter': 'Champion'});
    expect(saved!.scoreFor(Ability.strength), 19);
    expect(saved!.maxHp, 40);
  });
}
