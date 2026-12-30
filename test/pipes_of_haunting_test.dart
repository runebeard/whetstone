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
    testWidgets('Haunting pipes cost one charge · Use Magic Device d6 $roll', (
      tester,
    ) async {
      final item = (await tester.runAsync(
        loadBeta5EquipmentReference,
      ))!.singleWhere((i) => i.name == 'Pipes of Haunting');
      final hero = equipment.thief(13);
      var state = equipment.session(hero, [item], combat: true);
      final roller = SequenceDiceRoller([roll]);
      await lucky.show(tester, hero, state, roller, (save) => state = save);
      Future<void> select() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Use charges'));
        expect(find.textContaining('DC 15 Wisdom save'), findsOneWidget);
      }

      await select();
      await helpers.tap(tester, find.text('Cancel'));
      expect(state.inventory.single.magicItemDetails!.currentCharges, 3);
      expect(state.usedCombatActions, isEmpty);
      expect(roller.index, 0);
      await select();
      await helpers.tap(tester, find.text('Play pipes'));
      await helpers.tap(tester, find.text('Fast Hands · Bonus Action'));
      final saved = CharacterSession.fromJson(state.toJson());

      expect(saved.usedCombatActions, {CombatActionCost.bonusAction});
      expect(
        saved.inventory.single.magicItemDetails!.currentCharges,
        roll == 6 ? 3 : 2,
      );
      expect(roller.index, 1);
    });
  }
}
