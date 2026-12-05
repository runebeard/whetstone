import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/otherworldly_steed.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'support/sequence_dice_roller.dart';

const paladin = BuiltInClass.paladin;

Character buildPaladin(int level) {
  final origin = quickOrigin(paladin);
  return buildQuickCharacter(
    selected: paladin,
    origin: origin,
    scores: quickScores(paladin),
    skills: quickClassSkills(paladin, origin, startingLevel: level),
    cantrips: [],
    spells: quickDefaultSpells(
      paladin,
      origin,
      1,
      quickSpellCount(paladin, startingLevel: level),
      startingLevel: level,
    ),
    startingLevel: level,
    subclass: level >= 3 ? paladin.basicRulesSubclass : null,
    abilityIncreases: [
      if (level >= 4) ...[Ability.strength, Ability.strength],
      if (level >= 8) ...[Ability.charisma, Ability.charisma],
    ],
    name: 'Devotion Paladin',
    id: 'devotion-paladin',
  );
}

void main() {
  test(
    'Paladin levels two to eight track class preparations and separate grants',
    () {
      for (final (level, prepared, firstTier, secondTier) in [
        (2, 3, 2, null),
        (3, 4, 3, null),
        (4, 5, 3, null),
        (5, 6, 4, 2),
        (6, 6, 4, 2),
        (7, 7, 4, 3),
        (8, 7, 4, 3),
      ]) {
        final character = buildPaladin(level);
        final grants = character.spells.where((s) => s.isPaladinGrant).toList();
        expect(grants.map((s) => s.name), [
          'Divine Smite',
          if (level >= 5) 'Find Steed',
          if (level >= 3) ...[
            'Protection from Evil and Good',
            'Shield of Faith',
          ],
          if (level >= 5) ...['Aid', 'Zone of Truth'],
        ]);
        expect(grants.every(character.isAlwaysPreparedSpell), isTrue);
        expect(
          character.spells
              .where((s) => s.id.startsWith('whetstone:quick'))
              .length,
          prepared,
        );
        expect(
          character.resources
              .singleWhere((r) => r.id == spellSlotId(1))
              .maximum,
          firstTier,
        );
        expect(
          character.resources
              .where((r) => r.id == spellSlotId(2))
              .singleOrNull
              ?.maximum,
          secondTier,
        );
        expect(
          character.resources
              .singleWhere((r) => r.id == divineSmiteFreeCastId)
              .maximum,
          1,
        );
        expect(
          character.resources
              .where((r) => r.id == faithfulSteedFreeCastId)
              .singleOrNull
              ?.maximum,
          level >= 5 ? 1 : null,
        );
        expect(
          Character.fromJson(character.toJson()).spells.length,
          character.spells.length,
        );
      }
    },
  );

  testWidgets('Paladin advancement offers a new prepared spell at level five', (
    tester,
  ) async {
    final before = buildPaladin(4);
    Character? saved;
    await routes.open(
      tester,
      CharacterAdvancement(character: before),
      (value) => saved = value,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '5',
    );
    await quick.scrollTap(
      tester,
      find.text('Apply level-up HP and proficiency'),
    );
    await quick.scrollTap(tester, find.text('Choose Paladin spell'));
    expect(find.text('Find Steed · Level 2'), findsNothing);
    expect(find.text('Aid · Level 2'), findsNothing);
    final choice = find.text('Magic Weapon · Level 2');
    await tester.scrollUntilVisible(
      choice,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await helpers.tap(tester, choice);
    expect(find.text('Paladin spell choices · 1/1'), findsOneWidget);
    await quick.scrollTap(tester, find.text('Save Advancement'));
    final result = saved!;
    final spell = result.spells.singleWhere((s) => s.name == 'Magic Weapon');
    expect(spell.castingAbility, Ability.charisma);
    expect(spell.prepared, isTrue);
    expect(result.currentHp, before.currentHp);
    expect(
      result.spells.map((s) => s.id),
      containsAll(before.spells.map((s) => s.id)),
    );
  });

  testWidgets('Smite confirms hit before spending and recovers on Long Rest', (
    tester,
  ) async {
    var character = buildPaladin(5);
    final smite = character.spells.singleWhere(
      (s) => s.id == divineSmiteSpellId,
    );
    character = character.copyWith(
      initiallyPinnedActionKeys: {smite.actionKey},
    );
    final starting = CharacterSession.fromCharacter(character);
    var session = CharacterSession(
      characterState: starting.characterState,
      inventory: starting.inventory,
      archivedInventory: [],
      isInCombat: true,
    );
    final roller = SequenceDiceRoller(List.filled(9, 4));
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          diceRoller: roller,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> openFreeCast() async {
      await helpers.tap(tester, find.text('Divine Smite').first);
      await helpers.tap(tester, find.text('Use Free Cast').last);
    }

    await openFreeCast();
    await helpers.tap(tester, find.text('Cancel').last);
    expect(session.characterState.resourceValues[divineSmiteFreeCastId], 1);
    expect(session.usedCombatActions, isEmpty);
    await openFreeCast();
    await helpers.tap(tester, find.text('Critical hit · Fiend or Undead'));
    expect(session.characterState.resourceValues[divineSmiteFreeCastId], 0);
    expect(session.characterState.resourceValues[spellSlotId(1)], 4);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(find.textContaining('6d8'), findsOneWidget);
    await helpers.tap(tester, find.text('Next Turn'));
    await helpers.tap(tester, find.text('Divine Smite').first);
    await helpers.tap(tester, find.text('Cast').last);
    await helpers.tap(tester, find.text('Hit'));
    await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
    expect(session.characterState.resourceValues[spellSlotId(2)], 1);
    expect(session.characterState.resourceValues[spellSlotId(1)], 4);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(find.textContaining('3d8'), findsOneWidget);

    final saved = CharacterSession.fromJson(session.toJson());
    for (final type in RestType.values) {
      final rest = RestPlan.forCharacter(
        type: type,
        character: character,
        currentState: saved.characterState,
      );
      expect(
        rest.updatedState.resourceValues[divineSmiteFreeCastId],
        type == RestType.longRest ? 1 : 0,
      );
    }
  });

  testWidgets(
    'Faithful Steed preserves manual cards and replaces its own summon',
    (tester) async {
      var character = buildPaladin(5);
      final spell = character.spells.singleWhere(
        (s) => s.id == faithfulSteedSpellId,
      );
      character = character.copyWith(
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      final starting = CharacterSession.fromCharacter(character);
      final manual = OtherworldlySteed.create(
        'manual-card',
        4,
        SteedCreatureType.fey,
      );
      var session = CharacterSession(
        characterState: starting.characterState,
        inventory: starting.inventory,
        archivedInventory: [],
        isInCombat: true,
        otherworldlySteeds: [manual],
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
      Future<void> openFreeCast() async {
        await helpers.tap(tester, find.text('Find Steed').first);
        await helpers.tap(tester, find.text('Use Free Cast').last);
      }

      await openFreeCast();
      await helpers.tap(tester, find.text('Cancel').last);
      expect(session.otherworldlySteeds.single.id, manual.id);
      expect(session.characterState.resourceValues[faithfulSteedFreeCastId], 1);
      expect(session.usedCombatActions, isEmpty);
      await openFreeCast();
      await helpers.tap(tester, find.text('Summon Steed'));
      expect(session.characterState.resourceValues[faithfulSteedFreeCastId], 0);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.otherworldlySteeds.last.slotLevel, 2);

      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Find Steed').first);
      await helpers.tap(tester, find.text('Cast').last);
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('steed-creature-type')),
      );
      await helpers.tap(tester, find.text('Fiend').last);
      await helpers.tap(tester, find.text('Summon Steed'));
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.resourceValues[spellSlotId(2)], 1);
      expect(saved.otherworldlySteeds.first.id, manual.id);
      expect(saved.otherworldlySteeds.length, 2);
      expect(
        saved.otherworldlySteeds.last.creatureType,
        SteedCreatureType.fiend,
      );
      expect(saved.otherworldlySteeds.last.hitPoints.current, 25);
    },
  );
}
