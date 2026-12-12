import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/pact_weapon_bond.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_warlock_progression_test.dart' show buildWarlock;
import 'support/sequence_dice_roller.dart';

void main() {
  const blade = WarlockInvocation.pactOfTheBlade;
  const thirsting = WarlockInvocation.thirstingBlade;
  const devouring = WarlockInvocation.devouringBlade;
  test('Devouring Blade requires the full Pact and Thirsting chain', () {
    final base = buildWarlock(12);
    final malformed = base.copyWith(
      features: [thirsting.feature, devouring.feature],
    );
    expect(knownWarlockInvocations(malformed), isEmpty);
    final c = base.copyWith(features: [blade.feature, thirsting.feature]);
    expect(
      availableWarlockInvocations(c.copyWith(level: 11)),
      isNot(contains(devouring)),
    );
    expect(availableWarlockInvocations(c), contains(devouring));
    expect(replaceableWarlockInvocations(c), isNot(contains(blade)));
    final all = c.copyWith(features: [...c.features, devouring.feature]);
    expect(replaceableWarlockInvocations(all), {devouring});
  });

  for (final (warlockLevel, fighterLevel, expectedExtra) in [
    (5, 0, 1),
    (5, 5, 0),
    (12, 0, 2),
    (12, 5, 1),
  ]) {
    testWidgets(
      'Warlock $warlockLevel Fighter $fighterLevel receives $expectedExtra pact-only attacks',
      (tester) async {
        const sidearm = Weapon(
          id: 'test-mace',
          name: 'Mace',
          attackModifier: 2,
          damage: '1d6 Bludgeoning',
          damageFormula: '1d6',
          damageType: 'Bludgeoning',
          category: WeaponCategory.simpleMelee,
          usesStrength: true,
        );
        final base = buildWarlock(warlockLevel);
        final c = base.copyWith(
          level: warlockLevel + fighterLevel,
          additionalClassLevels: {
            if (fighterLevel > 0) 'Fighter': fighterLevel,
          },
          features: [
            ...base.features,
            blade.feature,
            thirsting.feature,
            if (warlockLevel >= 12) devouring.feature,
          ],
          weapons: [sidearm],
        );
        final initial = CharacterSession.fromCharacter(c);
        var session = CharacterSession(
          characterState: initial.characterState.copyWith(
            pactWeaponBond: const PactWeaponBond(weaponName: 'Warhammer'),
          ),
          inventory: initial.inventory,
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller(List.filled(3, 9));
        const pactAttack = ValueKey(
          'attack-attacks-weapon:whetstone:pact-weapon:warhammer',
        );
        const normalAttack = ValueKey('attack-attacks-weapon:test-mace');
        Future<void> open() async {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: CharacterOverview(
                character: c,
                initialSession: session,
                onCharacterChanged: (_) {},
                onSessionChanged: (value) => session = value,
                diceRoller: dice,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await open();
        await tap(tester, find.byKey(pactAttack));
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(session.pactWeaponAttacksRemaining, expectedExtra);
        expect(session.attackActionAttacksRemaining, c.attacksPerAction - 1);
        session = CharacterSession.fromJson(session.toJson());
        await open();
        if (fighterLevel > 0) await tap(tester, find.byKey(normalAttack));
        expect(session.attackActionAttacksRemaining, 0);
        await tap(tester, find.byKey(normalAttack));
        expect(dice.index, c.attacksPerAction);
        for (var count = expectedExtra; count > 0; count--) {
          await tap(tester, find.byKey(pactAttack));
          expect(session.pactWeaponAttacksRemaining, count - 1);
        }
        await tap(tester, find.byKey(pactAttack));
        expect(dice.index, c.attacksPerAction + expectedExtra);
      },
    );
  }
}
