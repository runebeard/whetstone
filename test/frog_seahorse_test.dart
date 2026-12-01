import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/combat_action_card.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get dash => find.widgetWithText(OutlinedButton, 'Bubble Dash · Action');
Future<void> confirmDash(WidgetTester t) =>
    helpers.tap(t, find.text('Underwater · Use Bubble Dash'));

void main() {
  test(
    'Frog and Seahorse match original selector and SRD physical/skill/action profiles',
    () {
      final original =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, ac, dex, perception, stealth) in [
        ('Frog', 11, 13, 1, 3),
        ('Seahorse', 12, 12, 2, 5),
      ]) {
        final f = wildShapeFormNamed(name)!;
        expect(
          original.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC $ac'),
        );
        expect(
          (f.armourClass, f.strength, f.dexterity, f.constitution),
          (ac, 1, dex, 8),
        );
        expect(f.skillModifiers, {
          'perception': perception,
          'stealth': stealth,
        });
        expect(wildShapeFormAvailableAt(f, 1), isFalse);
        expect(wildShapeFormAvailableAt(f, 2), isTrue);
      }
      final frog = wildShapeFormNamed('Frog')!;
      expect(frog.combatAttack!.attackModifier, 3);
      expect(frog.fixedDamage, 1);
      expect(frog.trait, contains('High Jump up to 5 feet'));
      final horse = wildShapeFormNamed('Seahorse')!;
      expect(horse.combatAttack, isNull);
      expect(horse.combatAttacks, isEmpty);
      expect(horse.bubbleDash, BeastBubbleDash.actionFullSpeed);
      expect(
        wildShapeFormNamed('Giant Seahorse')!.bubbleDash,
        BeastBubbleDash.bonusHalfSpeed,
      );
    },
  );

  for (final critical in [true, false]) {
    testWidgets(
      'Frog fixed Bite critical=$critical uses one Attack action and no damage dice',
      (t) async {
        final c = tiger.druid(2);
        var s = beasts.formSession(c, 'Frog');
        final dice = RecordedDice([critical ? 20 : 10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, 'frog');
        await beasts.damage(t, 'frog');
        expect(s.timeline.first.title, 'Frog Bite Damage: 1');
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.characterState.currentHp, 12);
        expect(dice.requestedSides, [20]);
      },
    );
  }

  for (final name in ['Frog', 'Seahorse']) {
    testWidgets(
      'search activation of $name spends only one Wild Shape use and Bonus Action',
      (t) async {
        final c = tiger.druid(2);
        var s = lucky.sessionFor(c, combat: true);
        final uses = s.characterState.resourceValues[wildShapeResourceId]!;
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await helpers.tap(t, find.byTooltip('Wild Shape'));
        await t.enterText(find.byType(TextField), name.toLowerCase());
        await t.pumpAndSettle();
        await helpers.tap(t, find.text(name));
        expect(s.characterState.wildShapeForm, name);
        expect(s.characterState.resourceValues[wildShapeResourceId], uses - 1);
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
        expect(mode.character.scoreFor(Ability.strength), 1);
        expect(mode.character.weapons.length, name == 'Frog' ? 1 : 0);
      },
    );
  }

  testWidgets(
    'Seahorse exposes no invented attack, unarmed strike or Multiattack',
    (t) async {
      final c = tiger.druid(2);
      await lucky.show(
        t,
        c,
        beasts.formSession(c, 'Seahorse'),
        RecordedDice([]),
        (_) {},
      );
      final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
      expect(mode.character.weapons, isEmpty);
      expect(find.byType(CombatActionCard), findsNothing);
      expect(find.text('Unarmed Strike'), findsNothing);
      expect(find.text('Multiattack · Action'), findsNothing);
      expect(dash, findsOneWidget);
    },
  );

  testWidgets(
    'Seahorse Dash cancellation preserves budgets/mode, then spends Action rather than Bonus Action',
    (t) async {
      final c = tiger.druid(2);
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Seahorse').toJson()
          ..['usedCombatActions'] = ['bonusAction'],
      );
      final resources = s.characterState.resourceValues;
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await helpers.tap(t, dash);
      expect(find.textContaining('Spend your Action'), findsOneWidget);
      expect(
        find.textContaining('up to your current Swim Speed'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      await helpers.tap(t, dash);
      await confirmDash(t);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(
        s.timeline.first.detail,
        contains('Move up to current Swim Speed'),
      );
      expect(s.timeline.first.detail, isNot(contains('half')));
      expect(s.characterState.resourceValues, resources);
      expect(
        (s.characterState.currentHp, s.characterState.temporaryHp),
        (12, 8),
      );
      expect(s.characterState.activeConditions, isNot(contains('Dashing')));
      expect(s.characterState.activeConditions, isNot(contains('Disengaging')));
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Seahorse Dash survives portable reload as spent and Next Turn refreshes its Action',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Seahorse');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, dash);
      await confirmDash(t);
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, doc.character, doc.session, dice, (v) => s = v);
      expect(t.widget<OutlinedButton>(dash).onPressed, isNull);
      expect(
        t.widget<CombatModeView>(find.byType(CombatModeView)).character.weapons,
        isEmpty,
      );
      await helpers.tap(t, find.text('Next Turn'));
      expect(t.widget<OutlinedButton>(dash).onPressed, isNotNull);
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.wildShapeForm, 'Seahorse');
    },
  );

  testWidgets(
    'Seahorse Dash spends available non-Magic Action Surge while retaining Extra Attack budget',
    (t) async {
      final c = tiger.druid(7).copyWith(additionalClassLevels: {'Fighter': 5});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Seahorse').toJson()
          ..['usedCombatActions'] = ['action', 'bonusAction']
          ..['attackActionAttacksRemaining'] = 1
          ..['actionSurge'] = 'available',
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, dash);
      await confirmDash(t);
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.attackActionAttacksRemaining, 1);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(t.widget<OutlinedButton>(dash).onPressed, isNull);
    },
  );

  testWidgets(
    'Seahorse Dash cannot replace one ordinary remaining Extra Attack attack',
    (t) async {
      final c = tiger.druid(7).copyWith(additionalClassLevels: {'Fighter': 5});
      final s = CharacterSession.fromJson(
        beasts.formSession(c, 'Seahorse').toJson()
          ..['usedCombatActions'] = ['action']
          ..['attackActionAttacksRemaining'] = 1,
      );
      await lucky.show(t, c, s, RecordedDice([]), (_) {});
      expect(t.widget<OutlinedButton>(dash).onPressed, isNull);
    },
  );

  testWidgets(
    'Seahorse rejects a stale readied owner weapon without spending Reaction',
    (t) async {
      final c = tiger.druid(2);
      final effect = c.weapons.first.actionKey;
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Seahorse').toJson()
          ..['usedCombatActions'] = ['action']
          ..['readiedAction'] = 'Attack when approached'
          ..['readiedEffect'] = effect,
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(
        find.text('The readied attack is no longer available.'),
        findsOneWidget,
      );
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.readiedEffect, effect);
    },
  );

  testWidgets(
    'Seahorse has no melee Retaliation even with a qualified Berserker owner',
    (t) async {
      final c = tiger
          .druid(12)
          .copyWith(
            additionalClassLevels: {'Barbarian': 10},
            subclasses: {'Barbarian': 'Path of the Berserker'},
          );
      await lucky.show(
        t,
        c,
        beasts.formSession(c, 'Seahorse'),
        RecordedDice([]),
        (_) {},
      );
      final button = find.widgetWithText(
        OutlinedButton,
        'Retaliation · Reaction',
      );
      expect(t.widget<OutlinedButton>(button).onPressed, isNull);
    },
  );

  testWidgets(
    'Seahorse discards a foreign saved Multiattack and restores owner weapons only on reversion',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Seahorse').toJson()
          ..['usedCombatActions'] = ['action']
          ..['beastMultiattackRemaining'] = {'wild-shape-lion': 1}
          ..['beastMultiattackSaveUsed'] = true,
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.beastMultiattackSaveUsed, isFalse);
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(
            s.characterState.copyWith(clearWildShape: true),
          );
      await t.pumpAndSettle();
      expect(
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .character
            .weapons
            .map((w) => w.id),
        c.weapons.map((w) => w.id),
      );
      expect(dash, findsNothing);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'Ready stores Seahorse Bubble Dash and spends only Reaction after underwater confirmation',
    (t) async {
      final c = tiger.druid(4).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = beasts.formSession(c, 'Seahorse');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Bubble Dash when approached');
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(t, find.text('Bubble Dash (underwater movement)').last);
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      expect(s.readiedEffect, 'beast-move:Seahorse:bubble-dash');
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      s = CharacterSession.fromJson(
        doc.session.toJson()..['actionSurge'] = 'available',
      );
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(find.textContaining('Spend your Reaction'), findsOneWidget);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.readiedEffect, 'beast-move:Seahorse:bubble-dash');
      expect(s.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(t, find.text('Trigger'));
      await confirmDash(t);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.actionSurge, ActionSurgeState.available);
      expect(s.readiedAction, isNull);
      expect(s.readiedEffect, isNull);
      expect(s.timeline.first.detail, contains('Reaction spent'));
      expect(dice.requestedSides, isEmpty);
    },
  );

  for (final changedForm in ['Frog', 'Giant Seahorse']) {
    testWidgets(
      'readied Bubble Dash is rejected in $changedForm without spending Reaction',
      (t) async {
        final c = tiger.druid(4);
        var s = CharacterSession.fromJson(
          beasts.formSession(c, changedForm).toJson()
            ..['usedCombatActions'] = ['action']
            ..['readiedAction'] = 'Bubble Dash when approached'
            ..['readiedEffect'] = 'beast-move:Seahorse:bubble-dash',
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await helpers.tap(t, find.text('Trigger'));
        expect(
          find.text('The readied Beast movement is no longer available.'),
          findsOneWidget,
        );
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.readiedAction, isNotNull);
      },
    );
  }

  testWidgets(
    'Giant Seahorse Bonus Action Bubble Dash cannot be chosen as a readied Action',
    (t) async {
      final c = tiger.druid(4);
      await lucky.show(
        t,
        c,
        beasts.formSession(c, 'Giant Seahorse'),
        RecordedDice([]),
        (_) {},
      );
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      expect(find.text('Bubble Dash (underwater movement)'), findsNothing);
      expect(find.text('Attack with Giant Seahorse Ram').last, findsOneWidget);
    },
  );

  testWidgets(
    'Seahorse Action and full-speed confirmation fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Seahorse');
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, dash);
      await confirmDash(t);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(t.takeException(), isNull);
    },
  );
}
