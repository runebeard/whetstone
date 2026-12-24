import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/epic_boon_grants.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/epic_boon.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Improve Fate is optional, spends one use, and recharges on initiative or rest',
    (tester) async {
      final character = applyEpicBoon(
        Character(
          name: 'Epic Fighter',
          characterClass: 'Fighter',
          level: 19,
          currentHp: 70,
          maxHp: 100,
          armourClass: 18,
          initiativeModifier: 2,
          status: 'Exploring',
        ),
        EpicBoon.fate,
        Ability.strength,
      );
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller([2, 4, 16]);
      Future<void> open({required bool combat}) async {
        await tester.pumpWidget(const SizedBox());
        session = CharacterSession(
          characterState: session.characterState,
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: Character.fromJson(character.toJson()),
              initialSession: session,
              diceRoller: dice,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open(combat: false);
      await helpers.tap(tester, find.text('Profile'));
      final button = find.text('Improve Fate · Roll 2d4');
      await quick.scrollTap(tester, button);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[boonOfFateResource.id], 1);
      await quick.scrollTap(tester, button);
      await helpers.tap(tester, find.text('Subtract 2d4'));
      expect(dice.index, 2);
      expect(session.characterState.resourceValues[boonOfFateResource.id], 0);
      expect(find.textContaining('2d4 (2 + 4)'), findsOneWidget);
      expect(button, findsNothing);
      for (final type in RestType.values) {
        final rested = RestPlan.forCharacter(
          type: type,
          character: character,
          currentState: session.characterState,
        );
        expect(rested.updatedState.resourceValues[boonOfFateResource.id], 1);
      }

      await open(combat: true);
      await helpers.tap(tester, find.text('⚡ Init'));
      await helpers.tap(tester, find.text('Record Initiative'));
      expect(session.characterState.resourceValues[boonOfFateResource.id], 1);
      expect(session.usedCombatActions, isEmpty);
    },
  );

  test(
    'all twelve classes can start at level nineteen and are eligible for boons',
    () {
      for (final selected in BuiltInClass.values) {
        final origin = quickOrigin(selected);
        final cantrips = quickDefaultSpells(
          selected,
          origin,
          0,
          quickCantripCount(selected, startingLevel: 19),
        );
        final spells = quickDefaultSpells(
          selected,
          origin,
          1,
          quickSpellCount(selected, startingLevel: 19),
          startingLevel: 19,
        );
        final savant = <String>[];
        for (
          var choice = 0;
          choice < quickWizardSavantCount(selected, 19);
          choice++
        ) {
          savant.add(
            quickWizardSavantOptions(
              origin,
              19,
              selectionIndex: choice,
            ).firstWhere(
              (name) => !spells.contains(name) && !savant.contains(name),
            ),
          );
        }
        final discoveries = selected == BuiltInClass.bard
            ? quickDiscoveryOptions(origin, 19, [
                ...cantrips,
                ...spells,
              ]).take(2).toList()
            : const <String>[];
        final hero = buildQuickCharacter(
          id: 'epic-${selected.name}',
          name: 'Epic ${selected.label}',
          selected: selected,
          origin: origin,
          scores: quickScores(selected),
          skills: quickClassSkills(selected, origin),
          cantrips: cantrips,
          spells: spells,
          savantSpells: savant,
          discoveredSpells: discoveries,
          startingLevel: 19,
          subclass: selected.basicRulesSubclass,
          abilityIncreases: [
            for (final ability in Ability.values.take(
              selected.abilityImprovementLevels.length,
            )) ...[ability, ability],
          ],
        );
        expect(availableEpicBoons(hero), contains(EpicBoon.truesight));
        expect(hero.level, 19);
        expect(hero.proficiencyBonus, 6);
        final adjusted = applyEpicBoon(
          hero.copyWith(
            abilityScores: {...hero.abilityScores, Ability.constitution: 15},
            currentHp: 1,
            maxHp: 100,
          ),
          EpicBoon.truesight,
          Ability.constitution,
        );
        expect(adjusted.currentHp, 20);
        expect(adjusted.maxHp, 119);
        expect(
          Character.fromJson(adjusted.toJson()).epicBoon,
          EpicBoon.truesight,
        );
        expect(availableEpicBoons(adjusted), isEmpty);
      }
    },
  );

  testWidgets('Spell Recall preserves only matching level one to four slots', (
    tester,
  ) async {
    final missile = beta5ReferenceSpell(
      'Magic Missile',
      id: 'missile',
      castingAbility: Ability.intelligence,
    ).withPrepared(true);
    var character = Character(
      id: 'epic-wizard',
      name: 'Epic Wizard',
      characterClass: 'Wizard',
      level: 19,
      currentHp: 80,
      maxHp: 100,
      armourClass: 12,
      initiativeModifier: 2,
      status: 'Exploring',
      spells: [missile],
      resources: spellSlotsForClass('Wizard', 19),
      abilityScores: {Ability.intelligence: 19},
      initiallyPinnedActionKeys: {missile.actionKey},
    );
    var session = CharacterSession.fromCharacter(character);
    final dice = SequenceDiceRoller([
      1, // Recall the level 1 slot.
      ...List.filled(3, 1),
      4, // Fail to recall the level 2 slot.
      ...List.filled(4, 1),
      ...List.filled(7, 1), // The level 5 slot gets no recall roll.
    ]);
    Future<void> open({required bool combat}) async {
      await tester.pumpWidget(const SizedBox());
      session = CharacterSession(
        characterState: session.characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: combat,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open(combat: false);
    await helpers.tap(tester, find.text('Profile'));
    await quick.scrollTap(tester, find.text('Choose Epic Boon'));
    await helpers.tap(tester, find.text('Boon of Spell Recall'));
    expect(find.textContaining('Strength ·'), findsNothing);
    await helpers.tap(tester, find.text('Intelligence · 19 → 20'));
    expect(character.epicBoon, EpicBoon.spellRecall);
    expect(character.scoreFor(Ability.intelligence), 20);
    character = Character.fromJson(character.toJson());
    await open(combat: true);
    for (final (tier, available, remaining) in [
      (1, 4, 4),
      (2, 3, 2),
      (5, 3, 2),
    ]) {
      await helpers.tap(tester, find.text('Magic Missile').first);
      await helpers.tap(tester, find.text('Cast').last);
      final slot = find.text('Level $tier · $available remaining');
      await tester.scrollUntilVisible(
        slot,
        175,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, slot);
      expect(session.castingSlotSpentThisTurn, remaining < available);
      expect(
        session.characterState.resourceValues[spellSlotId(tier)],
        remaining,
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, find.text('Next Turn'));
    }
    expect(dice.index, 16);
  });
}
