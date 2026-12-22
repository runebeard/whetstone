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
    'Push confirms a target and bounded distance without another attack or action',
    (tester) async {
      const hammer = Weapon(
        id: 'hammer',
        name: 'Warhammer',
        attackModifier: 6,
        damage: '1d8 + 3',
        damageFormula: '1d8 + 3',
        damageType: 'Bludgeoning',
        mastery: WeaponMastery.push,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 5,
        weapons: [hammer],
        initiallyPinnedActionKeys: {hammer.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([14, 15]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      final attack = find.byKey(const ValueKey('attack-attacks-weapon:hammer'));
      await helpers.tap(tester, attack);
      await tester.enterText(find.byType(TextField).first, 'Gatekeeper');
      await tester.enterText(find.byType(TextField).last, '11');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Attack hit'),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextField).last, '7');
      await helpers.tap(tester, find.text('Attack hit'));
      expect(session.timeline.first.title, 'Warhammer · Push');
      expect(session.timeline.first.detail, contains('Gatekeeper'));
      expect(session.timeline.first.detail, contains('7 ft.'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.attackActionAttacksRemaining, 1);
      expect(session.targetMasteryEffects, isEmpty);
      await helpers.tap(tester, attack);
      await tester.enterText(find.byType(TextField).last, '0');
      await helpers.tap(tester, find.text('Attack hit'));
      expect(session.timeline.first.detail, contains('No forced movement'));
      expect(session.attackActionAttacksRemaining, 0);
      expect(dice.index, 2);
    },
  );
}
