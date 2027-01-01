import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'quick_warlock_progression_test.dart' as source;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  testWidgets(
    'Warlock gains one invocation replacement per class level, undo and save consume only the final draft',
    (tester) async {
      final base = source.buildWarlock(1);
      const prior = WarlockInvocation.armorOfShadows;
      const replacement = WarlockInvocation.pactOfTheChain;
      final hero = withBuiltInSpellGrants(
        base.copyWith(
          features: [prior.feature],
          initiallyPinnedActionKeys: {'spell:${prior.spellId}'},
        ),
      );
      var changed = hero;
      var live = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: live,
            onCharacterChanged: (v) => changed = v,
            onSessionChanged: (v) => live = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      final level = find.byKey(const ValueKey('advancement-level'));
      final swap = find.byKey(const ValueKey('advancement-swap-invocation'));
      expect(swap, findsNothing);
      await tester.enterText(level, '2');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      Future<void> change() async {
        await quick.scrollTap(tester, swap);
        await helpers.tap(tester, find.text('Armor of Shadows').last);
        await helpers.tap(tester, find.text('Pact of the Chain').last);
        expect(swap, findsNothing);
        expect(knownWarlockInvocations(changed), {prior});
      }

      await change();
      await helpers.tap(
        tester,
        find.byTooltip('Undo last invocation replacement'),
      );
      await change();
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = Character.fromJson(changed.toJson());
      expect(restored.level, 2);
      expect(knownWarlockInvocations(restored), {replacement});
      expect(warlockInvocationReplacements(restored), 0);
      await routes.open(
        tester,
        CharacterAdvancement(character: restored),
        (v) {},
      );
      final learned = find.byKey(
        const ValueKey('advancement-known-invocations'),
      );
      await tester.scrollUntilVisible(
        learned,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester.widget<Text>(learned).data,
        contains(replacement.feature.name),
      );
      expect(
        tester.widget<Text>(learned).data,
        isNot(contains(prior.feature.name)),
      );
      expect(
        find.byKey(const ValueKey('advancement-swap-invocation')),
        findsNothing,
      );
      expect(restored.spells.any((s) => s.id == prior.spellId), isFalse);
      expect(restored.spells.any((s) => s.id == replacement.spellId), isTrue);
      expect(
        live.characterState.pinnedActionKeys,
        isNot(contains('spell:${prior.spellId}')),
      );
    },
  );

  testWidgets(
    'Warlock advancement checks dependencies after undo and retains the restored pact after reload',
    (tester) async {
      final hero = source.buildWarlock(4).copyWith(features: []);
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
      Future<void> open() async {
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('advancement-invocation')),
        );
      }

      Future<void> pick(String label) async {
        final item = find.widgetWithText(SimpleDialogOption, label);
        await tester.ensureVisible(item);
        await helpers.tap(tester, item);
      }

      await open();
      expect(find.text('Thirsting Blade'), findsNothing);
      await pick('Pact of the Blade');
      await open();
      expect(find.text('Pact of the Blade'), findsOneWidget);
      await pick('Thirsting Blade');
      await helpers.tap(tester, find.byTooltip('Undo Pact of the Blade'));
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved, isNull);
      expect(
        find.textContaining('Review Eldritch Invocations'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.byTooltip('Undo Thirsting Blade'));
      await open();
      await pick('Pact of the Blade');
      await open();
      await pick('Thirsting Blade');
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = Character.fromJson(saved!.toJson());
      expect(knownWarlockInvocations(restored), {
        WarlockInvocation.pactOfTheBlade,
        WarlockInvocation.thirstingBlade,
      });
      expect(knownWarlockInvocations(hero), isEmpty);
    },
  );
}
