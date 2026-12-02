import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_profile.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'form_hp_maximum_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'wild_shape_fresh_instance_test.dart' as fresh;

const profile = FormProfile(
  formName: 'Tiger',
  displayName: 'Lantern',
  size: 'Small',
  creatureType: 'Beast',
  senses: 'Darkvision 60 ft',
  languages: 'Common',
  notes: 'First line\nSecond line',
);
CharacterSession tracked(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      hp.tracked(c, combat: combat).toJson()
        ..['formProfile'] = profile.toJson(),
    );
Finder field(String key) => find.byKey(ValueKey('form-profile-$key'));
Finder get edit => find.text('Edit form description');
Finder get save => find.text('Save description');
Future<void> rename(WidgetTester t, String name) async {
  await helpers.tap(t, edit);
  await t.enterText(field('displayName'), name);
  await helpers.tap(t, save);
}

void main() {
  test(
    'saved descriptions preserve multiline notes and reject corrupt input',
    () {
      expect(
        FormProfile.fromJson(profile.toJson()).sameValues(profile),
        isTrue,
      );
      for (final entry in FormProfile.limits.entries) {
        for (final bad in [
          null,
          3,
          List.filled(entry.value + 1, 'a').join(),
          'bad\u0000text',
        ]) {
          expect(
            () => FormProfile.fromJson({...profile.toJson(), entry.key: bad}),
            throwsFormatException,
          );
        }
      }
      for (final name in ['formName', 'displayName', 'size', 'creatureType']) {
        expect(
          () => FormProfile.fromJson({...profile.toJson(), name: ''}),
          throwsFormatException,
        );
      }
      expect(
        () => FormProfile.fromJson({
          ...profile.toJson(),
          'senses': 'dark\nvision',
        }),
        throwsFormatException,
      );
    },
  );

  for (final combat in [false, true]) {
    testWidgets(
      'all descriptive fields save and portable-reload in combat=$combat',
      (t) async {
        final c = tiger.druid().copyWith(knownWildShapeForms: ['Tiger']);
        var s = hp.tracked(c, combat: combat);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final owner = s.characterState.toJson();
        final budgets = s.usedCombatActions.toSet();
        await helpers.tap(t, edit);
        for (final entry in profile.toJson().entries.where(
          (e) => e.key != 'formName',
        )) {
          await t.ensureVisible(field(entry.key));
          await t.enterText(field(entry.key), entry.value as String);
        }
        await helpers.tap(t, save);
        expect(s.formProfile!.sameValues(profile), isTrue);
        expect(s.characterState.toJson(), owner);
        expect(s.characterState.wildShapeForm, 'Tiger');
        expect(c.knownWildShapeForms, ['Tiger']);
        expect(s.formHitPoints!.current, 19);
        expect(s.formHitPoints!.maximum, 30);
        expect(s.formConditions!.conditions, {'Blinded'});
        expect(s.usedCombatActions, budgets);
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(find.text('Wild Shape · Lantern'), findsOneWidget);
        expect(find.text('Base form: Tiger'), findsOneWidget);
        expect(find.text('Notes: First line\nSecond line'), findsOneWidget);
        await helpers.tap(t, find.text('Form details'));
        expect(find.textContaining('STR 17 · DEX 16 · CON 14'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'legacy viewing, canceled draft and unchanged save do not write',
    (t) async {
      final c = tiger.druid();
      var s = hp.tracked(c);
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final baseline = writes;
      await rename(t, 'Tiger');
      expect(s.formProfile, isNull);
      await helpers.tap(t, edit);
      await t.enterText(field('displayName'), 'Discard me');
      await helpers.tap(t, find.text('Cancel'));
      expect(s.formProfile, isNull);
      expect(writes, baseline);
      await rename(t, 'Lantern');
      final savedWrites = writes;
      await helpers.tap(t, edit);
      await helpers.tap(t, save);
      expect(writes, savedWrites);
    },
  );

  testWidgets('empty required values keep the draft open', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, edit);
    await t.enterText(field('displayName'), '   ');
    await helpers.tap(t, save);
    expect(find.text('Enter a value.'), findsOneWidget);
    expect(s.formProfile!.displayName, 'Lantern');
  });

  testWidgets('renamed Tiger retains its pending critical attack', (t) async {
    final c = tiger.druid();
    var s = hp.tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await rename(t, 'Lantern');
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
      isTrue,
    );
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
    expect(s.formHitPoints!.current, 19);
  });

  testWidgets(
    'paid same-form replacement clears the old descriptive instance',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await fresh.pick(t, 'Tiger');
      expect(s.formProfile, isNull);
      expect(s.formHitPoints!.current, 30);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );

  testWidgets('obsolete description draft cannot recreate an ended form', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
    await helpers.tap(t, edit);
    mode.onCharacterStateChanged(
      s.characterState.copyWith(clearWildShape: true),
    );
    await t.pumpAndSettle();
    await t.enterText(field('displayName'), 'Obsolete');
    await helpers.tap(t, save);
    expect(s.formProfile, isNull);
    expect(s.characterState.wildShapeForm, isNull);
  });

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets('$rest respects descriptive form lifecycle', (t) async {
      final c = tiger.druid();
      final base = tracked(c, combat: false);
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(
                resourceValues: {
                  ...base.characterState.resourceValues,
                  'whetstone:class:wild-shape': 0,
                },
              )
              .toJson(),
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text(rest));
      await helpers.tap(t, find.text('Take $rest'));
      expect(
        s.formProfile?.displayName,
        rest == 'Long Rest' ? null : 'Lantern',
      );
    });
  }

  for (final boundary in ['revert', 'incapacitated', 'expiry']) {
    testWidgets('$boundary clears saved form description', (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      if (boundary == 'expiry') {
        s = CharacterSession.fromJson(
          s.toJson()
            ..['characterState'] = (s.characterState.toJson()
              ..['wildShapeTurnsRemaining'] = 1),
        );
      }
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      if (boundary == 'expiry') {
        await helpers.tap(t, find.text('Next Turn'));
      } else {
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .onCharacterStateChanged(
              boundary == 'revert'
                  ? s.characterState.copyWith(clearWildShape: true)
                  : s.characterState.copyWith(
                      activeConditions: {'Incapacitated'},
                    ),
            );
        await t.pumpAndSettle();
      }
      expect(s.formProfile, isNull);
      expect(edit, findsNothing);
    });
  }

  testWidgets('unknown and class-gated forms do not gain descriptive cards', (
    t,
  ) async {
    final c = tiger.druid(7);
    for (final name in ['Table Beast', 'Hawk']) {
      final base = beasts.formSession(c, name);
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['formProfile'] = {...profile.toJson(), 'formName': name},
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(s.formProfile, isNull);
      expect(edit, findsNothing);
    }
  });

  testWidgets('turn and encounter end preserve the descriptive card', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, find.text('Next Turn'));
    await helpers.tap(t, find.text('End Combat'));
    expect(s.formProfile!.sameValues(profile), isTrue);
  });

  testWidgets('Vault character editing preserves saved form description', (
    t,
  ) async {
    final c = tiger.druid().copyWith(id: 'profile-save', name: 'Profile Saved');
    final repo = InMemoryCharacterSessionRepository();
    final defs = InMemoryCharacterDefinitionRepository();
    await repo.saveSessions({c.id: tracked(c)});
    await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
    await t.pumpWidget(
      WhetstoneApp(
        repository: repo,
        definitionRepository: defs,
        diceRoller: RecordedDice([]),
      ),
    );
    await t.pumpAndSettle();
    await t.longPress(find.text('Profile Saved'));
    await t.pumpAndSettle();
    await helpers.tap(t, find.text('Edit Character'));
    for (var step = 0; step < 8; step++) {
      await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
    }
    await t.enterText(
      find.byKey(const ValueKey('character-name')),
      'Profile Retained',
    );
    await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
    expect(
      (await repo.loadSessions())[c.id]!.formProfile!.sameValues(profile),
      isTrue,
    );
    await helpers.tap(t, find.text('Profile Retained'));
    expect(find.text('Wild Shape · Lantern'), findsOneWidget);
  });

  test(
    'foreign, expired and class-gated descriptive records are discarded',
    () {
      final c = tiger.druid();
      final s = tracked(c);
      expect(s.validFormProfileFor(c), same(s.formProfile));
      final foreign = CharacterSession.fromJson(
        s.toJson()..['formProfile'] = {...profile.toJson(), 'formName': 'Hawk'},
      );
      expect(foreign.validFormProfileFor(c), isNull);
      final expired = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = {
            ...s.characterState.toJson(),
            'wildShapeTurnsRemaining': 0,
          },
      );
      expect(expired.validFormProfileFor(c), isNull);
      expect(s.validFormProfileFor(tiger.druid(1)), isNull);
    },
  );

  testWidgets('description controls fit narrow large-text phone', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, edit);
    await t.ensureVisible(field('notes'));
    await t.enterText(field('notes'), 'Phone note\nSecond line');
    await helpers.tap(t, save);
    expect(s.formProfile!.notes, 'Phone note\nSecond line');
    expect(t.takeException(), isNull);
  });
}
