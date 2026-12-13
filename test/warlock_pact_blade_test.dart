import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/pact_weapon.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/check_roll.dart';
import 'package:whetstone/models/pact_weapon_bond.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_warlock_progression_test.dart' show buildWarlock;
import 'support/sequence_dice_roller.dart';

const blade = WarlockInvocation.pactOfTheBlade;

Character warlockWithBlade() {
  final base = buildWarlock(1);
  return base.copyWith(
    features: [...base.features, blade.feature],
    abilityScores: {
      ...base.abilityScores,
      Ability.strength: 12,
      Ability.dexterity: 14,
      Ability.charisma: 16,
    },
  );
}

void main() {
  testWidgets('pact weapon mastery uses the selected attack ability', (
    tester,
  ) async {
    const hammer = Weapon(
      id: 'mastered-warhammer',
      name: 'Warhammer',
      attackModifier: 3,
      damage: '1d8 + 1 Bludgeoning',
      damageFormula: '1d8 + 1',
      damageType: 'Bludgeoning',
      category: WeaponCategory.martialMelee,
      mastery: WeaponMastery.topple,
      usesStrength: true,
    );
    final character = warlockWithBlade().copyWith(weapons: [hammer]);
    final initial = CharacterSession.fromCharacter(character);
    for (final (useCharisma, dc) in [(true, 13), (false, 11)]) {
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          pactWeaponBond: PactWeaponBond(
            weaponName: hammer.name,
            ownedWeaponId: hammer.id,
            useCharisma: useCharisma,
          ),
        ),
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: SequenceDiceRoller([10]),
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(
        tester,
        find.byKey(const ValueKey('attack-attacks-weapon:mastered-warhammer')),
      );
      expect(find.textContaining('DC $dc Constitution save'), findsOneWidget);
      await tap(tester, find.text('Skip'));
      expect(session.usedCombatActions, {CombatActionCost.action});
    }
  });

  test('the bond changes a stable weapon without changing its saved card', () {
    const original = Weapon(
      id: 'magic-longbow',
      name: 'Longbow +1',
      attackModifier: 3,
      damage: '1d8 + 3 Piercing',
      damageFormula: '1d8 + 3',
      damageType: 'Piercing',
      category: WeaponCategory.martialRanged,
      ammunitionName: 'Arrows',
    );
    final character = warlockWithBlade().copyWith(weapons: [original]);
    const bond = PactWeaponBond(
      weaponName: 'Longbow +1',
      ownedWeaponId: 'magic-longbow',
      addProficiency: true,
      damageType: PactWeaponDamage.radiant,
    );
    final weapon = resolvePactWeapon(
      character,
      PactWeaponBond.tryFromJson(bond.toJson())!,
    )!;
    expect(weapon.id, original.id);
    expect(weapon.attackModifier, 6);
    expect(DiceExpression.tryParse(weapon.damageFormula!)!.modifier, 4);
    expect(weapon.damageType, 'Radiant');
    expect(weapon.ammunitionName, 'Arrows');
    expect(character.weapons.single.attackModifier, 3);
    expect(character.weapons.single.damageType, 'Piercing');
    expect(
      resolvePactWeapon(character, const PactWeaponBond(weaponName: 'Longbow')),
      isNull,
    );
    expect(resolvePactWeapon(character.copyWith(features: []), bond), isNull);
  });

  testWidgets(
    'conjuring pays a Bonus Action and the stored weapon uses the chosen rolls',
    (tester) async {
      final character = warlockWithBlade();
      final initial = CharacterSession.fromCharacter(character);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      final roller = SequenceDiceRoller([10, 3]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: roller,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Pact weapon'));
      await tap(tester, find.text('Conjure a melee weapon').last);
      expect(find.text('Longbow'), findsNothing);
      await tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(session.characterState.pactWeaponBond, isNull);
      await tap(tester, find.text('Pact weapon'));
      await tap(tester, find.text('Conjure a melee weapon').last);
      await tester.scrollUntilVisible(
        find.text('Longsword'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tap(tester, find.text('Longsword').last);
      expect(session.usedCombatActions, {CombatActionCost.bonusAction});
      final bond = CharacterSession.fromJson(
        session.toJson(),
      ).characterState.pactWeaponBond!;
      expect(resolvePactWeapon(character, bond)!.attackModifier, 5);
      expect(
        character.weapons.any((w) => w.id.startsWith('whetstone:pact-weapon:')),
        isFalse,
      );

      await tap(tester, find.text('Pact weapon'));
      expect(find.text('Conjure a melee weapon'), findsNothing);
      await tap(tester, find.text('Choose attack ability and damage type'));
      await tap(tester, find.text('Normal damage'));
      await tap(tester, find.text('Radiant').last);
      await tap(tester, find.text('Apply roll choices'));
      expect(
        session.characterState.pactWeaponBond!.damageType,
        PactWeaponDamage.radiant,
      );
      await tap(
        tester,
        find.byKey(
          const ValueKey(
            'attack-attacks-weapon:whetstone:pact-weapon:longsword',
          ),
        ),
      );
      expect(session.usedCombatActions, {
        CombatActionCost.bonusAction,
        CombatActionCost.action,
      });
      expect(
        session.timeline.any((event) => event.title.contains('Longsword')),
        isTrue,
      );
    },
  );
}
