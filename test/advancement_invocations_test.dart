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
