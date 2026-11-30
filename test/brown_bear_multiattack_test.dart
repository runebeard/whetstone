import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'beast_multiattack_test.dart' as multi;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const biteId = 'wild-shape-brown-bear-bite';
const clawId = 'wild-shape-brown-bear-claw';

void main() {
  test('Brown Bear matches the original Beta 5 individual creature export', () {
    final original = jsonDecode(
      File(
        'recovery/beta5-reference/brown-bear-reference-stats.json',
      ).readAsStringSync(),
    );
    final f = wildShapeFormNamed('Brown Bear')!;
    expect(original['name'], f.name);
    expect(original['armourClass'], f.armourClass);
    expect(original['speed'], 40);
    expect(original['senses'], f.senses);
    expect(original['abilityScores']['strength'], f.strength);
    expect(original['abilityScores']['dexterity'], f.dexterity);
    expect(original['abilityScores']['constitution'], f.constitution);
    expect(original['traits'], contains('Multiattack: one Bite and one Claw.'));
    final attacks = original['actions'] as List;
    expect(attacks.length, f.combatAttacks.length);
    for (var i = 0; i < attacks.length; i++) {
      final current = f.combatAttacks[i];
      expect(attacks[i]['attackModifier'], current.attackModifier);
      expect(attacks[i]['damageFormula'], current.damageFormula);
      expect(
        (attacks[i]['damageType'] as String).toLowerCase(),
        current.damageType,
      );
    }
    expect(attacks[1]['summary'], contains('Large or smaller target Prone'));
  });

  test(
    'Brown Bear source, original selector and distinct attack definitions agree',
    () {
      final f = wildShapeFormNamed('Brown Bear')!;
      final original =
          (jsonDecode(
                    File(
                      'recovery/beta5-reference/original-druid8-visible-forms.json',
                    ).readAsStringSync(),
                  )
                  as List)
              .singleWhere((e) => e['Name'] == f.name);
      expect(original['Details'], contains('1 • AC 11 • Speed 40 ft'));
      expect((f.strength, f.dexterity, f.constitution), (17, 12, 15));
      expect(f.skillModifiers, {'perception': 3});
      expect(f.senses, contains('Darkvision 60'));
      expect(f.combatAttacks.map((a) => a.attackModifier), [5, 5]);
      expect(f.combatAttacks.map((a) => a.damageFormula), [
        '1d8 + 3',
        '1d4 + 3',
      ]);
      expect(f.combatAttacks.map((a) => a.damageType), [
        'piercing',
        'slashing',
      ]);
      expect(f.multiattack, {biteId: 1, clawId: 1});
      expect(f.hitEffectFor(biteId), isNull);
      expect(f.hitEffectFor(clawId), contains('Large or smaller'));
      expect(f.hitEffectFor('foreign'), isNull);
      expect(wildShapeFormAvailableAt(f, 7), isFalse);
      expect(wildShapeFormAvailableAt(f, 8), isTrue);
    },
  );

  for (final clawFirst in [true, false]) {
    testWidgets(
      'mixed Multiattack clawFirst=$clawFirst consumes one of each and preserves distinct critical dice',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Brown Bear');
        final dice = RecordedDice([20, 2, 3, 10, 1]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await multi.start(t);
        expect(
          find.text('1 Brown Bear Bite · 1 Brown Bear Claw'),
          findsOneWidget,
        );
        final first = clawFirst ? 'brown-bear-claw' : 'brown-bear-bite';
        final last = clawFirst ? 'brown-bear-bite' : 'brown-bear-claw';
        await beasts.attack(t, first);
        expect(s.beastMultiattackRemaining, {clawFirst ? biteId : clawId: 1});
        await beasts.damage(t, first);
        expect(
          s.timeline.first.title,
          '${clawFirst ? 'Brown Bear Claw' : 'Brown Bear Bite'} Critical Damage: 8',
        );
        await beasts.attack(t, first);
        expect(dice.requestedSides.length, 3);
        await beasts.attack(t, last);
        await beasts.damage(t, last);
        expect(
          s.timeline.first.title,
          '${clawFirst ? 'Brown Bear Bite' : 'Brown Bear Claw'} Damage: 4',
        );
        expect(s.beastMultiattackRemaining, isEmpty);
        await beasts.attack(t, first);
        await beasts.attack(t, last);
        expect(dice.requestedSides, [
          20,
          clawFirst ? 4 : 8,
          clawFirst ? 4 : 8,
          20,
          clawFirst ? 8 : 4,
        ]);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.attackActionAttacksRemaining, 0);
        expect(s.characterState.currentHp, 12);
        expect(s.characterState.temporaryHp, 8);
        expect(s.characterState.activeConditions, isNot(contains('Prone')));
      },
    );
  }

  testWidgets(
    'portable reload retains only the unspent Claw and rejects another Bite',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Brown Bear');
      final dice = RecordedDice([10, 11]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await multi.start(t);
      await beasts.attack(t, 'brown-bear-bite');
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, loaded.character, loaded.session, dice, (v) => s = v);
      expect(find.text('1 Brown Bear Claw'), findsOneWidget);
      expect(s.beastMultiattackRemaining, {clawId: 1});
      await beasts.attack(t, 'brown-bear-bite');
      expect(dice.requestedSides, [20]);
      await beasts.attack(t, 'brown-bear-claw');
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(dice.requestedSides, [20, 20]);
    },
  );

  testWidgets(
    'ordinary Claw has its own Action and hit guidance; Bite gains no Claw effect',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Brown Bear');
      final dice = RecordedDice([10, 11]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'brown-bear-claw');
      expect(s.timeline.first.title, 'Brown Bear Claw effect');
      expect(s.timeline.first.detail, contains('Large or smaller'));
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(t, find.text('Next Turn'));
      await beasts.attack(t, 'brown-bear-bite');
      expect(s.timeline.first.title, isNot('Brown Bear Bite effect'));
      expect(s.characterState.activeConditions, isNot(contains('Prone')));
      expect(dice.requestedSides, [20, 20]);
    },
  );

  testWidgets('a natural-one Claw never records conditional hit guidance', (
    t,
  ) async {
    final c = tiger.druid();
    var s = beasts.formSession(c, 'Brown Bear');
    await lucky.show(t, c, s, RecordedDice([1]), (v) => s = v);
    await beasts.attack(t, 'brown-bear-claw');
    expect(s.timeline.any((e) => e.title == 'Brown Bear Claw effect'), isFalse);
    expect(s.usedCombatActions, {CombatActionCost.action});
  });

  testWidgets(
    'Ready offers the additional Claw, persists it and makes only one Reaction attack',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Brown Bear');
      final dice = RecordedDice([10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Claw when approached');
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(t, find.text('Attack with Brown Bear Claw').last);
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      expect(s.readiedEffect, 'weapon:$clawId');
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, loaded.session, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(s.readiedEffect, isNull);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.timeline.first.title, 'Brown Bear Claw effect');
      expect(dice.requestedSides, [20]);
    },
  );

  testWidgets(
    'a readied Claw is rejected after changing to a form without that attack',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Wolf').toJson()
          ..['usedCombatActions'] = ['action']
          ..['readiedAction'] = 'Claw when approached'
          ..['readiedEffect'] = 'weapon:$clawId',
      );
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(
        find.text('The readied attack is no longer available.'),
        findsOneWidget,
      );
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.readiedEffect, 'weapon:$clawId');
      expect(dice.requestedSides, isEmpty);
    },
  );

  for (final sameTurn in [true, false]) {
    testWidgets(
      'Retaliation Claw on same turn=$sameTurn preserves or clears the mixed queue without consuming it',
      (t) async {
        final c = tiger
            .druid(18)
            .copyWith(
              additionalClassLevels: {'Barbarian': 10},
              subclasses: {'Barbarian': 'Path of the Berserker'},
            );
        var s = beasts.formSession(c, 'Brown Bear');
        final dice = RecordedDice([10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await multi.start(t);
        Future<void> choose() async {
          await helpers.tap(t, find.text('Retaliation · Reaction'));
          expect(find.text('Retaliate with Brown Bear Bite'), findsOneWidget);
          await helpers.tap(t, find.text('Retaliate with Brown Bear Claw'));
        }

        await choose();
        await helpers.tap(t, find.text('Cancel'));
        expect(s.beastMultiattackRemaining, {biteId: 1, clawId: 1});
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(dice.requestedSides, isEmpty);
        await choose();
        await helpers.tap(
          t,
          find.text(sameTurn ? 'Same turn' : 'Another creature’s turn'),
        );
        expect(
          s.beastMultiattackRemaining,
          sameTurn ? {biteId: 1, clawId: 1} : isEmpty,
        );
        expect(s.usedCombatActions, {
          CombatActionCost.action,
          CombatActionCost.reaction,
        });
        expect(s.timeline.first.title, 'Brown Bear Claw effect');
        expect(dice.requestedSides, [20]);
      },
    );
  }

  testWidgets(
    'form reversion restores owner weapons and clears a mixed queue',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Brown Bear');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await multi.start(t);
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(
            s.characterState.copyWith(clearWildShape: true),
          );
      await t.pumpAndSettle();
      final view = t.widget<CombatModeView>(find.byType(CombatModeView));
      expect(
        view.character.weapons.map((a) => a.id),
        c.weapons.map((a) => a.id),
      );
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(
        find.byKey(const ValueKey('attack-attacks-weapon:$clawId')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'mixed queue names and both attack cards fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Brown Bear');
      await lucky.show(t, c, s, RecordedDice([10]), (v) => s = v);
      await multi.start(t);
      await beasts.attack(t, 'brown-bear-claw');
      expect(s.beastMultiattackRemaining, {biteId: 1});
      expect(t.takeException(), isNull);
    },
  );
}
