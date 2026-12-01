import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const webKey = 'beast-save:wild-shape-giant-spider:Web';
Finder get web => find.widgetWithText(OutlinedButton, 'Web · Action');
Future<void> result(WidgetTester t, bool failed) => helpers.tap(
  t,
  find.text(
    failed
        ? 'Eligible target · Save failed'
        : 'Eligible target · Save succeeded',
  ),
);

void main() {
  test(
    'Giant Spider metadata, typed Bite and Recharge 5–6 Web agree with the published source',
    () {
      final f = wildShapeFormNamed('Giant Spider')!;
      final original =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      expect(
        original.singleWhere((e) => e['Name'] == f.name)['Details'],
        contains('1 • AC 14 • Speed 30 ft'),
      );
      expect((f.strength, f.dexterity, f.constitution), (14, 16, 12));
      expect(f.skillModifiers, {'perception': 4, 'stealth': 7});
      expect(f.combatAttack!.attackModifier, 5);
      expect(f.damageParts.map((p) => p.formula), ['1d8 + 3', '2d6']);
      expect(f.saveAction!.saveAbility, Ability.dexterity);
      expect(f.saveAction!.dc, 13);
      expect(f.saveAction!.damageFormula, isNull);
      expect(f.saveActionKey, webKey);
      expect(f.rechargeAbilities[webKey]!.minimum, 5);
      expect(
        f.saveAction!.failureEffect,
        contains('Immunity to Poison and Psychic'),
      );
      expect(wildShapeFormAvailableAt(f, 7), isFalse);
      expect(wildShapeFormAvailableAt(f, 8), isTrue);
    },
  );

  for (final critical in [false, true]) {
    testWidgets(
      'Bite critical=$critical rolls Piercing and Poison separately with no target save',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Giant Spider');
        final dice = RecordedDice(
          critical ? [20, 1, 2, 3, 4, 5, 6] : [10, 1, 2, 3],
        );
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'giant-spider');
        await beasts.damage(t, 'giant-spider');
        expect(
          s.timeline.first.title,
          critical
              ? 'Giant Spider Bite Critical Damage: 24'
              : 'Giant Spider Bite Damage: 9',
        );
        expect(s.timeline.first.detail, contains('piercing'));
        expect(s.timeline.first.detail, contains('poison'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(s.expendedBeastAttacks, isEmpty);
        expect(
          dice.requestedSides,
          critical ? [20, 8, 8, 6, 6, 6, 6] : [20, 8, 6, 6],
        );
      },
    );
  }

  for (final failed in [true, false]) {
    testWidgets(
      'Web save failed=$failed confirms target first and consumes recharge on either outcome',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Giant Spider');
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, web);
        expect(
          find.textContaining('one creature you can see within 60 feet'),
          findsOneWidget,
        );
        expect(find.textContaining('DC 13 Dexterity'), findsOneWidget);
        await helpers.tap(t, find.text('Cancel'));
        expect(s.expendedBeastAttacks, isEmpty);
        expect(s.usedCombatActions, isEmpty);
        await helpers.tap(t, web);
        await result(t, failed);
        expect(s.expendedBeastAttacks, {webKey});
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(
          s.timeline.first.title,
          failed ? 'Web · Target failed save' : 'Web · Target saved',
        );
        expect(
          s.characterState.activeConditions,
          isNot(contains('Restrained')),
        );
        expect(
          (s.characterState.currentHp, s.characterState.temporaryHp),
          (12, 8),
        );
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  testWidgets(
    'portable reload retains expended Web and recharge needs 5 or 6 rather than an available Action',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Spider').toJson()
          ..['expendedBeastAttacks'] = [webKey],
      );
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(doc.session.validExpendedBeastAttacksFor(c), {webKey});
      final dice = RecordedDice([4, 5]);
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      expect(s.usedCombatActions, isEmpty);
      expect(t.widget<OutlinedButton>(web).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.expendedBeastAttacks, {webKey});
      expect(t.widget<OutlinedButton>(web).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.expendedBeastAttacks, isEmpty);
      expect(t.widget<OutlinedButton>(web).onPressed, isNotNull);
      expect(dice.requestedSides, [6, 6]);
      expect(
        s.timeline.any((e) => e.title == 'Giant Spider Web recharge: 5'),
        isTrue,
      );
    },
  );

  testWidgets(
    'Ready Web persists, cancels without costs and then spends Reaction plus recharge only',
    (t) async {
      final c = tiger.druid(10).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = beasts.formSession(c, 'Giant Spider');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Web when it approaches');
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(t, find.text('Web (target save)').last);
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      s = CharacterSession.fromJson(
        doc.session.toJson()..['actionSurge'] = 'available',
      );
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.readiedEffect, webKey);
      expect(s.expendedBeastAttacks, isEmpty);
      await helpers.tap(t, find.text('Trigger'));
      await result(t, true);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.actionSurge, ActionSurgeState.available);
      expect(s.expendedBeastAttacks, {webKey});
      expect(s.readiedAction, isNull);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'a spent readied Web preserves its plan and Reaction when blocked',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Spider').toJson()
          ..['usedCombatActions'] = ['action']
          ..['expendedBeastAttacks'] = [webKey]
          ..['readiedAction'] = 'Web when approached'
          ..['readiedEffect'] = webKey,
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.readiedEffect, webKey);
      expect(
        find.text('Giant Spider Web must recharge before another use.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Web preserves a pending Bite critical and queued d20 mode', (
    t,
  ) async {
    final c = tiger.druid(10).copyWith(additionalClassLevels: {'Fighter': 2});
    var s = CharacterSession.fromJson(
      beasts.formSession(c, 'Giant Spider').toJson()
        ..['actionSurge'] = 'available',
    );
    final dice = RecordedDice([20, 1, 2, 3, 4, 5, 6]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'giant-spider');
    await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
    await helpers.tap(t, find.text('Advantage'));
    await helpers.tap(t, web);
    await result(t, true);
    expect(dice.requestedSides, [20]);
    await beasts.damage(t, 'giant-spider');
    expect(s.timeline.first.title, 'Giant Spider Bite Critical Damage: 24');
    expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
  });

  testWidgets(
    'a completed Short Rest restores Web even if no ordinary resource needs recovery',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Spider').toJson()
          ..['isInCombat'] = false
          ..['expendedBeastAttacks'] = [webKey],
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Short Rest'));
      expect(
        find.textContaining('Recharge expended Beast abilities'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Take Short Rest'));
      expect(s.expendedBeastAttacks, isEmpty);
    },
  );

  testWidgets(
    'Web targeting and object-defense guidance fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Spider');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, web);
      await result(t, true);
      expect(s.expendedBeastAttacks, {webKey});
      expect(t.takeException(), isNull);
    },
  );
}
