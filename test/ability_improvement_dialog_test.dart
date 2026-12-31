import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as flow;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_level_three_test.dart' as quick;

Future<void> levelFour(WidgetTester tester) async {
  await tester.enterText(find.byKey(const ValueKey('advancement-level')), '4');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await flow.scrollTap(tester, find.text('Apply level-up HP and proficiency'));
  await flow.scrollTap(tester, find.text('Choose Ability Score Improvement'));
}

Future<void> select(WidgetTester tester, String key, String label) async {
  await helpers.tap(tester, find.byKey(ValueKey(key)));
  await helpers.tap(tester, find.text(label).last);
}

void main() {
  for (final (total, wizardLevels) in [(5, 1), (7, 4)]) {
    testWidgets(
      'Only prior Fighter training can qualify for Wizard · allocation $total / $wizardLevels',
      (tester) async {
        final fighter = quick.third(BuiltInClass.fighter);
        final original = fighter.copyWith(
          abilityScores: {
            ...fighter.abilityScores,
            Ability.intelligence: 12,
            Ability.strength: 14,
          },
        );
        Character? result;
        await routes.open(
          tester,
          CharacterAdvancement(character: original),
          (v) => result = v,
        );
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          total.toString(),
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Additional class levels'));
        final field = find.byKey(const ValueKey('advancement-class-wizard'));
        await flow.scrollTap(tester, field);
        await tester.enterText(field, wizardLevels.toString());
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await flow.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
        await flow.scrollTap(
          tester,
          find.text('Choose Ability Score Improvement'),
        );
        await select(tester, 'asi-first', 'Intelligence (12)');
        await select(tester, 'asi-second', 'Intelligence (12)');
        await helpers.tap(tester, find.text('Apply Ability Increase'));
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        expect(
          find.byKey(const ValueKey('multiclass-level-up-guidance')),
          findsOneWidget,
        );
        expect(find.text('Wizard · ${wizardLevels}d6'), findsOneWidget);
        expect(
          find.text('Fighter · ${total - wizardLevels}d10'),
          findsOneWidget,
        );
        expect(
          find.text('Multiclassing requires Intelligence 13 for Wizard.'),
          wizardLevels == 4 ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Entry requirements met · Wizard'),
          wizardLevels == 4 ? findsNothing : findsOneWidget,
        );
        await helpers.tap(tester, find.text('Back to choices'));
        expect(result, isNull);
        await flow.scrollTap(tester, find.text('Save Advancement'));
        if (wizardLevels == 4) {
          expect(result, isNull);
          expect(
            find.text('Multiclassing requires Intelligence 13 for Wizard.'),
            findsOneWidget,
          );
          return;
        }
        final saved = Character.fromJson(result!.toJson());
        expect(saved.scoreFor(Ability.intelligence), 14);
        expect(saved.levelInClass('Fighter'), 4);
        expect(saved.levelInClass('Wizard'), 1);
        expect(saved.claimedImprovements, {'Fighter 4'});
        expect(saved.currentHp, original.currentHp);
        expect(saved.origin!.toJson(), original.origin!.toJson());
      },
    );
  }

  testWidgets(
    'Unspent Fighter 4 and 6 choices survive reload and spend exactly once',
    (tester) async {
      final base = quick.third(BuiltInClass.fighter);
      Character? saved;
      Future<void> open(Character hero) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await routes.open(
          tester,
          CharacterAdvancement(character: hero),
          (v) => saved = v,
        );
      }

      await open(base);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await flow.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await flow.scrollTap(tester, find.text('Save Advancement'));
      final six = Character.fromJson(saved!.toJson());
      expect(six.pendingImprovements, {'Fighter 4', 'Fighter 6'});
      await open(six);
      await flow.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Alert'));
      await flow.scrollTap(tester, find.text('Save Advancement'));
      final one = Character.fromJson(saved!.toJson());
      expect(one.pendingImprovements, {'Fighter 6'});
      expect(one.level, 6);
      expect(one.hasOriginFeat('alert'), true);
      await open(one);
      await flow.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Tough'));
      await flow.scrollTap(tester, find.text('Save Advancement'));
      final done = Character.fromJson(saved!.toJson());
      expect(done.pendingImprovements, isEmpty);
      expect(done.toJson().containsKey('pendingImprovements'), false);
      expect(done.hasOriginFeat('alert'), isTrue);
      expect(done.maxHp, six.maxHp + 12);
      expect(done.initiativeModifier, one.initiativeModifier);
      expect(done.currentHp, six.currentHp);
      expect(done.level, 6);
      expect(done.claimedImprovements, {'Fighter 4', 'Fighter 6'});
      // A corrected class allocation may cross the same tier a second time.
      saved = null;
      await open(done.copyWith(level: 5));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      FocusScope.of(
        tester.element(find.byType(CharacterAdvancement)),
      ).unfocus();
      await tester.pumpAndSettle();
      await flow.scrollTap(
        tester,
        find.text('Choose Ability Score Improvement'),
      );
      expect(find.text('Ability Score Improvement'), findsNothing);
      expect(
        find.text(
          'Enter a level that grants another Ability Score Improvement.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await flow.scrollTap(tester, find.text('Save Advancement'));
      final again = Character.fromJson(saved!.toJson());
      expect(again.level, 6);
      expect(again.pendingImprovements, isEmpty);
      expect(again.claimedImprovements, done.claimedImprovements);
      expect(again.abilityScores, done.abilityScores);
      expect(again.hasOriginFeat('tough'), isTrue);
      expect(again.hasOriginFeat('alert'), isTrue);
    },
  );

  testWidgets('Removing a prerequisite requires undoing Grappler first', (
    tester,
  ) async {
    final fighter = quick.third(BuiltInClass.fighter);
    final initial = fighter.copyWith(
      abilityScores: {
        ...fighter.abilityScores,
        Ability.strength: 12,
        Ability.dexterity: 11,
      },
    );
    await routes.open(tester, CharacterAdvancement(character: initial), (_) {});
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '6',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await flow.scrollTap(tester, find.text('Choose Ability Score Improvement'));
    await select(tester, 'asi-first', 'Strength (12)');
    await select(tester, 'asi-second', 'Strength (12)');
    await helpers.tap(tester, find.text('Apply Ability Increase'));
    await flow.scrollTap(
      tester,
      find.byKey(const ValueKey('advancement-grappler')),
    );
    await helpers.tap(tester, find.textContaining('Strength +1 ·').last);
    expect(
      tester
          .widget<TextButton>(find.byKey(const ValueKey('undo-improvement-0')))
          .onPressed,
      isNull,
    );
    await flow.scrollTap(
      tester,
      find.byKey(const ValueKey('undo-improvement-1')),
    );
    expect(find.text('Grappler · One improvement used'), findsNothing);
    expect(find.text('Strength +2'), findsOneWidget);
  });

  testWidgets(
    'Fighter can revise one of two improvements without losing Grappler',
    (tester) async {
      final fighter = quick.third(BuiltInClass.fighter);
      final initial = fighter.copyWith(
        abilityScores: {
          ...fighter.abilityScores,
          Ability.strength: 14,
          Ability.dexterity: 17,
          Ability.constitution: 14,
        },
      );
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: initial),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await flow.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await flow.scrollTap(
        tester,
        find.text('Choose Ability Score Improvement'),
      );
      await select(tester, 'asi-first', 'Constitution (14)');
      await select(tester, 'asi-second', 'Constitution (14)');
      await helpers.tap(tester, find.text('Apply Ability Increase'));
      await flow.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-grappler')),
      );
      await helpers.tap(tester, find.textContaining('Strength +1 ·').last);
      expect(find.text('Improvements used · 2 of 2'), findsOneWidget);
      await flow.scrollTap(
        tester,
        find.byKey(const ValueKey('undo-improvement-0')),
      );
      expect(find.text('Improvements used · 1 of 2'), findsOneWidget);
      await flow.scrollTap(
        tester,
        find.text('Choose Ability Score Improvement'),
      );
      await select(tester, 'asi-first', 'Dexterity (17)');
      await select(tester, 'asi-second', 'Constitution (14)');
      await helpers.tap(tester, find.text('Apply Ability Increase'));
      await flow.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.hasGrappler, isTrue);
      expect(saved!.scoreFor(Ability.constitution), 15);
      expect(saved!.scoreFor(Ability.dexterity), 18);
      expect(saved!.currentHp, initial.currentHp);
    },
  );

  for (final (width, scale) in [(320.0, 1.6), (360.0, 2.0)]) {
    testWidgets(
      'ability dialog scrolls and saves two CON points at width $width scale $scale',
      (tester) async {
        tester.view.physicalSize = Size(width, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final initial = quick.third(BuiltInClass.ranger);
        Character? saved;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async =>
                      saved = await Navigator.push<Character>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CharacterAdvancement(character: initial),
                        ),
                      ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await helpers.tap(tester, find.text('Open'));
        await levelFour(tester);
        expect(find.text('Ability Score Improvement'), findsOneWidget);
        await select(tester, 'asi-first', 'Constitution (14)');
        await select(tester, 'asi-second', 'Constitution (14)');
        await helpers.tap(tester, find.text('Apply Ability Increase'));
        await flow.scrollTap(tester, find.text('Save Advancement'));
        expect(saved!.level, 4);
        expect(saved!.scoreFor(Ability.constitution), 16);
        expect(saved!.maxHp, 44);
        expect(saved!.currentHp, initial.currentHp);
        expect(saved!.origin!.toJson(), initial.origin!.toJson());
        expect(saved!.subclasses, initial.subclasses);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'ASI cancellation leaves scores unchanged and a fresh choice unassigned',
    (tester) async {
      final initial = quick.third(BuiltInClass.ranger);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: initial),
        (v) => saved = v,
      );
      await levelFour(tester);
      await select(tester, 'asi-first', 'Dexterity (17)');
      await helpers.tap(tester, find.text('Cancel'));
      expect(saved, isNull);
      expect(initial.scoreFor(Ability.dexterity), 17);
      await flow.scrollTap(
        tester,
        find.text('Choose Ability Score Improvement'),
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Apply Ability Increase'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Cancel'));
      await flow.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.abilityScores, initial.abilityScores);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'ASI rejects a doubled 19 and permits a split increase capped at twenty',
    (tester) async {
      final initial = quick
          .third(BuiltInClass.ranger)
          .copyWith(
            abilityScores: {
              ...quick.third(BuiltInClass.ranger).abilityScores,
              Ability.dexterity: 19,
            },
          );
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: initial),
        (v) => saved = v,
      );
      await levelFour(tester);
      await select(tester, 'asi-first', 'Dexterity (19)');
      await select(tester, 'asi-second', 'Dexterity (19)');
      expect(find.text('An ability score cannot exceed 20.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Apply Ability Increase'),
            )
            .onPressed,
        isNull,
      );
      await select(tester, 'asi-second', 'Wisdom (14)');
      await helpers.tap(tester, find.text('Apply Ability Increase'));
      await flow.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.scoreFor(Ability.dexterity), 20);
      expect(saved!.scoreFor(Ability.wisdom), 15);
      expect(tester.takeException(), isNull);
    },
  );
}
