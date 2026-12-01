import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'horde_breaker_test.dart' as horde;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const bearId = 'wild-shape-black-bear';
Finder get multi => find.widgetWithText(OutlinedButton, 'Multiattack · Action');
CharacterSession queued(
  Character c, {
  int count = 1,
  bool paid = true,
  ActionSurgeState? surge,
  int normalRemaining = 0,
  String form = 'Black Bear',
}) => CharacterSession(
  characterState: beasts.formSession(c, form).characterState,
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
  usedCombatActions: {if (paid) CombatActionCost.action},
  actionSurge: surge,
  beastMultiattackRemaining: {bearId: count},
  attackActionAttacksRemaining: normalRemaining,
);
Future<void> start(WidgetTester t) async {
  await helpers.tap(t, multi);
  await helpers.tap(t, find.text('Use Multiattack'));
}

void main() {
  test(
    'Black Bear source statistics, original selector metadata and two-Rend action agree',
    () {
      final f = wildShapeFormNamed('Black Bear')!;
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      expect(
        entries.singleWhere((e) => e['Name'] == f.name)['Details'],
        contains('AC 11'),
      );
      expect((f.strength, f.dexterity, f.constitution), (15, 12, 14));
      expect(f.skillModifiers['perception'], 5);
      expect(f.combatAttack!.attackModifier, 4);
      expect(f.combatAttack!.damageFormula, '1d6 + 2');
      expect(f.multiattack, {bearId: 2});
      expect(wildShapeFormAvailableAt(f, 3), isFalse);
      expect(wildShapeFormAvailableAt(f, 4), isTrue);
    },
  );

  test(
    'queued Multiattack round trips and rejects unpaid, foreign, excessive or expired state',
    () {
      final c = tiger.druid(4);
      final valid = queued(c);
      expect(
        CharacterSession.fromJson(valid.toJson()).validBeastMultiattackFor(c),
        {bearId: 1},
      );
      expect(
        queued(
          c,
          paid: false,
          surge: ActionSurgeState.spent,
        ).validBeastMultiattackFor(c),
        {bearId: 1},
      );
      for (final s in [
        queued(c, count: 3),
        queued(c, count: 0),
        queued(c, count: -1),
        queued(c, paid: false),
        queued(c, form: 'Wolf'),
        CharacterSession.fromJson(valid.toJson()..['isInCombat'] = false),
        CharacterSession.fromJson(
          valid.toJson()..['beastMultiattackRemaining'] = {'foreign': 1},
        ),
        CharacterSession.fromJson(
          valid.toJson()..['beastMultiattackRemaining'] = {bearId: 'two'},
        ),
        CharacterSession.fromJson(
          valid.toJson()
            ..['characterState'] = valid.characterState
                .copyWith(currentHp: 0)
                .toJson(),
        ),
        CharacterSession.fromJson(
          valid.toJson()
            ..['characterState'] = (valid.characterState.toJson()
              ..['wildShapeTurnsRemaining'] = 0),
        ),
      ]) {
        expect(s.validBeastMultiattackFor(c), isEmpty);
      }
      expect(valid.validBeastMultiattackFor(c.copyWith(level: 3)), isEmpty);
      expect(
        valid.validBeastMultiattackFor(c.copyWith(characterClass: 'Fighter')),
        isEmpty,
      );
      expect(
        CharacterSession.fromJson(
          valid.toJson()..['isInCombat'] = false,
        ).toJson(),
        isNot(contains('beastMultiattackRemaining')),
      );
    },
  );

  testWidgets(
    'Multiattack cancellation spends no Action, dice or Wild Shape use',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Black Bear');
      final resources = s.characterState.resourceValues;
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, multi);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.characterState.resourceValues, resources);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'one Action queues exactly two Rends with independent critical damage',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Black Bear');
      final resources = s.characterState.resourceValues;
      final dice = RecordedDice([20, 3, 4, 10, 2]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await start(t);
      expect(s.beastMultiattackRemaining, {bearId: 2});
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(t.widget<OutlinedButton>(multi).onPressed, isNull);
      await beasts.attack(t, 'black-bear');
      expect(s.beastMultiattackRemaining, {bearId: 1});
      await beasts.damage(t, 'black-bear');
      expect(s.timeline.first.title, 'Black Bear Rend Critical Damage: 9');
      await beasts.attack(t, 'black-bear');
      expect(s.beastMultiattackRemaining, isEmpty);
      await beasts.damage(t, 'black-bear');
      expect(s.timeline.first.title, 'Black Bear Rend Damage: 4');
      await beasts.attack(t, 'black-bear');
      expect(dice.requestedSides, [20, 6, 6, 20, 6]);
      expect(s.attackActionAttacksRemaining, 0);
      expect(s.characterState.resourceValues, resources);
      expect(s.characterState.currentHp, 12);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'ordinary Rend uses the ordinary Attack action and grants no free Multiattack',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Black Bear');
      final dice = RecordedDice([10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'black-bear');
      expect(s.timeline.first.title, 'Black Bear Rend Attack: 14');
      expect(s.beastMultiattackRemaining, isEmpty);
      await beasts.attack(t, 'black-bear');
      expect(dice.requestedSides, [20]);
      expect(t.widget<OutlinedButton>(multi).onPressed, isNull);
    },
  );

  testWidgets(
    'portable reload preserves one remaining Rend rather than refilling the action',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Black Bear');
      final dice = RecordedDice([10, 11]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await start(t);
      await beasts.attack(t, 'black-bear');
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(loaded.session.beastMultiattackRemaining, {bearId: 1});
      await lucky.show(t, c, loaded.session, dice, (v) => s = v);
      expect(
        find.text('Beast Multiattack: 1 attacks remaining'),
        findsOneWidget,
      );
      await beasts.attack(t, 'black-bear');
      await beasts.attack(t, 'black-bear');
      expect(dice.requestedSides, [20, 20]);
      expect(s.beastMultiattackRemaining, isEmpty);
    },
  );

  testWidgets(
    'Action Surge Multiattack preserves a separately remaining Extra Attack attack',
    (t) async {
      final c = tiger.druid(9).copyWith(additionalClassLevels: {'Fighter': 5});
      var s = queued(
        c,
        count: 0,
        normalRemaining: 1,
        surge: ActionSurgeState.available,
      );
      final dice = RecordedDice([10, 11, 12]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await start(t);
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.attackActionAttacksRemaining, 1);
      await beasts.attack(t, 'black-bear');
      await beasts.attack(t, 'black-bear');
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.attackActionAttacksRemaining, 1);
      await beasts.attack(t, 'black-bear');
      expect(s.attackActionAttacksRemaining, 0);
      await beasts.attack(t, 'black-bear');
      expect(dice.requestedSides, [20, 20, 20]);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'a Multiattack prepaid by Action Surge survives reload with the normal Action unspent',
    (t) async {
      final c = tiger.druid(6).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = queued(
        c,
        count: 0,
        paid: false,
        surge: ActionSurgeState.available,
      );
      final dice = RecordedDice([10, 11, 12]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await start(t);
      expect(s.usedCombatActions, isEmpty);
      expect(s.actionSurge, ActionSurgeState.spent);
      await lucky.show(
        t,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (v) => s = v,
      );
      await beasts.attack(t, 'black-bear');
      await beasts.attack(t, 'black-bear');
      expect(s.usedCombatActions, isEmpty);
      await beasts.attack(t, 'black-bear');
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, [20, 20, 20]);
    },
  );

  testWidgets(
    'Next Turn discards unused attacks and requires a fresh Multiattack choice',
    (t) async {
      final c = tiger.druid(4);
      var s = queued(c);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.usedCombatActions, isEmpty);
      expect(t.widget<OutlinedButton>(multi).onPressed, isNotNull);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'another creature turn confirmation expires unused attacks without refunding Action',
    (t) async {
      final c = tiger.druid(4);
      var s = queued(c);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Track another creature’s turn'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.beastMultiattackRemaining, {bearId: 1});
      await helpers.tap(t, find.text('Track another creature’s turn'));
      await helpers.tap(t, find.text('Different turn confirmed'));
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.usedCombatActions, {CombatActionCost.action});
      await beasts.attack(t, 'black-bear');
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'form loss, incapacity and expiry clear the saved budget without reviving it on recovery',
    (t) async {
      final c = tiger.druid(4);
      for (final reason in ['revert', 'incapacitated', 'zeroHp', 'expired']) {
        var s = queued(c);
        final original = s.characterState;
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final changed = switch (reason) {
          'revert' => original.copyWith(clearWildShape: true),
          'incapacitated' => original.copyWith(
            activeConditions: {'Incapacitated'},
          ),
          'zeroHp' => original.copyWith(currentHp: 0),
          _ => CharacterState.fromJson(
            original.toJson()..['wildShapeTurnsRemaining'] = 0,
          ),
        };
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .onCharacterStateChanged(changed);
        await t.pumpAndSettle();
        expect(s.beastMultiattackRemaining, isEmpty);
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .onCharacterStateChanged(original);
        await t.pumpAndSettle();
        expect(s.beastMultiattackRemaining, isEmpty);
        expect(dice.requestedSides, isEmpty);
      }
    },
  );

  for (final sameTurn in [true, false]) {
    testWidgets(
      'a readied Rend on same turn=$sameTurn is one Reaction attack, independent of the Multiattack queue',
      (t) async {
        final c = tiger.druid(4);
        var s = CharacterSession.fromJson(
          queued(c).toJson()
            ..['readiedAction'] = 'Rend when approached'
            ..['readiedEffect'] = 'weapon:$bearId',
        );
        final dice = RecordedDice([10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Trigger'));
        expect(find.text('Multiattack · Reaction turn'), findsOneWidget);
        await helpers.tap(
          t,
          find.text(sameTurn ? 'Same turn' : 'Another creature’s turn'),
        );
        expect(s.beastMultiattackRemaining, sameTurn ? {bearId: 1} : isEmpty);
        expect(s.usedCombatActions, {
          CombatActionCost.action,
          CombatActionCost.reaction,
        });
        expect(s.readiedAction, isNull);
        expect(dice.requestedSides, [20]);
      },
    );
  }

  testWidgets(
    'Multiattack permits one Horde Breaker without consuming another Rend',
    (t) async {
      final c = horde
          .hunter(level: 7)
          .copyWith(additionalClassLevels: {'Druid': 4});
      var s = beasts.formSession(c, 'Black Bear');
      final dice = RecordedDice([10, 11, 12]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await start(t);
      await beasts.attack(t, 'black-bear');
      await helpers.tap(t, find.text('Skip'));
      expect(s.beastMultiattackRemaining, {bearId: 1});
      expect(s.hordeBreakerUsedThisTurn, isFalse);
      await beasts.attack(t, 'black-bear');
      await horde.confirm(t);
      await helpers.tap(t, find.text('Miss'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      expect(s.usedCombatActions, {CombatActionCost.action});
      await beasts.attack(t, 'black-bear');
      expect(find.byType(AlertDialog), findsNothing);
      expect(dice.requestedSides, [20, 20, 20]);
    },
  );

  testWidgets(
    'Vault definition editing retains a valid paid remaining attack and live HP',
    (t) async {
      final c = tiger
          .druid(4)
          .copyWith(id: 'bear-recovery', name: 'Bear Recovery');
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: queued(c)});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      final dice = RecordedDice([10]);
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: dice,
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Bear Recovery'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Bear Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final stored = (await repo.loadSessions())[c.id]!;
      expect(stored.beastMultiattackRemaining, {bearId: 1});
      expect(stored.characterState.currentHp, 12);
      await helpers.tap(t, find.text('Bear Retained'));
      await beasts.attack(t, 'black-bear');
      expect(
        (await repo.loadSessions())[c.id]!.beastMultiattackRemaining,
        isEmpty,
      );
      expect(dice.requestedSides, [20]);
    },
  );

  testWidgets(
    'Multiattack confirmation and status fit a phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = tiger.druid(4);
      final dice = RecordedDice([]);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: CharacterOverview(
            character: c,
            initialSession: beasts.formSession(c, 'Black Bear'),
            onCharacterChanged: (_) {},
            onSessionChanged: (_) {},
            diceRoller: dice,
          ),
        ),
      );
      await start(t);
      expect(
        find.text('Beast Multiattack: 2 attacks remaining'),
        findsOneWidget,
      );
      expect(dice.requestedSides, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
}
