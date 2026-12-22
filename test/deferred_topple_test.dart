import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Deferred Topple saves survive reload and resolve without another attack',
    (tester) async {
      const staff = Weapon(
        id: 'staff',
        name: 'Quarterstaff',
        attackModifier: 6,
        damage: '1d6 + 3',
        damageFormula: '1d6 + 3',
        damageType: 'Bludgeoning',
        mastery: WeaponMastery.topple,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
        weapons: [staff],
        initiallyPinnedActionKeys: {staff.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([13, 14]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      for (final target in ['Gatekeeper', '']) {
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('attack-attacks-weapon:staff')),
        );
        await helpers.tap(tester, find.text('Hit and force save'));
        if (target.isNotEmpty) {
          await tester.enterText(find.byType(TextField), target);
        }
        await helpers.tap(tester, find.text('Resolve later'));
      }
      final restored = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, restored, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.usedCombatActions, isEmpty);
      final menu = find.widgetWithText(OutlinedButton, 'Mastery targets');
      await helpers.tap(tester, menu);
      expect(
        find.textContaining('Resolve Topple save · Gatekeeper'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Resolve Topple save · Unnamed target'),
        findsOneWidget,
      );
      await helpers.tap(
        tester,
        find.textContaining('Resolve Topple save · Gatekeeper'),
      );
      await helpers.tap(tester, find.text('Resolve later'));
      await helpers.tap(tester, menu);
      await helpers.tap(
        tester,
        find.textContaining('Resolve Topple save · Gatekeeper'),
      );
      await helpers.tap(tester, find.text('Save failed · Prone'));
      expect(session.targetMasteryEffects['Gatekeeper'], {
        WeaponMastery.topple,
      });
      await helpers.tap(tester, menu);
      await helpers.tap(
        tester,
        find.textContaining('Resolve Topple save · Unnamed target'),
      );
      await tester.enterText(find.byType(TextField), 'Guard');
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.targetMasteryEffects.containsKey('Guard'), isFalse);
      await helpers.tap(tester, menu);
      expect(find.textContaining('Resolve Topple save ·'), findsNothing);
      await helpers.tap(tester, find.text('Close'));
      expect(session.usedCombatActions, isEmpty);
      expect(dice.index, 2);
    },
  );
}
