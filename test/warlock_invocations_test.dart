import 'package:whetstone/content/advancement_grants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_warlock_progression_test.dart' as warlock;
import 'support/sequence_dice_roller.dart';

void main() {
  test(
    'Class review shows invocation replacements and losses at equal total level',
    () {
      final original = warlock
          .buildWarlock(3)
          .copyWith(
            level: 6,
            additionalClassLevels: {'Fighter': 3},
            features: [
              WarlockInvocation.eldritchMind.feature,
              WarlockInvocation.mistyVisions.feature,
            ],
          );
      final correction = original.copyWith(
        additionalClassLevels: {'Fighter': 5},
      );
      final misty =
          'Invocation · ${WarlockInvocation.mistyVisions.feature.name}';
      final mind =
          'Invocation · ${WarlockInvocation.eldritchMind.feature.name}';
      final armour =
          'Invocation · ${WarlockInvocation.armorOfShadows.feature.name}';
      final lost = removedClassBenefits(original, correction);
      expect(lost, contains(misty));
      expect(lost, isNot(contains(mind)));
      final restored = Character.fromJson(correction.toJson());
      expect(newClassGrants(restored, original), contains(misty));
      final changed = original.copyWith(
        features: [
          WarlockInvocation.eldritchMind.feature,
          WarlockInvocation.armorOfShadows.feature,
        ],
      );
      expect(newClassGrants(original, changed), contains(armour));
      expect(removedClassBenefits(original, changed), contains(misty));
      expect(newClassGrants(original, changed), isNot(contains(mind)));
      expect(
        newClassGrants(changed, Character.fromJson(changed.toJson())),
        isEmpty,
      );
    },
  );

  testWidgets(
    'Gaze uses a Bonus Action and must be maintained through later turns',
    (tester) async {
      const gaze = WarlockInvocation.gazeOfTwoMinds;
      final base = warlock.buildWarlock(5);
      expect(
        availableWarlockInvocations(warlock.buildWarlock(4)),
        isNot(contains(gaze)),
      );
      final character = base.copyWith(
        features: [...base.features, gaze.feature],
        initiallyPinnedActionKeys: {gaze.feature.actionKey},
      );
      final initial = CharacterSession.fromCharacter(character);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await helpers.tap(tester, find.text('Gaze of Two Minds'));
      await helpers.tap(tester, find.text('Close'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text('Gaze of Two Minds'));
      await tester.enterText(find.byType(TextField), 'Owl');
      await helpers.tap(tester, find.text('Confirm Touch'));
      const connection = '${gazeOfTwoMindsConditionPrefix}Owl';
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.conditionTurns[connection], 2);
      final restored = CharacterSession.fromJson(session.toJson());
      expect(restored.characterState.gazeOfTwoMindsConnection, connection);
      expect(restored.characterState.conditionTurns[connection], 2);

      await helpers.tap(tester, find.text('Gaze of Two Minds'));
      expect(find.text('Maintain Gaze'), findsNothing);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.characterState.conditionTurns[connection], 1);
      await helpers.tap(tester, find.text('Gaze of Two Minds'));
      await helpers.tap(tester, find.text('Maintain Gaze'));
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      expect(session.characterState.conditionTurns[connection], 2);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.characterState.gazeOfTwoMindsConnection, isNull);
      expect(
        session.characterState.activeConditions,
        isNot(contains(connection)),
      );
    },
  );

  test(
    'higher-level at-will invocations use their own class thresholds and spells',
    () {
      for (final (level, invocation, spellName) in [
        (5, WarlockInvocation.ascendantStep, 'Levitate'),
        (5, WarlockInvocation.masterOfMyriadForms, 'Alter Self'),
        (5, WarlockInvocation.oneWithShadows, 'Invisibility'),
        (2, WarlockInvocation.fiendishVigor, 'False Life'),
        (7, WarlockInvocation.whispersOfTheGrave, 'Speak with Dead'),
        (9, WarlockInvocation.visionsOfDistantRealms, 'Arcane Eye'),
      ]) {
        final eligible = warlock.buildWarlock(level);
        expect(availableWarlockInvocations(eligible), contains(invocation));
        expect(
          availableWarlockInvocations(eligible.copyWith(level: level - 1)),
          isNot(contains(invocation)),
        );
        final spell = warlockInvocationSpells(
          eligible.copyWith(
            features: [...eligible.features, invocation.feature],
          ),
        ).single;
        expect(spell.name, spellName);
        expect(spell.prepared, isTrue);
        expect(spell.isInvocationSpell, isTrue);
      }
    },
  );

  test('invocation options enforce the level-one prerequisites and cap', () {
    final first = warlock.buildWarlock(1);
    expect(availableWarlockInvocations(first), [
      WarlockInvocation.eldritchMind,
      WarlockInvocation.armorOfShadows,
      WarlockInvocation.pactOfTheChain,
      WarlockInvocation.pactOfTheBlade,
      WarlockInvocation.pactOfTheTome,
    ]);
    final withSelections = first.copyWith(
      features: [
        ...first.features,
        WarlockInvocation.mistyVisions.feature,
        WarlockInvocation.eldritchMind.feature,
        WarlockInvocation.armorOfShadows.feature,
      ],
    );
    expect(knownWarlockInvocations(withSelections), {
      WarlockInvocation.eldritchMind,
    });
    expect(availableWarlockInvocations(withSelections), isEmpty);
    expect(
      availableWarlockInvocations(warlock.buildWarlock(14)),
      isNot(contains(WarlockInvocation.witchSight)),
    );
    expect(
      availableWarlockInvocations(warlock.buildWarlock(15)),
      contains(WarlockInvocation.witchSight),
    );
  });

  for (final (starting, expected) in [(3, 12), (14, 14)]) {
    testWidgets(
      'Fiendish Vigor takes an action, starting with $starting temporary HP',
      (tester) async {
        final base = warlock.buildWarlock(5);
        const vigor = WarlockInvocation.fiendishVigor;
        const shadows = WarlockInvocation.oneWithShadows;
        final character = withBuiltInSpellGrants(
          base.copyWith(
            features: [...base.features, vigor.feature, shadows.feature],
            initiallyPinnedActionKeys: {
              'spell:${vigor.spellId}',
              'spell:${shadows.spellId}',
            },
          ),
        );
        final initial = CharacterSession.fromCharacter(character);
        var session = CharacterSession(
          characterState: initial.characterState.copyWith(
            temporaryHp: starting,
          ),
          inventory: initial.inventory,
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([]);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              diceRoller: dice,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('False Life').first);
        await helpers.tap(tester, find.text('Cast at Will'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.usedCombatActions, isEmpty);
        expect(session.characterState.temporaryHp, starting);

        await helpers.tap(tester, find.text('False Life').first);
        await helpers.tap(tester, find.text('Cast at Will'));
        await helpers.tap(tester, find.text('Cast on yourself'));
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(session.characterState.temporaryHp, expected);
        expect(session.characterState.resourceValues[spellSlotId(3)], 2);
        expect(dice.index, 0);

        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(tester, find.text('Invisibility').first);
        await helpers.tap(tester, find.text('Cast at Will'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.usedCombatActions, isEmpty);
        expect(session.characterState.concentrationSpellId, isNull);
        await helpers.tap(tester, find.text('Invisibility').first);
        await helpers.tap(tester, find.text('Cast at Will'));
        await helpers.tap(tester, find.text('Confirm Dim Light or Darkness'));
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(session.characterState.concentrationSpellId, shadows.spellId);
        expect(
          session.characterState.hasSelfInvisibilityFor(character),
          isTrue,
        );
        expect(session.characterState.concentrationTurnsRemaining, 600);
        expect(session.characterState.resourceValues[spellSlotId(3)], 2);
      },
    );
  }

  testWidgets(
    'Gift of the Depths casts once per Long Rest independently of Pact Magic',
    (tester) async {
      const gift = WarlockInvocation.giftOfTheDepths;
      final base = warlock.buildWarlock(5);
      expect(
        availableWarlockInvocations(warlock.buildWarlock(4)),
        isNot(contains(gift)),
      );
      final character = withBuiltInSpellGrants(
        base.copyWith(
          features: [...base.features, gift.feature],
          initiallyPinnedActionKeys: {'spell:${gift.spellId}'},
        ),
      );
      final spell = character.spells.singleWhere((s) => s.id == gift.spellId);
      expect(spell.ritual, isFalse);
      final resource = spell.freeCastResourceId;
      final initial = CharacterSession.fromCharacter(character);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Water Breathing').first);
      expect(find.text('Cast at Will'), findsNothing);
      await helpers.tap(tester, find.text('Use Free Cast'));
      await helpers.tap(tester, find.text('Include yourself'));
      expect(
        session.characterState.conditionTurns[waterBreathingCondition],
        14400,
      );
      expect(session.characterState.resourceValues[resource], 0);
      expect(session.characterState.resourceValues[spellSlotId(3)], 2);
      expect(session.usedCombatActions, {CombatActionCost.action});
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Water Breathing').first);
      expect(find.text('Use Free Cast'), findsNothing);
      expect(session.usedCombatActions, isEmpty);

      final reloaded = CharacterSession.fromJson(session.toJson());
      for (final rest in RestType.values) {
        final rested = RestPlan.forCharacter(
          character: Character.fromJson(character.toJson()),
          currentState: reloaded.characterState,
          type: rest,
        ).updatedState;
        expect(
          rested.resourceValues[resource],
          rest == RestType.longRest ? 1 : 0,
        );
      }
      final withoutGift = withBuiltInSpellGrants(
        character.copyWith(features: base.features),
      );
      expect(withoutGift.spells.any((s) => s.id == spell.id), isFalse);
      expect(withoutGift.resources.any((r) => r.id == resource), isFalse);
      expect(withoutGift.initiallyPinnedActionKeys, isEmpty);
    },
  );

  testWidgets(
    'Warlock advancement unlocks one invocation exchange without refilling spent slots',
    (tester) async {
      final base = warlock.buildWarlock(1);
      const old = WarlockInvocation.armorOfShadows;
      const replacement = WarlockInvocation.pactOfTheChain;
      var character = withBuiltInSpellGrants(
        base.copyWith(
          features: [...base.features, old.feature],
          initiallyPinnedActionKeys: {'spell:${old.spellId}'},
        ),
      );
      final initial = CharacterSession.fromCharacter(character);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          resourceValues: {
            ...initial.characterState.resourceValues,
            spellSlotId(1): 0,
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
      final swap = find.text('Eldritch Invocations · Replace one');
      expect(swap, findsNothing);
      await quick.scrollTap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '2',
      );
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(character.levelInClass('Warlock'), 2);
      expect(warlockInvocationReplacements(character), 1);
      final remaining = session.characterState.resourceValues[spellSlotId(1)];
      expect(remaining, 1);
      await quick.scrollTap(tester, swap);
      await helpers.tap(tester, find.text('Armor of Shadows').last);
      await helpers.tap(tester, find.text('Cancel'));
      expect(warlockInvocationReplacements(character), 1);
      await quick.scrollTap(tester, swap);
      await helpers.tap(tester, find.text('Armor of Shadows').last);
      await helpers.tap(tester, find.text('Pact of the Chain'));
      expect(warlockInvocationReplacements(character), 0);
      expect(knownWarlockInvocations(character), {replacement});
      expect(character.spells.any((spell) => spell.id == old.spellId), isFalse);
      expect(
        character.spells.any((spell) => spell.id == replacement.spellId),
        isTrue,
      );
      expect(
        session.characterState.pinnedActionKeys,
        isNot(contains('spell:${old.spellId}')),
      );
      expect(session.characterState.resourceValues[spellSlotId(1)], remaining);
      expect(
        warlockInvocationReplacements(Character.fromJson(character.toJson())),
        0,
      );
    },
  );

  testWidgets(
    'invocation choices persist, cast at will, and aid concentration',
    (tester) async {
      var character = warlock.buildWarlock(3);
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller([2, 18]);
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
      final choose = find.text('Eldritch Invocations · Choose');
      for (final invocation in [
        'Eldritch Mind',
        'Armor of Shadows',
        'Misty Visions',
      ]) {
        await quick.scrollTap(tester, choose);
        await helpers.tap(tester, find.text(invocation).last);
      }
      expect(choose, findsNothing);
      final armor = character.spells.singleWhere(
        (s) => s.id == WarlockInvocation.armorOfShadows.spellId,
      );
      final image = character.spells.singleWhere(
        (s) => s.id == WarlockInvocation.mistyVisions.spellId,
      );
      character = Character.fromJson(
        character
            .copyWith(
              initiallyPinnedActionKeys: {armor.actionKey, image.actionKey},
            )
            .toJson(),
      );

      await open(combat: true);
      await helpers.tap(tester, find.text('Mage Armor').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text('Mage Armor').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      await helpers.tap(tester, find.text('Cast on yourself'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      expect(session.characterState.conditionTurns[mageArmorCondition], 4800);

      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Silent Image').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      await helpers.tap(tester, find.text('Confirm illusion'));
      expect(session.characterState.concentrationSpellId, image.id);
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '4');
      await helpers.tap(tester, find.text('🗡 Damage'));
      await helpers.tap(tester, find.text('Roll Save'));
      expect(dice.index, 2);
      expect(session.characterState.concentrationSpellId, image.id);
    },
  );
}
