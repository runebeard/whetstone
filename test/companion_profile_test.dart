import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/form_profile.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/models/otherworldly_steed.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/srd_familiars_section.dart';
import 'package:whetstone/widgets/otherworldly_steeds_section.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'companion_hp_maximum_test.dart' as maximum;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'additional_beast_forms_test.dart' as beasts;
import 'trait_beast_forms_test.dart' show RecordedDice;

const values = {
  'displayName': 'Lantern',
  'size': 'Small',
  'creatureType': 'Test Creature',
  'senses': 'Darkvision 90 ft',
  'languages': 'Common',
  'notes': 'First line\nSecond line',
};
FormProfile? profile(CharacterSession s, String kind) => kind == 'familiar'
    ? s.srdFamiliars.single.profile
    : s.otherworldlySteeds.single.profile;
Finder edit(String kind) =>
    find.byKey(ValueKey('$kind-profile-${maximum.id(kind)}'));
Finder field(String kind, String name) =>
    find.byKey(ValueKey('$kind-profile-$name'));
Future<void> fill(WidgetTester t, String kind) async {
  for (final entry in values.entries) {
    await t.ensureVisible(field(kind, entry.key));
    await t.enterText(field(kind, entry.key), entry.value);
  }
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Vault editing preserves both companion descriptions and live records',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'companion-profiles',
        name: 'Saved Companions',
      );
      final base = maximum.damaged();
      final familiar = base.srdFamiliars.single.withProfile(
        FormProfile.fromJson({'formName': 'Bat', ...values}),
      );
      final steed = base.otherworldlySteeds.single.withProfile(
        FormProfile.fromJson({
          'formName': base.otherworldlySteeds.single.name,
          ...values,
        }),
      );
      final s = CharacterSession.fromJson(
        base.toJson()
          ..['srdFamiliars'] = [familiar.toJson()]
          ..['otherworldlySteeds'] = [steed.toJson()],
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
      await t.longPress(find.text('Saved Companions'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Retained Companions',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.srdFamiliars.single.toJson(), familiar.toJson());
      expect(saved.otherworldlySteeds.single.toJson(), steed.toJson());
      await helpers.tap(t, find.text('Retained Companions'));
      expect(find.text('Lantern · Familiar'), findsOneWidget);
      expect(find.text('Lantern · Companion'), findsOneWidget);
    },
  );

  for (final kind in ['familiar', 'steed']) {
    test(
      '$kind validates profile identity and preserves it through HP/condition changes',
      () {
        final name = kind == 'familiar'
            ? 'Bat'
            : 'Otherworldly Steed (Celestial)';
        final p = FormProfile.fromJson({'formName': name, ...values});
        final base = maximum.damaged();
        final raw = kind == 'familiar'
            ? base.srdFamiliars.single.toJson()
            : base.otherworldlySteeds.single.toJson();
        Map<String, Object> decode(Map<String, Object> value) =>
            kind == 'familiar'
            ? SrdFamiliar.fromJson(value).toJson()
            : OtherworldlySteed.fromJson(value).toJson();
        expect(decode({...raw, 'profile': p.toJson()})['profile'], p.toJson());
        for (final invalid in [
          {...p.toJson(), 'formName': 'Other'},
          {...p.toJson(), 'displayName': ''},
          {...p.toJson(), 'senses': 'bad\u0000value'},
          {...p.toJson(), 'notes': List.filled(4001, 'a').join()},
        ]) {
          expect(
            () => decode({...raw, 'profile': invalid}),
            throwsFormatException,
          );
        }
        final updated = kind == 'familiar'
            ? base.srdFamiliars.single
                  .withProfile(p)
                  .withHp(base.srdFamiliars.single.hitPoints.adjust(1))
                  .withConditions({'Prone'})
                  .toJson()
            : base.otherworldlySteeds.single
                  .withProfile(p)
                  .withHp(base.otherworldlySteeds.single.hitPoints.adjust(1))
                  .withConditions({'Prone'})
                  .toJson();
        expect(updated['profile'], p.toJson());
        expect(raw.containsKey('profile'), isFalse);
      },
    );

    for (final combat in [false, true]) {
      testWidgets(
        '$kind saves six descriptive fields with independent canonical/HP state combat=$combat',
        (t) async {
          final c = tiger.druid();
          var s = maximum.damaged(combat: combat);
          final dice = RecordedDice([]);
          await lucky.show(t, c, s, dice, (v) => s = v);
          final before = s.toJson();
          final costs = s.usedCombatActions.toSet();
          await maximum.expand(t, kind);
          await helpers.tap(t, edit(kind));
          await fill(t, kind);
          await helpers.tap(t, find.text('Save description'));
          expect(profile(s, kind)!.displayName, 'Lantern');
          expect(
            find.text(
              'Lantern · ${kind == 'familiar' ? 'Familiar' : 'Companion'}',
            ),
            findsOneWidget,
          );
          expect(find.text('Small Test Creature'), findsOneWidget);
          expect(find.text('Senses: Darkvision 90 ft'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(ValueKey('$kind-card-${maximum.id(kind)}')),
              matching: find.text('Languages: Common'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byKey(ValueKey('$kind-card-${maximum.id(kind)}')),
              matching: find.text('Notes: First line\nSecond line'),
            ),
            findsOneWidget,
          );
          expect(s.characterState.toJson(), before['characterState']);
          expect(s.usedCombatActions, costs);
          expect(s.formHitPoints!.toJson(), before['formHitPoints']);
          expect(s.formProfile!.toJson(), before['formProfile']);
          if (kind == 'familiar') {
            expect(s.srdFamiliars.single.formName, 'Bat');
            expect(s.srdFamiliars.single.hitPoints.current, 0);
            expect(s.srdFamiliars.single.conditions, {'Charmed'});
            expect(s.srdFamiliars.single.reference.description, 'Tiny Beast');
            expect(
              s.otherworldlySteeds.single.toJson(),
              (before['otherworldlySteeds'] as List).single,
            );
          } else {
            expect(
              s.otherworldlySteeds.single.creatureType,
              SteedCreatureType.celestial,
            );
            expect(s.otherworldlySteeds.single.slotLevel, 2);
            expect(s.otherworldlySteeds.single.hitPoints.current, 21);
            expect(s.otherworldlySteeds.single.conditions, {'Blinded'});
            expect(
              find.textContaining('Healing Touch (1/Long Rest).'),
              findsOneWidget,
            );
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
          expect(profile(s, kind)!.notes, values['notes']);
          await maximum.expand(t, kind);
          await helpers.tap(
            t,
            find.byKey(ValueKey('$kind-restore-${maximum.id(kind)}')),
          );
          expect(profile(s, kind)!.displayName, 'Lantern');
        },
      );
    }

    testWidgets('$kind cancel and default no-op do not write profile', (
      t,
    ) async {
      final c = tiger.druid();
      var s = maximum.damaged();
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final count = writes;
      final before = s.toJson();
      await maximum.expand(t, kind);
      await helpers.tap(t, edit(kind));
      await fill(t, kind);
      await helpers.tap(t, find.text('Cancel'));
      await helpers.tap(t, edit(kind));
      await helpers.tap(t, find.text('Save description'));
      expect(s.toJson(), before);
      expect(writes, count);
      expect(profile(s, kind), isNull);
    });

    testWidgets(
      '$kind invalid names cannot save; restoring defaults clears only the override',
      (t) async {
        final c = tiger.druid();
        var s = maximum.damaged();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        final defaults = {
          for (final name in values.keys)
            name: t.widget<TextFormField>(field(kind, name)).controller!.text,
        };
        await t.enterText(field(kind, 'displayName'), '');
        await helpers.tap(t, find.text('Save description'));
        expect(find.text('Enter a value.'), findsOneWidget);
        await fill(t, kind);
        await helpers.tap(t, find.text('Save description'));
        await helpers.tap(t, edit(kind));
        for (final entry in defaults.entries) {
          await t.ensureVisible(field(kind, entry.key));
          await t.enterText(field(kind, entry.key), entry.value);
        }
        await helpers.tap(t, find.text('Save description'));
        expect(profile(s, kind), isNull);
      },
    );

    testWidgets(
      '$kind stale description cannot overwrite new HP or recreate removed record',
      (t) async {
        final c = tiger.druid();
        var s = maximum.damaged();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await maximum.expand(t, kind);
        await helpers.tap(t, edit(kind));
        await fill(t, kind);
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
        await helpers.tap(t, find.text('Save description'));
        expect(profile(s, kind), isNull);
        await helpers.tap(t, edit(kind));
        await fill(t, kind);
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
        await helpers.tap(t, find.text('Save description'));
        expect(
          kind == 'familiar' ? s.srdFamiliars : s.otherworldlySteeds,
          isEmpty,
        );
      },
    );

    testWidgets('$kind description preserves Beast critical', (t) async {
      final c = tiger.druid();
      var s = maximum.damaged();
      final dice = RecordedDice([20, 2, 3, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'tiger');
      await maximum.expand(t, kind);
      await helpers.tap(t, edit(kind));
      await fill(t, kind);
      await helpers.tap(t, find.text('Save description'));
      await beasts.damage(t, 'tiger');
      expect(
        s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
        isTrue,
      );
    });
    testWidgets('$kind description fits a narrow large-text phone', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = maximum.damaged();
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await maximum.expand(t, kind);
      await helpers.tap(t, edit(kind));
      await fill(t, kind);
      await helpers.tap(t, find.text('Save description'));
      await helpers.tap(
        t,
        find.byKey(ValueKey('$kind-remove-${maximum.id(kind)}')),
      );
      expect(find.text('Remove Lantern?'), findsOneWidget);
      await helpers.tap(t, find.text('Keep'));
      expect(t.takeException(), isNull);
    });
  }
}
