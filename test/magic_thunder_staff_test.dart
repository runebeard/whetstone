import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'thunder and lightning staff daily hit and area properties are independent',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Thunder and Lightning',
      );
      const weapon = Weapon(
        id: 'staff-thunder',
        name: 'Quarterstaff',
        attackModifier: 2,
        damage: '1d6',
        damageFormula: '1d6',
        damageType: 'bludgeoning',
        usesStrength: true,
      );
      final item = source.copyWith(
        equipped: true,
        linkedWeaponId: weapon.id,
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          applyPassiveBonuses: true,
        ),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        weapons: [weapon],
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([
        4,
        3,
        4,
        5,
        2,
        2,
        ...List.filled(9, 3),
        3,
        3,
      ]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
      }

      final hit = find.byKey(
        const ValueKey('damage-attacks-weapon:staff-thunder'),
      );
      await helpers.tap(tester, hit);
      await helpers.tap(
        tester,
        find.text('Thunder and Lightning · Bonus Action'),
      );
      expect(s.inventory.single.magicItemDetails!.usedDailyProperties, {
        'Thunder and Lightning',
      });
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(
        s.timeline.any(
          (event) =>
              event.title ==
              'Staff of Thunder and Lightning · Lightning damage: 7',
        ),
        isTrue,
      );
      await helpers.tap(tester, hit);
      await helpers.tap(
        tester,
        find.text('Use Lightning and Thunder separately'),
      );
      expect(s.inventory.single.magicItemDetails!.usedDailyProperties, {
        'Thunder and Lightning',
        'Lightning',
        'Thunder',
      });
      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Lightning Strike'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(
        s.timeline.any(
          (event) => event.title == 'Lightning Strike · Lightning damage: 27',
        ),
        isTrue,
      );
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      await helpers.tap(tester, find.text('Next Turn'));
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await open();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Lightning Strike'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Thunderclap'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(
        s.inventory.single.magicItemDetails!.usedDailyProperties.length,
        5,
      );
      expect(
        s.timeline.any(
          (event) => event.title == 'Thunderclap · Thunder damage: 6',
        ),
        isTrue,
      );
      await open();
      await helpers.tap(tester, find.text('Record dawn recharge'));
      await helpers.tap(tester, find.text('Record dawn'));
      expect(s.inventory.single.magicItemDetails!.usedDailyProperties, isEmpty);
    },
  );
}
