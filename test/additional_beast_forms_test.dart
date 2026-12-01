import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'support/sequence_dice_roller.dart';

CharacterSession formSession(Character c, String name) => CharacterSession(
  characterState: CharacterState.fromCharacter(c).copyWith(
    wildShapeForm: name,
    wildShapeTurnsRemaining: 2400,
    currentHp: 12,
    temporaryHp: 8,
  ),
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
);
Future<void> attack(WidgetTester t, String name) => helpers.tap(
  t,
  find.byKey(ValueKey('attack-attacks-weapon:wild-shape-$name')),
);
Future<void> damage(WidgetTester t, String name) => helpers.tap(
  t,
  find.byKey(ValueKey('damage-attacks-weapon:wild-shape-$name')),
);

void main() {
  test(
    'new Beast AC/movement corroborate original catalog; full statistics follow SRD 5.2.1',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, attackBonus, formula) in [
        ('Vulture', 7, 10, 13, 2, '1d4'),
        ('Weasel', 3, 16, 8, 5, '1d1'),
        ('Warhorse', 18, 12, 13, 6, '2d4 + 4'),
      ]) {
        final form = wildShapeFormNamed(name)!;
        final original = entries.singleWhere((entry) => entry['Name'] == name);
        expect(original['Details'], contains('AC ${form.armourClass}'));
        expect(form.strength, str);
        expect(form.dexterity, dex);
        expect(form.constitution, con);
        expect(form.combatAttack!.attackModifier, attackBonus);
        expect(form.combatAttack!.damageFormula, formula);
      }
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Warhorse')!, 3),
        isFalse,
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Warhorse')!, 4),
        isTrue,
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Vulture')!, 7),
        isFalse,
      );
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Vulture')!, 8),
        isTrue,
      );
      expect(wildShapeFormNamed('Wolf')!.packTactics, isTrue);
      expect(wildShapeFormNamed('Tiger')!.skillModifiers, {
        'perception': 3,
        'stealth': 7,
      });
    },
  );

  for (final ally in [false, true]) {
    testWidgets(
      'Vulture Pack Tactics ally=$ally is confirmed before costs and never doubles Advantage',
      (t) async {
        final c = tiger.druid();
        var s = formSession(c, 'Vulture');
        final dice = SequenceDiceRoller(ally ? [3, 17] : [10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await attack(t, 'vulture');
        // Dismissal preserves the unspent attack and all dice.
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
        expect(s.usedCombatActions, isEmpty);
        expect(dice.index, 0);
        if (ally) {
          await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
          await helpers.tap(t, find.text('Advantage'));
        }
        await attack(t, 'vulture');
        await helpers.tap(t, find.text(ally ? 'Yes' : 'No'));
        expect(dice.index, ally ? 2 : 1);
        expect(
          s.timeline.first.title,
          ally ? 'Vulture Beak Attack: 19' : 'Vulture Beak Attack: 12',
        );
        expect(s.usedCombatActions, {CombatActionCost.action});
      },
    );
  }

  testWidgets(
    'Weasel fixed damage remains one on a critical and rolls no damage die',
    (t) async {
      final c = tiger.druid(2);
      var s = formSession(c, 'Weasel');
      final dice = SequenceDiceRoller([20]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await attack(t, 'weasel');
      expect(s.timeline.first.title, 'Weasel Bite Attack: 25');
      await damage(t, 'weasel');
      expect(s.timeline.first.title, 'Weasel Bite Damage: 1');
      expect(dice.index, 1);
      expect(s.characterState.currentHp, 12);
    },
  );

  testWidgets(
    'readied Vulture confirms Pack Tactics before spending its Reaction',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession(
        characterState: formSession(c, 'Vulture').characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        readiedAction: 'Beak when the enemy approaches',
        readiedEffect: 'weapon:wild-shape-vulture',
        usedCombatActions: {CombatActionCost.action},
      );
      final dice = SequenceDiceRoller([8, 17]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(dice.index, 0);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.readiedAction, isNotNull);
      await helpers.tap(t, find.text('Trigger'));
      await helpers.tap(t, find.text('Yes'));
      expect(dice.index, 2);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.readiedAction, isNull);
      expect(
        s.timeline.any((event) => event.title == 'Vulture Beak Attack: 19'),
        isTrue,
      );
    },
  );

  testWidgets(
    'ordinary Warhorse Charge rolls only two extra dice and no damage on a natural one',
    (t) async {
      final c = tiger.druid(4);
      var s = formSession(c, 'Warhorse');
      final dice = SequenceDiceRoller([10, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await attack(t, 'warhorse');
      await helpers.tap(t, find.text('Qualifying hit · Roll Charge'));
      expect(s.timeline.first.title, 'Warhorse Charge Damage: 7');
      expect(dice.index, 3);
      final missDice = SequenceDiceRoller([1]);
      await lucky.show(
        t,
        c,
        formSession(c, 'Warhorse'),
        missDice,
        (v) => s = v,
      );
      await attack(t, 'warhorse');
      expect(find.text('Qualifying hit · Roll Charge'), findsNothing);
      expect(missDice.index, 1);
    },
  );

  testWidgets(
    'Warhorse Charge cancellation keeps original attack costs and rolls no extra damage',
    (t) async {
      final c = tiger.druid(4);
      var s = formSession(c, 'Warhorse');
      final resources = s.characterState.resourceValues;
      final dice = SequenceDiceRoller([10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await attack(t, 'warhorse');
      await helpers.tap(t, find.text('Skip Charge'));
      expect(dice.index, 1);
      expect(s.timeline.first.title, 'Warhorse Hooves Attack: 16');
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.characterState.resourceValues, resources);
    },
  );

  testWidgets(
    'critical Warhorse Charge doubles its dice and preserves the main attack critical',
    (t) async {
      final c = tiger.druid(4);
      var s = formSession(c, 'Warhorse');
      final resources = s.characterState.resourceValues;
      final dice = SequenceDiceRoller([20, 1, 2, 3, 4, 1, 1, 1, 1]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await attack(t, 'warhorse');
      await helpers.tap(t, find.text('Qualifying hit · Roll Charge'));
      expect(s.timeline.first.title, 'Warhorse Charge Damage: 10');
      expect(s.timeline.first.detail, contains('target is Prone'));
      expect(dice.index, 5);
      await damage(t, 'warhorse');
      expect(s.timeline.first.title, 'Warhorse Hooves Critical Damage: 8');
      expect(dice.index, 9);
      expect(s.characterState.resourceValues, resources);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'Tiger and Weasel skill floors preserve a higher character Expertise bonus',
    (t) async {
      for (final name in ['Tiger', 'Weasel']) {
        final c = tiger.druid().copyWith(
          skillProficiencies: {'stealth': SkillProficiency.expertise},
        );
        var s = formSession(c, name);
        await lucky.show(t, c, s, SequenceDiceRoller([12]), (v) => s = v);
        if (name == 'Tiger') {
          await helpers.tap(
            t,
            find.widgetWithText(OutlinedButton, 'Nimble Escape'),
          );
          await helpers.tap(t, find.text('Hide'));
          expect(s.timeline.first.title, 'Nimble Escape · Hide · Stealth: 21');
        } else {
          await helpers.tap(t, find.text('Use an Action'));
          await helpers.tap(t, find.text('Hide'));
          expect(s.timeline.first.title, 'Hide · Stealth: 21');
        }
      }
    },
  );

  testWidgets('Warhorse Charge prompt fits phone width with larger text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final c = tiger.druid(4);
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
          initialSession: formSession(c, 'Warhorse'),
          onCharacterChanged: (_) {},
          onSessionChanged: (_) {},
          diceRoller: SequenceDiceRoller([10]),
        ),
      ),
    );
    await attack(t, 'warhorse');
    await helpers.tap(t, find.text('Skip Charge'));
    expect(t.takeException(), isNull);
  });
}
