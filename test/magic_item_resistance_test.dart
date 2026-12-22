import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('chosen and fixed resistance persist without stacking', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final items =
        [
              for (final name in ['Ring of Resistance', 'Staff of Fire'])
                catalog.singleWhere((item) => item.name == name),
            ]
            .map(
              (item) => item.copyWith(
                magicItemDetails: item.magicItemDetails!.copyWith(
                  attuned: true,
                ),
              ),
            )
            .toList();
    final c = seedCharacters.first.copyWith(characterClass: 'Wizard', level: 5);
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: items,
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    for (final item in items) {
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Enable passive bonuses'));
      if (item.choosesMagicResistance) {
        await helpers.tap(tester, find.text('Fire'));
      }
      await helpers.tap(tester, find.text('Confirm bonuses'));
    }
    s = CharacterSession.fromJson(s.toJson());
    expect(s.inventory.first.magicItemDetails!.resistanceType, 'fire');
    await lucky.show(tester, c, s, dice, (value) => s = value);
    final effective = tester
        .widget<CombatModeView>(find.byType(CombatModeView))
        .character;
    final resistances = s.characterState.classResistancesFor(effective);
    expect(resistances, contains(IncomingDamageType.fire));
    expect(
      s.characterState.damageAfterResistance(
        15,
        IncomingDamageType.fire,
        additionalResistances: resistances,
      ),
      7,
    );
  });

  testWidgets('resistance potion consumes one dose and expires after an hour', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final potion = catalog
        .singleWhere((item) => item.name == 'Potion of Resistance')
        .copyWith(quantity: 2);
    final c = seedCharacters.first;
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [potion],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text(potion.name));
    await helpers.tap(tester, find.text('Cold'));
    await helpers.tap(tester, find.text('Drink potion'));
    const marker = '${potionResistancePrefix}cold';
    expect(s.inventory.single.quantity, 1);
    expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    expect(s.characterState.conditionTurns[marker], 600);
    s = CharacterSession.fromJson(s.toJson());
    expect(
      s.characterState.classResistancesFor(c),
      contains(IncomingDamageType.cold),
    );
    final rest = RestPlan.forCharacter(
      type: RestType.shortRest,
      character: c,
      currentState: s.characterState,
    );
    expect(rest.updatedState.hasTimedCondition(marker), isFalse);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Potion of Resistance'));
    await tester.enterText(find.byType(TextField), '60');
    await helpers.tap(tester, find.text('Save'));
    expect(
      s.characterState.classResistancesFor(c),
      isNot(contains(IncomingDamageType.cold)),
    );
  });

  testWidgets(
    'Luckstone modifies checks, saves and initiative without changing base values',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final stone = catalog.singleWhere(
        (item) => item.name.toLowerCase().contains('luckstone'),
      );
      final item = stone.copyWith(
        magicItemDetails: stone.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([10]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Enable passive bonuses'));
      await helpers.tap(tester, find.text('Confirm bonuses'));
      final effective = tester
          .widget<CombatModeView>(find.byType(CombatModeView))
          .character;
      expect(
        effective.modifierFor(c.skills.first),
        c.modifierFor(c.skills.first) + 1,
      );
      expect(
        effective.savingThrowFor(Ability.constitution).modifier,
        c.savingThrowFor(Ability.constitution).modifier + 1,
      );
      await helpers.tap(tester, find.text('⚡ Init'));
      await helpers.tap(tester, find.text('Record Initiative'));
      expect(s.combatInitiative, 10 + s.characterState.initiativeModifier + 1);
    },
  );

  test('specific magic armor exposes its original armor reference', () async {
    final catalog = await loadBeta5EquipmentReference();
    expect(
      catalog
          .singleWhere((item) => item.name == 'Armor of Invulnerability')
          .armourReferenceName,
      'plate armor',
    );
    expect(
      catalog
          .singleWhere((item) => item.name == 'Sentinel Shield')
          .armourReferenceName,
      'shield',
    );
    expect(
      catalog
          .singleWhere((item) => item.name == 'Armor of Resistance')
          .needsMagicArmourType,
      isTrue,
    );
  });
}
