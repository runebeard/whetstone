import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/metamagic.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/widgets/metamagic_dialog.dart';
import 'metamagic_test.dart' as source;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  for (final (tier, rank, keep) in [(10, 9, 2), (2, 1, 0)]) {
    testWidgets(
      'Correcting Sorcerer $tier to $rank requires an explicit choice of retained Metamagic',
      (tester) async {
        final known = {
          Metamagic.quickened,
          Metamagic.subtle,
          if (tier == 10) ...[Metamagic.careful, Metamagic.distant],
        };
        final hero = source
            .sorcerer(level: tier)
            .copyWith(metamagicOptions: known);
        Character? saved;
        await routes.open(
          tester,
          CharacterAdvancement(character: hero),
          (v) => saved = v,
        );
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          rank.toString(),
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final save = find.byKey(const ValueKey('save-advancement'));
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        expect(find.textContaining('Metamagic · Remove 2'), findsOneWidget);
        await helpers.tap(tester, find.text('Back to choices'));
        await helpers.tap(tester, save);
        expect(saved, isNull);
        expect(find.textContaining('Review Metamagic choices'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('advancement-metamagic')),
        );
        for (final option in [Metamagic.quickened, Metamagic.subtle]) {
          await helpers.tap(
            tester,
            find.byKey(ValueKey('metamagic-${option.name}')),
          );
        }
        await helpers.tap(tester, find.text('Save Metamagic'));
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        expect(find.textContaining('Metamagic · Remove 2'), findsNothing);
        final loss = tester
            .widget<Text>(
              find.byKey(const ValueKey('advancement-removed-benefits')),
            )
            .data!;
        expect(loss, contains('Metamagic · Quickened Spell'));
        expect(loss, contains('Metamagic · Subtle Spell'));
        expect(loss, isNot(contains('Metamagic · Careful Spell')));
        await helpers.tap(tester, find.text('Back to choices'));
        expect(saved, isNull);
        await helpers.tap(tester, save);
        final restored = Character.fromJson(saved!.toJson());
        expect(restored.metamagicOptions, hasLength(keep));
        for (final option in restored.metamagicOptions) {
          expect(restored.knowsMetamagic(option), isTrue);
        }
        expect(hero.metamagicOptions, hasLength(keep + 2));
      },
    );
  }

  test(
    'Metamagic limits replacement separately from the increased capacity',
    () {
      const original = {Metamagic.subtle, Metamagic.quickened};
      const fresh = {Metamagic.careful, Metamagic.distant};
      expect(validMetamagicChange(original, fresh, 4, 1), isFalse);
      expect(validMetamagicChange(original, fresh, 4, 2), isTrue);
      expect(
        validMetamagicChange(original, {...original, ...fresh}, 4, 1),
        isTrue,
      );
      expect(
        validMetamagicChange(original, {...original, ...fresh}, 2, 3),
        isFalse,
      );
      expect(validMetamagicChange(original, {}, 0, -1), isTrue);
    },
  );
  testWidgets(
    'Sorcerer 10 learns two more options and level corrections reject stale picks',
    (tester) async {
      final hero = source.sorcerer(level: 9);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      Future<void> changeLevel(String n) async {
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          n,
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }

      await changeLevel('10');
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-metamagic')),
      );
      for (final id in ['careful', 'distant']) {
        await helpers.tap(tester, find.byKey(ValueKey('metamagic-$id')));
      }
      await helpers.tap(tester, find.text('Save Metamagic'));
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('advancement-level')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await changeLevel('9');
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved, isNull);
      expect(find.textContaining('Review Metamagic choices'), findsOneWidget);
      await changeLevel('10');
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = Character.fromJson(saved!.toJson());
      expect(restored.metamagicOptions, {
        ...hero.metamagicOptions,
        Metamagic.careful,
        Metamagic.distant,
      });
      expect(hero.metamagicOptions, hasLength(2));
    },
  );
}
