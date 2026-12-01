import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'beast_multiattack_test.dart' as multi;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const rockId = 'wild-shape-ape-rock';
CharacterSession spent(Character c, {bool combat = true}) =>
    CharacterSession.fromJson(
      beasts.formSession(c, 'Ape').toJson()
        ..['isInCombat'] = combat
        ..['expendedBeastAttacks'] = [rockId],
    );

void main() {
  test(
    'Ape matches original selector and SRD attacks with a distinct Recharge 6 Rock',
    () {
      final f = wildShapeFormNamed('Ape')!;
      final original =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      expect(
        original.singleWhere((e) => e['Name'] == f.name)['Details'],
        contains('1/2 • AC 12 • Speed 30 ft'),
      );
      expect((f.strength, f.dexterity, f.constitution), (16, 14, 14));
      expect(f.skillModifiers, {'athletics': 5, 'perception': 3});
      expect(f.combatAttacks.map((a) => a.damageFormula), [
        '1d4 + 3',
        '2d6 + 3',
      ]);
      expect(f.combatAttacks.map((a) => a.attackModifier), [5, 5]);
      expect(f.attackRecharge, {rockId: 6});
      expect(f.multiattack, {'wild-shape-ape-fist': 2});
      expect(wildShapeFormAvailableAt(f, 3), isFalse);
      expect(wildShapeFormAvailableAt(f, 4), isTrue);
    },
  );

  test(
    'spent recharge round trips outside combat and rejects invalid form, ID and duration',
    () {
      final c = tiger.druid(4);
      final s = CharacterSession.fromJson(spent(c, combat: false).toJson());
      expect(s.validExpendedBeastAttacksFor(c), {rockId});
      expect(s.validExpendedBeastAttacksFor(c.copyWith(level: 3)), isEmpty);
      expect(
        CharacterSession.fromJson(
          s.toJson()..['expendedBeastAttacks'] = ['foreign'],
        ).validExpendedBeastAttacksFor(c),
        isEmpty,
      );
      expect(
        CharacterSession.fromJson(
          s.toJson()..['expendedBeastAttacks'] = [1],
        ).expendedBeastAttacks,
        isEmpty,
      );
      final expired = s.toJson()
        ..['characterState'] = (s.characterState.toJson()
          ..['wildShapeTurnsRemaining'] = -1);
      expect(
        CharacterSession.fromJson(expired).validExpendedBeastAttacksFor(c),
        isEmpty,
      );
    },
  );

  for (final critical in [true, false]) {
    testWidgets(
      'Rock critical=$critical spends its use on the attack, keeps its own damage and blocks another throw',
      (t) async {
        final c = tiger.druid(4);
        var s = beasts.formSession(c, 'Ape');
        final dice = RecordedDice(critical ? [20, 1, 2, 3, 4] : [10, 1, 2]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'ape-rock');
        expect(s.expendedBeastAttacks, {rockId});
        await beasts.damage(t, 'ape-rock');
        expect(
          s.timeline.first.title,
          critical ? 'Ape Rock Critical Damage: 13' : 'Ape Rock Damage: 6',
        );
        await beasts.attack(t, 'ape-rock');
        expect(
          find.text('Ape Rock must recharge before another attack.'),
          findsOneWidget,
        );
        expect(dice.requestedSides, critical ? [20, 6, 6, 6, 6] : [20, 6, 6]);
        expect(s.usedCombatActions, {CombatActionCost.action});
      },
    );
  }

  testWidgets(
    'a missed Rock still spends its recharge use and does not spend an available second Action',
    (t) async {
      final c = tiger.druid(6).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Ape').toJson()..['actionSurge'] = 'available',
      );
      final dice = RecordedDice([1]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'ape-rock');
      expect(s.expendedBeastAttacks, {rockId});
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await beasts.attack(t, 'ape-rock');
      expect(s.usedCombatActions, isEmpty);
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
      expect(dice.requestedSides, [20]);
    },
  );

  testWidgets(
    'reload never refills Rock; Next Turn rolls one d6 and only six recharges it',
    (t) async {
      final c = tiger.druid(4);
      var s = spent(c);
      final dice = RecordedDice([5, 6, 10]);
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      await beasts.attack(t, 'ape-rock');
      expect(dice.requestedSides, isEmpty);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.expendedBeastAttacks, {rockId});
      expect(s.usedCombatActions, isEmpty);
      expect(s.timeline.any((e) => e.title == 'Ape Rock recharge: 5'), isTrue);
      await beasts.attack(t, 'ape-rock');
      expect(dice.requestedSides, [6]);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.expendedBeastAttacks, isEmpty);
      expect(s.timeline.any((e) => e.title == 'Ape Rock recharge: 6'), isTrue);
      await beasts.attack(t, 'ape-rock');
      expect(s.expendedBeastAttacks, {rockId});
      expect(dice.requestedSides, [6, 6, 20]);
      expect(
        (s.characterState.currentHp, s.characterState.temporaryHp),
        (12, 8),
      );
    },
  );

  testWidgets(
    'unused Rock has no recharge roll and cannot replace either Multiattack Fist',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Ape');
      final dice = RecordedDice([10, 11, 12]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await multi.start(t);
      await beasts.attack(t, 'ape-rock');
      expect(dice.requestedSides, isEmpty);
      await beasts.attack(t, 'ape-fist');
      await beasts.attack(t, 'ape-fist');
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.expendedBeastAttacks, isEmpty);
      await helpers.tap(t, find.text('Next Turn'));
      expect(dice.requestedSides, [20, 20]);
      await beasts.attack(t, 'ape-rock');
      expect(dice.requestedSides, [20, 20, 20]);
    },
  );

  testWidgets(
    'a spent Rock leaves ordinary Fist available and form loss clears only form recharge state',
    (t) async {
      final c = tiger.druid(4);
      var s = spent(c);
      final dice = RecordedDice([10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'ape-fist');
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.expendedBeastAttacks, {rockId});
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(
            s.characterState.copyWith(clearWildShape: true),
          );
      await t.pumpAndSettle();
      expect(s.expendedBeastAttacks, isEmpty);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, [20]);
    },
  );

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets(
      '$rest cancellation preserves spent Rock and completion restores it',
      (t) async {
        final c = tiger.druid(4);
        var s = spent(c, combat: false);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Cancel'));
        expect(s.expendedBeastAttacks, {rockId});
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Take $rest'));
        expect(s.expendedBeastAttacks, isEmpty);
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  testWidgets(
    'Ready offers Rock, retains the plan through reload and spends Reaction plus recharge only on trigger',
    (t) async {
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Ape');
      final dice = RecordedDice([10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Throw Rock when approached');
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(t, find.text('Attack with Ape Rock').last);
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      expect(s.expendedBeastAttacks, isEmpty);
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(s.expendedBeastAttacks, {rockId});
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.readiedAction, isNull);
      expect(dice.requestedSides, [20]);
    },
  );

  testWidgets(
    'a spent readied Rock preserves its plan and Reaction when blocked',
    (t) async {
      final c = tiger.druid(4);
      var s = CharacterSession.fromJson(
        spent(c).toJson()
          ..['usedCombatActions'] = ['action']
          ..['readiedAction'] = 'Throw Rock when approached'
          ..['readiedEffect'] = 'weapon:$rockId',
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.readiedEffect, 'weapon:$rockId');
      expect(
        find.text('Ape Rock must recharge before another attack.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'expiring the final form turn avoids a meaningless recharge roll',
    (t) async {
      final c = tiger.druid(4);
      var s = CharacterSession.fromJson(
        spent(c).toJson()
          ..['characterState'] = (spent(c).characterState.toJson()
            ..['wildShapeTurnsRemaining'] = 1),
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.expendedBeastAttacks, isEmpty);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'ending combat and reopening retain spent Rock; a fresh encounter rolls recharge once',
    (t) async {
      final c = tiger.druid(4);
      var s = spent(c, combat: false);
      final dice = RecordedDice([5, 6]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Combat'));
      await helpers.tap(t, find.byIcon(Icons.check));
      expect(s.expendedBeastAttacks, {rockId});
      expect(dice.requestedSides, [6]);
      await helpers.tap(t, find.text('End Combat'));
      expect(s.isInCombat, isFalse);
      expect(s.expendedBeastAttacks, {rockId});
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      expect(dice.requestedSides, [6]);
      await helpers.tap(t, find.text('Combat'));
      await helpers.tap(t, find.byIcon(Icons.check));
      expect(s.expendedBeastAttacks, isEmpty);
      expect(dice.requestedSides, [6, 6]);
    },
  );

  testWidgets(
    'Vault editing preserves an expended Rock instead of refilling it',
    (t) async {
      final c = tiger
          .druid(4)
          .copyWith(id: 'ape-recharge-save', name: 'Ape Saved');
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: spent(c)});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Ape Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Ape Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      expect((await repo.loadSessions())[c.id]!.expendedBeastAttacks, {rockId});
      await helpers.tap(t, find.text('Ape Retained'));
      await beasts.attack(t, 'ape-rock');
      expect(
        find.text('Ape Rock must recharge before another attack.'),
        findsOneWidget,
      );
      expect((await repo.loadSessions())[c.id]!.expendedBeastAttacks, {rockId});
    },
  );

  testWidgets(
    'Ape recharge status and both weapon controls fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid(4);
      var s = beasts.formSession(c, 'Ape');
      await lucky.show(t, c, s, RecordedDice([10]), (v) => s = v);
      await beasts.attack(t, 'ape-rock');
      expect(find.textContaining('Ape Rock: expended'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
