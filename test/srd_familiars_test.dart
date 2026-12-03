import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/widgets/srd_familiars_section.dart';
import 'form_movement_test.dart' as movement;
import 'additional_beast_forms_test.dart' as beasts;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'wild_shape_fresh_instance_test.dart' as fresh;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get add => find.text('Add SRD familiar');
Finder key(String value) => find.byKey(ValueKey(value));
CharacterSession tracked(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      movement.tracked(c, combat: combat).toJson()
        ..['srdFamiliars'] = [SrdFamiliar.create('bat-one', 'Bat').toJson()],
    );
Future<void> expand(WidgetTester t, String id) async {
  await helpers.tap(
    t,
    find
        .descendant(
          of: key('familiar-card-$id'),
          matching: find.byType(ListTile),
        )
        .first,
  );
}

Future<void> addForm(WidgetTester t, String name) async {
  await helpers.tap(t, add);
  await helpers.tap(t, key('add-familiar-$name'));
}

void main() {
  test(
    'eleven source ordinary forms retain exact original familiar defaults',
    () {
      const expected = {
        'Bat': (1, 12),
        'Cat': (2, 12),
        'Frog': (1, 11),
        'Hawk': (7, 12),
        'Lizard': (2, 10),
        'Octopus': (3, 12),
        'Owl': (1, 11),
        'Rat': (1, 10),
        'Raven': (2, 12),
        'Spider': (1, 12),
        'Weasel': (1, 13),
      };
      expect(ordinarySrdFamiliarForms.toSet(), expected.keys.toSet());
      for (final name in ordinarySrdFamiliarForms) {
        final f = SrdFamiliar.create('test-$name', name);
        expect((f.hitPoints.maximum, f.reference.armourClass), expected[name]);
        expect(f.hitPoints.current, f.hitPoints.maximum);
        expect(f.conditions, isEmpty);
      }
      expect(() => SrdFamiliar.create('x', 'Table Beast'), throwsArgumentError);
    },
  );

  test(
    'familiar records reject corrupt, mismatched and duplicate identities',
    () {
      final f = SrdFamiliar.create(
        'bat-one',
        'Bat',
      ).withConditions({'Blinded'});
      expect(SrdFamiliar.fromJson(f.toJson()).toJson(), f.toJson());
      expect(() => f.conditions.add('Charmed'), throwsUnsupportedError);
      for (final bad in [
        null,
        {},
        {...f.toJson(), 'id': ''},
        {...f.toJson(), 'id': ' bad'},
        {...f.toJson(), 'formName': 'Table Beast'},
        {
          ...f.toJson(),
          'conditions': ['bad\ncondition'],
        },
        {
          ...f.toJson(),
          'hitPoints': SrdFamiliar.create('cat', 'Cat').hitPoints.toJson(),
        },
      ]) {
        expect(() => SrdFamiliar.fromJson(bad), throwsFormatException);
      }
      expect(
        () => SrdFamiliar.decodeList([f.toJson(), f.toJson()]),
        throwsFormatException,
      );
      expect(
        () => SrdFamiliar.decodeList(List.filled(65, f.toJson())),
        throwsFormatException,
      );
      expect(() => SrdFamiliar.decodeList({}), throwsFormatException);
      expect(SrdFamiliar.decodeList(null), isEmpty);
    },
  );

  testWidgets(
    'legacy view and cancel leave no new saved cards or resource changes',
    (t) async {
      final c = tiger.druid();
      var s = movement.tracked(c);
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final baseline = writes;
      await helpers.tap(t, add);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.srdFamiliars, isEmpty);
      expect(s.toJson().containsKey('srdFamiliars'), isFalse);
      expect(writes, baseline);
    },
  );

  for (final combat in [false, true]) {
    testWidgets(
      'add and zero HP preserve actor and Wild Shape independently combat=$combat',
      (t) async {
        final c = tiger.druid();
        var s = movement.tracked(c, combat: combat);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final owner = s.characterState.toJson();
        final costs = s.usedCombatActions.toSet();
        final formHp = s.formHitPoints!.toJson();
        final card = s.formCardStats!.toJson();
        await addForm(t, 'Bat');
        final id = s.srdFamiliars.single.id;
        await expand(t, id);
        await helpers.tap(t, key('familiar-lose-$id'));
        expect(s.srdFamiliars.single.hitPoints.current, 0);
        expect(find.text('Familiar HP 0/1'), findsOneWidget);
        final lose = t.widget<IconButton>(key('familiar-lose-$id'));
        expect(lose.onPressed, isNull);
        await helpers.tap(t, key('familiar-restore-$id'));
        expect(s.srdFamiliars.single.hitPoints.current, 1);
        expect(
          t.widget<IconButton>(key('familiar-restore-$id')).onPressed,
          isNull,
        );
        expect(s.characterState.toJson(), owner);
        expect(s.usedCombatActions, costs);
        expect(s.formHitPoints!.toJson(), formHp);
        expect(s.formCardStats!.toJson(), card);
        expect(s.formProfile!.displayName, 'Lantern');
        expect(s.formConditions!.conditions, {'Blinded'});
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(s.srdFamiliars.single.id, id);
        expect(find.text('Bat · Familiar'), findsOneWidget);
      },
    );
  }

  testWidgets('duplicate familiar species retain separate HP and stable ids', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await addForm(t, 'Bat');
    expect(s.srdFamiliars.length, 2);
    expect(s.srdFamiliars.map((f) => f.id).toSet().length, 2);
    final id = s.srdFamiliars.last.id;
    await expand(t, id);
    await helpers.tap(t, key('familiar-lose-$id'));
    expect(s.srdFamiliars.first.hitPoints.current, 1);
    expect(s.srdFamiliars.last.hitPoints.current, 0);
  });

  testWidgets(
    'conditions save live through dismissal on only the selected familiar',
    (t) async {
      final c = tiger.druid();
      final base = tracked(c);
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['srdFamiliars'] = [
            ...base.srdFamiliars.map((f) => f.toJson()),
            SrdFamiliar.create('cat-two', 'Cat').toJson(),
          ],
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await expand(t, 'bat-one');
      await helpers.tap(t, key('familiar-conditions-bat-one'));
      await helpers.tap(t, find.text('Blinded'));
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(s.srdFamiliars.first.conditions, {'Blinded'});
      expect(s.srdFamiliars.last.conditions, isEmpty);
      expect(s.characterState.activeConditions, isEmpty);
      expect(s.formConditions!.conditions, {'Blinded'});
      expect(find.text('Familiar conditions: Blinded'), findsOneWidget);
    },
  );

  testWidgets('Keep and confirmed removal affect only the selected familiar', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await expand(t, 'bat-one');
    await helpers.tap(t, key('familiar-remove-bat-one'));
    expect(find.text('Remove Bat?'), findsOneWidget);
    await helpers.tap(t, find.text('Keep'));
    expect(s.srdFamiliars, hasLength(1));
    await helpers.tap(t, key('familiar-remove-bat-one'));
    await helpers.tap(t, find.text('Remove'));
    expect(s.srdFamiliars, isEmpty);
    expect(s.characterState.wildShapeForm, 'Tiger');
    expect(s.formHitPoints!.current, 19);
  });

  testWidgets('familiar controls retain a pending Beast critical', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await expand(t, 'bat-one');
    await helpers.tap(t, key('familiar-lose-bat-one'));
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
      isTrue,
    );
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets(
    'fresh Wild Shape and actual actor incapacitation retain manual familiars',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await fresh.pick(t, 'Tiger');
      expect(s.srdFamiliars.single.formName, 'Bat');
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(
            s.characterState.copyWith(activeConditions: {'Incapacitated'}),
          );
      await t.pumpAndSettle();
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.srdFamiliars.single.hitPoints.current, 1);
    },
  );

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets(
      '$rest leaves independent manual familiar damage and conditions recorded',
      (t) async {
        final c = tiger.druid();
        final base = tracked(c, combat: false);
        final familiar = base.srdFamiliars.single
            .withHp(base.srdFamiliars.single.hitPoints.adjust(-1))
            .withConditions({'Blinded'});
        var s = CharacterSession.fromJson(
          base.toJson()
            ..['srdFamiliars'] = [familiar.toJson()]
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
        expect(s.srdFamiliars.single.hitPoints.current, 0);
        expect(s.srdFamiliars.single.conditions, {'Blinded'});
      },
    );
  }

  testWidgets(
    'Vault editing retains familiar identity, damage and conditions',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'familiar-save',
        name: 'Familiar Saved',
      );
      final base = tracked(c);
      final familiar = base.srdFamiliars.single
          .withHp(base.srdFamiliars.single.hitPoints.adjust(-1))
          .withConditions({'Charmed'});
      final s = CharacterSession.fromJson(
        base.toJson()..['srdFamiliars'] = [familiar.toJson()],
      );
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: s});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Familiar Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Familiar Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.srdFamiliars.single.toJson(), familiar.toJson());
      await helpers.tap(t, find.text('Familiar Retained'));
      expect(find.text('Bat · Familiar'), findsOneWidget);
    },
  );

  testWidgets(
    'familiar list cap disables adding without losing existing records',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        tracked(c).toJson()
          ..['srdFamiliars'] = [
            for (var i = 0; i < 64; i++)
              SrdFamiliar.create('bat-$i', 'Bat').toJson(),
          ],
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final section = t.widget<SrdFamiliarsSection>(
        find.byType(SrdFamiliarsSection),
      );
      expect(section.familiars, hasLength(64));
      expect(
        t
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Add SRD familiar'),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'ordinary familiars are available without Druid class resources',
    (t) async {
      final c = tiger.druid().copyWith(
        characterClass: 'Wizard',
        level: 1,
        subclasses: {},
        resources: [],
      );
      var s = CharacterSession.fromCharacter(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final resources = s.characterState.resourceValues;
      await addForm(t, 'Hawk');
      expect(s.srdFamiliars.single.hitPoints.maximum, 7);
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.characterState.resourceValues, resources);
    },
  );

  testWidgets('turn and combat end retain manual familiar records', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, find.text('Next Turn'));
    await helpers.tap(t, find.text('End Combat'));
    expect(s.srdFamiliars.single.id, 'bat-one');
    expect(find.text('Bat · Familiar'), findsOneWidget);
  });

  testWidgets('stale condition editor cannot recreate a removed familiar', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final section = t.widget<SrdFamiliarsSection>(
      find.byType(SrdFamiliarsSection),
    );
    final familiar = s.srdFamiliars.single;
    await expand(t, 'bat-one');
    await helpers.tap(t, key('familiar-conditions-bat-one'));
    section.onRemove(familiar);
    await t.pumpAndSettle();
    await helpers.tap(t, find.text('Remove'));
    await helpers.tap(t, find.text('Charmed'));
    await helpers.tap(t, find.text('Close'));
    expect(s.srdFamiliars, isEmpty);
    expect(s.characterState.activeConditions, isEmpty);
  });

  testWidgets(
    'stale removal does not discard a familiar updated during confirmation',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final section = t.widget<SrdFamiliarsSection>(
        find.byType(SrdFamiliarsSection),
      );
      final familiar = s.srdFamiliars.single;
      await expand(t, 'bat-one');
      await helpers.tap(t, key('familiar-remove-bat-one'));
      section.onAdjustHp(familiar, -1);
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Remove'));
      expect(s.srdFamiliars.single.hitPoints.current, 0);
    },
  );

  testWidgets(
    'last combat familiar control stays above Android navigation bar',
    (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      t.view.viewPadding = const FakeViewPadding(bottom: 48);
      t.view.padding = const FakeViewPadding(bottom: 48);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewPadding);
      addTearDown(t.view.resetPadding);
      final c = tiger.druid();
      var s = movement.tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final scroll = find
          .descendant(
            of: find.byType(CombatModeView),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      await t.drag(scroll, const Offset(0, -10000));
      await t.pumpAndSettle();
      expect(t.getRect(add).bottom, lessThanOrEqualTo(640 - 48));
      await t.tap(add);
      await t.pumpAndSettle();
      expect(find.text('SRD familiars'), findsOneWidget);
      expect(find.text('Exit Character?'), findsNothing);
    },
  );

  testWidgets(
    'picker and familiar zero HP controls fit narrow large-text phone',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = movement.tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await addForm(t, 'Bat');
      final id = s.srdFamiliars.single.id;
      await expand(t, id);
      await helpers.tap(t, key('familiar-lose-$id'));
      expect(s.srdFamiliars.single.hitPoints.current, 0);
      expect(t.takeException(), isNull);
    },
  );
}
