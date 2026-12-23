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
  for (final (name, speed) in [
    ('Ring of Swimming', 40),
    ('Cloak of the Manta Ray', 60),
  ]) {
    testWidgets('$name grants and removes its Swim Speed', (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere((item) => item.name == name);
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
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Enable passive bonuses'));
      await helpers.tap(tester, find.text('Confirm bonuses'));
      expect(
        find.text('Swimming remaining: $speed ft. ($speed ft. Speed)'),
        findsOneWidget,
      );
      expect(find.text('Swim Speed: $speed ft.'), findsOneWidget);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      expect(find.text('Swim Speed: $speed ft.'), findsOneWidget);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(item.name));
      await helpers.tap(tester, find.text('Disable passive bonuses'));
      expect(find.text('Swim Speed: $speed ft.'), findsNothing);
    });
  }

  testWidgets(
    'Ring of Feather Falling prevents fall damage without spending a Reaction',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Ring of Feather Falling',
      );
      final item = source.copyWith(
        equipped: true,
        magicItemDetails: source.magicItemDetails!.copyWith(
          attuned: true,
          applyPassiveBonuses: true,
        ),
      );
      final c = seedCharacters.first.copyWith(maxHp: 50, currentHp: 50);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.text('Record a fall'));
      await tester.enterText(find.byType(TextField), '60');
      await helpers.tap(tester, find.text('Save'));
      expect(s.characterState.currentHp, 50);
      expect(s.usedCombatActions, isEmpty);
      expect(
        s.timeline.any(
          (event) =>
              event.detail?.contains(
                'Ring of Feather Falling prevented damage',
              ) ==
              true,
        ),
        isTrue,
      );
    },
  );

  testWidgets('Striding boots and Ring of Jumping track separate jumps', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere(
      (item) => item.name == 'Boots of Striding and Springing',
    );
    final boots = source.copyWith(
      equipped: true,
      magicItemDetails: source.magicItemDetails!.copyWith(
        attuned: true,
        applyPassiveBonuses: true,
      ),
    );
    final ringSource = catalog.singleWhere(
      (item) => item.name == 'Ring of Jumping',
    );
    final ring = ringSource.copyWith(
      magicItemDetails: ringSource.magicItemDetails!.copyWith(attuned: true),
    );
    final c = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 1,
      walkingSpeedOverride: 20,
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [boots, ring],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    expect(find.text('Walking allowance this turn: 30 ft.'), findsOneWidget);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text(ring.name));
    await helpers.tap(tester, find.text('Use property'));
    await helpers.tap(tester, find.text('Jump · At will'));
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Bonus Action'),
    );
    expect(s.characterState.conditionTurns[jumpSpellCondition], 10);
    await helpers.tap(tester, find.text('Jump · Spend 10 ft.'));
    await helpers.tap(
      tester,
      find.text('Striding and Springing · Spend 10 ft.'),
    );
    expect(s.turnMovement!.spellJumpUsed, isTrue);
    expect(s.turnMovement!.bootJumpUsed, isTrue);
    expect(s.turnMovement!.spentFeet, 20);
    await lucky.show(
      tester,
      c,
      CharacterSession.fromJson(s.toJson()),
      dice,
      (value) => s = value,
    );
    expect(find.text('Boots jump used this turn'), findsOneWidget);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(s.turnMovement?.bootJumpUsed ?? false, isFalse);
  });

  testWidgets('Ring of Free Action waives Difficult Terrain costs', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere(
      (item) => item.name == 'Ring of Free Action',
    );
    final ring = source.copyWith(
      equipped: true,
      magicItemDetails: source.magicItemDetails!.copyWith(
        attuned: true,
        applyPassiveBonuses: true,
      ),
    );
    final c = seedCharacters.first;
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [ring],
      archivedInventory: [],
      isInCombat: true,
    );
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await helpers.tap(tester, find.text('Record movement'));
    expect(
      find.text('Ring of Free Action waives the Difficult Terrain cost.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '10');
    await helpers.tap(
      tester,
      find.widgetWithText(FilledButton, 'Save movement'),
    );
    expect(s.turnMovement!.spentFeet, 10);
  });

  for (final (name, option, spell) in [
    ('Ring of Water Walking', 'Water Walk · At will', 'Water Walk'),
    (
      'Ring of Telekinesis',
      'Telekinesis · At will · Your spell save DC',
      'Telekinesis',
    ),
  ]) {
    testWidgets('$name casts at will and saves its effect', (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere((item) => item.name == name);
      final ring = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [ring],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(name));
      await helpers.tap(tester, find.text('Use property'));
      await helpers.tap(tester, find.text(option));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Action'),
      );
      expect(s.inventory.single.quantity, 1);
      expect(s.usedCombatActions, {CombatActionCost.action});
      final saved = CharacterSession.fromJson(s.toJson());
      if (spell == 'Water Walk') {
        expect(saved.characterState.conditionTurns[waterWalkCondition], 600);
      } else {
        expect(
          saved.characterState.activeConcentrationSpellFor(c)?.name,
          spell,
        );
      }
    });
  }
}
