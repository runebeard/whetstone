import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/armour_details.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final label in ['Wizard', 'Ranger', 'Cleric']) {
    testWidgets(
      '$label checks Shield training before applying AC and preserves equipped gear on cancel',
      (tester) async {
        final reference = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final hero = seedCharacters.first.copyWith(
          characterClass: label,
          level: 3,
          additionalClassLevels: const {},
        );
        final initial = CharacterSession(
          characterState: CharacterState.fromCharacter(hero),
          inventory: [
            for (final item in reference)
              if (['Chain Shirt', 'Shield'].contains(item.name))
                item.copyWith(equipped: false),
          ],
          archivedInventory: [],
          isInCombat: false,
        );
        var saved = initial;
        await lucky.show(
          tester,
          hero,
          saved,
          SequenceDiceRoller([]),
          (value) => saved = value,
        );
        await helpers.tap(tester, find.byTooltip('Armor and shield'));
        expect(find.textContaining('Confirm shield training'), findsNothing);
        await helpers.tap(tester, find.text('No shield'));
        await helpers.tap(tester, find.text('Shield').last);
        await helpers.tap(tester, find.text('No armor'));
        await helpers.tap(tester, find.text('Chain Shirt').last);
        final message = label == 'Wizard' ? findsOneWidget : findsNothing;
        expect(find.textContaining('Confirm shield training'), message);
        expect(
          find.textContaining('Class training does not cover Chain Shirt'),
          message,
        );
        await helpers.tap(tester, find.text('Cancel'));
        expect(saved.inventory.where((i) => i.equipped), isEmpty);
        expect(
          saved.characterState.armourClass,
          initial.characterState.armourClass,
        );
      },
    );
  }

  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'recovered armor records use the correct Dexterity and Shield rules',
    () async {
      final catalog = await loadBeta5EquipmentReference();
      expect(
        catalog.where((item) => item.armourDetails != null),
        hasLength(13),
      );
      ArmourDetails details(String name) =>
          catalog.singleWhere((item) => item.name == name).armourDetails!;
      expect(details('Studded Leather Armor').wornArmourClass(4), 16);
      expect(details('Half Plate Armor').wornArmourClass(4), 17);
      expect(details('Half Plate Armor').wornArmourClass(-2), 13);
      expect(details('Chain Mail').wornArmourClass(-2), 16);
      expect(details('Shield').armourClassBonus, 2);
    },
  );

  test(
    'Beta 5 exports preserve armor and partially charged attuned items',
    () async {
      final catalog = await loadBeta5EquipmentReference();
      final chain = catalog
          .singleWhere((item) => item.name == 'Chain Mail')
          .copyWith(equipped: true);
      final wand = catalog.singleWhere(
        (item) => item.name == 'Wand of Fireballs',
      );
      final charged = wand.copyWith(
        magicItemDetails: wand.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: 3,
        ),
      );
      final original =
          jsonDecode(
                File(
                  'recovery/beta5-reference/rowan-original-beta5.character.json',
                ).readAsStringSync(),
              )
              as Map<String, Object?>;
      final session = original['session'] as Map<String, Object?>;
      session['inventory'] = [
        {...chain.toJson(), 'category': 'armour'},
        charged.toJson(),
      ];
      final recovered = PortableCharacterDocument.fromJson(original);
      final reopened = PortableCharacterDocument.decode(recovered.encode());
      expect(
        reopened.session.inventory.first.armourDetails?.strengthRequirement,
        13,
      );
      expect(reopened.session.inventory.first.equipped, isTrue);
      expect(
        reopened.session.inventory.last.magicItemDetails?.currentCharges,
        3,
      );
      expect(reopened.session.inventory.last.magicItemDetails?.attuned, isTrue);
    },
  );

  testWidgets('armor selection updates AC, strength penalty and Stealth', (
    tester,
  ) async {
    await tester.runAsync(loadBeta5EquipmentReference);
    // Starting gear from the original recovery can predate structured armor data.
    const items = [
      InventoryItem(
        name: 'Chain Mail',
        quantity: 1,
        weightPerItem: 55,
        category: ItemCategory.equipment,
      ),
      InventoryItem(
        name: 'Shield',
        quantity: 1,
        weightPerItem: 6,
        category: ItemCategory.equipment,
      ),
    ];
    final c = seedCharacters.first.copyWith(
      characterClass: 'Barbarian',
      level: 5,
      walkingSpeedOverride: 30,
      abilityScores: {Ability.strength: 10, Ability.dexterity: 16},
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c).copyWith(
        activeConditions: {ragingCondition, mageArmorCondition},
        conditionTurns: {ragingCondition: 2, mageArmorCondition: 4800},
      ),
      inventory: items,
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([17, 3]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Armor and shield'));
    await helpers.tap(tester, find.text('No armor'));
    await helpers.tap(tester, find.text('Chain Mail').last);
    await helpers.tap(tester, find.text('No shield'));
    await helpers.tap(tester, find.text('Shield').last);
    expect(
      find.textContaining('Class training does not cover Chain Mail'),
      findsOneWidget,
    );
    expect(find.textContaining('Confirm shield training'), findsNothing);
    expect(find.textContaining('Speed reduced by 10 ft.'), findsOneWidget);
    await helpers.tap(tester, find.text('Apply AC 18'));
    expect(
      s.inventory.every((item) => item.equipped && item.armourDetails != null),
      isTrue,
    );
    expect(s.characterState.armourClass, 18);
    expect(s.characterState.isRaging, isFalse);
    expect(s.characterState.hasTimedCondition(mageArmorCondition), isFalse);
    expect(find.text('Walking allowance this turn: 20 ft.'), findsOneWidget);

    s = CharacterSession(
      characterState: s.characterState,
      inventory: s.inventory,
      archivedInventory: [],
      isInCombat: false,
    );
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.widgetWithText(SkillTile, 'Stealth'));
    expect(dice.index, 2);
    expect(
      s.timeline.first.title,
      'Stealth: ${3 + c.abilityModifierFor(Ability.dexterity)}',
    );
  });
}
