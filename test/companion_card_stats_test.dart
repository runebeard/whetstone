import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_card_stats.dart';
import 'package:whetstone/models/form_profile.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/models/otherworldly_steed.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/widgets/srd_familiars_section.dart';
import 'package:whetstone/widgets/otherworldly_steeds_section.dart';
import 'companion_hp_maximum_test.dart' as maximum;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'additional_beast_forms_test.dart' as beasts;
import 'trait_beast_forms_test.dart' show RecordedDice;

CharacterSession tracked({bool combat = true}) {
  final base = maximum.damaged(combat: combat);
  final familiar = base.srdFamiliars.single;
  final steed = OtherworldlySteed.create('steed-one', 4, SteedCreatureType.fey);
  return CharacterSession.fromJson(
    base.toJson()
      ..['srdFamiliars'] = [
        familiar
            .withProfile(
              FormProfile(
                formName: familiar.formName,
                displayName: 'Lantern',
                size: 'Tiny',
                creatureType: 'Beast',
                notes: 'Keep familiar note.',
              ),
            )
            .toJson(),
      ]
      ..['otherworldlySteeds'] = [
        steed
            .withHp(steed.hitPoints.adjust(-4))
            .withConditions({'Blinded'})
            .withProfile(
              FormProfile(
                formName: steed.name,
                displayName: 'Moon',
                size: 'Large',
                creatureType: 'Fey',
                notes: 'Keep Steed note.',
              ),
            )
            .toJson(),
      ],
  );
}

FormCardStats? stats(CharacterSession s, String kind) => kind == 'familiar'
    ? s.srdFamiliars.single.cardStats
    : s.otherworldlySteeds.single.cardStats;
FormCardStats defaults(CharacterSession s, String kind) => kind == 'familiar'
    ? s.srdFamiliars.single.defaultCardStats
    : s.otherworldlySteeds.single.defaultCardStats;
FormCardStats effective(CharacterSession s, String kind) => kind == 'familiar'
    ? s.srdFamiliars.single.effectiveCardStats
    : s.otherworldlySteeds.single.effectiveCardStats;
Finder edit(String kind) =>
    find.byKey(ValueKey('$kind-stats-${maximum.id(kind)}'));
Finder field(String kind, String name) =>
    find.byKey(ValueKey('$kind-card-$name'));
Future<void> setValues(
  WidgetTester t,
  String kind, {
  String ac = '17',
  String walk = '0',
  String fly = '10',
  String swim = '15',
}) async {
  for (final entry in {
    'ac': ac,
    'speed': walk,
    'flying-speed': fly,
    'swimming-speed': swim,
  }.entries) {
    await t.ensureVisible(field(kind, entry.key));
    await t.enterText(field(kind, entry.key), entry.value);
  }
  await t.pump();
}

void main() {
  for (final kind in ['familiar', 'steed']) {
    test(
      '$kind rejects invalid stats and identity; all immutable updates retain overrides',
      () {
        final s = tracked();
        final d = defaults(s, kind);
        final value = FormCardStats(
          formName: d.formName,
          armourClass: 17,
          walkingSpeed: 0,
          hasAdditionalMovement: true,
          flyingSpeed: 0,
        );
        final raw = kind == 'familiar'
            ? s.srdFamiliars.single.toJson()
            : s.otherworldlySteeds.single.toJson();
        Map<String, Object> decode(Map<String, Object> json) =>
            kind == 'familiar'
            ? SrdFamiliar.fromJson(json).toJson()
            : OtherworldlySteed.fromJson(json).toJson();
        expect(
          decode({...raw, 'cardStats': value.toJson()})['cardStats'],
          value.toJson(),
        );
        for (final invalid in [
          {...value.toJson(), 'formName': 'Wrong'},
          {...value.toJson(), 'armourClass': 0},
          {...value.toJson(), 'walkingSpeed': -1},
          {...value.toJson(), 'flyingSpeed': 1.5},
          {...value.toJson(), 'swimmingSpeed': 10001},
          {
            'formName': d.formName,
            'armourClass': 12,
            'walkingSpeed': 5,
            'flyingSpeed': 0,
          },
        ]) {
          expect(
            () => decode({...raw, 'cardStats': invalid}),
            throwsFormatException,
          );
        }
        final changed = kind == 'familiar'
            ? s.srdFamiliars.single
                  .withCardStats(value)
                  .withHp(s.srdFamiliars.single.hitPoints.adjust(1))
                  .withConditions({'Prone'})
                  .withProfile(s.srdFamiliars.single.profile)
                  .toJson()
            : s.otherworldlySteeds.single
                  .withCardStats(value)
                  .withHp(s.otherworldlySteeds.single.hitPoints.adjust(1))
                  .withConditions({'Prone'})
                  .withProfile(s.otherworldlySteeds.single.profile)
                  .toJson();
        expect(changed['cardStats'], value.toJson());
        expect(changed['profile'], raw['profile']);
        expect(raw.containsKey('cardStats'), isFalse);
      },
    );

    for (final combat in [false, true]) {
      testWidgets(
        '$kind four manual stats persist without changing other pools or references combat=$combat',
        (t) async {
          final c = tiger.druid();
          var s = tracked(combat: combat);
          final dice = RecordedDice([]);
          await lucky.show(t, c, s, dice, (v) => s = v);
          final before = s.toJson();
          final ref = defaults(s, kind).toJson();
          final costs = s.usedCombatActions.toSet();
          await maximum.expand(t, kind);
          await helpers.tap(t, edit(kind));
          await setValues(t, kind);
          await helpers.tap(t, find.text('Save card values'));
          final saved = stats(s, kind)!;
          expect(
            (
              saved.armourClass,
              saved.walkingSpeed,
              saved.flyingSpeed,
              saved.swimmingSpeed,
            ),
            (17, 0, 10, 15),
          );
          expect(
            find.text(
              'Manual card: AC 17 · Walking 0 ft. · Flying 10 ft. · Swimming 15 ft.',
            ),
            findsOneWidget,
          );
          expect(defaults(s, kind).toJson(), ref);
          expect(s.characterState.toJson(), before['characterState']);
          expect(s.usedCombatActions, costs);
          expect(s.formHitPoints!.toJson(), before['formHitPoints']);
          expect(s.formProfile!.toJson(), before['formProfile']);
          expect(s.formCardStats!.toJson(), before['formCardStats']);
          if (kind == 'familiar') {
            expect(s.srdFamiliars.single.hitPoints.current, 0);
            expect(s.srdFamiliars.single.profile!.displayName, 'Lantern');
            expect(s.srdFamiliars.single.conditions, {'Charmed'});
            expect(
              s.otherworldlySteeds.single.toJson(),
              (before['otherworldlySteeds'] as List).single,
            );
          } else {
            expect(s.otherworldlySteeds.single.slotLevel, 4);
            expect(
              s.otherworldlySteeds.single.creatureType,
              SteedCreatureType.fey,
            );
            expect(s.otherworldlySteeds.single.hitPoints.current, 41);
            expect(s.otherworldlySteeds.single.profile!.displayName, 'Moon');
            expect(
              s.srdFamiliars.single.toJson(),
              (before['srdFamiliars'] as List).single,
            );
          }
          expect(dice.requestedSides, isEmpty);
          final doc = PortableCharacterDocument.decode(
            PortableCharacterDocument(character: c, session: s).encode(),
          );
          await lucky.show(t, c, doc.session, dice, (v) => s = v);
          expect(stats(s, kind)!.toJson(), saved.toJson());
          await maximum.expand(t, kind);
          await helpers.tap(t, edit(kind));
          expect(
            t
                .widget<TextFormField>(field(kind, 'flying-speed'))
                .controller!
                .text,
            '10',
          );
        },
      );
    }

    testWidgets(
      '$kind cancel/default no-op and legacy missing movement do not rewrite saves',
      (t) async {
        final c = tiger.druid();
        var s = tracked();
        var writes = 0;
        await lucky.show(t, c, s, RecordedDice([]), (v) {
          s = v;
          writes++;
        });
        final before = s.toJson();
        final count = writes;
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        await setValues(t, kind);
        await helpers.tap(t, find.text('Cancel'));
        await helpers.tap(t, edit(kind));
        await helpers.tap(t, find.text('Save card values'));
        expect(s.toJson(), before);
        expect(writes, count);
        final d = defaults(s, kind);
        final old = {
          'formName': d.formName,
          'armourClass': 18,
          'walkingSpeed': 45,
        };
        final key = kind == 'familiar' ? 'srdFamiliars' : 'otherworldlySteeds';
        final json = s.toJson();
        final record = (json[key] as List).single as Map<String, Object>;
        s = CharacterSession.fromJson(
          json
            ..[key] = [
              {...record, 'cardStats': old},
            ],
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        final baseline = s.toJson();
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        expect(
          t.widget<TextFormField>(field(kind, 'flying-speed')).controller!.text,
          '${d.flyingSpeed}',
        );
        await helpers.tap(t, find.text('Save card values'));
        expect(s.toJson(), baseline);
        expect(stats(s, kind)!.hasAdditionalMovement, isFalse);
      },
    );

    testWidgets(
      '$kind blank optional movement differs from zero and survives reload',
      (t) async {
        final c = tiger.druid();
        var s = tracked();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        await setValues(t, kind, fly: '0', swim: '');
        await helpers.tap(t, find.text('Save card values'));
        expect(stats(s, kind)!.flyingSpeed, 0);
        expect(stats(s, kind)!.swimmingSpeed, isNull);
        s = CharacterSession.fromJson(s.toJson());
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        expect(
          t.widget<TextFormField>(field(kind, 'flying-speed')).controller!.text,
          '0',
        );
        expect(
          t
              .widget<TextFormField>(field(kind, 'swimming-speed'))
              .controller!
              .text,
          '',
        );
        await setValues(t, kind, fly: '', swim: '0');
        await helpers.tap(t, find.text('Save card values'));
        expect(stats(s, kind)!.flyingSpeed, isNull);
        expect(effective(s, kind).flyingSpeed, isNull);
        expect(stats(s, kind)!.swimmingSpeed, 0);
      },
    );

    testWidgets(
      '$kind invalid card values cannot save and defaults clear only stats',
      (t) async {
        final c = tiger.druid();
        var s = tracked();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        for (final pair in [
          ('ac', '0'),
          ('speed', '-1'),
          ('flying-speed', '1.5'),
          ('swimming-speed', '10001'),
        ]) {
          await setValues(t, kind);
          await t.enterText(field(kind, pair.$1), pair.$2);
          await helpers.tap(t, find.text('Save card values'));
          expect(stats(s, kind), isNull);
        }
        await setValues(t, kind);
        await helpers.tap(t, find.text('Save card values'));
        expect(stats(s, kind), isNotNull);
        final d = defaults(s, kind);
        await helpers.tap(t, edit(kind));
        await setValues(
          t,
          kind,
          ac: '${d.armourClass}',
          walk: '${d.walkingSpeed}',
          fly: '${d.flyingSpeed}',
          swim: '',
        );
        await helpers.tap(t, find.text('Save card values'));
        expect(stats(s, kind), isNull);
        expect(
          kind == 'familiar'
              ? s.srdFamiliars.single.profile
              : s.otherworldlySteeds.single.profile,
          isNotNull,
        );
      },
    );

    testWidgets(
      '$kind stale card editor cannot overwrite new HP or resurrect a removed record',
      (t) async {
        final c = tiger.druid();
        var s = tracked();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        await setValues(t, kind);
        if (kind == 'familiar') {
          t
              .widget<SrdFamiliarsSection>(find.byType(SrdFamiliarsSection))
              .onAdjustHp(s.srdFamiliars.single, 1);
        } else {
          t
              .widget<OtherworldlySteedsSection>(
                find.byType(OtherworldlySteedsSection),
              )
              .onAdjustHp(s.otherworldlySteeds.single, 1);
        }
        await helpers.tap(t, find.text('Save card values'));
        expect(stats(s, kind), isNull);
        await helpers.tap(t, edit(kind));
        await setValues(t, kind);
        if (kind == 'familiar') {
          t
              .widget<SrdFamiliarsSection>(find.byType(SrdFamiliarsSection))
              .onRemove(s.srdFamiliars.single);
        } else {
          t
              .widget<OtherworldlySteedsSection>(
                find.byType(OtherworldlySteedsSection),
              )
              .onRemove(s.otherworldlySteeds.single);
        }
        await t.pumpAndSettle();
        await helpers.tap(t, find.text('Remove'));
        await helpers.tap(t, find.text('Save card values'));
        expect(
          kind == 'familiar' ? s.srdFamiliars : s.otherworldlySteeds,
          isEmpty,
        );
      },
    );

    testWidgets('$kind card editing preserves pending Beast critical', (
      t,
    ) async {
      final c = tiger.druid();
      var s = tracked();
      final dice = RecordedDice([20, 2, 3, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'tiger');
      await maximum.expand(t, kind);
      await helpers.tap(t, edit(kind));
      await setValues(t, kind);
      await helpers.tap(t, find.text('Save card values'));
      await beasts.damage(t, 'tiger');
      expect(
        s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
        isTrue,
      );
      expect(dice.requestedSides, [20, 6, 6, 6, 6]);
    });

    testWidgets('$kind card fields fit narrow large text', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = tracked();
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await maximum.expand(t, kind);
      await helpers.tap(t, edit(kind));
      await setValues(t, kind, fly: '0', swim: '');
      await helpers.tap(t, find.text('Save card values'));
      expect(stats(s, kind)!.flyingSpeed, 0);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'Vault editing retains both companion card overrides and their descriptions',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'companion-stats-vault',
        name: 'Saved Card Values',
      );
      final base = tracked();
      final f = base.srdFamiliars.single.withCardStats(
        FormCardStats(
          formName: 'Bat',
          armourClass: 17,
          walkingSpeed: 0,
          hasAdditionalMovement: true,
          flyingSpeed: 0,
        ),
      );
      final m = base.otherworldlySteeds.single.withCardStats(
        FormCardStats(
          formName: base.otherworldlySteeds.single.name,
          armourClass: 18,
          walkingSpeed: 45,
          hasAdditionalMovement: true,
          swimmingSpeed: 15,
        ),
      );
      final s = CharacterSession.fromJson(
        base.toJson()
          ..['srdFamiliars'] = [f.toJson()]
          ..['otherworldlySteeds'] = [m.toJson()],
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
      await t.longPress(find.text('Saved Card Values'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Retained Card Values',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.srdFamiliars.single.toJson(), f.toJson());
      expect(saved.otherworldlySteeds.single.toJson(), m.toJson());
    },
  );
}
