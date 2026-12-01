import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get ink => find.widgetWithText(OutlinedButton, 'Ink Cloud · Reaction');
Future<void> confirmInk(WidgetTester t) =>
    helpers.tap(t, find.text('Trigger confirmed · Use Ink Cloud'));

void main() {
  test(
    'Octopus profiles corroborate original metadata and retain distinct published triggers',
    () {
      final originals =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, ac, str, dex, con, cube) in [
        ('Octopus', 12, 4, 15, 11, 5),
        ('Giant Octopus', 11, 17, 13, 13, 10),
      ]) {
        final f = wildShapeFormNamed(name)!;
        expect(
          originals.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC $ac'),
        );
        expect(
          (f.armourClass, f.strength, f.dexterity, f.constitution),
          (ac, str, dex, con),
        );
        expect(f.inkCloud!.cubeFeet, cube);
        expect(f.dailyAbilityKeys, {f.inkCloudKey});
        expect(f.rechargeAbilities, isEmpty);
      }
      expect(
        wildShapeFormNamed('Octopus')!.inkCloud!.trigger,
        contains('ended its turn within 5 feet'),
      );
      expect(
        wildShapeFormNamed('Giant Octopus')!.inkCloud!.trigger,
        contains('took damage while underwater'),
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Giant Octopus')!, 7),
        isFalse,
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Giant Octopus')!, 8),
        isTrue,
      );
    },
  );

  for (final form in ['Octopus', 'Giant Octopus']) {
    testWidgets(
      '$form Ink Cloud cancellation is free and confirmation spends only Reaction and daily use',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, form);
        final before = s.characterState.toJson();
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, ink);
        expect(
          find.textContaining('${form == 'Octopus' ? 5 : 10}-foot Cube'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Opportunity Attacks at the table'),
          findsOneWidget,
        );
        await helpers.tap(t, find.text('Cancel'));
        expect(s.usedCombatActions, isEmpty);
        expect(s.usedBeastDailyAbilities, isEmpty);
        await helpers.tap(t, ink);
        await confirmInk(t);
        expect(s.usedCombatActions, {CombatActionCost.reaction});
        expect(s.usedBeastDailyAbilities, {
          wildShapeFormNamed(form)!.inkCloudKey,
        });
        expect(s.characterState.toJson(), before);
        expect(s.expendedBeastAttacks, isEmpty);
        expect(dice.requestedSides, isEmpty);
        expect(t.widget<OutlinedButton>(ink).onPressed, isNull);
      },
    );

    testWidgets(
      '$form daily use survives portable reload, turns and encounter changes with no recharge roll',
      (t) async {
        final c = tiger.druid();
        final key = wildShapeFormNamed(form)!.inkCloudKey!;
        var s = CharacterSession.fromJson(
          beasts.formSession(c, form).toJson()
            ..['usedBeastDailyAbilities'] = [key],
        );
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        expect(doc.session.validUsedBeastDailyAbilitiesFor(c), {key});
        final dice = RecordedDice([]);
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        await helpers.tap(t, find.text('Next Turn'));
        expect(s.usedCombatActions, isEmpty);
        expect(s.usedBeastDailyAbilities, {key});
        expect(t.widget<OutlinedButton>(ink).onPressed, isNull);
        await helpers.tap(t, find.text('End Combat'));
        expect(s.isInCombat, isFalse);
        expect(s.toJson()['usedBeastDailyAbilities'], [key]);
        await lucky.show(
          t,
          c,
          CharacterSession.fromJson(s.toJson()),
          dice,
          (v) => s = v,
        );
        await helpers.tap(t, find.text('Combat'));
        await helpers.tap(t, find.byIcon(Icons.check));
        expect(s.usedBeastDailyAbilities, {key});
        expect(t.widget<OutlinedButton>(ink).onPressed, isNull);
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  for (final critical in [false, true]) {
    testWidgets(
      'Octopus fixed damage critical=$critical consumes no damage dice',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Octopus');
        final dice = RecordedDice([critical ? 20 : 10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'octopus');
        await beasts.damage(t, 'octopus');
        expect(s.timeline.first.title, 'Octopus Tentacles Damage: 1');
        expect(dice.requestedSides, [20]);
      },
    );

    testWidgets(
      'Giant Octopus critical=$critical retains separate target grapple guidance and correct dice',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Giant Octopus');
        final dice = RecordedDice(critical ? [20, 1, 2, 3, 4] : [10, 1, 2]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'giant-octopus');
        expect(s.timeline.first.detail, contains('escape DC 13'));
        await beasts.damage(t, 'giant-octopus');
        expect(
          s.timeline.first.title,
          critical
              ? 'Giant Octopus Tentacles Critical Damage: 13'
              : 'Giant Octopus Tentacles Damage: 6',
        );
        expect(s.characterState.activeConditions, isEmpty);
        expect(dice.requestedSides, critical ? [20, 6, 6, 6, 6] : [20, 6, 6]);
      },
    );
  }

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets('$rest daily recovery applies only after completed Long Rest', (
      t,
    ) async {
      final c = tiger.druid();
      final key = wildShapeFormNamed('Octopus')!.inkCloudKey!;
      final base = beasts.formSession(c, 'Octopus');
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['isInCombat'] = false
          ..['characterState'] = base.characterState
              .copyWith(
                resourceValues: {
                  ...base.characterState.resourceValues,
                  wildShapeResourceId: 0,
                },
              )
              .toJson()
          ..['usedBeastDailyAbilities'] = [key],
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text(rest));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedBeastDailyAbilities, {key});
      await helpers.tap(t, find.text(rest));
      await helpers.tap(t, find.text('Take $rest'));
      expect(s.usedBeastDailyAbilities, rest == 'Long Rest' ? isEmpty : {key});
    });
  }

  testWidgets(
    'Long Rest can recover daily abilities when ordinary resources are full',
    (t) async {
      final c = tiger.druid();
      final base = beasts.formSession(c, 'Octopus');
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['isInCombat'] = false
          ..['characterState'] = base.characterState
              .copyWith(currentHp: base.characterState.maxHp, temporaryHp: 0)
              .toJson()
          ..['usedBeastDailyAbilities'] = [
            wildShapeFormNamed('Octopus')!.inkCloudKey!,
          ],
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Long Rest'));
      expect(
        find.textContaining('Restore used Beast daily abilities'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Take Long Rest'));
      expect(s.usedBeastDailyAbilities, isEmpty);
    },
  );

  for (final inkFirst in [true, false]) {
    testWidgets(
      'Giant Octopus 10-foot Tentacles and Ink Cloud compete for Reaction inkFirst=$inkFirst',
      (t) async {
        final c = tiger
            .druid(18)
            .copyWith(
              additionalClassLevels: {'Barbarian': 10},
              subclasses: {'Barbarian': 'Path of the Berserker'},
            );
        var s = beasts.formSession(c, 'Giant Octopus');
        final dice = RecordedDice(inkFirst ? [] : [10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final retaliation = find.widgetWithText(
          OutlinedButton,
          'Retaliation · Reaction',
        );
        expect(t.widget<OutlinedButton>(retaliation).onPressed, isNotNull);
        if (inkFirst) {
          await helpers.tap(t, ink);
          await confirmInk(t);
          expect(t.widget<OutlinedButton>(retaliation).onPressed, isNull);
        } else {
          await helpers.tap(t, retaliation);
          await helpers.tap(
            t,
            find.text('Retaliate with Giant Octopus Tentacles'),
          );
          expect(s.usedBeastDailyAbilities, isEmpty);
          expect(t.widget<OutlinedButton>(ink).onPressed, isNull);
        }
        expect(s.usedCombatActions, {CombatActionCost.reaction});
      },
    );
  }

  testWidgets(
    'Ape Retaliation excludes ranged Rock while retaining natural Fist',
    (t) async {
      final c = tiger
          .druid(14)
          .copyWith(
            additionalClassLevels: {'Barbarian': 10},
            subclasses: {'Barbarian': 'Path of the Berserker'},
          );
      var s = beasts.formSession(c, 'Ape');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Retaliation · Reaction'));
      expect(find.text('Retaliate with Ape Fist'), findsOneWidget);
      expect(find.text('Retaliate with Ape Rock'), findsNothing);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
    },
  );

  test(
    'daily parser rejects malformed use lists and normalizes expired, foreign and ineligible uses',
    () {
      final c = tiger.druid();
      final base = beasts.formSession(c, 'Octopus');
      final key = wildShapeFormNamed('Octopus')!.inkCloudKey!;
      for (final invalid in [
        true,
        key,
        [key, 1],
        List.filled(17, key),
      ]) {
        expect(
          CharacterSession.fromJson(
            base.toJson()..['usedBeastDailyAbilities'] = invalid,
          ).usedBeastDailyAbilities,
          isEmpty,
        );
      }
      final s = CharacterSession.fromJson(
        base.toJson()
          ..['usedBeastDailyAbilities'] = [
            key,
            'beast-daily:Giant Octopus:ink-cloud',
          ],
      );
      expect(s.validUsedBeastDailyAbilitiesFor(c), {key});
      final expired = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = (s.characterState.toJson()
            ..['wildShapeTurnsRemaining'] = 0),
      );
      expect(expired.validUsedBeastDailyAbilitiesFor(c), isEmpty);
      final giant = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Octopus').toJson()
          ..['usedBeastDailyAbilities'] = [
            'beast-daily:Giant Octopus:ink-cloud',
          ],
      );
      expect(giant.validUsedBeastDailyAbilitiesFor(tiger.druid(7)), isEmpty);
    },
  );

  testWidgets('expiry clears spent daily use without refunding Reaction', (
    t,
  ) async {
    final c = tiger.druid();
    final base = beasts.formSession(c, 'Octopus');
    var s = CharacterSession.fromJson(
      base.toJson()
        ..['characterState'] = (base.characterState.toJson()
          ..['wildShapeTurnsRemaining'] = 0)
        ..['usedCombatActions'] = ['reaction']
        ..['usedBeastDailyAbilities'] = [
          wildShapeFormNamed('Octopus')!.inkCloudKey!,
        ],
    );
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    expect(s.characterState.wildShapeForm, isNull);
    expect(s.usedBeastDailyAbilities, isEmpty);
    expect(s.usedCombatActions, {CombatActionCost.reaction});
  });

  testWidgets('Vault editing retains spent daily use', (t) async {
    final c = tiger.druid().copyWith(
      id: 'octopus-daily-save',
      name: 'Octopus Saved',
    );
    final key = wildShapeFormNamed('Octopus')!.inkCloudKey!;
    final repo = InMemoryCharacterSessionRepository();
    final defs = InMemoryCharacterDefinitionRepository();
    await repo.saveSessions({
      c.id: CharacterSession.fromJson(
        beasts.formSession(c, 'Octopus').toJson()
          ..['usedBeastDailyAbilities'] = [key],
      ),
    });
    await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
    await t.pumpWidget(
      WhetstoneApp(
        repository: repo,
        definitionRepository: defs,
        diceRoller: RecordedDice([]),
      ),
    );
    await t.pumpAndSettle();
    await t.longPress(find.text('Octopus Saved'));
    await t.pumpAndSettle();
    await helpers.tap(t, find.text('Edit Character'));
    for (var step = 0; step < 8; step++) {
      await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
    }
    await t.enterText(
      find.byKey(const ValueKey('character-name')),
      'Octopus Retained',
    );
    await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
    expect((await repo.loadSessions())[c.id]!.usedBeastDailyAbilities, {key});
    await helpers.tap(t, find.text('Octopus Retained'));
    expect(t.widget<OutlinedButton>(ink).onPressed, isNull);
  });

  testWidgets('Ink Cloud confirmation fits a narrow phone with large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = beasts.formSession(c, 'Giant Octopus');
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, ink);
    await confirmInk(t);
    expect(s.usedCombatActions, {CombatActionCost.reaction});
    expect(t.takeException(), isNull);
  });
}
