import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'beta5_equipment_test.dart' as equipment;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (gear, spell, guide) in [
    ('Cape of the Mountebank', 'Dimension Door', '500 feet'),
    ('Circlet of Blasting', 'Scorching Ray', '+5 to hit per ray'),
  ]) {
    testWidgets(
      '$gear · $spell is independent of spell slots and reloads spent',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final source = catalog.singleWhere((item) => item.name == gear);
        expect(source.requiresSeparateMagicItem, isTrue);
        final fastHands = gear == 'Circlet of Blasting';
        final cost = fastHands
            ? CombatActionCost.bonusAction
            : CombatActionCost.action;
        final c = fastHands
            ? equipment.thief(13)
            : seedCharacters.first.copyWith(
                characterClass: 'Fighter',
                level: 1,
              );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [source],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([]);
        await lucky.show(tester, c, session, dice, (next) => session = next);
        Future<void> open() async {
          await helpers.tap(tester, find.byTooltip('Magic items'));
          await helpers.tap(tester, find.text(gear));
        }

        Future<void> selectSpell() async {
          await open();
          await helpers.tap(tester, find.text('Use property'));
          await helpers.tap(tester, find.text('$spell · Once per dawn'));
        }

        await selectSpell();
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.usedCombatActions, isEmpty);
        expect(
          session.inventory.single.magicItemDetails!.dailyPropertyUsed,
          isFalse,
        );
        await selectSpell();
        await helpers.tap(
          tester,
          find.widgetWithText(
            SimpleDialogOption,
            fastHands ? 'Fast Hands · Bonus Action' : 'Action',
          ),
        );
        expect(session.usedCombatActions, {cost});
        expect(session.inventory.single.equipped, isTrue);
        expect(session.inventory.single.quantity, 1);
        expect(
          session.inventory.single.magicItemDetails!.dailyPropertyUsed,
          isTrue,
        );
        expect(
          session.timeline.any(
            (event) =>
                event.title.contains(spell) && event.detail!.contains(guide),
          ),
          isTrue,
        );
        final stored = CharacterSession.fromJson(session.toJson());
        expect(
          stored.inventory.single.magicItemDetails!.dailyPropertyUsed,
          isTrue,
        );
        await open();
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Use property'),
              )
              .onPressed,
          isNull,
        );
        await helpers.tap(tester, find.text('Record dawn recharge'));
        await helpers.tap(tester, find.text('Record dawn'));
        expect(
          session.inventory.single.magicItemDetails!.dailyPropertyUsed,
          isFalse,
        );
        expect(session.usedCombatActions, {cost});
        expect(session.inventory.single.magicItemDetails!.maximumCharges, 0);
        expect(dice.index, 0);
      },
    );
  }
}
