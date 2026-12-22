import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/epic_boon.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  const weapon = Weapon(
    id: 'boon-staff',
    name: 'Boon Staff',
    attackModifier: 7,
    damage: '1d6',
    damageFormula: '1d6',
    damageType: 'bludgeoning',
  );

  testWidgets('Peerless Aim is optional and recharges on the next turn', (
    tester,
  ) async {
    final c = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 19,
      epicBoon: EpicBoon.combatProwess,
      epicBoonAbility: Ability.strength,
      weapons: [weapon],
      initiallyPinnedActionKeys: {weapon.actionKey},
    );
    var s = lucky.sessionFor(c, combat: true);
    final dice = SequenceDiceRoller([1]);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('attack-attacks-weapon:boon-staff')),
    );
    await helpers.tap(tester, find.byTooltip('Peerless Aim'));
    await helpers.tap(tester, find.text('Cancel'));
    expect(
      s.characterState.hasTimedCondition(boonPeerlessAimUsedCondition),
      isFalse,
    );
    await helpers.tap(tester, find.byTooltip('Peerless Aim'));
    await helpers.tap(tester, find.text('Turn miss into hit'));
    expect(
      s.characterState.hasTimedCondition(boonPeerlessAimUsedCondition),
      isTrue,
    );
    expect(s.usedCombatActions, {CombatActionCost.action});
    expect(
      s.timeline.any((event) => event.title.contains('Miss becomes hit')),
      isTrue,
    );
    expect(dice.index, 1);
    await lucky.show(tester, c, s, dice, (value) => s = value);
    expect(find.byTooltip('Peerless Aim'), findsNothing);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(find.byTooltip('Peerless Aim'), findsOneWidget);
  });

  testWidgets(
    'Blink Steps follows the completed Attack action and spends no movement',
    (tester) async {
      final c = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        level: 19,
        epicBoon: EpicBoon.dimensionalTravel,
        epicBoonAbility: Ability.dexterity,
        weapons: [weapon],
        initiallyPinnedActionKeys: {weapon.actionKey},
      );
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([12, 13, 14]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      final attack = find.byKey(
        const ValueKey('attack-attacks-weapon:boon-staff'),
      );
      await helpers.tap(tester, attack);
      expect(find.byTooltip('Blink Steps'), findsNothing);
      await helpers.tap(tester, attack);
      expect(find.byTooltip('Blink Steps'), findsNothing);
      await helpers.tap(tester, attack);
      expect(find.byTooltip('Blink Steps'), findsOneWidget);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Blink Steps'));
      await tester.enterText(find.byType(TextField), '20');
      await helpers.tap(tester, find.text('Save'));
      expect(
        s.characterState.hasTimedCondition(boonBlinkStepsReadyCondition),
        isFalse,
      );
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.turnMovement?.spentFeet ?? 0, 0);
      expect(
        s.timeline.any((event) => event.title.contains('Teleported 20 ft.')),
        isTrue,
      );
      expect(find.byTooltip('Blink Steps'), findsNothing);
    },
  );
  testWidgets('Blink Steps follows Magic actions and expires on a new turn', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Dimension Door',
      id: 'door',
      castingAbility: Ability.intelligence,
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
      level: 19,
      epicBoon: EpicBoon.dimensionalTravel,
      epicBoonAbility: Ability.intelligence,
      spells: [spell],
      resources: fullCasterSlots(19),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var s = lucky.sessionFor(c, combat: true);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await helpers.tap(tester, find.text('Dimension Door').first);
    await helpers.tap(tester, find.text('Cast'));
    await tester.enterText(find.byType(TextField).first, 'Bridge');
    await tester.enterText(find.byType(TextField).last, '100');
    await helpers.tap(tester, find.text('Confirm destination'));
    final initial = s.characterState.resourceValues[spellSlotId(4)]!;
    await helpers.tap(tester, find.text('Level 4 · $initial remaining'));
    expect(find.byTooltip('Blink Steps'), findsOneWidget);
    await helpers.tap(tester, find.byTooltip('Blink Steps'));
    await tester.enterText(find.byType(TextField), '31');
    await helpers.tap(tester, find.text('Save'));
    expect(find.byTooltip('Blink Steps'), findsOneWidget);
    await helpers.tap(tester, find.text('Next Turn'));
    expect(find.byTooltip('Blink Steps'), findsNothing);
    expect(s.characterState.resourceValues[spellSlotId(4)], initial - 1);
  });
}
