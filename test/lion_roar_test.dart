import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'beast_multiattack_test.dart' as multi;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const lionId = 'wild-shape-lion';
Finder get replacement => find.widgetWithText(
  OutlinedButton,
  'Roar · Replace one Multiattack attack',
);
Future<void> rend(WidgetTester t, {bool ally = false}) async {
  await beasts.attack(t, 'lion');
  await helpers.tap(t, find.text(ally ? 'Yes' : 'No'));
}

Future<void> roar(
  WidgetTester t, {
  bool failed = true,
  bool replace = false,
}) async {
  await helpers.tap(t, replace ? replacement : find.text('Roar · Action'));
  await helpers.tap(
    t,
    find.text(
      failed
          ? 'Eligible target · Save failed'
          : 'Eligible target · Save succeeded',
    ),
  );
}

void main() {
  test(
    'Lion source and original metadata define Pack Tactics, two Rends and one optional Roar',
    () {
      final f = wildShapeFormNamed('Lion')!;
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      expect(
        entries.singleWhere((e) => e['Name'] == f.name)['Details'],
        contains('1 • AC 12 • Speed 50 ft'),
      );
      expect((f.strength, f.dexterity, f.constitution), (17, 15, 11));
      expect(f.skillModifiers, {'perception': 3, 'stealth': 4});
      expect(f.packTactics, isTrue);
      expect(f.trait, contains('25 feet'));
      expect(f.combatAttack!.attackModifier, 5);
      expect(f.combatAttack!.damageFormula, '1d8 + 3');
      expect(f.multiattack, {lionId: 2});
      expect(f.saveAction!.saveAbility, Ability.wisdom);
      expect(f.saveAction!.dc, 11);
      expect(f.saveAction!.damageFormula, isNull);
      expect(f.saveAction!.replacesMultiattackAttackId, lionId);
      expect(wildShapeFormAvailableAt(f, 7), isFalse);
      expect(wildShapeFormAvailableAt(f, 8), isTrue);
    },
  );

  for (final failed in [true, false]) {
    testWidgets(
      'standalone Roar failed=$failed spends one Action and no dice or player conditions',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Lion');
        final dice = RecordedDice([]);
        final uses = s.characterState.resourceValues;
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Roar · Action'));
        expect(
          find.textContaining('one creature within 15 feet'),
          findsOneWidget,
        );
        expect(find.textContaining('DC 11 Wisdom'), findsOneWidget);
        await helpers.tap(t, find.text('Cancel'));
        expect(s.usedCombatActions, isEmpty);
        await roar(t, failed: failed);
        expect(
          s.timeline.first.title,
          failed ? 'Roar · Target failed save' : 'Roar · Target saved',
        );
        expect(
          s.timeline.first.detail,
          contains(
            failed
                ? 'Frightened until the start of your next turn'
                : 'No damage or effect',
          ),
        );
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(
          s.characterState.activeConditions,
          isNot(contains('Frightened')),
        );
        expect(s.characterState.resourceValues, uses);
        expect(
          (s.characterState.currentHp, s.characterState.temporaryHp),
          (12, 8),
        );
        expect(dice.requestedSides, isEmpty);
      },
    );

    for (final roarFirst in [true, false]) {
      testWidgets(
        'Roar failed=$failed first=$roarFirst replaces exactly one Rend',
        (t) async {
          final c = tiger.druid();
          var s = beasts.formSession(c, 'Lion');
          final dice = RecordedDice([10]);
          await lucky.show(t, c, s, dice, (v) => s = v);
          await multi.start(t);
          if (!roarFirst) await rend(t);
          await helpers.tap(t, replacement);
          await helpers.tap(t, find.text('Cancel'));
          expect(s.beastMultiattackRemaining, {lionId: roarFirst ? 2 : 1});
          expect(s.beastMultiattackSaveUsed, isFalse);
          await roar(t, failed: failed, replace: true);
          if (roarFirst) {
            expect(s.beastMultiattackRemaining, {lionId: 1});
            expect(s.beastMultiattackSaveUsed, isTrue);
            expect(t.widget<OutlinedButton>(replacement).onPressed, isNull);
            await rend(t);
          }
          expect(s.beastMultiattackRemaining, isEmpty);
          expect(s.beastMultiattackSaveUsed, isFalse);
          expect(s.usedCombatActions, {CombatActionCost.action});
          expect(s.attackActionAttacksRemaining, 0);
          await beasts.attack(t, 'lion');
          expect(find.byType(AlertDialog), findsNothing);
          expect(dice.requestedSides, [20]);
        },
      );
    }
  }

  testWidgets(
    'portable reload preserves spent Roar replacement and Next Turn enables a fresh one',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Lion');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await multi.start(t);
      await roar(t, replace: true);
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(doc.session.validBeastMultiattackSaveUsedFor(c), isTrue);
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      expect(s.beastMultiattackRemaining, {lionId: 1});
      expect(t.widget<OutlinedButton>(replacement).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.beastMultiattackSaveUsed, isFalse);
      await multi.start(t);
      await roar(t, replace: true);
      expect(s.beastMultiattackRemaining, {lionId: 1});
      expect(s.beastMultiattackSaveUsed, isTrue);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Roar preserves a queued d20 mode and a Rend critical without damage dice',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Lion');
      final dice = RecordedDice([20, 2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await multi.start(t);
      await rend(t);
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await roar(t, replace: true);
      expect(dice.requestedSides, [20]);
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
      await beasts.damage(t, 'lion');
      expect(s.timeline.first.title, 'Lion Rend Critical Damage: 8');
      expect(dice.requestedSides, [20, 8, 8]);
    },
  );

  testWidgets(
    'Action Surge starts a fresh Multiattack with its own optional Roar',
    (t) async {
      final c = tiger.druid(10).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Lion').toJson()..['actionSurge'] = 'available',
      );
      final dice = RecordedDice([10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await multi.start(t);
      expect(s.actionSurge, ActionSurgeState.spent);
      await roar(t, replace: true);
      await rend(t);
      expect(s.usedCombatActions, isEmpty);
      await multi.start(t);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.beastMultiattackSaveUsed, isFalse);
      await roar(t, replace: true);
      expect(s.beastMultiattackRemaining, {lionId: 1});
      expect(s.beastMultiattackSaveUsed, isTrue);
    },
  );

  testWidgets('Roar cannot spend one ordinary remaining Extra Attack attack', (
    t,
  ) async {
    final c = tiger.druid(13).copyWith(additionalClassLevels: {'Fighter': 5});
    final s = CharacterSession.fromJson(
      beasts.formSession(c, 'Lion').toJson()
        ..['usedCombatActions'] = ['action']
        ..['attackActionAttacksRemaining'] = 1,
    );
    await lucky.show(t, c, s, RecordedDice([]), (_) {});
    expect(
      t
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Roar · Action'),
          )
          .onPressed,
      isNull,
    );
    expect(replacement, findsNothing);
  });

  test(
    'replacement markers are discarded for unpaid, noncombat and non-replacing forms',
    () {
      final c = tiger.druid();
      final paid = beasts.formSession(c, 'Lion').toJson()
        ..['usedCombatActions'] = ['action']
        ..['beastMultiattackRemaining'] = {lionId: 1}
        ..['beastMultiattackSaveUsed'] = true;
      expect(
        CharacterSession.fromJson(paid).validBeastMultiattackSaveUsedFor(c),
        isTrue,
      );
      expect(
        CharacterSession.fromJson({
          ...paid,
          'usedCombatActions': <String>[],
        }).validBeastMultiattackSaveUsedFor(c),
        isFalse,
      );
      expect(
        CharacterSession.fromJson({
          ...paid,
          'isInCombat': false,
        }).validBeastMultiattackSaveUsedFor(c),
        isFalse,
      );
      final bear = multi.queued(c).toJson()
        ..['beastMultiattackSaveUsed'] = true;
      expect(
        CharacterSession.fromJson(bear).validBeastMultiattackSaveUsedFor(c),
        isFalse,
      );
    },
  );

  testWidgets(
    'Ready offers non-damaging Roar and spends only Reaction after target confirmation',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Lion');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Roar when it approaches');
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(t, find.text('Roar (target save)').last);
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.readiedEffect, 'beast-save:$lionId:Roar');
      expect(s.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(t, find.text('Trigger'));
      await helpers.tap(t, find.text('Eligible target · Save failed'));
      expect(s.readiedEffect, isNull);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.timeline.first.title, 'Roar · Target failed save');
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Vault editing retains a spent replacement and its remaining Rend',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'lion-save-test',
        name: 'Lion Saved',
      );
      final s = CharacterSession.fromJson(
        beasts.formSession(c, 'Lion').toJson()
          ..['usedCombatActions'] = ['action']
          ..['beastMultiattackRemaining'] = {lionId: 1}
          ..['beastMultiattackSaveUsed'] = true,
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
      await t.longPress(find.text('Lion Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Lion Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!;
      expect(saved.beastMultiattackRemaining, {lionId: 1});
      expect(saved.beastMultiattackSaveUsed, isTrue);
      await helpers.tap(t, find.text('Lion Retained'));
      expect(t.widget<OutlinedButton>(replacement).onPressed, isNull);
    },
  );

  testWidgets(
    'Roar replacement and target confirmation fit a phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Lion');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await multi.start(t);
      await roar(t, replace: true);
      expect(s.beastMultiattackRemaining, {lionId: 1});
      expect(t.takeException(), isNull);
    },
  );
}
