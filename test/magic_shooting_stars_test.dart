import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/magic_item_spell_casting.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Lightning Spheres retain initial damage and remaining spheres through reload',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Ring of Shooting Stars',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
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
      final dice = SequenceDiceRoller([
        ...List.filled(5, 2),
        ...List.filled(5, 3),
        ...List.filled(10, 2),
      ]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
      }

      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Lightning Spheres'),
      );
      await helpers.tap(tester, find.text('2 spheres'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 4);
      expect(
        s.characterState.concentrationSpellId,
        shootingStarsSpheresSpell.id,
      );
      expect(s.characterState.concentrationTurnsRemaining, 10);
      expect(s.characterState.concentrationAffectedTargets, {
        'Sphere 1',
        'Sphere 2',
      });
      final concentration = find.byTooltip('Concentration: Lightning Spheres');
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Move Lightning Spheres'));
      await helpers.tap(
        tester,
        find.widgetWithText(CheckboxListTile, 'Sphere 1'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Record movement'),
      );
      expect(s.characterState.concentrationAffectedTargets, {'Sphere 2'});
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(
        s.timeline.any(
          (entry) => entry.title == 'Sphere 1 · Lightning damage: 10',
        ),
        isTrue,
      );
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, concentration);
      await helpers.tap(tester, find.text('Record sphere contact'));
      await helpers.tap(
        tester,
        find.widgetWithText(CheckboxListTile, 'Sphere 2'),
      );
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Record discharges'),
      );
      expect(s.characterState.concentrationSpellId, isNull);
      expect(
        s.timeline.any(
          (entry) => entry.title == 'Sphere 2 · Lightning damage: 15',
        ),
        isTrue,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Shooting Stars'),
      );
      await helpers.tap(tester, find.text('2 stars · 2 charges'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 2);
      expect(
        s.timeline
            .where(
              (entry) =>
                  entry.title.startsWith('Shooting Star ') &&
                  entry.title.contains('Radiant damage: 10'),
            )
            .length,
        2,
      );
      expect(dice.index, 20);
    },
  );
}
