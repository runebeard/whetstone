import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/content/wild_shape_references.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/modes/exploration_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'package:whetstone/widgets/wild_shape_reference_card.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'known_wild_shape_forms_test.dart' as known;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get card => find.byKey(const ValueKey('wild-shape-reference-card'));

void main() {
  testWidgets(
    'transformation preview neither activates a form nor spends costs, then normal selection works',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final before = s.toJson();
      final uses = s.characterState.resourceValues[wildShapeResourceId]!;
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField).first, 'Hawk');
      await t.pumpAndSettle();
      await helpers.tap(t, find.byTooltip('Preview Hawk'));
      expect(find.byType(WildShapeStatBlock), findsOneWidget);
      expect(
        find.textContaining('Tiny Beast\nStat-block HP 7'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Close'));
      expect(find.text('Choose a Wild Shape form'), findsOneWidget);
      expect(s.toJson(), before);
      await helpers.tap(t, find.widgetWithText(SimpleDialogOption, 'Hawk'));
      expect(s.characterState.wildShapeForm, 'Hawk');
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.characterState.resourceValues[wildShapeResourceId], uses - 1);
      expect(dice.requestedSides, isEmpty);
      expect(card, findsOneWidget);
    },
  );

  testWidgets(
    'full known-form list still permits preview without selecting a ninth form or losing its draft',
    (t) async {
      var c = tiger.druid().copyWith(knownWildShapeForms: known.eight);
      var s = beasts.formSession(c, 'Tiger');
      await known.show(t, c, s, (v) => c = v, (v) => s = v);
      final before = s.toJson();
      await known.manage(t);
      await t.enterText(known.search, 'Hawk');
      await t.pumpAndSettle();
      expect(
        t
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('known-form-Hawk')),
            )
            .onChanged,
        isNull,
      );
      await helpers.tap(t, find.byTooltip('Preview Hawk'));
      expect(
        find.textContaining('Tiny Beast\nStat-block HP 7'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Close'));
      expect(find.text('All 8 forms selected'), findsOneWidget);
      expect(
        t
            .widget<EditableText>(
              find.descendant(
                of: known.search,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'Hawk',
      );
      expect(
        t
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('known-form-Hawk')),
            )
            .value,
        isFalse,
      );
      await helpers.tap(t, find.text('Cancel'));
      expect(c.knownWildShapeForms, known.eight);
      expect(s.toJson(), before);
    },
  );

  testWidgets(
    'known-form preview preserves unsaved replacements through nested close and save',
    (t) async {
      var c = tiger.druid(2).copyWith(knownWildShapeForms: known.four);
      var s = lucky.sessionFor(c, combat: true);
      await known.show(t, c, s, (v) => c = v, (v) => s = v);
      final before = s.toJson();
      await known.manage(t);
      await known.choose(t, 'Wolf');
      await t.enterText(known.search, 'Octopus');
      await t.pumpAndSettle();
      await helpers.tap(t, find.byTooltip('Preview Octopus'));
      await helpers.tap(t, find.text('Close'));
      expect(find.text('Choose 1 more · 3/4'), findsOneWidget);
      expect(s.toJson(), before);
      await known.choose(t, 'Octopus');
      await helpers.tap(t, known.save);
      expect(c.knownWildShapeForms, ['Cat', 'Frog', 'Octopus', 'Rat']);
      expect(
        s.toJson()..remove('timeline'),
        Map.of(before)..remove('timeline'),
      );
      expect(s.timeline.single.title, 'Known Wild Shape forms saved');
    },
  );

  testWidgets(
    'known forms do not invent previews for table-approved names or offer gated flying forms',
    (t) async {
      var c = tiger
          .druid(2)
          .copyWith(knownWildShapeForms: ['Cat', 'Frog', 'Rat', 'Table Beast']);
      var s = lucky.sessionFor(c);
      await known.show(t, c, s, (v) => c = v, (v) => s = v);
      await known.manage(t);
      await t.enterText(known.search, 'Table Beast');
      await t.pumpAndSettle();
      expect(find.byTooltip('Preview Table Beast'), findsNothing);
      await t.enterText(known.search, 'Hawk');
      await t.pumpAndSettle();
      expect(find.byTooltip('Preview Hawk'), findsNothing);
      expect(
        find.text('No eligible forms match at this Druid level.'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Cancel'));
    },
  );

  testWidgets(
    'known-form preview and return fit a narrow large-text phone at capacity',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      var c = tiger.druid().copyWith(knownWildShapeForms: known.eight);
      var s = lucky.sessionFor(c);
      await known.show(t, c, s, (v) => c = v, (v) => s = v);
      await known.manage(t);
      await t.enterText(known.search, 'Giant Toad');
      await t.pumpAndSettle();
      await t.ensureVisible(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(ListView),
        ),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byTooltip('Preview Giant Toad'),
        140,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await helpers.tap(t, find.byTooltip('Preview Giant Toad'));
      expect(find.byType(WildShapeStatBlock), findsOneWidget);
      await helpers.tap(t, find.text('Close'));
      await helpers.tap(t, find.text('Cancel'));
      expect(t.takeException(), isNull);
      expect(c.knownWildShapeForms, known.eight);
    },
  );

  test(
    'all captured names and the recovery Crab have sourced reference metadata',
    () {
      final originals =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      final names = {...originals.map((e) => e['Name'] as String), 'Crab'};
      expect(names, hasLength(64));
      expect(wildShapeReferences.keys.toSet(), names);
      expect(suggestedWildShapeForms.map((f) => f.name).toSet(), names);
      for (final entry in originals) {
        final name = entry['Name'] as String;
        final form = wildShapeFormNamed(name)!;
        final details = (entry['Details'] as String).split(' • ');
        expect('AC ${form.armourClass}', details[1], reason: name);
        final speeds = form.speed.toLowerCase().replaceAll('.', '').split(', ');
        for (final speed in details.skip(2)) {
          expect(
            speeds,
            contains(speed.replaceFirst('Speed ', '').toLowerCase()),
            reason: name,
          );
        }
        final firstLevel = details.any((part) => part.startsWith('Fly '))
            ? 8
            : switch (details.first) {
                '1' => 8,
                '1/2' => 4,
                _ => 2,
              };
        expect(
          wildShapeFormAvailableAt(form, firstLevel),
          isTrue,
          reason: name,
        );
        expect(
          wildShapeFormAvailableAt(form, firstLevel - 1),
          isFalse,
          reason: name,
        );
      }
      for (final name in names) {
        final ref = wildShapeFormNamed(name)!.reference!;
        expect(ref.hitPoints, greaterThan(0), reason: name);
        expect(ref.creatureType, 'Beast');
        expect(
          ref.size,
          anyOf('Tiny', 'Small', 'Medium', 'Large'),
          reason: name,
        );
        if (name != 'Hawk') {
          expect(ref.srdPage, inInclusiveRange(344, 364), reason: name);
        }
      }
      expect(wildShapeReferences['Giant Octopus']!.hitPoints, 45);
      expect(wildShapeReferences['Pony']!.hitPoints, 11);
      expect(wildShapeReferences['Pteranodon']!.size, 'Medium');
      expect(wildShapeReferences['Giant Toad']!.hitPoints, 39);
    },
  );

  for (final (name, fixture) in [
    ('Hawk', 'original-druid8-hawk.character.json'),
    ('Tiger', 'original-quick-druid8-tiger.character.json'),
  ]) {
    test(
      '$name reference matches the captured original including its HP override',
      () {
        final original = jsonDecode(
          File('recovery/beta5-reference/$fixture').readAsStringSync(),
        );
        final creature =
            (original['session']['controlledCreatures'] as List).single;
        final ref = wildShapeFormNamed(name)!.reference!;
        expect(ref.hitPoints, creature['maximumHp']);
        expect(ref.size, creature['size']);
        expect(ref.creatureType, creature['creatureType']);
        expect(ref.capturedOriginal, isTrue);
      },
    );
  }

  for (final combat in [false, true]) {
    for (final (name, hp, size) in [
      ('Hawk', 7, 'Tiny'),
      ('Tiger', 30, 'Large'),
      ('Giant Frog', 18, 'Medium'),
    ]) {
      testWidgets(
        '$name card/details in combat=$combat do not alter HP or paid session state',
        (t) async {
          final c = tiger.druid();
          final raw = beasts.formSession(c, name).toJson()
            ..['isInCombat'] = combat;
          var s = CharacterSession.fromJson(raw);
          final dice = RecordedDice([]);
          var writes = 0;
          await lucky.show(t, c, s, dice, (v) {
            s = v;
            writes++;
          });
          final before = s.toJson();
          writes = 0;
          expect(card, findsOneWidget);
          expect(
            find.byType(combat ? CombatModeView : ExplorationModeView),
            findsOneWidget,
          );
          expect(
            find.descendant(of: card, matching: find.text('$size Beast')),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: card,
              matching: find.text(
                'Stat-block HP $hp · AC ${wildShapeFormNamed(name)!.armourClass}',
              ),
            ),
            findsOneWidget,
          );
          final live = t.widget<HpBox>(find.byType(HpBox));
          expect((live.currentHp, live.maxHp, live.temporaryHp), (12, 20, 8));
          await helpers.tap(t, find.text('Form details'));
          final details = find.descendant(
            of: find.byType(WildShapeStatBlock),
            matching: find.byType(Text),
          );
          expect(
            t.widget<Text>(details).data,
            contains('$size Beast\nStat-block HP $hp'),
          );
          expect(
            t.widget<Text>(details).data,
            contains(wildShapeFormNamed(name)!.attack),
          );
          await helpers.tap(t, find.text('Close'));
          expect(s.toJson(), before);
          expect(writes, 0);
          expect(dice.requestedSides, isEmpty);
          final doc = PortableCharacterDocument.decode(
            PortableCharacterDocument(character: c, session: s).encode(),
          );
          await lucky.show(t, doc.character, doc.session, dice, (v) => s = v);
          expect(card, findsOneWidget);
          expect(s.characterState.currentHp, 12);
          expect(s.characterState.temporaryHp, 8);
        },
      );
    }
  }

  for (final (name, level, turns) in [
    ('Hawk', 7, 2400),
    ('Tiger', 8, 0),
    ('Table-approved Beast', 8, 2400),
  ]) {
    testWidgets(
      'no invented or unavailable card for $name level=$level turns=$turns',
      (t) async {
        final c = tiger.druid(level);
        final raw = beasts.formSession(c, name).toJson();
        (raw['characterState'] as Map)['wildShapeTurnsRemaining'] = turns;
        var s = CharacterSession.fromJson(raw);
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        expect(card, findsNothing);
        expect(find.text('Form details'), findsNothing);
      },
    );
  }

  testWidgets(
    'live damage consumes character temporary HP without changing reference HP',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Tiger');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('❤️ HP'));
      await t.enterText(find.byType(TextField).first, '10');
      await helpers.tap(t, find.text('🗡 Damage'));
      expect(s.characterState.temporaryHp, 0);
      expect(s.characterState.currentHp, 10);
      expect(
        find.descendant(
          of: card,
          matching: find.text('Stat-block HP 30 · AC 13'),
        ),
        findsOneWidget,
      );
    },
  );

  for (final combat in [false, true]) {
    testWidgets(
      'reference and long details fit narrow large-text phone combat=$combat',
      (t) async {
        t.view.physicalSize = const Size(320, 568);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        t.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final c = tiger.druid();
        final raw = beasts.formSession(c, 'Giant Toad').toJson()
          ..['isInCombat'] = combat;
        var s = CharacterSession.fromJson(raw);
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await helpers.tap(t, find.text('Form details'));
        expect(find.byType(WildShapeStatBlock), findsOneWidget);
        await helpers.tap(t, find.text('Close'));
        expect(t.takeException(), isNull);
        expect(s.characterState.currentHp, 12);
      },
    );
  }
}
