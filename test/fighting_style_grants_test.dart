import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'package:whetstone/widgets/combat_summary.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Character fighter() => seedCharacters.first.copyWith(
  characterClass: 'Fighter',
  level: 10,
  subclasses: {'Fighter': 'Champion'},
);

void main() {
  testWidgets(
    'Fighter 4 uses the improvement for a second style while keeping Defense',
    (tester) async {
      final hero = fighter().copyWith(level: 3, defenseStyleClass: 'Fighter');
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '4',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );

      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      expect(find.text('Fighting Style · Defense'), findsNothing);
      await helpers.tap(tester, find.text('Fighting Style · Archery'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final restored = Character.fromJson(saved!.toJson());
      expect(restored.hasArchery, true);
      expect(restored.hasDefenseStyle, true);
      expect(restored.archerySource, Character.styleFeatSource('Archery'));
      expect(restored.defenseStyleClass, 'Fighter');
      expect(restored.unspentStyleGrants, isEmpty);
      expect(restored.abilityScores, hero.abilityScores);
      expect(restored.pendingImprovements, isEmpty);
      expect(restored.claimedImprovements, {'Fighter 4'});
      expect(restored.copyWith(characterClass: 'Wizard').hasArchery, false);
    },
  );

  for (final (source, style, other) in [
    ('Paladin', 'Blessed Warrior', 'Sacred Flame'),
    ('Ranger', 'Druidic Warrior', 'Druidcraft'),
  ]) {
    testWidgets(
      'Level 2 $source can earn $style with two pinned class cantrips',
      (tester) async {
        final hero = seedCharacters.first.copyWith(
          characterClass: source,
          level: 1,
          spells: [],
          subclasses: {},
          resources: [],
        );
        Character? saved;
        await routes.open(
          tester,
          CharacterAdvancement(character: hero),
          (v) => saved = v,
        );
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          '2',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );

        final prefix = style.toLowerCase().replaceAll(' ', '-');
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('advancement-warrior-$source')),
        );
        for (final value in ['Guidance', other, 'style']) {
          await helpers.tap(tester, find.byKey(ValueKey('$prefix-$value')));
        }
        await helpers.tap(tester, find.text('Save $style cantrips'));
        await quick.scrollTap(tester, find.text('Save Advancement'));
        final restored = Character.fromJson(saved!.toJson());
        expect(restored.unspentStyleGrants, isNot(contains(source)));
        expect(restored.level, 2);
        final learned = restored.spells.where((s) => s.id.contains('$prefix:'));
        expect(
          learned.map((s) => s.name),
          unorderedEquals(['Guidance', other]),
        );
        expect(
          restored.initiallyPinnedActionKeys,
          containsAll(learned.map((s) => s.actionKey)),
        );
        expect(restored.currentHp, hero.currentHp);
      },
    );
  }

  testWidgets(
    'Champion 10 picks a second distinct style and retains the Fighter grant after reload',
    (tester) async {
      final hero = fighter().copyWith(level: 9, defenseStyleClass: 'Fighter');
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '10',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      final style = find.byKey(const ValueKey('advancement-style-Champion'));
      await quick.scrollTap(tester, style);
      expect(find.text('Defense'), findsNothing);
      await helpers.tap(tester, find.text('Archery').last);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final restored = Character.fromJson(saved!.toJson());
      expect(restored.archerySource, 'Champion');
      expect(restored.defenseStyleClass, 'Fighter');
      expect(restored.hasDefenseStyle, true);
      expect(restored.hasArchery, true);
      expect(restored.unspentStyleGrants, isEmpty);
      expect(restored.weapons.map((w) => w.id), hero.weapons.map((w) => w.id));
      expect(restored.currentHp, hero.currentHp);
    },
  );

  test('Defense requires worn body armor and a legal grant', () {
    const shield = InventoryItem(
      name: 'Shield',
      quantity: 1,
      weightPerItem: 6,
      category: ItemCategory.equipment,
      equipped: true,
    );
    const mail = InventoryItem(
      name: 'Chain Mail',
      quantity: 1,
      weightPerItem: 55,
      category: ItemCategory.equipment,
      equipped: true,
    );
    final c = fighter().copyWith(
      defenseStyleClass: 'Fighter',
      greatWeaponStyleClass: 'Champion',
    );
    expect(c.defenseBonusFor([shield]), 0);
    expect(c.defenseBonusFor([mail.copyWith(equipped: false)]), 0);
    expect(c.defenseBonusFor([mail, shield]), 1);
    expect(c.defenseBonusFor([mail, mail]), 1);
    expect(c.copyWith(characterClass: 'Wizard').defenseBonusFor([mail]), 0);
    expect(c.hasGreatWeaponStyle, isTrue);
    expect(c.copyWith(level: 9).hasGreatWeaponStyle, isFalse);
    expect(c.copyWith(level: 9).hasDefenseStyle, isTrue);
    expect(c.archeryOptions, isEmpty);
    expect(c.twoWeaponFightingOptions, isEmpty);
  });

  testWidgets(
    'choose two Champion styles and derive AC without changing the base',
    (tester) async {
      var c = fighter();
      var session = CharacterSession(
        characterState: CharacterSession.fromCharacter(c).characterState,
        inventory: const [
          InventoryItem(
            name: 'Leather Armor',
            quantity: 1,
            weightPerItem: 10,
            category: ItemCategory.equipment,
            equipped: true,
          ),
        ],
        archivedInventory: [],
        isInCombat: false,
      );
      final base = session.characterState.armourClass;
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (value) => c = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Choose Defense'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.defenseStyleClass, isNull);
      await helpers.tap(tester, find.text('Choose Defense'));
      await helpers.tap(tester, find.text('Choose Defense · Fighter'));
      await helpers.tap(tester, find.text('Choose Great Weapon Fighting'));
      await helpers.tap(
        tester,
        find.text('Choose Great Weapon Fighting · Champion'),
      );
      expect(c.unspentStyleGrants, isEmpty);
      expect(find.text('Choose Two-Weapon Fighting'), findsNothing);
      await helpers.tap(tester, find.text('Explore'));
      expect(
        tester
            .widget<CombatSummary>(find.byType(CombatSummary))
            .armourClassBonus,
        1,
      );
      expect(session.characterState.armourClass, base);
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: session).encode(),
      );
      expect(restored.character.hasGreatWeaponStyle, isTrue);
      expect(restored.character.defenseBonusFor(restored.session.inventory), 1);
      expect(restored.session.characterState.armourClass, base);
    },
  );

  for (final (name, category, versatile, expected) in [
    ('Greatsword', WeaponCategory.martialMelee, null, 9),
    ('Greatsword', WeaponCategory.martialRanged, null, 6),
    ('Blade', WeaponCategory.simpleMelee, true, 9),
    ('Blade', WeaponCategory.simpleMelee, false, 6),
    ('Dagger', WeaponCategory.simpleMelee, null, 6),
  ]) {
    testWidgets('Great Weapon Fighting $name $category grip $versatile', (
      tester,
    ) async {
      final weapon = Weapon(
        id: 'weapon-demo',
        name: name,
        category: category,
        attackModifier: 5,
        damage: '2d6+3',
        damageFormula: '2d6+3',
        damageType: 'Slashing',
        versatileDamageFormula: versatile == null ? null : '2d8+3',
      );
      final c = fighter().copyWith(
        weapons: [weapon],
        greatWeaponStyleClass: 'Fighter',
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var session = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([1, 2]);
      await lucky.show(tester, c, session, dice, (v) => session = v);
      await helpers.tap(
        tester,
        find.byKey(ValueKey('damage-attacks-${weapon.actionKey}')),
      );
      if (versatile != null) {
        await helpers.tap(
          tester,
          find.textContaining(versatile ? 'Two-handed ·' : 'One-handed ·'),
        );
      }
      expect(dice.index, 2);
      expect(session.timeline.first.title, '$name Damage: $expected');
      expect(
        session.timeline.first.detail?.contains('Great Weapon Fighting') ??
            false,
        expected == 9,
      );
      expect(session.usedCombatActions, isEmpty);
    });
  }
}
