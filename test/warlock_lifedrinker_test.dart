import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/pact_weapon_bond.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_warlock_progression_test.dart' show buildWarlock;
import 'support/sequence_dice_roller.dart';

void main() {
  const blade = WarlockInvocation.pactOfTheBlade;
  const lifedrinker = WarlockInvocation.lifedrinker;
  test('Lifedrinker requires the pact and Warlock level nine', () {
    final base = buildWarlock(9);
    expect(availableWarlockInvocations(base), isNot(contains(lifedrinker)));
    final c = base.copyWith(features: [...base.features, blade.feature]);
    expect(
      availableWarlockInvocations(c.copyWith(level: 8)),
      isNot(contains(lifedrinker)),
    );
    expect(availableWarlockInvocations(c), contains(lifedrinker));
  });

  testWidgets(
    'Lifedrinker rolls critical damage and optionally heals with a selected Hit Die',
    (tester) async {
      final base = buildWarlock(9);
      final c = base.copyWith(
        level: 10,
        additionalClassLevels: {'Wizard': 1},
        features: [...base.features, blade.feature, lifedrinker.feature],
        abilityScores: {...base.abilityScores, Ability.constitution: 8},
      );
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          currentHp: 3,
          pactWeaponBond: const PactWeaponBond(weaponName: 'Warhammer'),
        ),
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([4, 5, 1]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> offer() async {
        await tap(tester, find.text('Pact weapon'));
        await tap(tester, find.text('Lifedrinker · Confirm a hit'));
      }

      await offer();
      await tap(tester, find.text('Cancel'));
      expect(session.lifedrinkerUsedThisTurn, isFalse);
      expect(dice.index, 0);
      await offer();
      await tap(tester, find.text('Critical hit'));
      await tap(tester, find.text('Psychic'));
      await tap(tester, find.text('Spend d6 Hit Die (1 available)'));
      expect(session.characterState.currentHp, 4);
      expect(session.characterState.hitDiceSpentBySize, {6: 1});
      expect(session.usedCombatActions, isEmpty);
      expect(session.characterState.resourceValues[spellSlotId(5)], 2);
      expect(dice.index, 3);
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.lifedrinkerUsedThisTurn, isTrue);
      expect(
        saved.timeline
            .firstWhere((event) => event.title == 'Lifedrinker damage')
            .detail,
        contains('2d6 = 9 Psychic damage'),
      );
      await tap(tester, find.text('Pact weapon'));
      expect(find.text('Lifedrinker · Confirm a hit'), findsNothing);
      await tap(tester, find.text('Another creature’s turn'));
      await tap(tester, find.text('Different turn confirmed'));
      expect(session.lifedrinkerUsedThisTurn, isFalse);
      expect(session.characterState.hitDiceSpentBySize, {6: 1});
    },
  );
}
