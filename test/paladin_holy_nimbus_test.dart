import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_capstone_test.dart' show quickTwenty;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('Holy Nimbus tracks its aura, own use and exact slot recharge', (
    tester,
  ) async {
    final paladin = quickTwenty(BuiltInClass.paladin);
    final initial = CharacterSession.fromCharacter(paladin);
    var session = CharacterSession(
      characterState: initial.characterState,
      inventory: initial.inventory,
      archivedInventory: [],
      isInCombat: true,
    );
    final roller = SequenceDiceRoller([3, 13]);
    Widget app() => MaterialApp(
      home: CharacterOverview(
        character: paladin,
        initialSession: session,
        diceRoller: roller,
        onCharacterChanged: (_) {},
        onSessionChanged: (value) => session = value,
      ),
    );
    Finder pool(int count) =>
        find.byKey(ValueKey('resource-$holyNimbusResourceId-$count'));
    const activate = 'Activate Holy Nimbus · Bonus Action';
    const restore = 'Spend a level 5 slot to restore use';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tap(tester, pool(1));
    expect(find.text(restore), findsNothing);
    await tap(tester, find.text('Close'));
    expect(session.usedCombatActions, isEmpty);
    await tap(tester, pool(1));
    await tap(tester, find.text(activate));
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(session.characterState.conditionTurns[holyNimbusCondition], 100);
    expect(session.characterState.resourceValues[holyNimbusResourceId], 0);

    session = CharacterSession.fromJson(session.toJson());
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final charisma = paladin.abilityModifierFor(Ability.charisma);
    final damage = charisma + paladin.proficiencyBonus;
    await tap(tester, pool(0));
    expect(find.text('Holy Nimbus Active'), findsOneWidget);
    expect(find.text(activate), findsNothing);
    await tap(
      tester,
      find.text('Confirm enemy starts in aura · $damage Radiant damage'),
    );
    expect(session.timeline.first.title, 'Holy Nimbus damage: $damage');
    expect(roller.index, 0);

    await tap(tester, find.byTooltip('Wisdom saving throw'));
    await tap(tester, find.text('Save against a Fiend or Undead'));
    final ordinary = find.text('Ordinary save');
    if (ordinary.evaluate().isNotEmpty) await tap(tester, ordinary);
    final save = paladin.savingThrowFor(Ability.wisdom).modifier;
    expect(
      session.timeline.first.title,
      'Wisdom Save: ${13 + save + charisma.clamp(1, 99)}',
    );
    expect(session.timeline.first.detail, contains('Holy Ward'));
    expect(roller.index, 2);

    final slot = spellSlotId(5);
    final levelFiveBefore = session.characterState.resourceValues[slot]!;
    final levelFourBefore =
        session.characterState.resourceValues[spellSlotId(4)];
    await tap(tester, pool(0));
    await tap(tester, find.text(restore));
    expect(session.characterState.resourceValues[slot], levelFiveBefore - 1);
    expect(
      session.characterState.resourceValues[spellSlotId(4)],
      levelFourBefore,
    );
    expect(session.characterState.resourceValues[holyNimbusResourceId], 1);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});

    await tap(tester, pool(1));
    await tap(tester, find.text('End Holy Nimbus'));
    expect(
      session.characterState.activeConditions,
      isNot(contains(holyNimbusCondition)),
    );
    await tap(tester, find.text('Next Turn'));
    await tap(tester, pool(1));
    await tap(tester, find.text(activate));
    for (final (type, recovered) in [
      (RestType.shortRest, 0),
      (RestType.longRest, 1),
    ]) {
      final rested = RestPlan.forCharacter(
        type: type,
        character: paladin,
        currentState: session.characterState,
      ).updatedState;
      expect(rested.activeConditions, isNot(contains(holyNimbusCondition)));
      expect(rested.resourceValues[holyNimbusResourceId], recovered);
    }
  });
}
