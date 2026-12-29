import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/models/character_session.dart';
import 'beta5_equipment_test.dart' as equipment;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final roll in [1, 6]) {
    testWidgets('Thief confirms a swimming Beast · Use Magic Device d6 $roll', (
      tester,
    ) async {
      final item = (await tester.runAsync(
        loadBeta5EquipmentReference,
      ))!.singleWhere((i) => i.name == 'Trident of Fish Command');
      final hero = equipment.thief(13);
      var state = equipment.session(hero, [
        item.copyWith(
          magicItemDetails: item.magicItemDetails!.copyWith(attuned: true),
        ),
      ], combat: true);
      final roller = SequenceDiceRoller([roll]);
      await lucky.show(tester, hero, state, roller, (save) => state = save);
      Future<void> select() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Use charges'));
        await helpers.tap(
          tester,
          find.text('Dominate Beast · 1 charge · DC 15'),
        );
      }

      await select();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm Swim Speed'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(state.inventory.single.magicItemDetails!.currentCharges, 3);
      expect(state.usedCombatActions, isEmpty);
      expect(roller.index, 0);
      await select();
      await tester.enterText(find.byType(TextField), '  Reef Shark  ');
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Confirm Swim Speed'));
      await helpers.tap(tester, find.text('Fast Hands · Bonus Action'));
      final saved = CharacterSession.fromJson(state.toJson());
      expect(saved.usedCombatActions, {CombatActionCost.bonusAction});
      expect(
        saved.characterState.activeConcentrationSpellFor(hero)?.name,
        'Dominate Beast',
      );
      expect(saved.characterState.concentrationTarget, 'Beast · Reef Shark');
      expect(saved.characterState.concentrationTurnsRemaining, 10);
      expect(
        saved.inventory.single.magicItemDetails!.currentCharges,
        roll == 6 ? 3 : 2,
      );
      expect(
        saved.timeline.any(
          (event) =>
              event.detail?.contains('Save DC 15') == true &&
              event.detail!.contains('Reef Shark'),
        ),
        isTrue,
      );
      expect(roller.index, 1);
    });
  }
}
