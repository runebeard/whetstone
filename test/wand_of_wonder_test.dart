import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/content/wand_of_wonder.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/character.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  test(
    'Wand of Wonder table covers every percentile result and secondary outcome',
    () {
      final counts = <WandOfWonderOutcome, int>{};
      for (var roll = 1; roll <= 100; roll++) {
        final result = WandOfWonderOutcome.forRoll(roll);
        counts[result] = (counts[result] ?? 0) + 1;
      }
      expect(counts.values, [
        20,
        5,
        5,
        5,
        5,
        5,
        5,
        5,
        5,
        4,
        4,
        4,
        5,
        5,
        5,
        5,
        5,
        3,
      ]);
      for (final (roll, spell) in [
        (1, 'Darkness'),
        (3, 'Faerie Fire'),
        (5, 'Fireball'),
        (7, 'Slow'),
        (9, 'Stinking Cloud'),
      ]) {
        expect(
          WandOfWonderResult.generate(SequenceDiceRoller([1, roll])).spell,
          spell,
        );
      }
      expect(
        WandOfWonderResult.generate(SequenceDiceRoller([57, 2])).creature,
        'Elephant',
      );
      expect(
        WandOfWonderResult.generate(SequenceDiceRoller([96, 4])).polymorphForm,
        'Rat',
      );
    },
  );

  final c = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 7,
    currentHp: 30,
    maxHp: 30,
  );
  Future<CharacterSession> open(
    WidgetTester tester,
    Character character,
    SequenceDiceRoller dice,
    void Function(CharacterSession) changed,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final wand = catalog.singleWhere((item) => item.name == 'Wand of Wonder');
    final s = CharacterSession(
      characterState: CharacterState.fromCharacter(character),
      inventory: [
        wand.copyWith(
          magicItemDetails: wand.magicItemDetails!.copyWith(attuned: true),
        ),
      ],
      archivedInventory: [],
      isInCombat: true,
    );
    await lucky.show(tester, character, s, dice, changed);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text('Wand of Wonder'));
    await helpers.tap(tester, find.text('Use charges'));
    await tester.enterText(find.byType(TextField), 'Bridge');
    await helpers.tap(tester, find.text('Confirm point'));
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Action'),
    );
    return s;
  }

  testWidgets('psychic backlash applies direct damage and spends one charge', (
    tester,
  ) async {
    CharacterSession? result;
    final dice = SequenceDiceRoller([31, 5]);
    await open(tester, c, dice, (value) => result = value);
    expect(result!.characterState.currentHp, 25);
    expect(result!.inventory.single.magicItemDetails?.currentCharges, 6);
    expect(result!.usedCombatActions, {CombatActionCost.action});
    expect(dice.index, 2);
  });

  testWidgets(
    'Stunned backlash and nonconcentration reduction expire through tracked time',
    (tester) async {
      CharacterSession? result;
      await open(
        tester,
        c,
        SequenceDiceRoller([21]),
        (value) => result = value,
      );
      expect(result!.characterState.hasTimedCondition('Stunned'), isTrue);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(result!.characterState.hasTimedCondition('Stunned'), isFalse);
      await open(
        tester,
        c,
        SequenceDiceRoller([70]),
        (value) => result = value,
      );
      expect(
        result!.characterState.conditionTurns[wandWonderShrinkCondition],
        10,
      );
      expect(result!.characterState.concentrationSpellId, isNull);
      await helpers.tap(tester, find.byTooltip('Wand of Wonder · Reduced'));
      await helpers.tap(tester, find.text('End reduction'));
      expect(
        result!.characterState.hasTimedCondition(wandWonderShrinkCondition),
        isFalse,
      );
    },
  );

  testWidgets('Invisibility result records self concentration through reload', (
    tester,
  ) async {
    CharacterSession? result;
    final dice = SequenceDiceRoller([85]);
    await open(tester, c, dice, (value) => result = value);
    expect(result!.characterState.concentrationTarget, 'Self');
    final saved = CharacterSession.fromJson(result!.toJson());
    expect(
      saved.characterState.activeConcentrationSpellFor(c)?.name,
      'Invisibility',
    );
    expect(saved.characterState.hasSelfInvisibilityFor(c), isTrue);
    expect(saved.inventory.single.magicItemDetails?.currentCharges, 6);
    expect(dice.index, 1);
  });
}
