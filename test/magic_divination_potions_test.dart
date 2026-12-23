import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_biography.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Clairvoyance preserves a sensor and switches sense with a Bonus Action',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == potionClairvoyanceCondition,
      );
      final c = seedCharacters.first;
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Drink potion'));
      await tester.enterText(find.byType(TextField), 'Tower chamber');
      await helpers.tap(tester, find.text('Save target'));
      await helpers.tap(tester, find.text('Seeing'));
      expect(s.characterState.conditionTurns[potionClairvoyanceCondition], 100);
      expect(s.characterState.potionClairvoyanceLocation, 'Tower chamber');
      expect(s.characterState.concentrationSpellId, isNull);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('Potion of Clairvoyance'));
      await helpers.tap(tester, find.text('Switch to Hearing'));
      expect(s.characterState.potionClairvoyanceLocation, 'Tower chamber');
      expect(s.characterState.potionClairvoyanceSense, 'Hearing');
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );

  testWidgets(
    'Mind Reading records a target, next-turn probe and successful escape',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog.singleWhere(
        (item) => item.name == potionMindReadingCondition,
      );
      final c = seedCharacters.first;
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Drink potion'));
      await helpers.tap(
        tester,
        find.text('Read a creature’s surface thoughts'),
      );
      await tester.enterText(find.byType(TextField), 'Guard');
      await helpers.tap(tester, find.text('Save target'));
      expect(s.characterState.conditionTurns[potionMindReadingCondition], 100);
      expect(s.characterState.potionThoughtsTarget, 'Read · Guard');
      expect(s.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.byTooltip('Potion of Mind Reading'));
      expect(
        tester
            .widget<SimpleDialogOption>(
              find.widgetWithText(
                SimpleDialogOption,
                'Probe deeper · Magic action',
              ),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Cancel'));
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('Potion of Mind Reading'));
      await helpers.tap(tester, find.text('Probe deeper · Magic action'));
      await helpers.tap(tester, find.text('Failed'));
      expect(s.characterState.potionThoughtsTarget, 'Probed · Guard');
      expect(s.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, find.byTooltip('Potion of Mind Reading'));
      await helpers.tap(tester, find.text('Target attempts Arcana check'));
      await helpers.tap(tester, find.text('Succeeded'));
      expect(
        s.characterState.hasTimedCondition(potionMindReadingCondition),
        isFalse,
      );
      expect(s.characterState.potionThoughtsTarget, isNull);
    },
  );

  testWidgets(
    'Longevity persists dose count and applies cumulative reversal chance',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final item = catalog
          .singleWhere((item) => item.name == 'Potion of Longevity')
          .copyWith(quantity: 2);
      var c = seedCharacters.first.copyWith(
        biography: const CharacterBiography({BiographyField.age: '30'}),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([4, 5, 3]);
      Future<void> show() async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: c,
              initialSession: s,
              onCharacterChanged: (updated) => c = updated,
              onSessionChanged: (updated) => s = updated,
              diceRoller: dice,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> drink() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Drink potion'));
        await helpers.tap(tester, find.text('Save'));
        await helpers.tap(tester, find.text('Save'));
      }

      await show();
      await drink();
      expect(c.biography.valueOf(BiographyField.age), '20');
      expect(s.characterState.longevityPotionUses, 1);
      expect(s.inventory.single.quantity, 1);
      s = CharacterSession.fromJson(s.toJson());
      await show();
      await helpers.tap(tester, find.text('Next Turn'));
      await drink();
      expect(c.biography.valueOf(BiographyField.age), '29');
      expect(s.characterState.longevityPotionUses, 2);
      expect(s.inventory.single.quantity, 0);
      expect(dice.index, 3);
    },
  );
}
