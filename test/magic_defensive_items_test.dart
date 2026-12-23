import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Future<List<InventoryItem>> wornItems(
  WidgetTester tester,
  List<String> names,
) async {
  final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
  return [
    for (final name in names)
      catalog
          .singleWhere((item) => item.name == name)
          .copyWith(
            equipped: true,
            magicItemDetails: catalog
                .singleWhere((item) => item.name == name)
                .magicItemDetails!
                .copyWith(attuned: true, applyPassiveBonuses: true),
          ),
  ];
}

Future<void> damage(WidgetTester tester, String type, int amount) async {
  await helpers.tap(tester, find.byType(HpBox));
  await tester.enterText(find.byType(TextField), '$amount');
  await helpers.tap(
    tester,
    find.byType(DropdownButtonFormField<IncomingDamageType>),
  );
  await helpers.tap(tester, find.text(type).last);
  await helpers.tap(tester, find.text('🗡 Damage'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = seedCharacters.first.copyWith(
    characterClass: 'Fighter',
    level: 1,
    maxHp: 50,
    currentHp: 50,
  );
  testWidgets(
    'worn defensive items reduce Cold, prevent Poison and distinguish Magic Missile',
    (tester) async {
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(activeConditions: {'Poisoned'}),
        inventory: await wornItems(tester, [
          'Ring of Warmth',
          'Periapt of Proof against Poison',
          'Brooch of Shielding',
        ]),
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3, 4]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await damage(tester, 'Cold', 15);
      expect(s.characterState.currentHp, 42);
      expect(s.characterState.activeConditions, isNot(contains('Poisoned')));
      await damage(tester, 'Poison', 10);
      expect(s.characterState.currentHp, 42);
      await damage(tester, 'Force', 10);
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Magic Missile'),
      );
      expect(s.characterState.currentHp, 42);
      expect(dice.index, 2);
    },
  );

  testWidgets(
    'Ring of Evasion uses Reaction and charge after a confirmed failed save',
    (tester) async {
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: await wornItems(tester, ['Ring of Evasion']),
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Dexterity saving throw'));
      await helpers.tap(tester, find.text('Confirm failed save'));
      expect(s.inventory.single.magicItemDetails!.currentCharges, 2);
      expect(s.usedCombatActions, contains(CombatActionCost.reaction));
      expect(s.timeline.first.title, 'Ring of Evasion · Save succeeded');
    },
  );

  testWidgets('spell resistance applies advantage to confirmed spell saves', (
    tester,
  ) async {
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: await wornItems(tester, ['Mantle of Spell Resistance']),
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([3, 19]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Dexterity saving throw'));
    await helpers.tap(tester, find.text('Spell'));
    expect(dice.index, 2);
    expect(
      s.timeline.first.title,
      'Dexterity Save: ${19 + c.savingThrowFor(Ability.dexterity).modifier}',
    );
  });

  testWidgets('Periapt of Health heals once per dawn and persists', (
    tester,
  ) async {
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c).copyWith(currentHp: 20),
      inventory: await wornItems(tester, ['Periapt of Health']),
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([3, 4]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text('Periapt of Health'));
    await helpers.tap(tester, find.text('Use property'));
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Action'),
    );
    expect(s.characterState.currentHp, 29);
    expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isTrue);
    await lucky.show(
      tester,
      c,
      CharacterSession.fromJson(s.toJson()),
      dice,
      (value) => s = value,
    );
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text('Periapt of Health'));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Use property'),
          )
          .onPressed,
      isNull,
    );
    await helpers.tap(tester, find.text('Record dawn recharge'));
    await helpers.tap(tester, find.text('Record dawn'));
    expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isFalse);
  });

  testWidgets(
    'Periapt of Wound Closure converts a natural 1 death save to success',
    (tester) async {
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(currentHp: 0),
        inventory: await wornItems(tester, ['Periapt of Wound Closure']),
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([1]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byKey(const ValueKey('roll-death-save')));
      expect(s.characterState.deathSaveSuccesses, 1);
      expect(s.characterState.deathSaveFailures, 0);
    },
  );
}
