import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/magic_item_spell_casting.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 10,
    resources: fullCasterSlots(10),
    maxHp: 60,
    currentHp: 60,
  );
  test('Staff of the Magi has all 18 spells with valid reference data', () {
    final spells = magicItemSpellOptions['staff of the magi']!;
    expect(spells.length, 18);
    expect(
      spells.map((option) => option.spell.name),
      spells.map((option) => option.name),
    );
    expect(spells.where((option) => option.charges == 0).length, 5);
  });
  for (final depletion in [1, 20]) {
    testWidgets('Staff of the Magi last charge $depletion preserves staff', (
      tester,
    ) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of the Magi',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: 7,
        ),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final slots = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller([
        depletion,
        if (depletion == 20) 8,
        ...List.filled(12, 2),
      ]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(
        tester,
        find.text('Fireball · Level 7 · 7 charges · Your spell save DC'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.quantity, 1);
      expect(
        s.inventory.single.magicItemDetails!.currentCharges,
        depletion == 20 ? 9 : 0,
      );
      expect(s.characterState.resourceValues, slots);
      expect(
        s.timeline.any((entry) => entry.title == 'Fireball · Fire damage: 24'),
        isTrue,
      );
    });
  }
  testWidgets(
    'absorption spends Reaction and overcharging explodes at the new total',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Staff of the Magi',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: 47,
        ),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([25]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Spell Absorption'));
      }

      await open();
      await helpers.tap(tester, find.text('Level 2 · 49 charges'));
      expect(s.inventory.single.magicItemDetails!.currentCharges, 49);
      expect(s.usedCombatActions, {CombatActionCost.reaction});
      expect(dice.index, 0);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(tester, find.text('Level 2 · 51 charges · Explodes'));
      expect(s.inventory.single.quantity, 0);
      expect(s.characterState.currentHp, 60);
      expect(
        s.timeline
            .firstWhere((entry) => entry.title.contains('Retributive Strike'))
            .detail,
        contains('306 Force damage'),
      );
      expect(dice.index, 1);
    },
  );
}
