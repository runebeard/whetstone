import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (label, cost, count) in [
    ('Cure Wounds · Level 4 · 4 charges', 4, 8),
    ('Mass Cure Wounds · 5 charges', 5, 5),
  ]) {
    testWidgets('Staff of Healing $label heals without slot-based bonuses', (
      tester,
    ) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Healing',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 9,
        subclasses: {'Cleric': 'Life Domain'},
        maxHp: 100,
        currentHp: 10,
        resources: fullCasterSlots(9),
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.wisdom: 18,
        },
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final slots = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller(List.filled(count, 3));
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(tester, find.text(label));
      await helpers.tap(tester, find.text('Heal yourself'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 10 - cost);
      expect(s.characterState.currentHp, 14 + count * 3);
      expect(s.characterState.resourceValues, slots);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, count);
    });
  }
  testWidgets(
    'Staff of Healing removes one condition and spends a Bonus Action',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Healing',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 5,
        resources: fullCasterSlots(5),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {'Poisoned', 'Blinded'},
          conditionTurns: {'Poisoned': 60, 'Blinded': 60},
        ),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final slots = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(tester, find.text('Lesser Restoration · 2 charges'));
      await helpers.tap(tester, find.text('Treat yourself'));
      await helpers.tap(tester, find.text('End Poisoned'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Bonus Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 8);
      expect(s.characterState.activeConditions, contains('Blinded'));
      expect(s.characterState.activeConditions, isNot(contains('Poisoned')));
      expect(s.characterState.resourceValues, slots);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );
}
