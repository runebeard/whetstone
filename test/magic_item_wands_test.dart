import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (name, spell, level, diceCount, die, total) in [
    ('Wand of Fireballs', 'Fireball', 5, 10, 3, 30),
    ('Wand of Lightning Bolts', 'Lightning Bolt', 5, 10, 3, 30),
    ('Wand of Magic Missiles', 'Magic Missile', 3, 5, 2, 15),
  ]) {
    testWidgets(
      '$name upcasts with three charges without spell slot expenditure',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final source = catalog.singleWhere((item) => item.name == name);
        final item = source.copyWith(
          magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 5,
          resources: fullCasterSlots(5),
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
          archivedInventory: [],
          isInCombat: true,
        );
        final slots = {...s.characterState.resourceValues};
        final dice = SequenceDiceRoller(List.filled(diceCount, die));
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(name));
        await helpers.tap(tester, find.text('Use charges'));
        await helpers.tap(tester, find.text('Level $level · 3 charges'));
        await helpers.tap(
          tester,
          find.widgetWithText(SimpleDialogOption, 'Action'),
        );
        expect(s.inventory.single.magicItemDetails?.currentCharges, 4);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.characterState.resourceValues, slots);
        expect(
          s.timeline.any(
            (event) => event.title == '$spell · Wand damage: $total',
          ),
          isTrue,
        );
        expect(dice.index, diceCount);
      },
    );
  }

  for (final preserved in [true, false]) {
    testWidgets(
      'last wand charge ${preserved ? 'is conserved by Use Magic Device' : 'can destroy the wand'}',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final source = catalog.singleWhere(
          (item) => item.name == 'Wand of Fireballs',
        );
        final item = source.copyWith(
          magicItemDetails: source.magicItemDetails!.copyWith(
            attuned: true,
            currentCharges: 1,
          ),
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Rogue',
          level: 13,
          subclasses: {'Rogue': 'Thief'},
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([
          preserved ? 6 : 5,
          ...List.filled(8, 3),
          if (!preserved) 1,
        ]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Use charges'));
        expect(find.text('Level 4 · 2 charges'), findsNothing);
        await helpers.tap(tester, find.text('Level 3 · 1 charge'));
        await helpers.tap(tester, find.text('Fast Hands · Bonus Action'));
        expect(s.inventory.single.quantity, preserved ? 1 : 0);
        expect(
          s.inventory.single.magicItemDetails?.currentCharges,
          preserved ? 1 : 0,
        );
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
        expect(dice.index, preserved ? 9 : 10);
        expect(
          s.timeline.any(
            (event) => event.title == 'Fireball · Wand damage: 24',
          ),
          isTrue,
        );
        expect(
          s.timeline.any((event) => event.title.contains('Final charge')),
          !preserved,
        );
      },
    );
  }
}
