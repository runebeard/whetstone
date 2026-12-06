import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_paladin_progression_test.dart' show buildPaladin;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Sacred Weapon spends an Attack and a Channel Divinity use on one weapon',
    (tester) async {
      const sword = Weapon(
        id: 'devotion-blade',
        name: 'Devotion Blade',
        attackModifier: 6,
        damage: '1d8',
        damageFormula: '1d8',
        damageType: 'Slashing',
        category: WeaponCategory.martialMelee,
      );
      const bow = Weapon(
        id: 'training-bow',
        name: 'Training Bow',
        attackModifier: 5,
        damage: '1d6',
        category: WeaponCategory.martialRanged,
      );
      final base = buildPaladin(5);
      final character = base.copyWith(
        abilityScores: {...base.abilityScores, Ability.charisma: 16},
        weapons: [sword, bow],
      );
      final initial = CharacterSession.fromCharacter(character);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          resourceValues: {
            ...initial.characterState.resourceValues,
            paladinChannelDivinityId: 1,
          },
        ),
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([8, 4, 8]);
      Widget app() => MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          diceRoller: dice,
          onCharacterChanged: (_) {},
          onSessionChanged: (value) => session = value,
        ),
      );
      Finder pool(int count) =>
          find.byKey(ValueKey('resource-$paladinChannelDivinityId-$count'));
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      await tap(tester, pool(1));
      await tap(tester, find.text('Sacred Weapon · Attack'));
      expect(find.widgetWithText(SimpleDialogOption, bow.name), findsNothing);
      await tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(
        session.characterState.resourceValues[paladinChannelDivinityId],
        1,
      );
      expect(dice.index, 0);

      await tap(tester, pool(1));
      await tap(tester, find.text('Sacred Weapon · Attack'));
      await tap(tester, find.widgetWithText(SimpleDialogOption, sword.name));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.attackActionAttacksRemaining, 1);
      expect(
        session.characterState.resourceValues[paladinChannelDivinityId],
        0,
      );
      expect(session.characterState.sacredWeaponId, sword.id);
      expect(session.characterState.conditionTurns[sacredWeaponCondition], 100);
      expect(
        find.text('Hit +${character.attackModifierFor(sword)! + 3}'),
        findsOneWidget,
      );
      expect(
        session.timeline.map((event) => event.title),
        contains(
          '${sword.name} Attack: ${8 + character.attackModifierFor(sword)! + 3}',
        ),
      );

      session = CharacterSession.fromJson(session.toJson());
      expect(session.characterState.sacredWeaponId, sword.id);
      final expiring = session.characterState.copyWith(
        conditionTurns: {sacredWeaponCondition: 1},
      );
      expect(expiring.advanceConditionTurn().sacredWeaponId, isNull);
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: session.characterState,
      );
      expect(rested.updatedState.sacredWeaponId, isNull);
      expect(rested.updatedState.resourceValues[paladinChannelDivinityId], 1);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final damage = find.byKey(ValueKey('damage-attacks-${sword.actionKey}'));
      await tap(tester, damage);
      await tap(tester, find.text('Cancel'));
      expect(dice.index, 1);
      await tap(tester, damage);
      await tap(tester, find.text('Radiant damage'));
      await tap(tester, find.text('Normal damage'));
      expect(
        session.timeline.any(
          (event) =>
              event.title.startsWith('${sword.name} Damage') &&
              event.detail!.contains('Radiant damage'),
        ),
        isTrue,
      );
      await tap(
        tester,
        find.byKey(ValueKey('attack-attacks-${bow.actionKey}')),
      );
      expect(
        session.timeline.map((event) => event.title),
        contains(
          '${bow.name} Attack: ${8 + character.attackModifierFor(bow)!}',
        ),
      );
      expect(session.attackActionAttacksRemaining, 0);
      await tap(tester, pool(0));
      await tap(tester, find.text('End Sacred Weapon'));
      expect(session.characterState.sacredWeaponId, isNull);
      expect(
        session.characterState.activeConditions,
        isNot(contains(sacredWeaponCondition)),
      );
      expect(
        session.characterState.resourceValues[paladinChannelDivinityId],
        0,
      );
    },
  );
}
