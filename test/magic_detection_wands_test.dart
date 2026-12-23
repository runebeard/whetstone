import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Wand of Secrets always spends one charge without depletion destruction',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Wand of Secrets',
      );
      final wand = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(currentCharges: 1),
      );
      final c = seedCharacters.first;
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [wand],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(wand.name));
      await helpers.tap(tester, find.text('Use charges'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.magicItemDetails!.currentCharges, 0);
      expect(s.inventory.single.quantity, 1);
      expect(
        s.timeline.any(
          (event) =>
              event.detail?.contains('nearest secret door or trap') == true,
        ),
        isTrue,
      );
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  for (final destroyed in [false, true]) {
    testWidgets(
      'Wand of Enemy Detection tracks one minute while held (destroyed=$destroyed)',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final source = catalog.singleWhere(
          (item) => item.name == 'Wand of Enemy Detection',
        );
        final wand = source.copyWith(
          magicItemDetails: source.magicItemDetails!.copyWith(
            attuned: true,
            currentCharges: destroyed ? 1 : 7,
          ),
        );
        final c = seedCharacters.first;
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [wand],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([if (destroyed) 1]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(wand.name));
        await helpers.tap(tester, find.text('Use charges'));
        await helpers.tap(
          tester,
          find.widgetWithText(SimpleDialogOption, 'Action'),
        );
        expect(
          s.characterState.hasTimedCondition(enemyDetectionWandCondition),
          !destroyed,
        );
        expect(s.inventory.single.quantity, destroyed ? 0 : 1);
        if (!destroyed) {
          expect(
            s.characterState.conditionTurns[enemyDetectionWandCondition],
            10,
          );
          await lucky.show(
            tester,
            c,
            CharacterSession.fromJson(s.toJson()),
            dice,
            (value) => s = value,
          );
          await helpers.tap(tester, find.byTooltip('Magic items'));
          await helpers.tap(tester, find.text(wand.name));
          await helpers.tap(tester, find.text('Stop holding wand'));
          expect(
            s.characterState.hasTimedCondition(enemyDetectionWandCondition),
            isFalse,
          );
          expect(s.inventory.single.equipped, isFalse);
        }
      },
    );
  }
}
