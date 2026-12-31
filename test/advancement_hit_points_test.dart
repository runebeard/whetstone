import 'package:whetstone/models/character.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;

import 'package:whetstone/screens/character_advancement.dart';
import 'quick_create_level_two_test.dart' as routes;

import 'package:whetstone/models/ability.dart';
import 'package:whetstone/widgets/advancement_hit_points.dart';

void main() {
  testWidgets(
    'manual HP method survives ordinary edits and becomes the next draft default',
    (tester) async {
      final original = builds.buildSuggestion(BuiltInClass.wizard, 3);
      final old = original.toJson()..remove('hitPointMethod');
      expect(Character.fromJson(old).hitPointMethod, HitPointMethod.average);
      final imported = Character.fromJson({
        ...old,
        'hitPointMethod': 'manual',
      }).copyWith(name: 'Table roll');
      final loaded = Character.fromJson(imported.toJson());
      expect(loaded.hitPointMethod, HitPointMethod.manual);
      expect(loaded.maxHp, original.maxHp);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: loaded),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '4',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-hit-point-method')),
      );
      await helpers.tap(tester, find.text('Average').last);
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved!.hitPointMethod, HitPointMethod.average);
      expect(saved!.maxHp, greaterThan(loaded.maxHp));
      expect(saved!.toJson().containsKey('hitPointMethod'), isFalse);
    },
  );

  test(
    'advancement grants at least one HP per die even for low Constitution',
    () {
      expect(advancementHitPoints(-4, 1), 1);
      expect(advancementHitPoints(-4, 5), 1);
      expect(advancementHitPoints(2, 8), 10);
      expect(validDie('0', 6), isNull);
      expect(validDie('7', 6), isNull);
      expect(validDie('3.5', 6), isNull);
      expect(validDie(' 6 ', 6), 6);
    },
  );

  testWidgets(
    'two class gains use their respective dice, protect manual totals on cancel and save rolled HP once',
    (tester) async {
      final base = builds.buildSuggestion(BuiltInClass.sorcerer, 3);
      final hero = base.copyWith(
        level: 6,
        additionalClassLevels: {'Warlock': 3},
        subclasses: {
          ...base.subclasses,
          'Warlock': BuiltInClass.warlock.basicRulesSubclass,
        },
        abilityScores: {
          ...base.abilityScores,
          Ability.charisma: 16,
          Ability.constitution: 14,
        },
        currentHp: 4,
      );
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '8',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final warlock = find.byKey(const ValueKey('advancement-class-warlock'));
      await quick.scrollTap(tester, warlock);
      await tester.enterText(warlock, '4');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-hit-point-method')),
      );
      await helpers.tap(tester, find.text('Manual / Rolled').last);
      final button = find.text('Enter rolls and apply proficiency');
      await quick.scrollTap(tester, button);
      final first = find.byKey(
        const ValueKey('advancement-hp-roll-sorcerer-4'),
      );
      final second = find.byKey(
        const ValueKey('advancement-hp-roll-warlock-4'),
      );
      final use = find.byKey(const ValueKey('advancement-confirm-rolls'));
      await tester.enterText(first, '7');
      await tester.enterText(second, '8');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(use).onPressed, isNull);
      await helpers.tap(tester, find.text('Cancel'));
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('advancement-max-hp')),
            )
            .controller!
            .text,
        '${hero.maxHp}',
      );
      await quick.scrollTap(tester, button);
      await tester.enterText(first, '2');
      await tester.enterText(second, '8');
      await tester.pumpAndSettle();
      await helpers.tap(tester, use);
      expect(saved, isNull);
      await tester.enterText(warlock, '3');
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      expect(find.textContaining('Review Hit Dice'), findsOneWidget);
      await helpers.tap(tester, find.text('Back to choices'));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved, isNull);
      expect(find.textContaining('Review Hit Dice'), findsOneWidget);
      await tester.enterText(warlock, '4');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final reload = Character.fromJson(saved!.toJson());
      // Rolled 2 and 8 plus two +2 Constitution bonuses and exactly one
      // Sorcerer tier of Draconic Resilience. Warlock does not add a second.
      expect(reload.maxHp, hero.maxHp + 14 + hero.originHpPerLevel * 2 + 1);
      expect(reload.draconicHpBonus, 4);
      expect(reload.hitPointMethod, HitPointMethod.manual);
      expect(reload.currentHp, 4);
      expect(reload.proficiencyBonus, 3);
    },
  );
}
