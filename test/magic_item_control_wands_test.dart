import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Future<InventoryItem> openWandReference(
  WidgetTester tester,
  String name,
) async {
  final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
  final item = catalog.singleWhere((item) => item.name == name);
  return item.copyWith(
    magicItemDetails: item.magicItemDetails!.copyWith(attuned: true),
  );
}

CharacterSession initial(Character c, InventoryItem item) => CharacterSession(
  characterState: CharacterState.fromCharacter(c),
  inventory: [item],
  archivedInventory: [],
  isInCombat: true,
);

Future<void> selectWand(WidgetTester tester, InventoryItem item) async {
  await helpers.tap(tester, find.byTooltip('Magic items'));
  await helpers.tap(tester, find.text(item.name));
  await helpers.tap(tester, find.text('Use charges'));
}

Future<void> confirmMagicAction(WidgetTester tester) =>
    helpers.tap(tester, find.widgetWithText(SimpleDialogOption, 'Action'));

void main() {
  for (final supported in [true, false]) {
    testWidgets('Wand of Web records fixed save DC and support=$supported', (
      tester,
    ) async {
      final item = await openWandReference(tester, 'Wand of Web');
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        resources: fullCasterSlots(5),
      );
      var s = initial(c, item);
      final resources = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await selectWand(tester, item);
      await helpers.tap(tester, find.text('Web · 1 charge · DC 13'));
      await helpers.tap(
        tester,
        find.text(supported ? 'Supported webs' : 'Unsupported webs'),
      );
      await confirmMagicAction(tester);
      expect(s.inventory.single.magicItemDetails?.currentCharges, 6);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.characterState.resourceValues, resources);
      expect(s.characterState.concentrationTurnsRemaining, supported ? 600 : 1);
      final saved = CharacterSession.fromJson(s.toJson());
      final spell = saved.characterState.activeConcentrationSpellFor(c)!;
      expect(spell.name, 'Web');
      expect(c.spellSaveDc(spell), 13);
      await lucky.show(tester, c, saved, dice, (value) => s = value);
      expect(find.byTooltip('Concentration: Web'), findsOneWidget);
    });
  }

  testWidgets('Wand of Binding uses DC 17 and tracks named failed Hold saves', (
    tester,
  ) async {
    final item = await openWandReference(tester, 'Wand of Binding');
    final c = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 5,
      spells: [],
    );
    var s = initial(c, item);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await selectWand(tester, item);
    await helpers.tap(tester, find.text('Hold Person · 2 charges · DC 17'));
    await confirmMagicAction(tester);
    expect(find.textContaining('DC 17 Wisdom saving throw'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Guard');
    await helpers.tap(tester, find.text('Failed save'));
    expect(s.inventory.single.magicItemDetails?.currentCharges, 5);
    expect(s.characterState.concentrationAffectedTargets, {'Guard'});
    expect(s.characterState.concentrationTurnsRemaining, 10);
    expect(c.spellSaveDc(s.characterState.activeConcentrationSpellFor(c)!), 17);
    expect(s.usedCombatActions, {CombatActionCost.action});
  });

  testWidgets(
    'Wand of Fear restricts Command and does not start concentration',
    (tester) async {
      final item = await openWandReference(tester, 'Wand of Fear');
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
      );
      var s = initial(c, item);
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await selectWand(tester, item);
      await helpers.tap(tester, find.text('Command · 1 charge · DC 15'));
      expect(find.text('Flee'), findsOneWidget);
      expect(find.text('Grovel'), findsOneWidget);
      expect(find.text('Drop'), findsNothing);
      await helpers.tap(tester, find.text('Grovel'));
      await confirmMagicAction(tester);
      expect(s.inventory.single.magicItemDetails?.currentCharges, 6);
      expect(s.characterState.concentrationSpellId, isNull);
      expect(
        s.timeline.any(
          (e) =>
              e.title == 'Command · Magic item cast' &&
              e.detail!.contains('Grovel'),
        ),
        isTrue,
      );
    },
  );

  testWidgets('Wand of Paralysis enforces one charge and no concentration', (
    tester,
  ) async {
    final item = await openWandReference(tester, 'Wand of Paralysis');
    final c = seedCharacters.first.copyWith(characterClass: 'Wizard', level: 5);
    var s = initial(c, item);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await selectWand(tester, item);
    await confirmMagicAction(tester);
    expect(s.inventory.single.magicItemDetails?.currentCharges, 6);
    expect(s.characterState.concentrationSpellId, isNull);
    expect(
      s.timeline.any(
        (e) =>
            e.title == 'Wand of Paralysis · Target save' &&
            e.detail!.contains('DC 15 Constitution'),
      ),
      isTrue,
    );
  });
}
