import 'package:whetstone/models/built_in_class.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'support/sequence_dice_roller.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Evoker 14 maximizes both Ice Storm components and tracks repeat backlash',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Ice Storm',
        id: 'overchannel-storm',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final hero = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 14,
        subclasses: const {'Wizard': 'Evoker'},
        spells: [spell],
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.intelligence: 10,
        },
        resources: [
          ...fullCasterSlots(14),
          ...BuiltInClass.wizard.classResources(
            14,
            charismaModifier: 0,
            subclass: 'Evoker',
          ),
        ],
      );
      final dice = SequenceDiceRoller(List.filled(8, 1));
      var live = CharacterSession.fromCharacter(hero);
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              key: UniqueKey(),
              character: hero,
              initialSession: live,
              onCharacterChanged: (_) {},
              onSessionChanged: (v) => live = v,
              diceRoller: dice,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open();
      await tap(tester, find.text('Combat'));
      await tap(tester, find.byIcon(Icons.check));
      Future<void> ready(String label) async {
        await tap(tester, find.text('Safe Overchannel'));
        await tap(tester, find.text(label));
      }

      await ready('Ready Overchannel');
      expect(live.overchannelArmed, isTrue);
      await ready('Cancel Overchannel');
      expect(live.overchannelArmed, isFalse);
      expect(live.characterState.resourceValues[overchannelResourceId], 1);
      await ready('Ready Overchannel');
      live = CharacterSession.fromJson({...live.toJson(), 'isInCombat': false});
      await open();
      Future<void> cast(int slots) async {
        await tap(tester, find.text('Spellbook'));
        await tap(tester, find.text(spell.name));
        await tap(tester, find.text('Cast'));
        await tap(tester, find.text('Level 4 · $slots remaining'));
        await tap(tester, find.text('Successful save'));
        expect(live.timeline.first.title, 'Ice Storm Damage: 22');
        expect(live.overchannelArmed, isFalse);
        expect(live.characterState.resourceValues[overchannelResourceId], 0);
      }

      await cast(3);
      expect(dice.index, 0);
      final hp = live.characterState.currentHp;
      await tap(tester, find.text('Explore'));
      await tap(tester, find.text('Combat'));
      await tap(tester, find.byIcon(Icons.check));
      await ready('Accept backlash');
      live = CharacterSession.fromJson({...live.toJson(), 'isInCombat': false});
      await open();
      await cast(2);
      expect(live.characterState.currentHp, hp - 8);
      expect(dice.index, 8);
      expect(CharacterSession.fromJson(live.toJson()).overchannelBacklashes, 1);
    },
  );

  for (final attack in [false, true]) {
    testWidgets(
      'Evoker three deals half damage on ${attack ? 'miss' : 'save'} and full damage otherwise',
      (tester) async {
        final spell = Spell(
          id: 'evoker-test',
          name: 'Test Spark',
          level: 0,
          summary: 'Test',
          prepared: true,
          castingAbility: Ability.intelligence,
          damageFormula: '1d6',
          damageType: 'fire',
          rollEffectOnCast: !attack,
          deriveAttackModifier: attack,
          savingThrowAbility: attack ? null : Ability.dexterity,
        );
        var character = seedCharacters.first.copyWith(
          characterClass: 'Wizard',
          level: 3,
          subclasses: const {'Wizard': 'Evoker'},
          spells: [spell],
          initiallyPinnedActionKeys: {spell.actionKey},
        );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(character),
          inventory: [],
          archivedInventory: [],
          isInCombat: attack,
        );
        final dice = SequenceDiceRoller([5, 5]);
        var generation = 0;
        Widget app() => MaterialApp(
          home: CharacterOverview(
            key: ValueKey(generation),
            character: character,
            initialSession: session,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        );
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        if (!attack) await tap(tester, find.text('Spellbook'));
        for (final reduced in [true, false]) {
          if (attack) {
            await tap(
              tester,
              find.byKey(ValueKey('damage-attacks-${spell.actionKey}')),
            );
          } else {
            await tap(tester, find.text(spell.name));
            expect(
              find.textContaining('Potent Cantrip · Half damage'),
              findsOneWidget,
            );
            await tap(tester, find.text('Cast'));
          }
          await tap(
            tester,
            find.text(
              attack
                  ? (reduced ? 'Miss · Half damage' : 'Hit')
                  : (reduced ? 'Successful save' : 'Failed save'),
            ),
          );
          expect(
            session.timeline.first.title,
            'Test Spark Damage: ${reduced ? 2 : 5}',
          );
        }
        expect(dice.index, 2);
      },
    );
  }

  testWidgets(
    'Empowered Evocation can wait for a later roll, persists and resets on recast',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Burning Hands',
        id: 'wizard-burning-hands',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      var character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 10,
        subclasses: const {'Wizard': 'Evoker'},
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.intelligence: 18,
        },
        spells: [spell],
        resources: fullCasterSlots(10),
      );
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller(List.filled(12, 3));
      var generation = 0;
      Widget app() => MaterialApp(
        home: CharacterOverview(
          key: ValueKey(generation),
          character: character,
          initialSession: session,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
          diceRoller: dice,
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(tester, find.text('Spellbook'));
      Future<void> damage(bool cast) async {
        await tap(tester, find.text(spell.name));
        await tap(tester, find.text(cast ? 'Cast' : 'Roll Damage'));
        await tap(tester, find.textContaining('Level 1 · '));
        await tap(tester, find.text('Failed save'));
      }

      await damage(true);
      await tap(tester, find.text('Keep for another roll'));
      expect(session.timeline.first.title, 'Burning Hands Damage: 9');
      await damage(false);
      await tap(tester, find.text('Apply Intelligence modifier'));
      expect(session.timeline.first.title, 'Burning Hands Damage: 13');
      session = CharacterSession.fromJson(session.toJson());
      generation++;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(tester, find.text('Spellbook'));
      await damage(false);
      expect(find.text('Empowered Evocation'), findsNothing);
      expect(session.timeline.first.title, 'Burning Hands Damage: 9');
      await damage(true);
      await tap(tester, find.text('Apply Intelligence modifier'));
      expect(session.timeline.first.title, 'Burning Hands Damage: 13');
      expect(dice.index, 12);
    },
  );

  testWidgets(
    'Evoker 10 adds Intelligence once before halving and retains usage after reload',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Ice Storm',
        id: 'wizard-ice-storm',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      expect(spell.isIceStorm, isTrue);
      final baseCharacter = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 10,
        subclasses: const {'Wizard': 'Evoker'},
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.intelligence: 18,
        },
        spells: [spell],
        resources: fullCasterSlots(10),
      );
      final legacy = baseCharacter.toJson();
      final olderSpells = legacy['spells'] as List<Object?>;
      final olderSpell = olderSpells.single as Map<String, Object?>;
      for (final key in [
        'damageFormula',
        'damageType',
        'rollEffectOnCast',
        'savingThrowAbility',
        'halfDamageOnSave',
        'additionalDicePerSlotLevel',
      ]) {
        olderSpell.remove(key);
      }
      final character = Character.fromJson(legacy);
      expect(character.spells.single.id, spell.id);
      expect(character.spells.single.isIceStorm, isTrue);
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller([3, 4, 8, 1, 2, 3, 3]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Spellbook'));
      await tap(tester, find.text(spell.name));
      await tap(tester, find.text('Cast'));
      await tap(tester, find.text('Level 5 · 2 remaining'));
      expect(
        find.textContaining('Sculpt Spells · Protect this target (up to 6'),
        findsOneWidget,
      );
      await tap(tester, find.text('Successful save'));
      expect(find.text('Empowered Evocation'), findsOneWidget);
      await tap(tester, find.text('Apply Intelligence modifier'));
      expect(session.timeline.first.title, 'Ice Storm Damage: 13');
      final reopened = CharacterSession.fromJson(session.toJson());
      expect(reopened.empoweredEvocationUsedSpellIds, contains(spell.id));
      expect(session.timeline.first.detail, contains('7 bludgeoning + 6 cold'));
      expect(session.timeline.first.detail, contains('Difficult Terrain'));
      expect(session.characterState.resourceValues[spellSlotId(4)], 3);
      expect(session.characterState.resourceValues[spellSlotId(5)], 1);
      expect(dice.index, 7);
      await tap(tester, find.text(spell.name));
      await tap(tester, find.text('Cast'));
      await tap(tester, find.text('Level 4 · 3 remaining'));
      await tap(tester, find.byKey(const ValueKey('evoker-sculpt-spells')));
      expect(session.timeline.first.title, 'Ice Storm Damage: 0');
      expect(session.timeline.first.detail, contains('Sculpt Spells'));
      expect(session.characterState.resourceValues[spellSlotId(4)], 2);
      expect(dice.index, 7);
    },
  );

  testWidgets(
    'Ice Storm recovers an older catalog entry and upcasts only hail',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Ice Storm',
        id: 'wizard-ice-storm',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      expect(spell.isIceStorm, isTrue);
      final baseCharacter = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 9,
        spells: [spell],
        resources: fullCasterSlots(9),
      );
      final legacy = baseCharacter.toJson();
      final olderSpells = legacy['spells'] as List<Object?>;
      final olderSpell = olderSpells.single as Map<String, Object?>;
      for (final key in [
        'damageFormula',
        'damageType',
        'rollEffectOnCast',
        'savingThrowAbility',
        'halfDamageOnSave',
        'additionalDicePerSlotLevel',
      ]) {
        olderSpell.remove(key);
      }
      final character = Character.fromJson(legacy);
      expect(character.spells.single.id, spell.id);
      expect(character.spells.single.isIceStorm, isTrue);
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller([3, 4, 8, 1, 2, 3, 3]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Spellbook'));
      await tap(tester, find.text(spell.name));
      await tap(tester, find.text('Cast'));
      await tap(tester, find.text('Level 5 · 1 remaining'));
      await tap(tester, find.text('Successful save'));
      expect(session.timeline.first.title, 'Ice Storm Damage: 11');
      expect(session.timeline.first.detail, contains('7 bludgeoning + 4 cold'));
      expect(session.timeline.first.detail, contains('Difficult Terrain'));
      expect(session.characterState.resourceValues[spellSlotId(4)], 3);
      expect(session.characterState.resourceValues[spellSlotId(5)], 0);
      expect(dice.index, 7);
    },
  );

  for (final half in [false, true]) {
    testWidgets(
      'Cold affinity adds only to Ice Storm cold component before half=$half',
      (tester) async {
        final character = seedCharacters.first.copyWith(
          characterClass: 'Sorcerer',
          level: 13,
          additionalClassLevels: {'Druid': 7},
          subclasses: {
            'Sorcerer': 'Draconic Sorcery',
            'Druid': 'Circle of the Land',
          },
          elementalAffinity: DraconicAffinity.cold,
          resources: fullCasterSlots(7),
          abilityScores: {
            ...seedCharacters.first.abilityScores,
            Ability.charisma: 16,
          },
        );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(
            character,
          ).copyWith(druidLand: DruidLand.polar),
          inventory: [],
          archivedInventory: [],
        );
        final dice = SequenceDiceRoller([3, 4, 1, 2, 3, 4]);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
              diceRoller: dice,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tap(tester, find.text('Spellbook'));
        await tap(tester, find.text('Ice Storm'));
        await tap(tester, find.text('Cast'));
        await tap(tester, find.text('Level 4 · 1 remaining'));
        await tap(tester, find.text(half ? 'Successful save' : 'Failed save'));
        await tap(tester, find.text('Apply Charisma bonus'));
        expect(
          session.timeline.first.title,
          'Ice Storm Damage: ${half ? 9 : 20}',
        );
        expect(
          session.timeline.first.detail,
          contains(half ? '3 bludgeoning + 6 cold' : '7 bludgeoning + 13 cold'),
        );
        expect(session.characterState.resourceValues[spellSlotId(4)], 0);
        expect(dice.index, 6);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Nonmatching spell damage receives no affinity prompt or bonus', (
    tester,
  ) async {
    const spell = Spell(
      id: 'cold-burst',
      name: 'Cold Burst',
      level: 0,
      prepared: true,
      summary: 'Cold.',
      damageFormula: '1d6',
      damageType: 'cold',
      rollEffectOnCast: true,
    );
    final character = seedCharacters.first.copyWith(
      characterClass: 'Sorcerer',
      level: 6,
      subclasses: {'Sorcerer': 'Draconic Sorcery'},
      elementalAffinity: DraconicAffinity.fire,
      spells: [spell],
    );
    var session = CharacterSession.fromCharacter(character);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onCharacterChanged: (_) {},
          onSessionChanged: (value) => session = value,
          diceRoller: SequenceDiceRoller([4]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Spellbook'));
    await tap(tester, find.text(spell.name));
    await tap(tester, find.text('Cast'));
    expect(find.text('Apply Charisma bonus'), findsNothing);
    expect(session.timeline.first.title, 'Cold Burst Damage: 4');
    expect(session.elementalAffinityUsedSpellIds, isEmpty);
    expect(tester.takeException(), isNull);
  });
  test(
    'Affinity choice decodes safely and multiple passive resistances halve only once',
    () {
      final character = seedCharacters.first.copyWith(
        characterClass: 'Sorcerer',
        level: 16,
        additionalClassLevels: {'Druid': 10},
        subclasses: {
          'Sorcerer': 'Draconic Sorcery',
          'Druid': 'Circle of the Land',
        },
        elementalAffinity: DraconicAffinity.fire,
      );
      expect(
        Character.fromJson(character.toJson()).elementalAffinity,
        DraconicAffinity.fire,
      );
      expect(
        Character.fromJson({
          ...character.toJson(),
          'elementalAffinity': 'force',
        }).elementalAffinity,
        isNull,
      );
      final state = CharacterState.fromCharacter(character).copyWith(
        druidLand: DruidLand.polar,
        fiendishResistance: IncomingDamageType.fire,
        activeConditions: {'Stunned'},
      );
      final types = state.classResistancesFor(character);
      expect(types, {IncomingDamageType.fire, IncomingDamageType.cold});
      for (final type in IncomingDamageType.values) {
        expect(
          state.damageAfterResistance(15, type, additionalResistances: types),
          types.contains(type) ? 7 : 15,
        );
      }
      expect(state.classResistancesFor(character.copyWith(level: 15)), {
        IncomingDamageType.cold,
      });
      expect(
        state.classResistancesFor(
          character.copyWith(subclasses: {'Sorcerer': 'Other'}),
        ),
        isEmpty,
      );
    },
  );
  for (final affinity in DraconicAffinity.values) {
    testWidgets(
      'Choose ${affinity.label}, retain choice and apply typed HP resistance',
      (tester) async {
        var character = seedCharacters.first.copyWith(
          characterClass: 'Sorcerer',
          level: 6,
          subclasses: {'Sorcerer': 'Draconic Sorcery'},
        );
        final combat = affinity == DraconicAffinity.fire;
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(
            character,
          ).copyWith(currentHp: 42),
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
          usedCombatActions: combat ? CombatActionCost.values.toSet() : {},
        );
        var generation = 0;
        Widget app() => MaterialApp(
          home: CharacterOverview(
            key: ValueKey(generation),
            character: character,
            initialSession: session,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
          ),
        );
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        final choose = find.widgetWithText(
          OutlinedButton,
          'Elemental Affinity · Choose damage type',
        );
        await tap(tester, choose);
        await tap(tester, find.text('Cancel'));
        expect(character.elementalAffinity, isNull);
        await tap(tester, choose);
        await tap(
          tester,
          find.widgetWithText(SimpleDialogOption, affinity.label),
        );
        expect(character.elementalAffinity, affinity);
        expect(
          session.usedCombatActions,
          combat ? CombatActionCost.values.toSet() : isEmpty,
        );
        character = Character.fromJson(character.toJson());
        session = CharacterSession.fromJson(session.toJson());
        generation++;
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        await tap(
          tester,
          find.widgetWithText(
            OutlinedButton,
            'Elemental Affinity · ${affinity.label}',
          ),
        );
        expect(find.byType(SimpleDialogOption), findsNothing);
        await tap(tester, find.text('Done'));
        await tap(tester, find.byType(HpBox));
        await tester.enterText(find.byType(TextField), '9');
        await tap(
          tester,
          find.byType(DropdownButtonFormField<IncomingDamageType>),
        );
        await tap(tester, find.text(affinity.label).last);
        await tap(tester, find.text('🗡 Damage'));
        expect(session.characterState.currentHp, 38);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final (half, accept, charisma) in [
    (false, true, 16),
    (true, true, 16),
    (false, false, 16),
    (false, true, 6),
  ]) {
    testWidgets(
      'Affinity bonus before half=$half accepted=$accept Charisma=$charisma persists once per cast',
      (tester) async {
        const spell = Spell(
          id: 'affinity-burst',
          name: 'Affinity Burst',
          level: 0,
          prepared: true,
          summary: 'Fire burst.',
          damageFormula: '1d6',
          damageType: 'fire',
          rollEffectOnCast: true,
          savingThrowAbility: Ability.dexterity,
          halfDamageOnSave: true,
        );
        var character = seedCharacters.first.copyWith(
          characterClass: 'Sorcerer',
          level: 6,
          subclasses: {'Sorcerer': 'Draconic Sorcery'},
          elementalAffinity: DraconicAffinity.fire,
          abilityScores: {
            ...seedCharacters.first.abilityScores,
            Ability.charisma: charisma,
          },
          spells: [spell],
        );
        var session = CharacterSession.fromCharacter(character);
        final dice = SequenceDiceRoller([charisma == 6 ? 1 : 6, 5, 4]);
        var generation = 0;
        Widget app() => MaterialApp(
          home: CharacterOverview(
            key: ValueKey(generation),
            character: character,
            initialSession: session,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        );
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        await tap(tester, find.text('Spellbook'));
        Future<void> damage(bool cast) async {
          await tap(tester, find.text(spell.name));
          await tap(tester, find.text(cast ? 'Cast' : 'Roll Damage'));
          await tap(
            tester,
            find.text(half ? 'Successful save' : 'Failed save'),
          );
        }

        await damage(true);
        await tap(
          tester,
          find.text(accept ? 'Apply Charisma bonus' : 'Keep for another roll'),
        );
        expect(
          session.timeline.first.title,
          'Affinity Burst Damage: ${charisma == 6
              ? 0
              : half
              ? 4
              : accept
              ? 9
              : 6}',
        );
        expect(
          session.elementalAffinityUsedSpellIds.contains(spell.id),
          accept,
        );
        character = Character.fromJson(character.toJson());
        session = CharacterSession.fromJson(session.toJson());
        generation++;
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        await tap(tester, find.text('Spellbook'));
        await damage(false);
        if (!accept) {
          await tap(tester, find.text('Apply Charisma bonus'));
        } else {
          expect(find.text('Apply Charisma bonus'), findsNothing);
        }
        expect(
          session.timeline.first.title,
          'Affinity Burst Damage: ${half
              ? 2
              : accept
              ? 5
              : 8}',
        );
        await damage(true);
        await tap(tester, find.text('Apply Charisma bonus'));
        expect(
          session.timeline.first.title,
          'Affinity Burst Damage: ${charisma == 6
              ? 2
              : half
              ? 3
              : 7}',
        );
        expect(dice.index, 3);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Critical affinity adds Charisma once without doubling its flat bonus',
    (tester) async {
      const spell = Spell(
        id: 'affinity-ray',
        name: 'Affinity Ray',
        level: 0,
        prepared: true,
        summary: 'A fiery ray.',
        damageFormula: '1d6',
        damageType: 'fire',
        rollModifier: 5,
        castingTime: '1 action',
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Sorcerer',
        level: 6,
        subclasses: {'Sorcerer': 'Draconic Sorcery'},
        elementalAffinity: DraconicAffinity.fire,
        abilityScores: {
          ...seedCharacters.first.abilityScores,
          Ability.charisma: 16,
        },
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([20, 2, 3]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(
        tester,
        find.byKey(ValueKey('attack-attacks-${spell.actionKey}')),
      );
      await tap(
        tester,
        find.byKey(ValueKey('damage-attacks-${spell.actionKey}')),
      );
      await tap(tester, find.text('Apply Charisma bonus'));
      expect(session.timeline.first.title, 'Affinity Ray Critical Damage: 8');
      expect(dice.index, 3);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(tester.takeException(), isNull);
    },
  );
}
