import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (suffix, count, bonus) in [
    ('', 2, 2),
    (' (Greater)', 4, 4),
    (' (Superior)', 8, 8),
    (' (Supreme)', 10, 20),
  ]) {
    testWidgets(
      'drinking Healing$suffix rolls once and uses one potion and Bonus Action',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final name = 'Potion of Healing$suffix';
        final item = catalog
            .singleWhere((item) => item.name == name)
            .copyWith(quantity: 2);
        final c = seedCharacters.first.copyWith(maxHp: 100, currentHp: 10);
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller(List.filled(count, 2));
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(name));
        await helpers.tap(tester, find.text('Cancel'));
        expect(s.inventory.single.quantity, 2);
        expect(s.usedCombatActions, isEmpty);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(name));
        await helpers.tap(tester, find.text('Drink potion'));
        expect(s.inventory.single.quantity, 1);
        expect(s.characterState.currentHp, 10 + count * 2 + bonus);
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        expect(dice.index, count);
      },
    );
  }

  testWidgets(
    'Heroism gives Bless without Concentration and expires the potion HP',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final potion = catalog.singleWhere(
        (item) => item.name == 'Potion of Heroism',
      );
      const weapon = Weapon(
        id: 'heroism-test',
        name: 'Test staff',
        attackModifier: 4,
        damage: '1d6',
        damageFormula: '1d6',
        damageType: 'bludgeoning',
      );
      final c = seedCharacters.first.copyWith(
        weapons: [weapon],
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [potion],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([11, 3]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text('Potion of Heroism'));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(s.inventory.single.quantity, 0);
      expect(s.characterState.temporaryHp, 10);
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.characterState.conditionTurns[potionHeroismCondition], 600);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:heroism-test')),
      );
      expect(dice.index, 2);
      expect(
        s.timeline.any((event) => event.title == 'Test staff Attack: 18'),
        isTrue,
      );
      await helpers.tap(tester, find.byTooltip('Potion of Heroism'));
      await tester.enterText(find.byType(TextField), '60');
      await helpers.tap(tester, find.text('Save'));
      expect(s.characterState.temporaryHp, 0);
      expect(
        s.characterState.hasTimedCondition(potionHeroismCondition),
        isFalse,
      );
    },
  );

  test(
    'Heroism expires on turns and rests without removing independently granted Temporary HP',
    () {
      final c = seedCharacters.first;
      final state = CharacterState.fromCharacter(c).copyWith(
        temporaryHp: 6,
        activeConditions: {
          potionHeroismCondition,
          potionHeroismTemporaryHpCondition,
        },
        conditionTurns: {
          potionHeroismCondition: 1,
          potionHeroismTemporaryHpCondition: 1,
        },
      );
      expect(state.advanceConditionTurn().temporaryHp, 0);
      final replacement = state.copyWith(temporaryHp: 12);
      expect(
        replacement.hasTimedCondition(potionHeroismTemporaryHpCondition),
        isFalse,
      );
      expect(replacement.advanceConditionTurn().temporaryHp, 12);
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: state,
      );
      expect(rested.updatedState.temporaryHp, 0);
      expect(
        rested.updatedState.hasTimedCondition(potionHeroismCondition),
        isFalse,
      );
    },
  );
}
