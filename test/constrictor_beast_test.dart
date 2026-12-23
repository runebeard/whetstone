import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get constrict =>
    find.widgetWithText(OutlinedButton, 'Constrict · Action');

void main() {
  test(
    'Constrictor Snake matches original metadata and SRD Bite and save action',
    () {
      final f = wildShapeFormNamed('Constrictor Snake')!;
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      expect(
        entries.singleWhere((e) => e['Name'] == f.name)['Details'],
        contains('AC 13'),
      );
      expect((f.strength, f.dexterity, f.constitution), (15, 14, 12));
      expect(f.skillModifiers, {'perception': 2, 'stealth': 4});
      expect(f.combatAttack!.attackModifier, 4);
      expect(f.combatAttack!.damageFormula, '1d8 + 2');
      expect(f.onHitEffect, isNull);
      final a = f.saveAction!;
      expect(
        (a.name, a.saveAbility, a.dc),
        ('Constrict', Ability.strength, 12),
      );
      expect((a.damageFormula, a.damageType), ('3d4', 'bludgeoning'));
      expect(a.target, contains('Medium or smaller'));
      expect(a.target, contains('within 5 feet'));
      expect(a.failureEffect, contains('Grappled (escape DC 12)'));
      expect(wildShapeFormAvailableAt(f, 1), isFalse);
      expect(wildShapeFormAvailableAt(f, 2), isTrue);
    },
  );

  testWidgets(
    'Constrict cancellation is free and failure rolls only its damage without consuming queued D20 mode',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Constrictor Snake');
      final resources = s.characterState.resourceValues;
      final dice = RecordedDice([1, 2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Disadvantage'));
      await helpers.tap(t, constrict);
      await helpers.tap(t, find.text('Cancel'));
      expect(dice.index, 0);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, constrict);
      expect(find.textContaining('DC 12 Strength'), findsOneWidget);
      await helpers.tap(t, find.text('Eligible target · Save failed'));
      expect(s.timeline.first.title, 'Constrict Damage: 6');
      expect(s.timeline.first.detail, contains('bludgeoning damage'));
      expect(s.timeline.first.detail, contains('Grappled (escape DC 12)'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.characterState.resourceValues, resources);
      expect(s.characterState.currentHp, 12);
      expect(s.characterState.activeConditions, isNot(contains('Grappled')));
      expect(find.byTooltip('Next d20 roll: Disadvantage'), findsOneWidget);
      expect(dice.requestedSides, [4, 4, 4]);
    },
  );

  testWidgets(
    'a successful target save spends Action without damage dice and remains spent after reload',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Constrictor Snake');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, constrict);
      await helpers.tap(t, find.text('Eligible target · Save succeeded'));
      expect(s.timeline.first.title, 'Constrict · Target saved');
      expect(s.timeline.first.detail, contains('No damage or effect'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      await lucky.show(
        t,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (v) => s = v,
      );
      expect(t.widget<OutlinedButton>(constrict).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(t.widget<OutlinedButton>(constrict).onPressed, isNotNull);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets('Constrict cannot replace a remaining Extra Attack attack', (
    t,
  ) async {
    final c = tiger.druid(7).copyWith(additionalClassLevels: {'Fighter': 5});
    var s = CharacterSession(
      characterState: beasts.formSession(c, 'Constrictor Snake').characterState,
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
      usedCombatActions: {CombatActionCost.action},
      attackActionAttacksRemaining: 1,
    );
    final dice = RecordedDice([]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    expect(t.widget<OutlinedButton>(constrict).onPressed, isNull);
    expect(s.attackActionAttacksRemaining, 1);
    expect(dice.requestedSides, isEmpty);
  });

  testWidgets(
    'Constrict uses Action Surge and neither doubles nor adds Rage while preserving a pending Bite critical',
    (t) async {
      final c = tiger
          .druid(6)
          .copyWith(additionalClassLevels: {'Fighter': 2, 'Barbarian': 2});
      final state = beasts
          .formSession(c, 'Constrictor Snake')
          .characterState
          .copyWith(
            activeConditions: {ragingCondition},
            conditionTurns: {ragingCondition: 2},
          );
      var s = CharacterSession(
        characterState: state,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        actionSurge: ActionSurgeState.available,
        readiedAction: 'Bite when approached',
        readiedEffect: 'weapon:wild-shape-constrictor-snake',
      );
      final dice = RecordedDice([20, 1, 2, 3, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      await helpers.tap(t, find.text('Another creature’s turn'));
      expect(s.actionSurge, ActionSurgeState.available);
      await helpers.tap(t, constrict);
      await helpers.tap(t, find.text('Eligible target · Save failed'));
      expect(s.timeline.first.title, 'Constrict Damage: 6');
      expect(s.actionSurge, ActionSurgeState.spent);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      await beasts.damage(t, 'constrictor-snake');
      expect(
        s.timeline.first.title,
        'Constrictor Snake Bite Critical Damage: 11',
      );
      expect(dice.requestedSides, [20, 4, 4, 4, 8, 8]);
    },
  );

  testWidgets(
    'Constrict control disappears after reversion and for an ineligible loaded class level',
    (t) async {
      for (final level in [1, 2]) {
        final c = tiger.druid(level);
        var s = beasts.formSession(c, 'Constrictor Snake');
        if (level == 2) {
          s = CharacterSession.fromJson(
            s.toJson()
              ..['characterState'] = s.characterState
                  .copyWith(clearWildShape: true)
                  .toJson(),
          );
        }
        await lucky.show(t, c, s, RecordedDice([]), (_) {});
        expect(constrict, findsNothing);
      }
    },
  );

  testWidgets(
    'ordinary Snake Bite does not apply the separate Constrict grapple',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Constrictor Snake');
      final dice = RecordedDice([10, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'constrictor-snake');
      expect(s.timeline.first.title, 'Constrictor Snake Bite Attack: 14');
      await beasts.damage(t, 'constrictor-snake');
      expect(s.timeline.first.title, 'Constrictor Snake Bite Damage: 5');
      expect(s.timeline.any((e) => e.title == 'Constrict Damage'), isFalse);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, [20, 8]);
    },
  );

  testWidgets(
    'Constrict target save confirmation fits phone width with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = tiger.druid(2);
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
            initialSession: beasts.formSession(c, 'Constrictor Snake'),
            onCharacterChanged: (_) {},
            onSessionChanged: (_) {},
            diceRoller: dice,
          ),
        ),
      );
      await helpers.tap(t, constrict);
      await helpers.tap(t, find.text('Cancel'));
      expect(dice.requestedSides, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
}
