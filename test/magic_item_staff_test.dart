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
  for (final (name, spell, cost, rolls, titles, dc) in [
    (
      'Staff of Fire',
      'Fireball',
      3,
      List.filled(8, 3),
      ['Fireball · Fire damage: 24'],
      true,
    ),
    (
      'Staff of Frost',
      'Ice Storm',
      4,
      [3, 3, 2, 2, 2, 2],
      ['Ice Storm · Bludgeoning damage: 6', 'Ice Storm · Cold damage: 8'],
      true,
    ),
    ('Staff of Frost', 'Fog Cloud', 1, <int>[], <String>[], false),
    ('Wand of Magic Detection', 'Detect Magic', 1, <int>[], <String>[], false),
  ]) {
    testWidgets('$name casts $spell with its own charges and no slots', (
      tester,
    ) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere((item) => item.name == name);
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          currentCharges: name == 'Wand of Magic Detection' ? 1 : 10,
        ),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        resources: fullCasterSlots(5),
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.intelligence: 18,
        },
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final slots = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller(rolls);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(
        tester,
        find.text(
          '$spell · $cost ${cost == 1 ? 'charge' : 'charges'}${dc ? ' · Your spell save DC' : ''}',
        ),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(
        s.inventory.single.magicItemDetails!.currentCharges,
        item.magicItemDetails!.currentCharges - cost,
      );
      expect(s.inventory.single.quantity, 1);
      expect(s.characterState.resourceValues, slots);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, rolls.length);
      for (final title in titles) {
        expect(s.timeline.any((event) => event.title == title), isTrue);
      }
      if (dc) {
        expect(
          s.timeline.any(
            (event) =>
                event.detail?.contains('DC ${8 + c.proficiencyBonus + 4}') ==
                true,
          ),
          isTrue,
        );
      } else {
        final reopened = CharacterSession.fromJson(s.toJson());
        expect(
          reopened.characterState.activeConcentrationSpellFor(c)?.name,
          spell,
        );
      }
    });
  }
}
