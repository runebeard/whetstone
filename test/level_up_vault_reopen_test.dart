import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/magic_item_details.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'package:whetstone/main.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/models/spell.dart';
import 'wizard_advancement_choices_test.dart' as fixture;
import 'quick_create_level_three_test.dart' as three;
import 'ability_improvement_dialog_test.dart' as scores;

void main() {
  testWidgets('missing class slots require consent and preserve bonus slots', (
    tester,
  ) async {
    final base = three.third(BuiltInClass.sorcerer);
    final bonus = fontOfMagicSlots({fontOfMagicSlotId(1): 1}).single;
    final hero = base.copyWith(
      resources: [
        ...base.resources.where((r) => spellSlotLevel(r) == null),
        bonus,
      ],
    );
    var changed = hero;
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: hero,
          initialSession: CharacterSession.fromCharacter(hero),
          onSessionChanged: (_) {},
          onCharacterChanged: (v) => changed = v,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Profile'));
    await helpers.tap(tester, find.text('Advance Character'));
    await helpers.tap(tester, find.byTooltip('Preview level-up'));
    await helpers.tap(tester, find.text('Add class slots'));
    await helpers.tap(tester, find.text('Undo class slots'));
    expect(changed.resources.map((r) => r.id), isNot(contains(spellSlotId(1))));
    await helpers.tap(tester, find.text('Add class slots'));
    await helpers.tap(tester, find.text('Back to choices'));
    await quick.scrollTap(tester, find.text('Save Advancement'));
    expect(changed.resources.where((r) => r.id == bonus.id), hasLength(1));
    for (final slot in spellSlotsForClassLevels('Sorcerer', 3, {})) {
      expect(
        changed.resources.singleWhere((r) => r.id == slot.id).maximum,
        slot.maximum,
      );
    }
  });

  testWidgets(
    'Sorcerer 3 / Warlock 3 spends both level 4 choices and preserves separate slot pools',
    (tester) async {
      final base = three.third(BuiltInClass.sorcerer);
      final before = base.copyWith(
        level: 6,
        additionalClassLevels: {'Warlock': 3},
        subclasses: {
          ...base.subclasses,
          'Warlock': BuiltInClass.warlock.basicRulesSubclass,
        },
        abilityScores: {...base.abilityScores, Ability.dexterity: 14},
        resources: [
          ...base.resources.where((r) => spellSlotLevel(r) == null),
          ...spellSlotsForClassLevels('Sorcerer', 6, {'Warlock': 3}),
        ],
      );
      var owner = before;
      final starting = CharacterSession.fromCharacter(before);
      final spell = before.spells.firstWhere(
        (s) => before.sorcererSpellIds.contains(s.id) && s.level > 0,
      );
      var live = CharacterSession(
        characterState: starting.characterState.copyWith(
          currentHp: 4,
          hitDiceSpentBySize: const {6: 2, 8: 1},
          temporaryHp: 2,
          concentrationSpellId: spell.id,
          concentrationTurnsRemaining: 5,
          resourceValues: {
            ...starting.characterState.resourceValues,
            spellSlotId(1): 2,
            spellSlotId(2): 0,
            pactSlotId(2): 0,
          },
        ),
        inventory: starting.inventory,
        archivedInventory: starting.archivedInventory,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: owner,
            initialSession: live,
            onCharacterChanged: (v) => owner = v,
            onSessionChanged: (v) => live = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '8',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final warlock = find.byKey(const ValueKey('advancement-class-warlock'));
      await quick.scrollTap(tester, warlock);
      await tester.enterText(warlock, '4');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(
        tester,
        find.text('Choose Ability Score Improvement'),
      );
      await scores.select(tester, 'asi-first', 'Dexterity (14)');
      await scores.select(tester, 'asi-second', 'Dexterity (14)');
      await helpers.tap(tester, find.text('Apply Ability Increase'));
      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Tough'));
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      expect(find.text('Sorcerer · 3 → 4'), findsOneWidget);
      expect(find.text('Warlock · 3 → 4'), findsOneWidget);
      expect(
        find.text('Hit Dice after saving · d6 2/4 · d8 3/4'),
        findsOneWidget,
      );
      expect(find.text('Level 2 Spell Slots · 1/3'), findsOneWidget);
      expect(find.text('Level 2 Pact Magic Slots · 0/2'), findsOneWidget);
      expect(find.text('Improvements · 2 of 2 assigned'), findsOneWidget);
      expect(owner.level, 6);
      expect(live.characterState.resourceValues[spellSlotId(2)], 0);
      await helpers.tap(tester, find.text('Back to choices'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: owner, session: live).encode(),
      );
      final gained = restored.character;
      final state = restored.session.characterState;
      expect(gained.levelInClass('Sorcerer'), 4);
      expect(gained.levelAndClasses, 'Level 8 · Sorcerer 4 / Warlock 4');
      expect(state.hitDiceSpentBySize, {6: 2, 8: 1});
      expect(gained.levelInClass('Warlock'), 4);
      expect(gained.claimedImprovements, {'Sorcerer 4', 'Warlock 4'});
      expect(gained.pendingImprovements, isEmpty);
      expect(gained.hasOriginFeat('tough'), true);
      expect(gained.scoreFor(Ability.dexterity), 16);
      expect(gained.initiativeModifier, before.initiativeModifier + 1);
      expect(gained.sorcererSpellIds, before.sorcererSpellIds);
      expect(state.currentHp, 4);
      expect(state.temporaryHp, 2);
      expect(state.concentrationSpellId, spell.id);
      expect(state.concentrationTurnsRemaining, 5);
      expect(state.resourceValues[spellSlotId(1)], 2);
      expect(state.resourceValues[spellSlotId(2)], 1);
      expect(state.resourceValues[pactSlotId(2)], 0);
    },
  );

  for (final type in BuiltInClass.values) {
    testWidgets(
      'Vault level 3 to 4 · ${type.label} retains previous grants, live gear and spending',
      (tester) async {
        final third = builds.buildSuggestion(type, 3);
        const pool = CharacterResource(
          id: 'reopen-balance',
          name: 'Table uses',
          maximum: 4,
          initialValue: 4,
          rechargePeriod: RechargePeriod.longRest,
        );
        final hero = third.copyWith(resources: [...third.resources, pool]);
        const gear = InventoryItem(
          id: 'equipment-1',
          name: 'Gloves',
          quantity: 1,
          weightPerItem: 0.5,
          category: ItemCategory.equipment,
          equipped: true,
          magicItemDetails: MagicItemDetails(
            rarity: 'rare',
            requiresAttunement: true,
            attuned: true,
            maximumCharges: 5,
            currentCharges: 2,
          ),
        );
        var changed = hero;
        final state = CharacterState.fromCharacter(hero);
        final pinned = hero.spells.isNotEmpty
            ? hero.spells.first.actionKey
            : hero.weapons.first.actionKey;
        var live = CharacterSession(
          characterState: state.copyWith(
            currentHp: 5,
            temporaryHp: 2,
            pinnedActionKeys: {pinned},
            resourceValues: {...state.resourceValues, pool.id: 1},
          ),
          inventory: [gear],
          archivedInventory: const [
            InventoryItem(
              id: 'unused',
              name: 'Archive',
              quantity: 1,
              weightPerItem: 1,
              category: ItemCategory.general,
            ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: hero,
              initialSession: live,
              onCharacterChanged: (v) => changed = v,
              onSessionChanged: (v) => live = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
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
        await quick.scrollTap(tester, find.text('Save Advancement'));
        final restored = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: changed, session: live).encode(),
        );
        final saved = restored.character;
        final active = restored.session.characterState;
        expect(saved.level, 4);
        expect(saved.characterClass, type.label);
        expect(saved.subclasses, hero.subclasses);
        expect(saved.origin?.toJson(), hero.origin?.toJson());
        expect(saved.abilityScores, hero.abilityScores);
        expect(saved.skillProficiencies, hero.skillProficiencies);
        expect(saved.pendingImprovements, {'${type.label} 4'});
        expect(saved.currentHp, 5);
        expect(saved.maxHp, greaterThan(hero.maxHp));
        expect(active.currentHp, 5);
        expect(active.temporaryHp, 2);
        expect(active.resourceValues[pool.id], 1);
        expect(active.pinnedActionKeys, contains(pinned));
        expect(restored.session.inventory.single.toJson(), gear.toJson());
        expect(saved.initialInventory.single.toJson(), gear.toJson());
        expect(restored.session.archivedInventory.single.id, 'unused');
        expect(
          saved.spells.map((s) => s.id),
          containsAll(hero.spells.map((s) => s.id)),
        );
        expect(
          saved.weapons.map((w) => w.id),
          containsAll(hero.weapons.map((w) => w.id)),
        );
        for (final spell in hero.spells.where((s) => !s.isClassGrant)) {
          final next = saved.spells.singleWhere((s) => s.id == spell.id);
          expect(next.prepared, spell.prepared, reason: spell.name);
          expect(next.castingAbility, spell.castingAbility, reason: spell.name);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Vault restart twice keeps the wounded Wizard, reviewed spell and pending improvement',
    (tester) async {
      final sessions = InMemoryCharacterSessionRepository();
      final definitions = InMemoryCharacterDefinitionRepository();
      final initial = fixture.startingWizard();
      const legacy = Spell(
        id: 'import-book-161',
        name: 'Silver Script',
        level: 1,
        prepared: false,
        summary: 'Personal notebook',
        castingAbility: Ability.intelligence,
      );
      final caster = initial.copyWith(spells: [...initial.spells, legacy]);
      final retained = caster.spells.firstWhere(
        (spell) => spell.level == 1 && spell.prepared,
      );
      const gear = InventoryItem(
        id: 'vault-focus',
        name: 'Travel focus',
        quantity: 1,
        weightPerItem: 1,
        category: ItemCategory.equipment,
        equipped: true,
        magicItemDetails: MagicItemDetails(
          rarity: 'rare',
          maximumCharges: 6,
          currentCharges: 2,
          requiresAttunement: true,
          attuned: true,
        ),
      );
      final live = CharacterSession(
        characterState: CharacterState.fromCharacter(caster).copyWith(
          currentHp: 6,
          temporaryHp: 3,
          concentrationSpellId: retained.id,
          concentrationTurnsRemaining: 8,
          pinnedActionKeys: {retained.actionKey},
          resourceValues: {spellSlotId(1): 1, spellSlotId(2): 0},
        ),
        inventory: const [gear],
        archivedInventory: const [],
      );
      await definitions.saveCatalog(
        CharacterDefinitionCatalog(characters: {caster.id: caster}),
      );
      await sessions.saveSessions({caster.id: live});
      Future<void> enter() async {
        await tester.pumpWidget(
          MaterialApp(key: UniqueKey(), home: const SizedBox.shrink()),
        );
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          WhetstoneApp(
            key: UniqueKey(),
            repository: sessions,
            definitionRepository: definitions,
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text(caster.name));
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
      }

      Future<void> levelTo(int target) async {
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          target.toString(),
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
      }

      Future<void> save() async {
        await quick.scrollTap(tester, find.text('Save Advancement'));
        await tester.pumpAndSettle();
      }

      await enter();
      await levelTo(4);
      await quick.scrollTap(
        tester,
        find.text('Review imported spellbook entries'),
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('wizard-book-import-book-161')),
      );
      await quick.scrollTap(tester, find.text('Wizard preparations · 0/1'));
      await helpers.tap(
        tester,
        find.widgetWithText(CheckboxListTile, 'Silver Script').last,
      );
      await save();
      final fourth = (await definitions.loadCatalog()).characters[caster.id]!;
      expect(fourth.pendingImprovements, {'Wizard 4'});
      expect(fourth.wizardBookIds, contains(legacy.id));
      await enter();
      await levelTo(5);
      await quick.scrollTap(tester, find.text('Choose a feat instead'));
      await helpers.tap(tester, find.text('Tough'));
      await quick.scrollTap(tester, find.text('Choose Wizard spell'));
      final selected = find.byType(SimpleDialogOption).first;
      final choice = tester
          .widget<Text>(
            find.descendant(of: selected, matching: find.byType(Text)).first,
          )
          .data!
          .split(' · Level')
          .first;
      await helpers.tap(tester, selected);
      await save();
      final fifth = (await definitions.loadCatalog()).characters[caster.id]!;
      final stored = (await sessions.loadSessions())[caster.id]!;
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: fifth, session: stored).encode(),
      );
      final hero = restored.character;
      expect(hero.level, 5);
      expect(hero.origin!.toJson(), initial.origin!.toJson());
      expect(hero.abilityScores, initial.abilityScores);
      expect(hero.hasOriginFeat('tough'), true);
      expect(hero.pendingImprovements, isEmpty);
      expect(hero.claimedImprovements, {'Wizard 4'});
      expect(hero.spells.singleWhere((s) => s.id == legacy.id).prepared, true);
      expect(hero.spells.singleWhere((s) => s.name == choice).prepared, true);
      expect(
        hero.spells.map((s) => s.id),
        containsAll(caster.spells.map((s) => s.id)),
      );
      final state = restored.session.characterState;
      expect(state.currentHp, 6);
      expect(state.temporaryHp, 3);
      expect(state.pinnedActionKeys, contains(retained.actionKey));
      expect(state.concentrationSpellId, retained.id);
      expect(state.concentrationTurnsRemaining, 8);
      expect(state.resourceValues[spellSlotId(1)], 1);
      expect(state.resourceValues[spellSlotId(2)], 1);
      expect(state.resourceValues[spellSlotId(3)], 2);
      expect(restored.session.inventory.single.toJson(), gear.toJson());
      expect(hero.initialInventory.single.toJson(), gear.toJson());
      await enter();
      expect(find.byKey(const ValueKey('advancement-level')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
