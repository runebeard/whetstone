import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/advancement_grants.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  for (final type in BuiltInClass.values) {
    test(
      '${type.label} only reports the new subclass and new automatic spell grants once',
      () {
        final hero = builds.buildSuggestion(type, 3);
        final before = hero.copyWith(
          level: 2,
          subclasses: {},
          spells: [],
          resources: [],
        );
        final after = before.copyWith(
          level: 3,
          subclasses: hero.subclasses,
          resources: type.classResources(
            3,
            charismaModifier: 2,
            subclass: type.basicRulesSubclass,
          ),
        );
        final delta = newClassGrants(before, after);
        expect(delta, contains('${type.label} · ${type.basicRulesSubclass}'));
        expect(
          newClassGrants(after, Character.fromJson(after.toJson())),
          isEmpty,
        );
        final earlier = withBuiltInSpellGrants(
          before,
        ).spells.map((s) => s.id).toSet();
        for (final spell in withBuiltInSpellGrants(after).spells) {
          if (spell.isClassGrant && !earlier.contains(spell.id)) {
            expect(delta.join(', '), contains(spell.name));
          }
        }
      },
    );
  }
  test(
    'a split level does not activate a primary subclass early or stack Extra Attack',
    () {
      final draft = builds
          .buildSuggestion(BuiltInClass.fighter, 3)
          .copyWith(
            level: 6,
            additionalClassLevels: {'Ranger': 4},
            subclasses: {'Ranger': 'Hunter'},
          );
      final leveled = draft.copyWith(
        level: 7,
        additionalClassLevels: {'Ranger': 5},
      );
      expect(
        newClassGrants(draft, leveled),
        contains('Extra Attack · 2 attacks'),
      );
      expect(
        newClassGrants(draft, leveled).join(),
        isNot(contains('Champion')),
      );
      final champion = leveled.copyWith(
        level: 10,
        subclasses: {'Ranger': 'Hunter', 'Fighter': 'Champion'},
      );
      final gains = newClassGrants(leveled, champion).join();
      expect(gains, contains('Champion critical range'));
      expect(gains, isNot(contains('Extra Attack')));
      expect(gains, isNot(contains('Hunter’s Prey')));
    },
  );
  testWidgets(
    'advancement preview displays level gains without editing the original',
    (tester) async {
      final hero = builds.buildSuggestion(BuiltInClass.fighter, 3);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      final grants = tester.widget<Text>(
        find.byKey(const ValueKey('advancement-dnd-level-grants')),
      );
      expect(grants.data, contains('Extra Attack · 2 attacks'));
      expect(grants.data, isNot(contains('Champion critical range')));
      await helpers.tap(tester, find.text('Back to choices'));
      expect(saved, isNull);
      expect(hero.level, 3);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.attacksPerAction, 2);
    },
  );
}
