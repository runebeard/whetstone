import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/pact_weapon_bond.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_warlock_progression_test.dart' show buildWarlock;
import 'support/sequence_dice_roller.dart';

void main() {
  const blade = WarlockInvocation.pactOfTheBlade;
  const smite = WarlockInvocation.eldritchSmite;
  test('Eldritch Smite requires Pact of the Blade and five Warlock levels', () {
    final base = buildWarlock(5);
    expect(availableWarlockInvocations(base), isNot(contains(smite)));
    final withBlade = base.copyWith(
      features: [...base.features, blade.feature],
    );
    expect(availableWarlockInvocations(withBlade), contains(smite));
    expect(
      availableWarlockInvocations(withBlade.copyWith(level: 4)),
      isNot(contains(smite)),
    );
    expect(
      warlockInvocationAlternatives(withBlade, replacing: blade),
      isNot(contains(smite)),
    );
  });

  testWidgets(
    'critical smite uses Pact Magic only and another turn preserves the action budget',
    (tester) async {
      final base = buildWarlock(5);
      const classes = {'Wizard': 1};
      final c = base.copyWith(
        level: 6,
        additionalClassLevels: classes,
        resources: spellSlotsForClassLevels('Warlock', 6, classes),
        features: [...base.features, blade.feature, smite.feature],
      );
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          pactWeaponBond: const PactWeaponBond(weaponName: 'Warhammer'),
        ),
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.action},
      );
      final dice = SequenceDiceRoller(List.filled(8, 4));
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
        await tap(tester, find.text('Eldritch Smite · Confirm a hit'));
      }

      await offer();
      await tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[pactSlotId(3)], 2);
      expect(dice.index, 0);
      await offer();
      await tap(tester, find.text('Confirm critical hit'));
      expect(session.characterState.resourceValues[pactSlotId(3)], 1);
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 8);
      final event = session.timeline.firstWhere(
        (event) => event.title == 'Eldritch Smite',
      );
      expect(event.detail, contains('8d8 = 32 Force damage'));
      expect(
        CharacterSession.fromJson(session.toJson()).eldritchSmiteUsedThisTurn,
        isTrue,
      );
      await tap(tester, find.text('Pact weapon'));
      expect(find.text('Eldritch Smite · Confirm a hit'), findsNothing);
      await tap(tester, find.text('Another creature’s turn'));
      await tap(tester, find.text('Different turn confirmed'));
      expect(session.eldritchSmiteUsedThisTurn, isFalse);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[pactSlotId(3)], 1);
    },
  );
}
