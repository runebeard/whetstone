import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/bard_spells.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/inventory_scroll_spells.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('class-granted spell lists and chosen Bard Magical Secrets qualify', () {
    final command = beta5ReferenceSpell(
      'Command',
      id: '${Spell.fiendGrantPrefix}command',
    );
    final warlock = seedCharacters.first.copyWith(
      characterClass: 'Warlock',
      level: 3,
      subclasses: {'Warlock': 'Fiend Patron'},
      spells: [command],
    );
    expect(scrollCastingClasses(warlock, command), [
      (type: BuiltInClass.warlock, requiresCheck: false),
    ]);
    final secret = bardAdvancementSpell('Fireball');
    final discovery = magicalDiscoverySpell('Counterspell');
    final bard = seedCharacters.first.copyWith(
      characterClass: 'Bard',
      level: 10,
      spells: [secret, discovery],
    );
    for (final spell in [secret, discovery]) {
      expect(scrollCastingClasses(bard, spell), [
        (type: BuiltInClass.bard, requiresCheck: false),
      ]);
      expect(
        scrollReferenceNamesForTier(bard, spell.level),
        contains(spell.name),
      );
    }
    final origin = beta5ReferenceSpell(
      'Cure Wounds',
      id: '${Spell.originGrantPrefix}cure-wounds',
    );
    final fighter = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 1,
      spells: [origin],
    );
    expect(canReadScroll(fighter, origin), isFalse);
    final thief = fighter.copyWith(
      characterClass: 'Rogue',
      level: 13,
      subclasses: {'Rogue': 'Thief'},
    );
    expect(scrollCastingClasses(thief, origin), [
      (type: BuiltInClass.rogue, requiresCheck: false),
    ]);
  });

  testWidgets(
    'generic catalog Spell Scroll chooses a real spell instead of consuming generically',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final scroll = catalog.singleWhere((item) => item.name == 'Spell Scroll');
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 1,
        spells: [],
        resources: fullCasterSlots(1),
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [scroll],
        archivedInventory: [],
      );
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(tester, find.byTooltip('Magic items'));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Spell Scroll'),
      );
      expect(find.text('Choose the scroll spell'), findsOneWidget);
      final search = find.byKey(const ValueKey('reference-spell-search'));
      await tester.enterText(search, 'Cure Wounds');
      await tester.pumpAndSettle();
      expect(find.text('0 spells'), findsOneWidget);
      await tester.enterText(search, 'Detect Magic');
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.widgetWithText(ListTile, 'Detect Magic'));
      await helpers.tap(tester, find.text('Use this scroll spell'));
      await helpers.tap(tester, find.text('Cast from Scroll'));
      expect(s.inventory.single.quantity, 0);
      expect(s.characterState.resourceValues[spellSlotId(1)], 2);
      expect(
        s.characterState.activeConcentrationSpellFor(c)?.name,
        'Detect Magic',
      );
    },
  );

  testWidgets(
    'named off-list scroll cannot be used even if a spell is in an origin grant',
    (tester) async {
      final origin = beta5ReferenceSpell(
        'Cure Wounds',
        id: '${Spell.originGrantPrefix}cure-wounds',
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 1,
        spells: [origin],
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: const [
          InventoryItem(
            name: 'Spell Scroll: Cure Wounds',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.text('Spell Scroll: Cure Wounds'));
      expect(find.textContaining('scroll is unintelligible'), findsOneWidget);
      expect(s.inventory.single.quantity, 1);
      expect(dice.index, 0);
    },
  );

  testWidgets(
    'scroll check uses current effective spellcasting ability and preserves slots',
    (tester) async {
      final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
      final headband = catalog.singleWhere(
        (item) => item.name == 'Headband of Intellect',
      );
      final c = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 1,
        spells: [],
        resources: fullCasterSlots(1),
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.intelligence: 10,
        },
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [
          headband.copyWith(
            equipped: true,
            magicItemDetails: headband.magicItemDetails!.copyWith(
              attuned: true,
              applyPassiveBonuses: true,
            ),
          ),
          const InventoryItem(
            name: 'Spell Scroll: Dispel Magic',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
        isInCombat: false,
      );
      final dice = SequenceDiceRoller([9]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.text('Spell Scroll: Dispel Magic'));
      await helpers.tap(tester, find.text('Roll Ability Check'));
      expect(
        s.timeline.any(
          (event) => event.title == 'Dispel Magic Scroll Check: 13',
        ),
        isTrue,
      );
      await tester.enterText(find.byType(TextField), '3');
      await helpers.tap(tester, find.text('Confirm spell levels'));
      expect(s.inventory.last.quantity, 0);
      expect(s.characterState.resourceValues[spellSlotId(1)], 2);
      expect(s.usedCombatActions, isEmpty);
    },
  );
}
