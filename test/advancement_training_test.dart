import 'ranger_training_test.dart' as ranger;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_training.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'rogue_expertise_test.dart' as heroes;

void main() {
  test(
    'Primal Knowledge and Scholar use class levels and retain legacy grants',
    () {
      final base = heroes.rogue().copyWith(
        characterClass: 'Barbarian',
        level: 5,
        additionalClassLevels: {'Wizard': 2},
      );
      final skill = ClassTraining.primal.options(base).first.id;
      expect(ClassTraining.primal.accepts(base, {'arcana'}), isFalse);
      final primal = ClassTraining.primal.apply(base, {skill});
      expect(ClassTraining.primal.pending(primal), isFalse);
      expect(ClassTraining.primal.pending(base.copyWith(level: 4)), isFalse);
      expect(ClassTraining.scholar.accepts(primal, {'stealth'}), isFalse);
      final trained = ClassTraining.scholar.apply(primal, {'history'});
      final restored = Character.fromJson(trained.toJson());
      expect(restored.skillProficiencies[skill], SkillProficiency.proficient);
      expect(
        restored.skillProficiencies['history'],
        SkillProficiency.expertise,
      );
      expect(ClassTraining.scholar.pending(restored), isFalse);
      expect(
        ClassTraining.scholar.pending(
          base.copyWith(additionalClassLevels: {'Wizard': 1}),
        ),
        isFalse,
      );
    },
  );

  testWidgets(
    'Rogue language selection is reversed when the draft is cancelled',
    (tester) async {
      final hero = heroes.rogue();
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-rogue-language')),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Draconic'),
      );
      expect(find.text('Thieves’ Cant · Draconic'), findsOneWidget);
      await helpers.tap(tester, find.byTooltip('Undo Rogue language'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.additionalLanguages, hero.additionalLanguages);
    },
  );

  testWidgets(
    'Ranger 9 restores both training choices with languages and no duplicated Expertise',
    (tester) async {
      final hero = ranger.ranger(8);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '9',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-ranger-training-2')),
      );
      await ranger.pick(tester, 'expertise', 'perception');
      await ranger.pick(tester, 'language', 'Draconic');
      await ranger.pick(tester, 'language', 'Sylvan');
      await helpers.tap(tester, find.text('Confirm Ranger training'));
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-ranger-training-9')),
      );
      expect(
        find.byKey(const ValueKey('ranger-expertise-perception')),
        findsNothing,
      );
      await ranger.pick(tester, 'expertise', 'nature');
      await ranger.pick(tester, 'expertise', 'survival');
      await helpers.tap(tester, find.text('Confirm Ranger training'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final restored = Character.fromJson(saved!.toJson());
      expect(restored.additionalLanguages, containsAll(['Sylvan', 'Draconic']));
      for (final id in ['nature', 'survival', 'perception', 'stealth']) {
        expect(restored.skillProficiencies[id], SkillProficiency.expertise);
      }
    },
  );
  testWidgets(
    'Rogue can claim both missed tiers and reopen with four distinct choices',
    (tester) async {
      final hero = heroes.rogue(level: 5);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      Future<void> choose(String name, List<String> skills) async {
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('advancement-training-$name')),
        );
        for (final skill in skills) {
          await helpers.tap(
            tester,
            find.widgetWithText(CheckboxListTile, skill),
          );
        }
        await helpers.tap(tester, find.text('Confirm two Expertise skills'));
      }

      await choose('rogueOne', ['Arcana', 'History']);
      await choose('rogueSix', ['Medicine', 'Nature']);
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      final display = tester
          .widget<Text>(
            find.byKey(const ValueKey('advancement-dnd-level-grants')),
          )
          .data!
          .split('\n');
      for (final name in ['Arcana', 'History', 'Medicine', 'Nature']) {
        expect(display, contains('Expertise · $name'));
        expect(display, isNot(contains('Skill proficiency · $name')));
      }
      expect(display, isNot(contains('Expertise · Stealth')));
      expect(saved, isNull);
      await helpers.tap(tester, find.text('Back to choices'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final restored = Character.fromJson(saved!.toJson());
      expect(ClassTraining.next(restored, 'Rogue'), isNull);
      for (final skill in [
        'arcana',
        'history',
        'medicine',
        'nature',
        'stealth',
      ]) {
        expect(restored.skillProficiencies[skill], SkillProficiency.expertise);
      }
      expect(
        restored.skillProficiencies['religion'],
        SkillProficiency.proficient,
      );
    },
  );

  test(
    'Lore training can supply Expertise without reusing a skill across tiers',
    () {
      final hero = heroes.rogue().copyWith(
        characterClass: 'Bard',
        level: 9,
        subclasses: {'Bard': 'College of Lore'},
      );
      final bonus = ClassTraining.lore
          .options(hero)
          .take(3)
          .map((s) => s.id)
          .toSet();
      final trained = ClassTraining.lore.apply(hero, bonus);
      expect(ClassTraining.lore.pending(trained), isFalse);
      final choices = bonus.take(2).toSet();
      expect(ClassTraining.bardNine.accepts(trained, choices), isFalse);
      final first = ClassTraining.bardTwo.apply(trained, choices);
      expect(ClassTraining.bardNine.accepts(first, choices), isFalse);
      final last = ClassTraining.bardNine.apply(first, {'history', 'nature'});
      expect(
        ClassTraining.next(Character.fromJson(last.toJson()), 'Bard'),
        isNull,
      );
      expect(
        ClassTraining.lore.pending(hero.copyWith(subclasses: {})),
        isFalse,
      );
      expect(ClassTraining.bardNine.pending(hero.copyWith(level: 8)), isFalse);
    },
  );
}
