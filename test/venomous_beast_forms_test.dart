import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  test(
    'four venomous forms corroborate original metadata and published SRD components',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, bonus, primary, poison) in [
        ('Venomous Snake', 2, 15, 11, 4, '1d4 + 2', '1d6'),
        ('Giant Venomous Snake', 10, 18, 13, 6, '1d4 + 4', '1d8'),
        ('Giant Wolf Spider', 12, 16, 13, 5, '1d4 + 3', '2d4'),
        ('Giant Wasp', 10, 14, 10, 4, '1d6 + 2', '2d4'),
      ]) {
        final f = wildShapeFormNamed(name)!;
        expect(
          entries.singleWhere((e) => e['Name'] == name)['Details'],
          contains('AC ${f.armourClass}'),
        );
        expect((f.strength, f.dexterity, f.constitution), (str, dex, con));
        expect(f.combatAttack!.attackModifier, bonus);
        expect(f.damageParts.map((p) => (p.formula, p.damageType)), [
          (primary, 'piercing'),
          (poison, 'poison'),
        ]);
        expect(f.combatAttack!.usesStrength, isFalse);
        expect(wildShapeFormAvailableAt(f, 1), isFalse);
        expect(
          wildShapeFormAvailableAt(f, name == 'Giant Wasp' ? 8 : 2),
          isTrue,
        );
      }
      expect(
        wildShapeFormAvailableAt(wildShapeFormNamed('Giant Wasp')!, 7),
        isFalse,
      );
      expect(
        wildShapeFormNamed('Giant Venomous Snake')!.combatAttack!.range,
        '10 feet',
      );
      expect(wildShapeFormNamed('Giant Wasp')!.trait, contains('Flyby'));
      expect(
        wildShapeFormNamed('Giant Wolf Spider')!.skillModifiers['stealth'],
        7,
      );
      expect(wildShapeFormNamed('Spider')!.damageParts.first.fixedDamage, 1);
    },
  );

  for (final (
        name,
        id,
        attackName,
        primarySides,
        poisonSides,
        poisonCount,
        normalPiercing,
        normalPoison,
        criticalPiercing,
        criticalPoison,
      )
      in [
        ('Venomous Snake', 'venomous-snake', 'Bite', 4, 6, 1, 4, 3, 5, 7),
        (
          'Giant Venomous Snake',
          'giant-venomous-snake',
          'Bite',
          4,
          8,
          1,
          6,
          3,
          7,
          7,
        ),
        (
          'Giant Wolf Spider',
          'giant-wolf-spider',
          'Bite',
          4,
          4,
          2,
          5,
          7,
          6,
          10,
        ),
        ('Giant Wasp', 'giant-wasp', 'Sting', 6, 4, 2, 4, 7, 5, 10),
      ]) {
    for (final critical in [false, true]) {
      testWidgets(
        '$name critical=$critical rolls typed damage separately with each modifier once',
        (t) async {
          final c = tiger.druid();
          var s = beasts.formSession(c, name);
          final dice = RecordedDice(
            critical
                ? [
                    20,
                    1,
                    2,
                    if (poisonCount == 1) ...[3, 4] else ...[1, 2, 3, 4],
                  ]
                : [2, 3, if (poisonCount == 2) 4],
          );
          await lucky.show(t, c, s, dice, (v) => s = v);
          if (critical) await beasts.attack(t, id);
          await beasts.damage(t, id);
          final piercing = critical ? criticalPiercing : normalPiercing;
          final poison = critical ? criticalPoison : normalPoison;
          expect(
            s.timeline.first.title,
            '$name $attackName ${critical ? 'Critical Damage' : 'Damage'}: ${piercing + poison}',
          );
          expect(
            s.timeline.first.detail,
            contains('$piercing piercing + $poison poison'),
          );
          expect(s.timeline.first.detail, contains('defenses separately'));
          expect(dice.requestedSides, [
            if (critical) 20,
            for (var n = 0; n < (critical ? 2 : 1); n++) primarySides,
            for (var n = 0; n < poisonCount * (critical ? 2 : 1); n++)
              poisonSides,
          ]);
          expect(
            s.usedCombatActions,
            critical ? {CombatActionCost.action} : isEmpty,
          );
          expect(s.characterState.currentHp, 12);
          expect(s.characterState.temporaryHp, 8);
        },
      );
    }
  }

  testWidgets(
    'Spider keeps its fixed piercing component when poison critical dice double',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Spider');
      final dice = RecordedDice([20, 3, 2]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(find.text('Dmg 1 + 1d4'), findsOneWidget);
      await beasts.attack(t, 'spider');
      await beasts.damage(t, 'spider');
      expect(s.timeline.first.title, 'Spider Bite Critical Damage: 6');
      expect(s.timeline.first.detail, contains('1 piercing + 5 poison'));
      expect(dice.requestedSides, [20, 4, 4]);
    },
  );

  testWidgets(
    'venomous Bite button includes both dice and Dexterity damage gains no Rage',
    (t) async {
      final c = tiger
          .druid(4)
          .copyWith(additionalClassLevels: {'Barbarian': 2});
      var s = beasts.formSession(c, 'Venomous Snake');
      s = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = s.characterState
              .copyWith(
                activeConditions: {ragingCondition},
                conditionTurns: {ragingCondition: 2},
              )
              .toJson(),
      );
      final dice = RecordedDice([2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(find.text('Dmg 1d4 + 2 + 1d6'), findsOneWidget);
      await beasts.damage(t, 'venomous-snake');
      expect(s.timeline.first.title, 'Venomous Snake Bite Damage: 7');
      expect(s.timeline.first.detail, contains('4 piercing + 3 poison'));
    },
  );

  testWidgets(
    'readied Snake critical preserves its typed damage and spends one Reaction',
    (t) async {
      final c = tiger.druid(2);
      var s = CharacterSession(
        characterState: beasts.formSession(c, 'Venomous Snake').characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
        readiedAction: 'Bite when approached',
        readiedEffect: 'weapon:wild-shape-venomous-snake',
      );
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.readiedAction, isNull);
      await beasts.damage(t, 'venomous-snake');
      expect(s.timeline.first.title, 'Venomous Snake Bite Critical Damage: 12');
      expect(dice.requestedSides, [20, 4, 4, 6, 6]);
    },
  );

  testWidgets(
    'multi-type Beast buttons and results fit a phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = tiger.druid(2);
      final dice = RecordedDice([2, 3, 4]);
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
            initialSession: beasts.formSession(c, 'Giant Wolf Spider'),
            onCharacterChanged: (_) {},
            onSessionChanged: (_) {},
            diceRoller: dice,
          ),
        ),
      );
      await beasts.damage(t, 'giant-wolf-spider');
      expect(dice.requestedSides, [4, 4, 4]);
      expect(t.takeException(), isNull);
    },
  );
}
