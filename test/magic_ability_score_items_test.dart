import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const weapon = Weapon(
    id: 'strength-sword',
    name: 'Test sword',
    attackModifier: 2,
    damage: '1d6',
    damageFormula: '1d6',
    damageType: 'slashing',
    usesStrength: true,
  );
  for (final (name, strength, intelligence, giant) in [
    ('Gauntlets of Ogre Power', 19, 10, false),
    ('Headband of Intellect', 10, 19, false),
    ('Belt of Giant Strength', 25, 10, true),
  ]) {
    testWidgets(
      '$name derives scores without modifying the underlying character',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final source = catalog.singleWhere((item) => item.name == name);
        final item = source.copyWith(
          magicItemDetails: source.magicItemDetails!.copyWith(attuned: true),
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Fighter',
          level: 1,
          weapons: [weapon],
          abilityScores: {
            ...seedCharacters.first.abilityScores,
            Ability.strength: 10,
            Ability.intelligence: 10,
          },
          initiallyPinnedActionKeys: {weapon.actionKey},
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
        if (giant) await helpers.tap(tester, find.text('Fire · Strength 25'));
        await helpers.tap(tester, find.text('Confirm bonuses'));
        await lucky.show(
          tester,
          c,
          CharacterSession.fromJson(s.toJson()),
          dice,
          (value) => s = value,
        );
        final effective = tester
            .widget<CombatModeView>(find.byType(CombatModeView))
            .character;
        expect(effective.scoreFor(Ability.strength), strength);
        expect(effective.scoreFor(Ability.intelligence), intelligence);
        expect(
          effective.weapons.single.attackModifier,
          2 + (strength - 10) ~/ 2,
        );
        expect(c.scoreFor(Ability.strength), 10);
        expect(c.scoreFor(Ability.intelligence), 10);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(item.name));
        await helpers.tap(tester, find.text('Disable passive bonuses'));
        expect(
          tester
              .widget<CombatModeView>(find.byType(CombatModeView))
              .character
              .scoreFor(Ability.strength),
          10,
        );
      },
    );
  }
  testWidgets(
    'Giant Strength potion raises Strength to the selected minimum for one hour',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final potion = catalog.singleWhere(
        (item) => item.name == potionGiantStrengthCondition,
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        weapons: [weapon],
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.strength: 10,
        },
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [potion],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([3]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text(potion.name));
      await helpers.tap(tester, find.text('Storm · Strength 29'));
      await helpers.tap(tester, find.text('Drink potion'));
      expect(s.characterState.giantStrengthPotionScore, 29);
      expect(
        s.characterState.conditionTurns[potionGiantStrengthCondition],
        600,
      );
      await lucky.show(
        tester,
        c,
        CharacterSession.fromJson(s.toJson()),
        dice,
        (value) => s = value,
      );
      final effective = tester
          .widget<CombatModeView>(find.byType(CombatModeView))
          .character;
      expect(effective.scoreFor(Ability.strength), 29);
      expect(effective.weapons.single.attackModifier, 11);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('damage-attacks-weapon:strength-sword')),
      );
      expect(
        s.timeline.any((event) => event.title == 'Test sword Damage: 12'),
        isTrue,
      );
      await helpers.tap(tester, find.byTooltip('Timed potions'));
      await tester.enterText(find.byType(TextField), '60');
      await helpers.tap(tester, find.text('Save'));
      expect(s.characterState.giantStrengthPotionScore, isNull);
      expect(
        tester
            .widget<CombatModeView>(find.byType(CombatModeView))
            .character
            .scoreFor(Ability.strength),
        10,
      );
    },
  );
}
