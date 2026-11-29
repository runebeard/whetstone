import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/content/ranger_training.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'ranger_favored_enemy_test.dart' as marks;

Character ranger(int level) => withBuiltInSpellGrants(
  marks
      .ranger(level)
      .copyWith(
        origin: quickOrigin(BuiltInClass.ranger),
        skillProficiencies: {
          for (final id in ['athletics', 'perception', 'survival', 'nature'])
            id: SkillProficiency.proficient,
          'stealth': SkillProficiency.expertise,
        },
      ),
);
Character trained(int level) => applyRangerTraining(
  ranger(level),
  2,
  {'perception'},
  {'Draconic', 'Sylvan'},
);
Future<void> open(WidgetTester tester) async {
  await helpers.tap(tester, find.text('Profile'));
  await helpers.tap(tester, find.text('Ranger · Choose training'));
}

Future<void> pick(WidgetTester tester, String kind, String value) =>
    helpers.tap(tester, find.byKey(ValueKey('ranger-$kind-$value')));
Future<void> show(
  WidgetTester tester,
  Character c,
  CharacterSession s,
  void Function(Character) changed,
  void Function(CharacterSession) sessionChanged,
) async {
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      home: CharacterOverview(
        character: c,
        initialSession: s,
        onCharacterChanged: changed,
        onSessionChanged: sessionChanged,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

CharacterSession session(Character c) => CharacterSession(
  characterState: CharacterState.fromCharacter(
    c,
  ).copyWith(currentHp: 8, resourceValues: {favoredEnemyResourceId: 0}),
  inventory: [],
  archivedInventory: [],
);

void main() {
  test(
    'Roving and Feral Senses guidance use Ranger class level and preserve completed training',
    () {
      for (final (level, roving, senses) in [
        (5, false, false),
        (6, true, false),
        (17, true, false),
        (18, true, true),
      ]) {
        final c = withBuiltInSpellGrants(trained(level));
        expect(
          c.features.any((f) => f.id == 'whetstone:ranger:roving'),
          roving,
        );
        expect(
          c.features.any((f) => f.id == 'whetstone:ranger:feral-senses'),
          senses,
        );
        expect(c.additionalLanguages, {'Draconic', 'Sylvan'});
        expect(pendingRangerTraining(c), level >= 9 ? 9 : null);
        expect(c.origin!.speed, ranger(level).origin!.speed);
      }
    },
  );
  testWidgets('Deft Explorer dialog works with phone width and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var c = ranger(2);
    var s = session(c);
    await show(tester, c, s, (v) => c = v, (v) => s = v);
    await open(tester);
    await pick(tester, 'expertise', 'perception');
    await pick(tester, 'language', 'Draconic');
    await pick(tester, 'language', 'Undercommon');
    await helpers.tap(tester, find.text('Confirm Ranger training'));
    expect(c.additionalLanguages, {'Draconic', 'Undercommon'});
    expect(tester.takeException(), isNull);
  });
  test('Ranger milestones use class level and do not repeat a saved grant', () {
    expect(pendingRangerTraining(ranger(1)), isNull);
    expect(pendingRangerTraining(ranger(9)), 2);
    expect(pendingRangerTraining(trained(8)), isNull);
    expect(pendingRangerTraining(trained(9)), 9);
    final done = applyRangerTraining(trained(9), 9, {'nature', 'survival'}, {});
    expect(
      pendingRangerTraining(
        withBuiltInSpellGrants(Character.fromJson(done.toJson())),
      ),
      isNull,
    );
    expect(
      pendingRangerTraining(
        ranger(20).copyWith(additionalClassLevels: {'Fighter': 19}),
      ),
      isNull,
    );
    expect(
      () => applyRangerTraining(done, 9, {'nature', 'athletics'}, {}),
      throwsArgumentError,
    );
    expect(
      pendingRangerTraining(done.copyWith(level: 1).copyWith(level: 9)),
      isNull,
    );
  });
  test(
    'Deft Explorer grants one eligible Expertise and two additional languages without changing origins or pools',
    () {
      final c = ranger(2);
      final result = applyRangerTraining(
        c,
        2,
        {'perception'},
        {'Primordial', 'Undercommon'},
      );
      expect(
        result.skillProficiencies['perception'],
        SkillProficiency.expertise,
      );
      expect(result.skillProficiencies['stealth'], SkillProficiency.expertise);
      expect(result.skillProficiencies['nature'], SkillProficiency.proficient);
      expect(
        result.knownLanguages,
        containsAll([
          'Common',
          ...c.origin!.languages,
          'Primordial',
          'Undercommon',
        ]),
      );
      expect(result.origin!.toJson(), c.origin!.toJson());
      expect(result.toJson()['resources'], c.toJson()['resources']);
      expect(result.currentHp, c.currentHp);
      expect(result.abilityScores, c.abilityScores);
    },
  );
  test(
    'training rejects missing, untrained, already expert and premature selections',
    () {
      final c = ranger(9);
      for (final skills in [
        <String>{},
        {'unknown'},
        {'stealth'},
        {'arcana'},
        {'nature', 'survival'},
      ]) {
        expect(
          () => applyRangerTraining(c, 2, skills, {'Draconic', 'Sylvan'}),
          throwsArgumentError,
        );
      }
      expect(
        () => applyRangerTraining(c, 9, {'nature', 'survival'}, {}),
        throwsArgumentError,
      );
      expect(
        () => applyRangerTraining(trained(8), 9, {'nature', 'survival'}, {}),
        throwsArgumentError,
      );
      expect(
        () => applyRangerTraining(trained(9), 9, {'nature', 'perception'}, {}),
        throwsArgumentError,
      );
    },
  );
  test(
    'language choices exclude known languages and require exactly two distinct table entries',
    () {
      final c = ranger(2);
      for (final langs in [
        <String>{},
        {'Draconic'},
        {'Common', 'Sylvan'},
        {'Elvish', 'Sylvan'},
        {'Klingon', 'Sylvan'},
        {'Draconic', 'Sylvan', 'Giant'},
      ]) {
        expect(
          () => applyRangerTraining(c, 2, {'perception'}, langs),
          throwsArgumentError,
        );
      }
      expect(
        rangerLanguageOptions,
        containsAll(['Druidic', 'Thieves’ Cant', 'Primordial']),
      );
      expect(
        () => applyRangerTraining(
          trained(9),
          9,
          {'nature', 'survival'},
          {'Giant'},
        ),
        throwsArgumentError,
      );
    },
  );
  test(
    'portable export and copies preserve class training and older documents default to no additional languages',
    () {
      final c = applyRangerTraining(trained(9), 9, {'nature', 'survival'}, {});
      final saved = PortableCharacterDocument(
        character: c,
        session: session(c),
      );
      final reopened = PortableCharacterDocument.decode(saved.encode());
      expect(reopened.character.additionalLanguages, c.additionalLanguages);
      expect(
        pendingRangerTraining(reopened.character.copyWith(name: 'Renamed')),
        isNull,
      );
      expect(
        reopened.session.characterState.resourceValues[favoredEnemyResourceId],
        0,
      );
      final old = c.toJson()..remove('additionalLanguages');
      expect(Character.fromJson(old).additionalLanguages, isEmpty);
    },
  );
  testWidgets(
    'cancel and incomplete selections preserve character and session, confirmed training survives reload',
    (tester) async {
      var c = ranger(2);
      var s = session(c);
      final original = c.toJson();
      await show(tester, c, s, (v) => c = v, (v) => s = v);
      await open(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm Ranger training'),
            )
            .onPressed,
        isNull,
      );
      expect(
        find.byKey(const ValueKey('ranger-language-Elvish')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('ranger-expertise-stealth')),
        findsNothing,
      );
      await pick(tester, 'expertise', 'perception');
      await pick(tester, 'language', 'Draconic');
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.toJson(), original);
      await helpers.tap(tester, find.text('Ranger · Choose training'));
      await pick(tester, 'expertise', 'perception');
      await pick(tester, 'language', 'Draconic');
      await pick(tester, 'language', 'Sylvan');
      await helpers.tap(tester, find.text('Confirm Ranger training'));
      expect(c.additionalLanguages, {'Draconic', 'Sylvan'});
      expect(s.characterState.currentHp, 8);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 0);
      expect(s.usedCombatActions, isEmpty);
      c = withBuiltInSpellGrants(Character.fromJson(c.toJson()));
      s = CharacterSession.fromJson(s.toJson());
      await show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      expect(find.text('Ranger · Choose training'), findsNothing);
      expect(find.text('Additional languages'), findsOneWidget);
    },
  );
  testWidgets(
    'Ranger nine chooses two new Expertise skills without reapplying level two languages',
    (tester) async {
      var c = trained(9);
      var s = session(c);
      await show(tester, c, s, (v) => c = v, (v) => s = v);
      await open(tester);
      expect(find.byKey(const ValueKey('ranger-language-Giant')), findsNothing);
      await pick(tester, 'expertise', 'survival');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm Ranger training'),
            )
            .onPressed,
        isNull,
      );
      await pick(tester, 'expertise', 'nature');
      await helpers.tap(tester, find.text('Confirm Ranger training'));
      expect(c.skillProficiencies['survival'], SkillProficiency.expertise);
      expect(c.skillProficiencies['nature'], SkillProficiency.expertise);
      expect(c.additionalLanguages, {'Draconic', 'Sylvan'});
      expect(pendingRangerTraining(c), isNull);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 0);
    },
  );
  testWidgets(
    'editing a trained character preserves languages and grant markers',
    (tester) async {
      final c = trained(2);
      Character? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<Character>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CharacterEditor(character: c),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(
          tester,
          find.byKey(ValueKey('creator-continue-$step')),
        );
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      expect(result, isNotNull);
      expect(result!.additionalLanguages, c.additionalLanguages);
      expect(pendingRangerTraining(result!), isNull);
      expect(
        result!.skillProficiencies['perception'],
        SkillProficiency.expertise,
      );
    },
  );
}
