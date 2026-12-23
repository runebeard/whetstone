import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/widgets/conditions_box.dart';
import 'package:whetstone/widgets/conditions_dialog.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = seedCharacters.first.copyWith(
    characterClass: 'Fighter',
    level: 1,
    walkingSpeedOverride: 30,
  );
  testWidgets('Winter Strider waives only ice and snow terrain cost', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere(
      (item) => item.name == 'Boots of the Winterlands',
    );
    final boots = source.copyWith(
      equipped: true,
      magicItemDetails: source.magicItemDetails!.copyWith(
        attuned: true,
        applyPassiveBonuses: true,
      ),
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [boots],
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
    Future<void> move({required bool ice}) async {
      await helpers.tap(tester, find.text('Record movement'));
      await tester.enterText(find.byType(TextField), '5');
      await helpers.tap(
        tester,
        find.widgetWithText(CheckboxListTile, 'Difficult Terrain'),
      );
      if (ice) {
        await helpers.tap(
          tester,
          find.widgetWithText(CheckboxListTile, 'Ice or snow only'),
        );
      }
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Save movement'),
      );
    }

    await move(ice: true);
    expect(s.turnMovement!.spentFeet, 5);
    await move(ice: false);
    expect(s.turnMovement!.spentFeet, 15);
    expect(s.usedCombatActions, isEmpty);
  });

  testWidgets(
    'Cloak of the Bat grants persisted flight until the light or grip requirements cease',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final source = catalog.singleWhere(
        (item) => item.name == 'Cloak of the Bat',
      );
      final item = source.copyWith(
        magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [item],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      Future<void> open() async {
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
      }

      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'Start cloak flight'),
      );
      await helpers.tap(tester, find.text('Confirm flight'));
      expect(
        s.characterState.activeConditions,
        contains(batCloakFlightCondition),
      );
      expect(
        find.text('Flying remaining: 40 ft. (40 ft. Speed)'),
        findsOneWidget,
      );
      expect(s.usedCombatActions, isEmpty);
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      expect(
        find.text('Flying remaining: 40 ft. (40 ft. Speed)'),
        findsOneWidget,
      );
      await open();
      await helpers.tap(
        tester,
        find.widgetWithText(FilledButton, 'End cloak flight'),
      );
      await helpers.tap(tester, find.text('End flight'));
      expect(
        s.characterState.activeConditions,
        isNot(contains(batCloakFlightCondition)),
      );
      expect(find.textContaining('Flying remaining:'), findsNothing);
    },
  );

  testWidgets(
    'Ring of Free Action rejects magical restraint but allows a mundane source',
    (tester) async {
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
      await helpers.tap(tester, find.byType(ConditionsBox));
      final restrained = find.widgetWithText(CheckboxListTile, 'Restrained');
      await tester.scrollUntilVisible(
        restrained,
        220,
        scrollable: find.descendant(
          of: find.byType(ConditionsDialog),
          matching: find.byType(Scrollable),
        ),
      );
      await helpers.tap(tester, restrained);
      await helpers.tap(
        tester,
        find.text('Magical effect · Prevented by Ring of Free Action'),
      );
      expect(s.characterState.activeConditions, isNot(contains('Restrained')));
      await helpers.tap(tester, restrained);
      await helpers.tap(tester, find.text('Other source · Record condition'));
      expect(s.characterState.activeConditions, contains('Restrained'));
    },
  );
}
