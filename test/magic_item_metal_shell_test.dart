import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Metal Shell grants physical immunity until removed or expired and recharges at dawn',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final armor = catalog.singleWhere(
        (item) => item.name == 'Armor of Invulnerability',
      );
      final item = armor.copyWith(
        magicItemDetails: armor.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        maxHp: 50,
        currentHp: 50,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      final activate = find.widgetWithText(
        FilledButton,
        'Activate Metal Shell',
      );
      expect(tester.widget<FilledButton>(activate).onPressed, isNull);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.byTooltip('Armor and shield'));
      await helpers.tap(tester, find.text('No armor'));
      await helpers.tap(tester, find.text(item.name).last);
      await helpers.tap(tester, find.text('Apply AC 18'));
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, activate);
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.characterState.conditionTurns[metalShellCondition], 100);
      expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isTrue);
      expect(s.usedCombatActions, {CombatActionCost.action});

      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      expect(s.characterState.hasTimedCondition(metalShellCondition), isTrue);
      for (final type in ['Slashing', 'Fire']) {
        await helpers.tap(tester, find.byType(HpBox));
        await tester.enterText(find.byType(TextField), '10');
        await helpers.tap(
          tester,
          find.byType(DropdownButtonFormField<IncomingDamageType>),
        );
        await helpers.tap(tester, find.text(type).last);
        await helpers.tap(tester, find.text('🗡 Damage'));
      }
      expect(s.characterState.currentHp, 40);
      await helpers.tap(tester, find.byTooltip('Armor and shield'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('No armor').last);
      await helpers.tap(tester, find.textContaining('Apply AC '));
      expect(s.characterState.hasTimedCondition(metalShellCondition), isFalse);
      expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isTrue);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Record dawn recharge'));
      await helpers.tap(tester, find.text('Record dawn'));
      expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isFalse);
      expect(dice.index, 0);
    },
  );

  test(
    'Metal Shell is suppressed by antimagic and expires with turns or rest',
    () {
      final c = seedCharacters.first;
      final state = CharacterState.fromCharacter(c).copyWith(
        activeConditions: {metalShellCondition},
        conditionTurns: {metalShellCondition: 1},
      );
      for (final type in [
        IncomingDamageType.bludgeoning,
        IncomingDamageType.piercing,
        IncomingDamageType.slashing,
      ]) {
        expect(state.damageAfterResistance(9, type), 0);
        expect(state.advanceConditionTurn().damageAfterResistance(9, type), 9);
        expect(
          state
              .copyWith(
                antimagicFieldConcentration: true,
                concentrationSpellId: 'antimagic',
              )
              .damageAfterResistance(9, type),
          9,
        );
      }
      expect(state.damageAfterResistance(9, IncomingDamageType.fire), 9);
      final rest = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: state,
      );
      expect(rest.updatedState.hasTimedCondition(metalShellCondition), isFalse);
    },
  );
}
