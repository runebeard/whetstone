import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  test(
    'six scouting forms match original selector and SRD 5.2.1 statistics',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, bonus, formula) in [
        ('Giant Lizard', 15, 12, 13, 4, '1d8 + 2'),
        ('Giant Rat', 7, 16, 11, 5, '1d4 + 3'),
        ('Giant Weasel', 11, 17, 10, 5, '1d4 + 3'),
        ('Hyena', 11, 13, 12, 2, '1d6'),
        ('Jackal', 8, 15, 11, 1, '1d4 - 1'),
        ('Mastiff', 13, 14, 12, 3, '1d6 + 1'),
      ]) {
        final form = wildShapeFormNamed(name)!;
        expect(
          entries.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC ${form.armourClass}'),
        );
        expect(
          (form.strength, form.dexterity, form.constitution),
          (str, dex, con),
        );
        expect(form.combatAttack!.attackModifier, bonus);
        expect(form.combatAttack!.damageFormula, formula);
        expect(wildShapeFormAvailableAt(form, 1), isFalse);
        expect(wildShapeFormAvailableAt(form, 2), isTrue);
      }
      expect(wildShapeFormNamed('Jackal')!.packTactics, isFalse);
      expect(wildShapeFormNamed('Giant Lizard')!.trait, contains('ceilings'));
      expect(
        wildShapeFormNamed('Jackal')!.senses,
        contains('Darkvision 90 ft'),
      );
    },
  );

  for (final (name, id, bonus) in [
    ('Giant Lizard', 'giant-lizard', 3),
    ('Giant Rat', 'giant-rat', 5),
  ]) {
    testWidgets(
      '$name uses its Dexterity save floor and retains character HP',
      (t) async {
        final c = tiger
            .druid(2)
            .copyWith(abilityScores: {for (final a in Ability.values) a: 10});
        var s = beasts.formSession(c, name);
        await lucky.show(t, c, s, RecordedDice([8]), (v) => s = v);
        final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
        expect(
          mode.character.savingThrowFor(Ability.dexterity).modifier,
          bonus,
        );
        await helpers.tap(t, find.byTooltip('Dexterity saving throw'));
        expect(s.timeline.first.title, 'Dexterity Save: ${8 + bonus}');
        expect(s.characterState.currentHp, 12);
        expect(s.characterState.temporaryHp, 8);
        expect(
          find.byKey(ValueKey('attack-attacks-weapon:wild-shape-$id')),
          findsOneWidget,
        );
      },
    );
  }

  for (final (name, id, attackTotal, damageTotal) in [
    ('Giant Rat', 'giant-rat', 22, 5),
    ('Hyena', 'hyena', 19, 2),
  ]) {
    testWidgets(
      '$name confirms Pack Tactics before costs and uses its own damage',
      (t) async {
        final c = tiger.druid(2);
        var s = beasts.formSession(c, name);
        final dice = RecordedDice([3, 17, 2]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, id);
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
        expect(s.usedCombatActions, isEmpty);
        expect(dice.index, 0);
        await beasts.attack(t, id);
        await helpers.tap(t, find.text('Yes'));
        expect(s.timeline.first.title, '$name Bite Attack: $attackTotal');
        expect(s.usedCombatActions, {CombatActionCost.action});
        await beasts.damage(t, id);
        expect(s.timeline.first.title, '$name Bite Damage: $damageTotal');
        expect(dice.requestedSides, [20, 20, name == 'Hyena' ? 6 : 4]);
      },
    );
  }

  testWidgets('Giant Weasel Bite doubles only its dice on a critical', (
    t,
  ) async {
    final c = tiger.druid();
    var s = beasts.formSession(c, 'Giant Weasel');
    final dice = RecordedDice([20, 2, 3]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'giant-weasel');
    expect(s.timeline.first.title, 'Giant Weasel Bite Attack: 25');
    await beasts.damage(t, 'giant-weasel');
    expect(s.timeline.first.title, 'Giant Weasel Bite Critical Damage: 8');
    expect(dice.requestedSides, [20, 4, 4]);
    expect(find.textContaining('1d1'), findsNothing);
  });

  testWidgets(
    'Jackal has no Pack Tactics prompt and its minimum rolled damage is zero',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Jackal');
      final dice = RecordedDice([10, 1]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'jackal');
      expect(s.timeline.first.title, 'Jackal Bite Attack: 11');
      expect(find.text('Yes'), findsNothing);
      await beasts.damage(t, 'jackal');
      expect(s.timeline.first.title, 'Jackal Bite Damage: 0');
      expect(dice.requestedSides, [20, 4]);
    },
  );

  testWidgets(
    'Mastiff records conditional target Prone without changing player conditions',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Mastiff');
      final dice = RecordedDice([10, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'mastiff');
      expect(
        s.timeline.any((e) => e.title == 'Mastiff Bite Attack: 13'),
        isTrue,
      );
      expect(
        s.timeline.first.detail,
        contains('On a hit, a Medium or smaller'),
      );
      expect(s.characterState.activeConditions, isNot(contains('Prone')));
      await beasts.damage(t, 'mastiff');
      expect(s.timeline.first.title, 'Mastiff Bite Damage: 4');
      expect(dice.requestedSides, [20, 6]);
    },
  );
}
