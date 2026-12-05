import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/content/warlock_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;

Character buildWarlock(int level) {
  const selected = BuiltInClass.warlock;
  final origin = quickOrigin(selected);
  return buildQuickCharacter(
    selected: selected,
    origin: origin,
    scores: quickScores(selected),
    skills: quickClassSkills(selected, origin),
    cantrips: quickDefaultSpells(
      selected,
      origin,
      0,
      quickCantripCount(selected, startingLevel: level),
    ),
    spells: quickDefaultSpells(
      selected,
      origin,
      1,
      quickSpellCount(selected, startingLevel: level),
      startingLevel: level,
    ),
    startingLevel: level,
    subclass: level >= 3 ? selected.basicRulesSubclass : null,
    abilityIncreases: [
      if (level >= 4) ...[Ability.charisma, Ability.charisma],
      if (level >= 8) ...[Ability.constitution, Ability.constitution],
      if (level >= 12) ...[Ability.wisdom, Ability.wisdom],
      if (level >= 16) ...[Ability.dexterity, Ability.dexterity],
    ],
    name: 'Fiend $level',
    id: 'fiend-$level',
  );
}

void main() {
  testWidgets(
    'advancing a Warlock can replace one Arcanum without refilling it',
    (tester) async {
      final learned = mysticArcanumSpell('Circle of Death');
      final starting = buildWarlock(11);
      var character = starting.copyWith(
        spells: [...starting.spells, learned],
        initiallyPinnedActionKeys: {learned.actionKey},
      );
      final initial = CharacterSession.fromCharacter(character);
      final resource = mysticArcanumResourceId(6);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          resourceValues: {
            ...initial.characterState.resourceValues,
            resource: 0,
          },
        ),
        inventory: initial.inventory,
        archivedInventory: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await quick.scrollTap(tester, find.text('Advance Character'));
      final button = find.text('Replace one Mystic Arcanum');
      expect(button, findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '12',
      );
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, button);
      await helpers.tap(tester, find.text('Circle of Death · Level 6'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(find.text('Circle of Death → Eyebite'), findsNothing);
      await quick.scrollTap(tester, button);
      await helpers.tap(tester, find.text('Circle of Death · Level 6'));
      await helpers.tap(tester, find.text('Eyebite'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(character.level, 12);
      final replacement = character.spells.singleWhere(
        (spell) => spell.isMysticArcanum,
      );
      expect(replacement.name, 'Eyebite');
      expect(replacement.level, 6);
      expect(session.characterState.resourceValues[resource], 0);
      expect(session.characterState.pinnedActionKeys, {replacement.actionKey});
      expect(character.currentHp, starting.currentHp);
    },
  );

  test(
    'Warlock Quick Create uses the Pact Magic table through level eighteen',
    () {
      const counts = [
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        10,
        11,
        11,
        12,
        12,
        13,
        13,
        14,
        14,
      ];
      for (var level = 1; level <= 18; level++) {
        final character = Character.fromJson(buildWarlock(level).toJson());
        final maximumTier = ((level + 1) ~/ 2).clamp(1, 5);
        final pool = character.resources.singleWhere(
          (r) => r.id == spellSlotId(maximumTier),
        );
        expect(
          pool.maximum,
          level >= 17 ? 4 : (level >= 11 ? 3 : (level >= 2 ? 2 : 1)),
        );
        final chosen = character.spells.where(
          (s) => s.id.startsWith('whetstone:quick:'),
        );
        expect(
          chosen.where((s) => !s.isCantrip && s.prepared).length,
          counts[level - 1],
        );
        expect(
          chosen.where((s) => s.isCantrip).length,
          level >= 10 ? 4 : (level >= 4 ? 3 : 2),
        );
        expect(
          character.spells.where((s) => s.isPatronContact).length,
          level >= 9 ? 1 : 0,
        );
        expect(
          character.resources
              .where((r) => r.id.startsWith('whetstone:class:mystic-arcanum:'))
              .length,
          level < 11 ? 0 : ((level - 9) ~/ 2),
        );
      }
    },
  );

  testWidgets(
    'Arcanum and Contact Patron spend their own uses and recover separately',
    (tester) async {
      var character = buildWarlock(11);
      var session = CharacterSession.fromCharacter(character);
      Future<void> open({required bool combat}) async {
        await tester.pumpWidget(const SizedBox());
        session = CharacterSession(
          characterState: session.characterState.copyWith(
            pinnedActionKeys: character.initiallyPinnedActionKeys,
          ),
          inventory: session.inventory,
          archivedInventory: session.archivedInventory,
          isInCombat: combat,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              onCharacterChanged: (value) => character = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open(combat: false);
      await helpers.tap(tester, find.text('Profile'));
      await quick.scrollTap(tester, find.text('Mystic Arcanum · Choose spell'));
      await helpers.tap(tester, find.text('Circle of Death'));
      final arcanum = character.spells.singleWhere((s) => s.isMysticArcanum);
      final contact = character.spells.singleWhere((s) => s.isPatronContact);
      expect(arcanum.name, 'Circle of Death');
      character = Character.fromJson(
        character
            .copyWith(
              initiallyPinnedActionKeys: {arcanum.actionKey, contact.actionKey},
            )
            .toJson(),
      );

      await open(combat: true);
      await helpers.tap(tester, find.text('Circle of Death').first);
      await helpers.tap(tester, find.text('Use Mystic Arcanum'));
      expect(
        session.characterState.resourceValues[mysticArcanumResourceId(6)],
        0,
      );
      expect(session.characterState.resourceValues[spellSlotId(5)], 3);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Circle of Death').first);
      expect(find.text('Use Mystic Arcanum'), findsNothing);
      expect(find.text('Cast'), findsNothing);
      await helpers.tap(tester, find.text('Done'));

      await open(combat: false);
      await helpers.tap(tester, find.text('Spellbook'));
      await quick.scrollTap(tester, find.text('Contact Other Plane'));
      await helpers.tap(tester, find.text('Contact Patron · Free Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[contactPatronResourceId], 1);
      await quick.scrollTap(tester, find.text('Contact Other Plane'));
      await helpers.tap(tester, find.text('Contact Patron · Free Cast'));
      await helpers.tap(tester, find.text('Contact your patron'));
      expect(session.characterState.resourceValues[contactPatronResourceId], 0);
      expect(session.characterState.resourceValues[spellSlotId(5)], 3);
      expect(
        session.timeline.any(
          (event) => event.detail?.contains('succeeded automatically') ?? false,
        ),
        isTrue,
      );

      await open(combat: false);
      await helpers.tap(tester, find.text('Short Rest'));
      await helpers.tap(tester, find.text('Take Short Rest'));
      expect(session.characterState.resourceValues[contactPatronResourceId], 0);
      expect(
        session.characterState.resourceValues[mysticArcanumResourceId(6)],
        0,
      );
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      expect(session.characterState.resourceValues[contactPatronResourceId], 1);
      expect(
        session.characterState.resourceValues[mysticArcanumResourceId(6)],
        1,
      );
    },
  );
}
