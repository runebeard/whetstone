import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_spells.dart';
import 'package:whetstone/content/wizard_signature_spells.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/screens/quick_spell_choices.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_two_test.dart' as routes;

import 'draconic_spell_grants_test.dart' as helpers;

Future<void> reviewSpellChoices(
  WidgetTester tester,
  List<String> needed,
  List<String> resolved,
) async {
  await helpers.tap(tester, find.byTooltip('Preview level-up'));
  final review = find.byKey(const ValueKey('advancement-outstanding-choices'));
  final summary = review.evaluate().isEmpty
      ? ''
      : tester.widget<Text>(review).data!;
  for (final pick in needed) {
    expect(summary, contains(pick));
  }
  for (final pick in resolved) {
    expect(summary, isNot(contains(pick)));
  }
  await helpers.tap(tester, find.text('Back to choices'));
}

void main() {
  testWidgets(
    'Wizard level 20 fills Signature Spells and an empty mastery tier without overwriting the first',
    (tester) async {
      final before = builds.buildSuggestion(BuiltInClass.wizard, 19);
      final pending = QuickSpellChoices();
      final known = pending.masteryOptions(before, 1).first;
      final next = pending.masteryOptions(before, 2).first;
      final base = before.copyWith(wizardMasteredSpellIds: {known.id});
      Character? result;
      await routes.open(
        tester,
        CharacterAdvancement(character: base),
        (v) => result = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '20',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await reviewSpellChoices(
        tester,
        ['Spell Mastery · Level 2', 'Signature Spells · 2 open'],
        ['Spell Mastery · Level 1'],
      );
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-mastery-2')),
      );
      await helpers.tap(tester, find.text(next.name).last);
      expect(find.byKey(const ValueKey('quick-mastery-1')), findsNothing);
      final selected = pending
          .signatureOptions(base.copyWith(level: 20))
          .take(2)
          .toList();
      expect(selected, hasLength(2));
      for (final spell in selected) {
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-signature')),
        );
        await helpers.tap(tester, find.text(spell.name).last);
      }
      await reviewSpellChoices(tester, [], [
        'Spell Mastery',
        'Signature Spells',
      ]);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(result!.toJson());
      expect(saved.wizardMasteredSpellIds, {known.id, next.id});
      expect(
        saved.wizardSignatureSpells.map((s) => s.id),
        unorderedEquals(selected.map((s) => s.id)),
      );
      for (final spell in selected) {
        expect(
          saved.resources.where((r) => r.id == signatureSpellResourceId(spell)),
          hasLength(1),
        );
      }
      expect(saved.currentHp, base.currentHp);
    },
  );

  testWidgets(
    'Warlock 13 gains a seventh-tier Arcanum while the sixth stays locked',
    (tester) async {
      final base = builds.buildSuggestion(BuiltInClass.warlock, 12);
      final prior = QuickSpellChoices()
        ..arcana[6] = mysticArcanumOptions(6).first;
      final hero = prior.applyTo(base)!;
      Character? result;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => result = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '13',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await reviewSpellChoices(
        tester,
        ['Mystic Arcanum · Level 7'],
        ['Mystic Arcanum · Level 6'],
      );
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-arcanum-7')),
      );
      expect(find.byKey(const ValueKey('quick-arcanum-6')), findsNothing);
      final name = mysticArcanumOptions(7).first;
      await helpers.tap(tester, find.text(name).last);
      await reviewSpellChoices(tester, [], ['Mystic Arcanum']);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(result!.toJson());
      expect(
        saved.spells.where((s) => s.isMysticArcanum).map((s) => s.name),
        unorderedEquals([prior.arcana[6], name]),
      );
      expect(saved.currentHp, hero.currentHp);
      expect(prior.addEarnedChoices(saved), isNull);
    },
  );
}
