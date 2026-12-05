import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_capstone_test.dart' as capstones;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Stroke of Luck turns a confirmed missed attack into a critical without using another action',
    (tester) async {
      final rogue = capstones.quickTwenty(BuiltInClass.rogue);
      final blade = rogue.weapons.singleWhere(
        (weapon) => weapon.name == 'Shortsword',
      );
      final initial = CharacterSession.fromCharacter(rogue);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([1, 3, 5]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: rogue,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(
        tester,
        find.byKey(ValueKey('attack-attacks-${blade.actionKey}')),
      );
      final resource = find.byKey(
        const ValueKey('resource-$strokeOfLuckResourceId-1'),
      );
      await helpers.tap(tester, resource);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[strokeOfLuckResourceId], 1);
      await helpers.tap(tester, resource);
      await helpers.tap(tester, find.text('Use on this failed test'));
      expect(session.characterState.resourceValues[strokeOfLuckResourceId], 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 1);

      await helpers.tap(
        tester,
        find.byKey(ValueKey('damage-attacks-${blade.actionKey}')),
      );
      expect(dice.index, 3);
      expect(
        session.timeline.any(
          (event) => event.title.contains('Shortsword Critical Damage'),
        ),
        isTrue,
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      final rested = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: rogue,
        currentState: session.characterState,
      );
      expect(rested.updatedState.resourceValues[strokeOfLuckResourceId], 1);
    },
  );
}
