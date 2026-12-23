import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final passed in [false, true]) {
    testWidgets(
      'Poison potion applies 4d6 and the DC 13 save (passed=$passed)',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final item = catalog.singleWhere(
          (item) => item.name == 'Potion of Poison',
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Fighter',
          level: 1,
          maxHp: 50,
          currentHp: 50,
          abilityScores: {
            ...seedCharacters.first.abilityScores,
            Ability.constitution: 10,
          },
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([2, 2, 3, 3, passed ? 20 : 3]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Drink potion'));
        expect(s.characterState.currentHp, 40);
        expect(s.inventory.single.quantity, 0);
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        expect(s.characterState.activeConditions.contains('Poisoned'), !passed);
        if (!passed) {
          expect(s.characterState.conditionTurns['Poisoned'], 600);
          final rest = RestPlan.forCharacter(
            type: RestType.shortRest,
            character: c,
            currentState: s.characterState,
          );
          expect(
            rest.updatedState.activeConditions,
            isNot(contains('Poisoned')),
          );
        }
        expect(dice.index, 5);
      },
    );
  }
  testWidgets(
    'Animal Friendship records the three target spell without taking slots',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == 'Potion of Animal Friendship',
      );
      final c = seedCharacters.first;
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final resources = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(
        s.timeline.any(
          (event) =>
              event.detail?.contains('DC 13 Wisdom save per target') == true,
        ),
        isTrue,
      );
      expect(s.inventory.single.quantity, 0);
      expect(s.characterState.resourceValues, resources);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );
}
