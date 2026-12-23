import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Cloak of Arachnida grants a Web cast once per dawn', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
    final source = catalog.singleWhere(
      (item) => item.name == 'Cloak of Arachnida',
    );
    final item = source.copyWith(
      equipped: true,
      magicItemDetails: source.magicItemDetails!.copyWith(
        attuned: true,
        applyPassiveBonuses: true,
      ),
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
    await helpers.tap(tester, find.text('Use property'));
    await helpers.tap(tester, find.text('Web · Once per dawn · DC 13'));
    await helpers.tap(tester, find.text('Supported webs'));
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Action'),
    );
    expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isTrue);
    expect(s.characterState.activeConcentrationSpellFor(c)?.name, 'Web');
    expect(s.characterState.concentrationTurnsRemaining, 600);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text(item.name));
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
    expect(s.inventory.single.magicItemDetails!.dailyPropertyUsed, isFalse);
  });
  testWidgets(
    'worn skill items grant scoped advantages and modifiers while climbing speed matches walking',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final items =
          [
                for (final name in [
                  'Boots of Elvenkind',
                  'Cloak of Elvenkind',
                  'Gloves of Thievery',
                  'Eyes of the Eagle',
                  'Slippers of Spider Climbing',
                ])
                  catalog.singleWhere((item) => item.name == name),
              ]
              .map(
                (item) => item.copyWith(
                  equipped: true,
                  magicItemDetails: item.magicItemDetails!.copyWith(
                    attuned: true,
                    applyPassiveBonuses: true,
                  ),
                ),
              )
              .toList();
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        walkingSpeedOverride: 30,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: items,
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 17, 10, 3, 19]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      final effective = tester
          .widget<CombatModeView>(find.byType(CombatModeView))
          .character;
      final sleight = c.skills.firstWhere(
        (skill) => skill.id == 'sleight_of_hand',
      );
      final stealth = c.skills.firstWhere((skill) => skill.id == 'stealth');
      final perception = c.skills.firstWhere(
        (skill) => skill.id == 'perception',
      );
      expect(effective.modifierFor(sleight), c.modifierFor(sleight) + 5);
      expect(
        find.text('Climbing remaining: 30 ft. (30 ft. Speed)'),
        findsOneWidget,
      );
      await lucky.show(
        tester,
        c,
        CharacterSession(
          characterState: s.characterState,
          inventory: s.inventory,
          archivedInventory: [],
          isInCombat: false,
        ),
        dice,
        (value) => s = value,
      );
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Stealth'));
      expect(s.timeline.first.title, 'Stealth: ${17 + c.modifierFor(stealth)}');
      expect(dice.index, 2);
      await helpers.tap(
        tester,
        find.widgetWithText(SkillTile, 'Sleight of Hand'),
      );
      expect(
        s.timeline.first.title,
        'Sleight of Hand: ${15 + c.modifierFor(sleight)}',
      );
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Perception'));
      await helpers.tap(tester, find.text('Sight-based check · Advantage'));
      expect(
        s.timeline.first.title,
        'Perception: ${19 + c.modifierFor(perception)}',
      );
      expect(dice.index, 5);
    },
  );
}
