import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

import 'package:whetstone/content/valhalla_horn.dart';
import 'package:whetstone/models/character.dart';
import 'beta5_equipment_test.dart' as gear;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'The four original horn ranges are inclusive and preserve the documented number of spirits',
    () async {
      final horn = (await loadBeta5EquipmentReference()).singleWhere(
        (item) => item.name == 'Horn of Valhalla',
      );
      expect(horn.requiresSeparateMagicItem, isTrue);
      for (final (low, high, type, count) in [
        (1, 40, HornMetal.silver, 2),
        (41, 75, HornMetal.brass, 3),
        (76, 90, HornMetal.bronze, 4),
        (91, 100, HornMetal.iron, 5),
      ]) {
        for (var roll = low; roll <= high; roll++) {
          expect(HornMetal.forRoll(roll), type);
        }
        expect(type.spirits, count);
        expect(horn.description, contains('| ${type.label} | $count |'));
      }
      expect(() => HornMetal.forRoll(101), throwsRangeError);
      expect(() => HornMetal.forRoll(0), throwsRangeError);
    },
  );
  test(
    'Only full training qualifies: class, Divine Order, Primal Order and multiclass',
    () {
      final plain = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 3,
      );
      expect(HornMetal.silver.trainedBy(plain), isTrue);
      expect(HornMetal.brass.trainedBy(plain), isTrue);
      expect(HornMetal.bronze.trainedBy(plain), isFalse);
      expect(HornMetal.iron.trainedBy(plain), isFalse);
      final cleric = plain.copyWith(
        characterClass: 'Cleric',
        divineOrder: DivineOrder.thaumaturge,
      );
      expect(HornMetal.bronze.trainedBy(cleric), isTrue);
      expect(HornMetal.iron.trainedBy(cleric), isFalse);
      expect(
        HornMetal.iron.trainedBy(
          cleric.copyWith(divineOrder: DivineOrder.protector),
        ),
        isTrue,
      );
      expect(
        HornMetal.iron.trainedBy(
          plain.copyWith(additionalClassLevels: {'Paladin': 1}),
        ),
        isTrue,
      );
      expect(
        HornMetal.iron.trainedBy(
          plain.copyWith(
            characterClass: 'Druid',
            primalOrder: PrimalOrder.warden,
          ),
        ),
        isTrue,
      );
      expect(HornMetal.iron.trainedBy(gear.thief(13)), isFalse);
    },
  );
  for (final fast in [false, true]) {
    testWidgets(
      'Iron horn resolves class training, 7-day cooldown, cancel and Fast Hands=$fast',
      (tester) async {
        final source = (await tester.runAsync(
          loadBeta5EquipmentReference,
        ))!.singleWhere((i) => i.name == 'Horn of Valhalla');
        final hero = fast
            ? gear.thief(13)
            : seedCharacters.first.copyWith(
                characterClass: 'Fighter',
                level: 4,
              );
        var vault = gear.session(hero, [source], combat: true);
        final dice = SequenceDiceRoller(fast ? [91] : []);
        await lucky.show(tester, hero, vault, dice, (next) => vault = next);
        Future<void> open() async {
          await helpers.tap(tester, find.byTooltip('Magic items'));
          await helpers.tap(tester, find.text(source.name));
        }

        Future<void> pick() async {
          await open();
          await helpers.tap(tester, find.text('Blow horn'));
          if (fast && dice.index == 0) {
            await helpers.tap(tester, find.text('Identify type · d100'));
            expect(find.text('d100 · 91 · Iron'), findsOneWidget);
          } else {
            await helpers.tap(tester, find.text('Iron'));
          }
        }

        await pick();
        await helpers.tap(tester, find.text('Cancel'));
        expect(vault.usedCombatActions, isEmpty);
        expect(vault.inventory.single.hornMetal, isNull);
        await pick();
        expect(
          find.textContaining(fast ? 'Hostile ·' : 'Friendly ·'),
          findsOneWidget,
        );
        final cost = fast
            ? CombatActionCost.bonusAction
            : CombatActionCost.action;
        await helpers.tap(
          tester,
          find.text(fast ? 'Fast Hands · Bonus Action' : 'Blow horn · Action'),
        );
        expect(vault.usedCombatActions, {cost});
        expect(
          vault.timeline.any(
            (e) =>
                e.title.contains('5 Berserkers') &&
                e.detail!.contains(fast ? 'Hostile' : 'Friendly'),
          ),
          isTrue,
        );
        final saved = CharacterSession.fromJson(vault.toJson());
        expect(saved.inventory.single.hornMetal, HornMetal.iron);
        expect(saved.inventory.single.magicItemDetails!.hornSpent, isTrue);
        await open();
        expect(find.text('Blow horn'), findsNothing);
        await helpers.tap(tester, find.text('Record seven days'));
        await helpers.tap(tester, find.text('Restore horn'));
        expect(vault.inventory.single.magicItemDetails!.hornSpent, isFalse);
        expect(vault.inventory.single.hornMetal, HornMetal.iron);
        expect(vault.usedCombatActions, {cost});
        expect(dice.index, fast ? 1 : 0);
      },
    );
  }
}
