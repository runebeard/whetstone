import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_superior_defense_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  test(
    'seven forms match original selector and published physical/action values',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, bonus, formula) in [
        ('Giant Badger', 13, 10, 17, 3, '2d4 + 1'),
        ('Giant Bat', 15, 16, 11, 5, '1d6 + 3'),
        ('Giant Centipede', 5, 14, 12, 4, '1d4 + 2'),
        ('Mule', 14, 10, 13, 4, '1d4 + 2'),
        ('Pony', 15, 10, 13, 4, '1d4 + 2'),
        ('Pteranodon', 12, 15, 10, 4, '1d8 + 2'),
        ('Scorpion', 2, 11, 8, 2, '1d6 + 1'),
      ]) {
        final f = wildShapeFormNamed(name)!;
        expect(
          entries.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC ${f.armourClass}'),
        );
        expect((f.strength, f.dexterity, f.constitution), (str, dex, con));
        expect(f.combatAttack!.attackModifier, bonus);
        expect(f.combatAttack!.damageFormula, formula);
        expect(wildShapeFormAvailableAt(f, 1), isFalse);
        expect(wildShapeFormAvailableAt(f, f.flies ? 8 : 2), isTrue);
        if (f.flies) expect(wildShapeFormAvailableAt(f, 7), isFalse);
      }
      expect(wildShapeFormNamed('Giant Badger')!.resistances, {'poison'});
      expect(
        wildShapeFormNamed('Giant Bat')!.senses,
        contains('Blindsight 120 ft'),
      );
      expect(wildShapeFormNamed('Mule')!.trait, contains('Beast of Burden'));
      expect(wildShapeFormNamed('Pteranodon')!.trait, contains('Flyby'));
      expect(wildShapeFormNamed('Giant Centipede')!.damageParts, isEmpty);
    },
  );

  testWidgets(
    'Giant Badger shares typed Poison resistance before temporary HP and uses its own Bite',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Giant Badger');
      final dice = RecordedDice([10, 2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await hp.damage(t, 'Poison', 12);
      expect(s.characterState.currentHp, 12);
      expect(s.characterState.temporaryHp, 2);
      await beasts.attack(t, 'giant-badger');
      expect(s.timeline.first.title, 'Giant Badger Bite Attack: 13');
      await beasts.damage(t, 'giant-badger');
      expect(s.timeline.first.title, 'Giant Badger Bite Damage: 6');
      expect(dice.requestedSides, [20, 4, 4]);
      expect(
        s.characterState.copyWith(clearWildShape: true).beastResistancesFor(c),
        isEmpty,
      );
    },
  );

  for (final (name, id, str) in [('Mule', 'mule', 14), ('Pony', 'pony', 15)]) {
    testWidgets(
      '$name retains its Strength save and Hooves without granting Charge',
      (t) async {
        final c = tiger
            .druid(2)
            .copyWith(abilityScores: {for (final a in Ability.values) a: 10});
        var s = beasts.formSession(c, name);
        final dice = RecordedDice([8, 10, 3]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
        expect(mode.character.scoreFor(Ability.strength), str);
        await helpers.tap(t, find.byTooltip('Strength saving throw'));
        expect(s.timeline.first.title, 'Strength Save: 12');
        await beasts.attack(t, id);
        expect(s.timeline.first.title, '$name Hooves Attack: 14');
        expect(find.text('Qualifying hit · Roll Charge'), findsNothing);
        await beasts.damage(t, id);
        expect(s.timeline.first.title, '$name Hooves Damage: 5');
        expect(dice.requestedSides, [20, 20, 4]);
        expect(s.usedCombatActions, {CombatActionCost.action});
      },
    );
  }

  testWidgets(
    'Centipede Bite records target Poisoned expiry without adding poison dice or poisoning the player',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Giant Centipede');
      final dice = RecordedDice([10, 2]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-centipede');
      expect(
        s.timeline.any((e) => e.title == 'Giant Centipede Bite Attack: 14'),
        isTrue,
      );
      expect(
        s.timeline.first.detail,
        contains('Poisoned until the start of your next turn'),
      );
      expect(s.characterState.activeConditions, isNot(contains('Poisoned')));
      await beasts.damage(t, 'giant-centipede');
      expect(s.timeline.first.title, 'Giant Centipede Bite Damage: 4');
      expect(dice.requestedSides, [20, 4]);
    },
  );

  for (final (name, id, bonus, sides, total) in [
    ('Giant Bat', 'giant-bat', 5, 6, 8),
    ('Pteranodon', 'pteranodon', 4, 8, 7),
  ]) {
    testWidgets(
      '$name uses Dexterity critical damage without a Strength Rage bonus',
      (t) async {
        final c = tiger
            .druid(10)
            .copyWith(additionalClassLevels: {'Barbarian': 2});
        var s = beasts.formSession(c, name);
        s = CharacterSession.fromJson(
          s.toJson()
            ..['characterState'] = s.characterState
                .copyWith(
                  activeConditions: {ragingCondition},
                  conditionTurns: {ragingCondition: 2},
                )
                .toJson(),
        );
        final dice = RecordedDice([20, 2, 3]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await beasts.attack(t, id);
        expect(s.timeline.first.title, '$name Bite Attack: ${20 + bonus}');
        await beasts.damage(t, id);
        expect(s.timeline.first.title, '$name Bite Critical Damage: $total');
        expect(dice.requestedSides, [20, sides, sides]);
      },
    );
  }

  testWidgets(
    'Scorpion keeps fixed Piercing while doubling Poison critical dice',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Scorpion');
      final dice = RecordedDice([20, 2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(find.text('Dmg 1 + 1d6'), findsOneWidget);
      await beasts.attack(t, 'scorpion');
      expect(s.timeline.first.title, 'Scorpion Sting Attack: 22');
      await beasts.damage(t, 'scorpion');
      expect(s.timeline.first.title, 'Scorpion Sting Critical Damage: 6');
      expect(s.timeline.first.detail, contains('1 piercing + 5 poison'));
      expect(dice.requestedSides, [20, 6, 6]);
    },
  );
}
