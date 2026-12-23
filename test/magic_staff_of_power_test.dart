import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/widgets/ac_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final roll in [1, 20]) {
    testWidgets(
      'Staff of Power last charge $roll resolves its special outcome',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final source = catalog.singleWhere(
          (item) => item.name == 'Staff of Power',
        );
        const weapon = Weapon(
          id: 'staff',
          name: 'Quarterstaff',
          attackModifier: 2,
          damage: '1d6',
          damageFormula: '1d6',
          damageType: 'bludgeoning',
          usesStrength: true,
        );
        final staff = source.copyWith(
          equipped: true,
          linkedWeaponId: weapon.id,
          magicItemDetails: source.magicItemDetails!.copyWith(
            attuned: true,
            currentCharges: 5,
            applyPassiveBonuses: true,
          ),
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 7,
          resources: fullCasterSlots(7),
          weapons: [weapon],
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [staff],
          archivedInventory: [],
          isInCombat: true,
        );
        final slots = {...s.characterState.resourceValues};
        final dice = SequenceDiceRoller([
          roll,
          if (roll == 20) 4,
          ...List.filled(10, 2),
        ]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        expect(
          tester.widget<AcBox>(find.byType(AcBox)).armourClass,
          s.characterState.armourClass + 2,
        );
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(staff.name));
        await helpers.tap(tester, find.text('Use charges'));
        await helpers.tap(
          tester,
          find.text('Fireball · Level 5 · 5 charges · Your spell save DC'),
        );
        await helpers.tap(
          tester,
          find.widgetWithText(SimpleDialogOption, 'Action'),
        );
        expect(s.characterState.resourceValues, slots);
        expect(
          s.timeline.any(
            (event) => event.title == 'Fireball · Fire damage: 20',
          ),
          isTrue,
        );
        expect(s.inventory.single.quantity, 1);
        if (roll == 1) {
          expect(s.inventory.single.name, 'Quarterstaff +2');
          expect(s.inventory.single.magicItemDetails!.maximumCharges, 0);
          expect(
            tester.widget<AcBox>(find.byType(AcBox)).armourClass,
            s.characterState.armourClass,
          );
          expect(
            tester
                .widget<CombatModeView>(find.byType(CombatModeView))
                .character
                .weapons
                .single
                .attackModifier,
            4,
          );
        } else {
          expect(s.inventory.single.magicItemDetails!.currentCharges, 6);
        }
      },
    );
  }
  testWidgets('Staff of Power can levitate the wielder without a spell slot', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere((item) => item.name == 'Staff of Power');
    final staff = source.copyWith(
      magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
    );
    final c = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
      level: 7,
      resources: fullCasterSlots(7),
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [staff],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text(staff.name));
    await helpers.tap(tester, find.text('Use charges'));
    await helpers.tap(
      tester,
      find.text('Levitate · 2 charges · Your spell save DC'),
    );
    await helpers.tap(tester, find.text('Self'));
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Action'),
    );
    final reopened = CharacterSession.fromJson(s.toJson());
    expect(
      reopened.characterState.activeConcentrationSpellFor(c)?.name,
      'Levitate',
    );
    expect(reopened.characterState.concentrationTarget, 'Self');
    expect(reopened.inventory.single.magicItemDetails!.currentCharges, 18);
  });
  testWidgets(
    'Retributive Strike destroys the staff and applies confirmed self damage',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of Power',
      );
      final staff = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: 2,
        ),
      );
      final c = seedCharacters.first.copyWith(
        maxHp: 60,
        currentHp: 60,
        characterClass: 'Wizard',
        level: 7,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [staff],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([75]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(staff.name));
      await helpers.tap(tester, find.text('Retributive Strike'));
      await helpers.tap(tester, find.text('Break staff · Magic action'));
      expect(s.inventory.single.quantity, 0);
      expect(s.characterState.currentHp, 28);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(
        s.timeline.any(
          (event) => event.detail?.contains('8 Force damage') == true,
        ),
        isTrue,
      );
    },
  );
}
