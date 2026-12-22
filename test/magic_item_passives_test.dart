import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/magic_item_details.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/widgets/ac_box.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Sentinel Shield gives initiative and Perception advantage after confirmation',
    (tester) async {
      const shield = InventoryItem(
        name: 'Sentinel Shield',
        quantity: 1,
        weightPerItem: 6,
        category: ItemCategory.equipment,
        magicItemDetails: MagicItemDetails(rarity: 'uncommon'),
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [shield],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 17, 3, 16]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text('Sentinel Shield'));
      await helpers.tap(tester, find.text('Enable passive bonuses'));
      await helpers.tap(tester, find.text('Confirm bonuses'));
      await helpers.tap(tester, find.text('⚡ Init'));
      await helpers.tap(tester, find.text('Record Initiative'));
      expect(s.combatInitiative, 17 + s.characterState.initiativeModifier);
      expect(dice.index, 2);
      s = CharacterSession(
        characterState: s.characterState,
        inventory: s.inventory,
        archivedInventory: [],
        isInCombat: false,
      );
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.widgetWithText(SkillTile, 'Perception'));
      expect(dice.index, 4);
    },
  );

  const staff = InventoryItem(
    name: 'Staff of Power',
    quantity: 1,
    weightPerItem: 4,
    category: ItemCategory.equipment,
    magicItemDetails: MagicItemDetails(
      rarity: 'veryRare',
      requiresAttunement: true,
      attuned: true,
      armourClassBonus: 2,
      savingThrowBonus: 2,
      spellAttackBonus: 2,
      spellSaveDcBonus: 1,
    ),
  );
  testWidgets('a linked magic weapon bonus only changes the selected weapon', (
    tester,
  ) async {
    const weapon = Weapon(
      id: 'test-sword',
      name: 'Sword',
      attackModifier: 4,
      damage: '1d6 + 2',
      damageFormula: '1d6 + 2',
      damageType: 'slashing',
      usesStrength: true,
    );
    const other = Weapon(
      id: 'test-club',
      name: 'Club',
      attackModifier: 4,
      damage: '1d4 + 2',
      damageFormula: '1d4 + 2',
      damageType: 'bludgeoning',
      usesStrength: true,
    );
    const item = InventoryItem(
      name: 'Weapon +2',
      quantity: 1,
      weightPerItem: 0,
      category: ItemCategory.equipment,
      magicItemDetails: MagicItemDetails(
        rarity: 'rare',
        attackBonus: 2,
        damageBonus: 2,
      ),
    );
    final c = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 5,
      weapons: [weapon, other],
      initiallyPinnedActionKeys: {weapon.actionKey, other.actionKey},
    );
    var s = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [item],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([10, 3]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text('Weapon +2'));
    await helpers.tap(tester, find.text('Link weapon'));
    await helpers.tap(tester, find.text('Sword').last);
    expect(s.inventory.single.linkedWeaponId, weapon.id);
    final view = tester.widget<CombatModeView>(find.byType(CombatModeView));
    expect(view.character.weapons.first.attackModifier, 6);
    expect(view.character.weapons.last.attackModifier, 4);
    expect(c.weapons.first.attackModifier, 4);
    await lucky.show(
      tester,
      c,
      CharacterSession.fromJson(s.toJson()),
      dice,
      (value) => s = value,
    );
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('attack-attacks-weapon:test-sword')),
    );
    expect(s.timeline.first.title, 'Sword Attack: 16');
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('damage-attacks-weapon:test-sword')),
    );
    expect(s.timeline.first.title, 'Sword Damage: 7');
    await helpers.tap(tester, find.byTooltip('Magic items'));
    await helpers.tap(tester, find.text('Weapon +2'));
    await helpers.tap(tester, find.text('Unlink weapon'));
    expect(s.inventory.single.linkedWeaponId, isNull);
    expect(
      tester
          .widget<CombatModeView>(find.byType(CombatModeView))
          .character
          .weapons
          .first
          .attackModifier,
      4,
    );
  });

  testWidgets(
    'confirmed magic item bonuses affect live AC, saves, spell attacks and DC',
    (tester) async {
      const bolt = Spell(
        name: 'Fire Bolt',
        id: 'test-bolt',
        castingAbility: Ability.intelligence,
        level: 0,
        prepared: true,
        deriveAttackModifier: true,
        castingTime: 'Action',
        damageFormula: '1d10',
        damageType: 'fire',
        summary: 'Fire Bolt',
      );
      final save = beta5ReferenceSpell(
        'Fireball',
        id: 'test-save',
        castingAbility: Ability.intelligence,
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        spells: [bolt, save],
        initiallyPinnedActionKeys: {bolt.actionKey},
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [staff],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([12]);
      CharacterSession roundTrip() => CharacterSession.fromJson(s.toJson());
      await lucky.show(tester, c, s, dice, (value) => s = value);
      final baseAc = s.characterState.armourClass;
      expect(tester.widget<AcBox>(find.byType(AcBox)).armourClass, baseAc);
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text('Staff of Power'));
      await helpers.tap(tester, find.text('Enable passive bonuses'));
      await helpers.tap(tester, find.text('Confirm bonuses'));
      expect(s.inventory.single.equipped, isTrue);
      expect(s.inventory.single.magicItemDetails?.applyPassiveBonuses, isTrue);
      expect(s.characterState.armourClass, baseAc);
      expect(tester.widget<AcBox>(find.byType(AcBox)).armourClass, baseAc + 2);
      final view = tester.widget<CombatModeView>(find.byType(CombatModeView));
      expect(
        view.character.savingThrowFor(Ability.constitution).modifier,
        c.savingThrowFor(Ability.constitution).modifier + 2,
      );
      expect(view.character.spellSaveDc(save), c.spellSaveDc(save)! + 1);
      expect(
        view.character.attackModifierFor(bolt),
        c.attackModifierFor(bolt)! + 2,
      );
      await lucky.show(tester, c, roundTrip(), dice, (value) => s = value);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-spell:test-bolt')),
      );
      expect(
        s.timeline.any(
          (event) =>
              event.title ==
              'Fire Bolt Attack: ${12 + c.attackModifierFor(bolt)! + 2}',
        ),
        isTrue,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(tester, find.text('Staff of Power'));
      await helpers.tap(tester, find.text('Disable passive bonuses'));
      expect(tester.widget<AcBox>(find.byType(AcBox)).armourClass, baseAc);
      expect(s.inventory.single.magicItemDetails?.applyPassiveBonuses, isFalse);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'an unconfirmed, unattuned or unequipped magic item grants no bonus',
    (tester) async {
      final c = seedCharacters.first;
      final details = staff.magicItemDetails!;
      for (final item in [
        staff.copyWith(equipped: true),
        staff.copyWith(
          equipped: false,
          magicItemDetails: details.copyWith(applyPassiveBonuses: true),
        ),
        staff.copyWith(
          equipped: true,
          magicItemDetails: details.copyWith(
            attuned: false,
            applyPassiveBonuses: true,
          ),
        ),
      ]) {
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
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
        expect(
          tester.widget<AcBox>(find.byType(AcBox)).armourClass,
          s.characterState.armourClass,
        );
      }
    },
  );
}
