import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/otherworldly_steed.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/widgets/otherworldly_steeds_section.dart';
import 'srd_familiars_test.dart' as familiars;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'additional_beast_forms_test.dart' as beasts;
import 'wild_shape_fresh_instance_test.dart' as fresh;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get add => find.text('Add Otherworldly Steed');
Finder key(String value) => find.byKey(ValueKey(value));
OtherworldlySteed get seed =>
    OtherworldlySteed.create('steed-one', 2, SteedCreatureType.celestial);
CharacterSession tracked(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      familiars.tracked(c, combat: combat).toJson()
        ..['otherworldlySteeds'] = [seed.toJson()],
    );
Future<void> expand(WidgetTester t, String id) => helpers.tap(
  t,
  find
      .descendant(of: key('steed-card-$id'), matching: find.byType(ListTile))
      .first,
);
Future<void> choose(WidgetTester t, String field, String option) async {
  await helpers.tap(t, key(field));
  await helpers.tap(t, find.text(option).last);
}

Future<void> addSteed(
  WidgetTester t, {
  int level = 2,
  SteedCreatureType type = SteedCreatureType.celestial,
}) async {
  await helpers.tap(t, add);
  if (level != 2) await choose(t, 'steed-slot-level', 'Level $level');
  if (type != SteedCreatureType.celestial) {
    await choose(t, 'steed-creature-type', type.label);
  }
  await helpers.tap(t, find.text('Add Steed'));
}

void main() {
  test(
    'source preview matrix and type references survive strict round trip',
    () {
      for (var level = 2; level <= 9; level++) {
        for (final type in SteedCreatureType.values) {
          final s = OtherworldlySteed.create(
            'steed-$level-${type.name}',
            level,
            type,
          );
          expect(s.hitPoints.current, 5 + 10 * level);
          expect(s.armourClass, 10 + level);
          expect(s.canFly, level >= 4);
          expect(s.speed, level >= 4 ? '60 ft., fly 60 ft.' : '60 ft.');
          expect(OtherworldlySteed.fromJson(s.toJson()).toJson(), s.toJson());
        }
      }
      expect(seed.typeFeature, contains('2d8 + 2 Hit Points'));
      expect(
        OtherworldlySteed.create(
          'nine',
          9,
          SteedCreatureType.celestial,
        ).typeFeature,
        contains('2d8 + 9'),
      );
      expect(
        OtherworldlySteed.create('fey', 9, SteedCreatureType.fey).typeFeature,
        startsWith('Fey Step (1/Long Rest).'),
      );
      expect(
        OtherworldlySteed.create(
          'fiend',
          2,
          SteedCreatureType.fiend,
        ).typeFeature,
        contains('DC 16 Wisdom save'),
      );
      expect(
        () => OtherworldlySteed.create('bad', 1, SteedCreatureType.fey),
        throwsArgumentError,
      );
      expect(
        () => OtherworldlySteed.create('bad', 10, SteedCreatureType.fey),
        throwsArgumentError,
      );
    },
  );

  test('malformed Steed data cannot enter a session', () {
    final valid = seed.toJson();
    for (final bad in [
      null,
      {},
      {...valid, 'id': ''},
      {...valid, 'id': ' bad'},
      {...valid, 'slotLevel': 1},
      {...valid, 'slotLevel': 10},
      {...valid, 'slotLevel': 2.5},
      {...valid, 'creatureType': 'dragon'},
      {...valid, 'creatureType': 'Celestial'},
      {
        ...valid,
        'conditions': ['bad\ncondition'],
      },
      {...valid, 'conditions': null},
      {
        ...valid,
        'hitPoints': {...seed.hitPoints.toJson(), 'formName': 'Bat'},
      },
      {
        ...valid,
        'hitPoints': {...seed.hitPoints.toJson(), 'current': 26},
      },
    ]) {
      expect(
        () => OtherworldlySteed.fromJson(bad),
        throwsFormatException,
        reason: '$bad',
      );
    }
    expect(
      () => OtherworldlySteed.decodeList([valid, valid]),
      throwsFormatException,
    );
    expect(
      () => OtherworldlySteed.decodeList(List.filled(65, valid)),
      throwsFormatException,
    );
    expect(() => OtherworldlySteed.decodeList({}), throwsFormatException);
    expect(OtherworldlySteed.decodeList(null), isEmpty);
    expect(() => seed.conditions.add('Blinded'), throwsUnsupportedError);
  });

  testWidgets('cancel and preview do not write cards or spend resources', (
    t,
  ) async {
    final c = tiger.druid();
    var s = familiars.tracked(c);
    var writes = 0;
    await lucky.show(t, c, s, RecordedDice([]), (v) {
      s = v;
      writes++;
    });
    final before = s.toJson();
    final count = writes;
    await helpers.tap(t, add);
    await choose(t, 'steed-slot-level', 'Level 9');
    await choose(t, 'steed-creature-type', 'Fiend');
    expect(find.text('HP 95 · AC 19'), findsOneWidget);
    expect(find.text('Speed 60 ft., fly 60 ft.'), findsOneWidget);
    await helpers.tap(t, find.text('Cancel'));
    expect(s.toJson(), before);
    expect(writes, count);
    expect(s.toJson().containsKey('otherworldlySteeds'), isFalse);
    await helpers.tap(t, add);
    expect(find.text('HP 25 · AC 12'), findsOneWidget);
    await helpers.tap(t, find.text('Cancel'));
  });

  for (final combat in [false, true]) {
    for (final type in SteedCreatureType.values) {
      testWidgets(
        'add ${type.name} outside/inside combat=$combat keeps all other pools and reloads',
        (t) async {
          final c = tiger.druid();
          var s = familiars.tracked(c, combat: combat);
          final dice = RecordedDice([]);
          await lucky.show(t, c, s, dice, (v) => s = v);
          final owner = s.characterState.toJson();
          final hp = s.formHitPoints!.toJson();
          final form = s.formProfile!.toJson();
          final stats = s.formCardStats!.toJson();
          final conditions = s.formConditions!.toJson();
          final costs = s.usedCombatActions.toSet();
          final familiar = s.srdFamiliars.single.toJson();
          await addSteed(t, level: 4, type: type);
          final steed = s.otherworldlySteeds.single;
          expect(steed.hitPoints.current, 45);
          await expand(t, steed.id);
          expect(find.text('Large ${type.label}'), findsOneWidget);
          expect(find.text(steed.typeFeature), findsOneWidget);
          await helpers.tap(t, key('steed-lose-${steed.id}'));
          await helpers.tap(t, key('steed-conditions-${steed.id}'));
          await helpers.tap(t, find.text('Charmed'));
          await t.tapAt(const Offset(5, 5));
          await t.pumpAndSettle();
          expect(s.otherworldlySteeds.single.hitPoints.current, 44);
          expect(s.otherworldlySteeds.single.conditions, {'Charmed'});
          expect(s.characterState.toJson(), owner);
          expect(s.formHitPoints!.toJson(), hp);
          expect(s.formProfile!.toJson(), form);
          expect(s.formCardStats!.toJson(), stats);
          expect(s.formConditions!.toJson(), conditions);
          expect(s.usedCombatActions, costs);
          expect(s.srdFamiliars.single.toJson(), familiar);
          expect(dice.requestedSides, isEmpty);
          final doc = PortableCharacterDocument.decode(
            PortableCharacterDocument(character: c, session: s).encode(),
          );
          final saved = s.otherworldlySteeds.single.toJson();
          await lucky.show(t, c, doc.session, dice, (v) => s = v);
          expect(s.otherworldlySteeds.single.toJson(), saved);
          expect(find.text('${steed.name} · Companion'), findsOneWidget);
        },
      );
    }
  }

  testWidgets(
    'duplicate types, zero retention, bounded HP and confirmed removal remain independent',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await addSteed(t);
      expect(s.otherworldlySteeds.map((s) => s.id).toSet(), hasLength(2));
      final id = s.otherworldlySteeds.last.id;
      await expand(t, id);
      expect(t.widget<IconButton>(key('steed-restore-$id')).onPressed, isNull);
      for (var i = 0; i < 25; i++) {
        await helpers.tap(t, key('steed-lose-$id'));
      }
      expect(s.otherworldlySteeds.last.hitPoints.current, 0);
      expect(s.otherworldlySteeds.first.hitPoints.current, 25);
      expect(t.widget<IconButton>(key('steed-lose-$id')).onPressed, isNull);
      await helpers.tap(t, key('steed-restore-$id'));
      expect(s.otherworldlySteeds.last.hitPoints.current, 1);
      await helpers.tap(t, key('steed-remove-$id'));
      await helpers.tap(t, find.text('Keep'));
      expect(s.otherworldlySteeds, hasLength(2));
      await helpers.tap(t, key('steed-remove-$id'));
      await helpers.tap(t, find.text('Remove'));
      expect(s.otherworldlySteeds.single.id, 'steed-one');
      expect(s.srdFamiliars.single.id, 'bat-one');
      expect(s.formHitPoints!.current, 19);
    },
  );
  testWidgets('all slot previews update before committing the final choice', (
    t,
  ) async {
    final c = tiger.druid();
    var s = familiars.tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, add);
    for (var level = 2; level <= 9; level++) {
      if (level > 2) await choose(t, 'steed-slot-level', 'Level $level');
      expect(
        find.text('HP ${5 + 10 * level} · AC ${10 + level}'),
        findsOneWidget,
      );
      expect(
        find.text('Speed ${level >= 4 ? '60 ft., fly 60 ft.' : '60 ft.'}'),
        findsOneWidget,
      );
      expect(s.otherworldlySteeds, isEmpty);
    }
    await helpers.tap(t, find.text('Add Steed'));
    expect(s.otherworldlySteeds.single.slotLevel, 9);
    expect(s.otherworldlySteeds.single.hitPoints.current, 95);
  });

  testWidgets('builder and long Fiend card fit a narrow large-text phone', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = familiars.tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await addSteed(t, level: 9, type: SteedCreatureType.fiend);
    final id = s.otherworldlySteeds.single.id;
    await expand(t, id);
    await helpers.tap(t, key('steed-lose-$id'));
    await helpers.tap(t, key('steed-conditions-$id'));
    await t.scrollUntilVisible(
      find.text('Blinded'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await helpers.tap(t, find.text('Blinded'));
    await helpers.tap(t, find.text('Close'));
    await helpers.tap(t, key('steed-remove-$id'));
    await helpers.tap(t, find.text('Keep'));
    expect(s.otherworldlySteeds.single.hitPoints.current, 94);
    expect(s.otherworldlySteeds.single.conditions, {'Blinded'});
    expect(t.takeException(), isNull);
  });

  testWidgets('last companion control clears Android system navigation', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    t.view.viewPadding = const FakeViewPadding(bottom: 48);
    t.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetViewPadding);
    addTearDown(t.view.resetPadding);
    final c = tiger.druid();
    var s = familiars.tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final scroll = find
        .descendant(
          of: find.byType(CombatModeView),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    await t.drag(scroll, const Offset(0, -10000));
    await t.pumpAndSettle();
    expect(t.getRect(add).bottom, lessThanOrEqualTo(592));
    await t.tap(add);
    await t.pumpAndSettle();
    expect(find.text('Otherworldly Steed'), findsOneWidget);
    expect(find.text('Exit Character?'), findsNothing);
  });

  testWidgets('steed controls retain a pending Beast critical', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    final dice = RecordedDice([20, 2, 3, 4, 5]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'tiger');
    await expand(t, 'steed-one');
    await helpers.tap(t, key('steed-lose-steed-one'));
    await beasts.damage(t, 'tiger');
    expect(
      s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
      isTrue,
    );
    expect(dice.requestedSides, [20, 6, 6, 6, 6]);
  });

  testWidgets(
    'fresh Wild Shape and actual actor incapacitation retain manual steeds',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await fresh.pick(t, 'Tiger');
      expect(s.otherworldlySteeds.single.name, seed.name);
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(
            s.characterState.copyWith(activeConditions: {'Incapacitated'}),
          );
      await t.pumpAndSettle();
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.otherworldlySteeds.single.hitPoints.current, 25);
    },
  );

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets(
      '$rest leaves independent manual steed damage and conditions recorded',
      (t) async {
        final c = tiger.druid();
        final base = tracked(c, combat: false);
        final steed = base.otherworldlySteeds.single
            .withHp(base.otherworldlySteeds.single.hitPoints.adjust(-1))
            .withConditions({'Blinded'});
        var s = CharacterSession.fromJson(
          base.toJson()
            ..['otherworldlySteeds'] = [steed.toJson()]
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
        expect(s.otherworldlySteeds.single.hitPoints.current, 24);
        expect(s.otherworldlySteeds.single.conditions, {'Blinded'});
      },
    );
  }

  testWidgets('Vault editing retains steed identity, damage and conditions', (
    t,
  ) async {
    final c = tiger.druid().copyWith(id: 'steed-save', name: 'Steed Saved');
    final base = tracked(c);
    final steed = base.otherworldlySteeds.single
        .withHp(base.otherworldlySteeds.single.hitPoints.adjust(-1))
        .withConditions({'Charmed'});
    final s = CharacterSession.fromJson(
      base.toJson()..['otherworldlySteeds'] = [steed.toJson()],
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
    await t.longPress(find.text('Steed Saved'));
    await t.pumpAndSettle();
    await helpers.tap(t, find.text('Edit Character'));
    for (var step = 0; step < 8; step++) {
      await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
    }
    await t.enterText(
      find.byKey(const ValueKey('character-name')),
      'Steed Retained',
    );
    await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
    final saved = (await repo.loadSessions())[c.id]!;
    expect(saved.otherworldlySteeds.single.toJson(), steed.toJson());
    await helpers.tap(t, find.text('Steed Retained'));
    expect(find.text('${seed.name} · Companion'), findsOneWidget);
  });

  testWidgets(
    'steed list cap disables adding without losing existing records',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        tracked(c).toJson()
          ..['otherworldlySteeds'] = [
            for (var i = 0; i < 64; i++)
              OtherworldlySteed.create(
                'steed-$i',
                2,
                SteedCreatureType.celestial,
              ).toJson(),
          ],
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final section = t.widget<OtherworldlySteedsSection>(
        find.byType(OtherworldlySteedsSection),
      );
      expect(section.steeds, hasLength(64));
      expect(
        t
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Add Otherworldly Steed'),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('ordinary steeds are available without Druid class resources', (
    t,
  ) async {
    final c = tiger.druid().copyWith(
      characterClass: 'Wizard',
      level: 1,
      subclasses: {},
      resources: [],
    );
    var s = CharacterSession.fromCharacter(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final resources = s.characterState.resourceValues;
    await addSteed(t);
    expect(s.otherworldlySteeds.single.hitPoints.maximum, 25);
    expect(s.characterState.wildShapeForm, isNull);
    expect(s.characterState.resourceValues, resources);
  });

  testWidgets('turn and combat end retain manual steed records', (t) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, find.text('Next Turn'));
    await helpers.tap(t, find.text('End Combat'));
    expect(s.otherworldlySteeds.single.id, 'steed-one');
    expect(find.text('${seed.name} · Companion'), findsOneWidget);
  });

  testWidgets('stale condition editor cannot recreate a removed steed', (
    t,
  ) async {
    final c = tiger.druid();
    var s = tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    final section = t.widget<OtherworldlySteedsSection>(
      find.byType(OtherworldlySteedsSection),
    );
    final steed = s.otherworldlySteeds.single;
    await expand(t, 'steed-one');
    await helpers.tap(t, key('steed-conditions-steed-one'));
    section.onRemove(steed);
    await t.pumpAndSettle();
    await helpers.tap(t, find.text('Remove'));
    await helpers.tap(t, find.text('Charmed'));
    await helpers.tap(t, find.text('Close'));
    expect(s.otherworldlySteeds, isEmpty);
    expect(s.characterState.activeConditions, isEmpty);
  });

  testWidgets(
    'stale removal does not discard a steed updated during confirmation',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final section = t.widget<OtherworldlySteedsSection>(
        find.byType(OtherworldlySteedsSection),
      );
      final steed = s.otherworldlySteeds.single;
      await expand(t, 'steed-one');
      await helpers.tap(t, key('steed-remove-steed-one'));
      section.onAdjustHp(steed, -1);
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Remove'));
      expect(s.otherworldlySteeds.single.hitPoints.current, 24);
    },
  );
}
