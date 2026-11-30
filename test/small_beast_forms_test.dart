import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'hunter_superior_defense_test.dart' as hp;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'support/sequence_dice_roller.dart';

void main() {
  test(
    'five low-CR forms match original selector AC and published SRD statistics',
    () {
      final entries =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-druid8-visible-forms.json',
                ).readAsStringSync(),
              )
              as List;
      for (final (name, str, dex, con, modifier, formula, type) in [
        ('Baboon', 8, 14, 11, 1, '1d4 - 1', 'piercing'),
        ('Badger', 10, 11, 16, 2, '1d1', 'piercing'),
        ('Camel', 15, 8, 17, 4, '1d4 + 2', 'bludgeoning'),
        ('Deer', 11, 16, 11, 2, '1d4', 'bludgeoning'),
        ('Draft Horse', 18, 10, 15, 6, '1d4 + 4', 'bludgeoning'),
      ]) {
        final form = wildShapeFormNamed(name)!;
        expect(
          entries.singleWhere((entry) => entry['Name'] == name)['Details'],
          contains('AC ${form.armourClass}'),
        );
        expect(
          (form.strength, form.dexterity, form.constitution),
          (str, dex, con),
        );
        expect(form.combatAttack.attackModifier, modifier);
        expect(form.combatAttack.damageFormula, formula);
        expect(form.combatAttack.damageType, type);
        expect(wildShapeFormAvailableAt(form, 1), isFalse);
        expect(wildShapeFormAvailableAt(form, 2), isTrue);
      }
      expect(wildShapeFormNamed('Baboon')!.packTactics, isTrue);
      expect(
        wildShapeFormNamed('Camel')!.saveModifiers[Ability.constitution],
        5,
      );
      expect(wildShapeFormNamed('Deer')!.trait, contains('Opportunity Attack'));
      expect(suggestedWildShapeForms, hasLength(20));
    },
  );

  test(
    'Badger resistance halves Poison once before temporary HP and ends with the form',
    () {
      final c = tiger.druid(2);
      final s = beasts
          .formSession(c, 'Badger')
          .characterState
          .copyWith(temporaryHp: 4);
      final types = s.classResistancesFor(c);
      expect(types, contains(IncomingDamageType.poison));
      final adjusted = s.damageAfterResistance(
        12,
        IncomingDamageType.poison,
        additionalResistance: IncomingDamageType.poison,
        additionalResistances: types,
      );
      expect(adjusted, 6);
      expect(s.takeDamage(adjusted).temporaryHp, 0);
      expect(s.takeDamage(adjusted).currentHp, 10);
      expect(
        s.damageAfterResistance(
          12,
          IncomingDamageType.fire,
          additionalResistances: types,
        ),
        12,
      );
      for (final state in [
        s.copyWith(clearWildShape: true),
        s.copyWith(currentHp: 0),
        s.copyWith(activeConditions: {'Incapacitated'}),
        CharacterState.fromJson(s.toJson()..['wildShapeTurnsRemaining'] = 0),
      ]) {
        expect(state.beastResistancesFor(c), isEmpty);
      }
      expect(s.beastResistancesFor(c.copyWith(level: 1)), isEmpty);
      expect(
        s.beastResistancesFor(c.copyWith(characterClass: 'Fighter')),
        isEmpty,
      );
      expect(CharacterState.fromJson(s.toJson()).beastResistancesFor(c), types);
    },
  );

  testWidgets(
    'typed Poison damage uses Badger resistance and stops after reverting',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Badger');
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await hp.damage(t, 'Poison', 12);
      expect(s.characterState.currentHp, 12);
      expect(s.characterState.temporaryHp, 2);
      final reverted = CharacterSession(
        characterState: s.characterState.copyWith(clearWildShape: true),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(t, c, reverted, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(t, find.byType(HpBox));
      await t.enterText(find.byType(TextField), '12');
      expect(
        find.byType(DropdownButtonFormField<IncomingDamageType>),
        findsNothing,
      );
      await helpers.tap(t, find.text('🗡 Damage'));
      expect(s.characterState.currentHp, 2);
      expect(s.characterState.temporaryHp, 0);
    },
  );

  testWidgets(
    'Baboon Pack Tactics and negative damage modifier never invent minimum damage',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Baboon');
      final dice = SequenceDiceRoller([10, 1]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'baboon');
      await helpers.tap(t, find.text('No'));
      expect(s.timeline.first.title, 'Baboon Bite Attack: 11');
      await beasts.damage(t, 'baboon');
      expect(s.timeline.first.title, 'Baboon Bite Damage: 0');
      expect(dice.index, 2);
    },
  );

  testWidgets('Camel Constitution save uses the Beast bonus', (t) async {
    final c = tiger.druid(2);
    var s = beasts.formSession(c, 'Camel');
    await lucky.show(t, c, s, SequenceDiceRoller([8]), (v) => s = v);
    final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
    expect(mode.character.savingThrowFor(Ability.constitution).modifier, 5);
    await helpers.tap(t, find.byTooltip('Constitution saving throw'));
    expect(s.timeline.first.title, 'Constitution Save: 13');
  });

  testWidgets('Draft Horse Hooves never offers Warhorse Charge', (t) async {
    final c = tiger.druid(2);
    var s = beasts.formSession(c, 'Draft Horse');
    final dice = SequenceDiceRoller([10, 3]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await beasts.attack(t, 'draft-horse');
    expect(find.text('Qualifying hit · Roll Charge'), findsNothing);
    expect(s.timeline.first.title, 'Draft Horse Hooves Attack: 16');
    await beasts.damage(t, 'draft-horse');
    expect(s.timeline.first.title, 'Draft Horse Hooves Damage: 7');
    expect(dice.index, 2);
  });

  testWidgets(
    'fixed Strength Beast damage adds Rage once and shows its actual total',
    (t) async {
      final c = tiger
          .druid(4)
          .copyWith(additionalClassLevels: {'Barbarian': 2});
      var s = CharacterSession(
        characterState: beasts
            .formSession(c, 'Badger')
            .characterState
            .copyWith(
              activeConditions: {ragingCondition},
              conditionTurns: {ragingCondition: 2},
            ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(find.text('Dmg 3'), findsOneWidget);
      expect(find.textContaining('1d1'), findsNothing);
      await beasts.damage(t, 'badger');
      expect(s.timeline.first.title, 'Badger Bite Damage: 3');
      expect(s.timeline.first.detail, contains('2 Rage'));
      expect(dice.index, 0);
    },
  );

  testWidgets(
    'fixed non-Strength Weasel damage gains no Rage bonus or fake dice label',
    (t) async {
      final c = tiger
          .druid(4)
          .copyWith(additionalClassLevels: {'Barbarian': 2});
      var s = CharacterSession(
        characterState: beasts
            .formSession(c, 'Weasel')
            .characterState
            .copyWith(
              activeConditions: {ragingCondition},
              conditionTurns: {ragingCondition: 2},
            ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      expect(find.text('Dmg 1'), findsOneWidget);
      await beasts.damage(t, 'weasel');
      expect(s.timeline.first.title, 'Weasel Bite Damage: 1');
    },
  );
}
