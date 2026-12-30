import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';

import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_three_test.dart' as three;

void main() {
  testWidgets(
    'A Fighter can earn Skilled twice and restore six distinct proficiencies',
    (tester) async {
      final fighter = three.third(BuiltInClass.fighter);
      var hero = fighter.copyWith(
        level: 3,
        abilityScores: {...fighter.abilityScores, Ability.constitution: 15},
        maxHp: 160,
        currentHp: 130,
      );
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (value) => hero = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      expect(find.text('Choose Epic Boon'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      final selected = <String>{};
      for (var i = 0; i < 2; i++) {
        await quick.scrollTap(tester, find.text('Choose a feat instead'));
        await helpers.tap(tester, find.text('Skilled'));
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Apply training'),
              )
              .onPressed,
          isNull,
        );
        final choices = tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .take(3)
            .map((w) => (w.title as Text).data!)
            .toList();
        expect(choices, hasLength(3));
        for (final choice in choices) {
          expect(selected.add(choice), isTrue);
          await helpers.tap(tester, find.text(choice));
        }
        await helpers.tap(tester, find.text('Apply training'));
      }
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(hero.toJson());
      expect(
        saved.features.where((feature) => feature.name == 'Skilled'),
        hasLength(2),
      );
      expect(saved.pendingImprovements, isEmpty);
      expect(
        saved.skillProficiencies.length,
        fighter.skillProficiencies.length + 6,
      );
      expect(saved.currentHp, 130);
    },
  );

  testWidgets(
    'Magic Initiate at an improvement restores two cantrips and the free cast',
    (tester) async {
      final fighter = three.third(BuiltInClass.fighter);
      var hero = fighter.copyWith(
        level: 3,
        abilityScores: {...fighter.abilityScores, Ability.constitution: 15},
        maxHp: 160,
        currentHp: 130,
      );
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (value) => hero = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      expect(find.text('Choose Epic Boon'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '4',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Magic Initiate'));
      await helpers.tap(tester, find.text('Druid'));
      await helpers.tap(tester, find.text('Wisdom'));
      for (var i = 0; i < 3; i++) {
        await helpers.tap(tester, find.byType(SimpleDialogOption).first);
      }
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(hero.toJson());
      final choices = advancementMagicChoices(saved)['Druid']!;
      expect(choices.take(2), ['Druid', 'wisdom']);
      expect(choices.skip(2).toSet(), hasLength(3));
      expect(availableLessonMagicClasses(saved), isNot(contains('Druid')));
      final granted = saved.spells
          .where(
            (s) => s.id.startsWith(originGrantPrefix + advancementMagicSource),
          )
          .toList();
      expect(granted.where((s) => s.isCantrip), hasLength(2));
      expect(
        granted.every((s) => s.prepared && s.castingAbility == Ability.wisdom),
        true,
      );
      final firstLevel = granted.singleWhere((s) => s.level == 1);
      expect(
        session.characterState.resourceValues[firstLevel.freeCastResourceId],
        1,
      );
      final reduced = session.characterState.copyWith(
        resourceValues: {
          ...session.characterState.resourceValues,
          firstLevel.freeCastResourceId: 0,
        },
      );
      final spent = CharacterSession(
        characterState: reduced,
        inventory: session.inventory,
        archivedInventory: session.archivedInventory,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: saved,
            initialSession: spent,
            onCharacterChanged: (v) => hero = v,
            onSessionChanged: (v) => session = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('origin-replacement-advanceDruid-spell3')),
      );
      await helpers.tap(
        tester,
        find.byType(DropdownMenuItem<String>).hitTestable().at(1),
      );
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final after = Character.fromJson(hero.toJson());
      final replacement = after.spells.singleWhere(
        (s) =>
            s.id.startsWith(originGrantPrefix + advancementMagicSource) &&
            s.level == 1,
      );
      expect(replacement.id, isNot(firstLevel.id));
      expect(after.spells.any((s) => s.id == firstLevel.id), false);
      final restored = CharacterSession.fromJson(
        session.toJson(),
      ).characterState;
      expect(restored.resourceValues[replacement.freeCastResourceId], 0);
      expect(
        restored.resourceValues.containsKey(firstLevel.freeCastResourceId),
        false,
      );
    },
  );

  testWidgets(
    'Musician selects three new instruments and restores all training from a backup',
    (tester) async {
      final fighter = three.third(BuiltInClass.fighter);
      var hero = fighter.copyWith(
        level: 3,
        abilityScores: {...fighter.abilityScores, Ability.constitution: 15},
        maxHp: 160,
        currentHp: 130,
      );
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (value) => hero = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      expect(find.text('Choose Epic Boon'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '4',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Musician'));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Apply training'),
            )
            .onPressed,
        isNull,
      );
      final choices = tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .take(3)
          .map((w) => (w.title as Text).data!)
          .toList();
      expect(choices, hasLength(3));
      for (final choice in choices) {
        expect(fighter.toolProficiencies, isNot(contains(choice)));
        await helpers.tap(tester, find.text(choice));
      }
      await helpers.tap(tester, find.text('Apply training'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(hero.toJson());
      expect(saved.hasOriginFeat('musician'), true);
      expect(
        saved.toolProficiencies,
        containsAll([...fighter.toolProficiencies, ...choices]),
      );
      expect(saved.abilityScores, fighter.abilityScores);
    },
  );

  testWidgets(
    'Lucky gained at four retains spent points after proficiency rises and reload',
    (tester) async {
      final fighter = three.third(BuiltInClass.fighter);
      var hero = fighter.copyWith(
        level: 3,
        abilityScores: {...fighter.abilityScores, Ability.constitution: 15},
        maxHp: 160,
        currentHp: 130,
      );
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (value) => hero = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      expect(find.text('Choose Epic Boon'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '4',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Lucky'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final levelFour = Character.fromJson(hero.toJson());
      expect(levelFour.hasOriginFeat('lucky'), true);
      final luck = levelFour.resources.singleWhere(
        (r) => r.name == 'Luck Points',
      );
      expect(luck.maximum, 2);
      final spent = session.characterState.copyWith(
        resourceValues: {...session.characterState.resourceValues, luck.id: 1},
      );
      session = CharacterSession(
        characterState: spent,
        inventory: session.inventory,
        archivedInventory: session.archivedInventory,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: levelFour,
            initialSession: session,
            onCharacterChanged: (v) => hero = v,
            onSessionChanged: (v) => session = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(hero.level, 5);
      expect(hero.resources.singleWhere((r) => r.id == luck.id).maximum, 3);
      expect(
        CharacterSession.fromJson(
          session.toJson(),
        ).characterState.resourceValues[luck.id],
        2,
      );
    },
  );

  testWidgets(
    'Fighter uses two milestones on Tough and Alert and keeps the wounded session',
    (tester) async {
      final fighter = three.third(BuiltInClass.fighter);
      var hero = fighter.copyWith(
        level: 3,
        abilityScores: {...fighter.abilityScores, Ability.constitution: 15},
        maxHp: 160,
        currentHp: 130,
      );
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (value) => hero = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      expect(find.text('Choose Epic Boon'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(hero.hasOriginFeat('tough'), isFalse);
      expect(hero.hasOriginFeat('alert'), isFalse);
      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Tough'));
      await helpers.tap(tester, find.text('Choose a feat instead'));
      expect(find.text('Tough'), findsNothing);
      await helpers.tap(tester, find.text('Alert'));
      final forecast = tester
          .widget<Text>(
            find.byKey(const ValueKey('advancement-calculated-max-hp')),
          )
          .data!;

      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(hero.toJson());
      expect(saved.level, 6);
      expect(saved.hasOriginFeat('tough'), true);
      expect(saved.hasOriginFeat('alert'), true);
      expect(saved.origin?.toJson(), fighter.origin?.toJson());
      expect(
        saved.initiativeModifier,
        fighter.initiativeModifier + saved.proficiencyBonus,
      );
      expect(saved.maxHp, 160 + 3 * fighter.originHpPerLevel + 12);
      expect(
        forecast,
        'After saving · HP 130/${saved.maxHp} · Initiative +${saved.initiativeModifier}',
      );
      expect(saved.currentHp, 130);
      expect(saved.abilityScores, hero.abilityScores);
      final restored = CharacterSession.fromJson(
        session.toJson(),
      ).characterState;
      expect(restored.currentHp, 130);
      expect(restored.initiativeModifier, saved.initiativeModifier);
    },
  );
}
