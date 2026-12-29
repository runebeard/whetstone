import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_spells.dart';
import 'package:whetstone/content/wizard_signature_spells.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/screens/quick_spell_choices.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_level_three_test.dart' as levels;
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  test(
    'Arcanum unlocks at each Warlock threshold and does not silently survive a class change',
    () {
      for (final level in [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]) {
        final hero = builds.buildSuggestion(BuiltInClass.warlock, level);
        final choices = QuickSpellChoices();
        for (final tier in [6, 7, 8, 9]) {
          choices.arcana[tier] = mysticArcanumOptions(tier).first;
          final result = choices.applyTo(hero);
          if (level < tier * 2 - 1) {
            expect(result, isNull);
            choices.arcana.remove(tier);
          } else {
            expect(
              result!.spells.where((s) => s.isMysticArcanum && s.level == tier),
              hasLength(1),
            );
          }
        }
        final saved = Character.fromJson(choices.applyTo(hero)!.toJson());
        expect(
          saved.spells.where((s) => s.isMysticArcanum).map((s) => s.level),
          unorderedEquals(warlockArcanumTiers(level)),
        );
        expect(hero.spells.where((s) => s.isMysticArcanum), isEmpty);
        if (choices.arcana.isNotEmpty) {
          expect(
            choices.applyTo(
              builds.buildSuggestion(BuiltInClass.fighter, level),
            ),
            isNull,
          );
        }
      }
    },
  );

  test(
    'Detailed spellbook edits invalidate missing mastery and signature grants',
    () {
      final wizard = builds.buildSuggestion(BuiltInClass.wizard, 20);
      final choices = QuickSpellChoices();
      final signature = choices.signatureOptions(wizard).first;
      choices.signatures.add(signature.id);
      final mastered = choices.masteryOptions(wizard, 1).first;
      choices.mastery[1] = mastered.id;
      for (final removed in [signature, mastered]) {
        expect(
          choices.applyTo(
            wizard.copyWith(
              spells: wizard.spells.where((s) => s.id != removed.id).toList(),
            ),
          ),
          isNull,
        );
      }
      expect(
        choices.applyTo(builds.buildSuggestion(BuiltInClass.wizard, 17)),
        isNull,
      );
      expect(
        choices.applyTo(builds.buildSuggestion(BuiltInClass.wizard, 19)),
        isNull,
      );
      expect(wizard.wizardSignatureSpells, isEmpty);
      expect(wizard.wizardMasteredSpellIds, isEmpty);
    },
  );

  Future<void> review(
    WidgetTester tester,
    BuiltInClass selected,
    void Function(Character?) onSave,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1850);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await routes.open(tester, const QuickCharacterCreator(), onSave);
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Quill');
    await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
    await helpers.tap(tester, find.text(selected.label).last);
    await levels.level(tester, 20, selected: selected.name);
    await quick.scrollTap(
      tester,
      find.byKey(ValueKey('quick-${selected.name}-suggestion')),
    );
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
  }

  testWidgets(
    'Choose, replace and reset Mystic Arcanum before saving a Warlock',
    (tester) async {
      Character? saved;
      await review(tester, BuiltInClass.warlock, (value) => saved = value);
      final picker = find.byKey(const ValueKey('quick-arcanum-6'));
      final options = mysticArcanumOptions(6);
      await quick.scrollTap(tester, picker);
      await helpers.tap(tester, find.text(options.first).last);
      await helpers.tap(tester, picker);
      await helpers.tap(tester, find.text(options[1]).last);
      await helpers.tap(tester, find.text('Reset class spell choices'));
      await helpers.tap(tester, picker);
      await helpers.tap(tester, find.text(options[1]).last);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      expect(
        saved!.spells.where((s) => s.isMysticArcanum).single.name,
        options[1],
      );
    },
  );

  testWidgets(
    'Mastery and two signature grants persist through a Wizard review',
    (tester) async {
      Character? saved;
      await review(tester, BuiltInClass.wizard, (value) => saved = value);
      final wizard = builds.buildSuggestion(BuiltInClass.wizard, 20);
      final choices = QuickSpellChoices();
      for (final tier in [1, 2]) {
        final option = choices.masteryOptions(wizard, tier).first;
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-mastery-$tier')),
        );
        await helpers.tap(tester, find.text(option.name).last);
      }
      for (final option in choices.signatureOptions(wizard).take(2)) {
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('quick-signature')),
        );
        await helpers.tap(tester, find.text(option.name).last);
      }
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      final result = Character.fromJson(saved!.toJson());
      expect(result.wizardMasteredSpellIds, hasLength(2));
      expect(result.wizardSignatureSpells, hasLength(2));
      for (final spell in result.wizardSignatureSpells) {
        expect(
          result.resources.where(
            (r) => r.id == signatureSpellResourceId(spell),
          ),
          hasLength(1),
        );
      }
    },
  );
}
