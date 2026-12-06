import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_warlock_progression_test.dart' as warlock;
import 'support/sequence_dice_roller.dart';

void main() {
  test('invocation options enforce the level-one prerequisites and cap', () {
    final first = warlock.buildWarlock(1);
    expect(availableWarlockInvocations(first), [
      WarlockInvocation.eldritchMind,
      WarlockInvocation.armorOfShadows,
      WarlockInvocation.pactOfTheChain,
    ]);
    final withSelections = first.copyWith(
      features: [
        ...first.features,
        WarlockInvocation.mistyVisions.feature,
        WarlockInvocation.eldritchMind.feature,
        WarlockInvocation.armorOfShadows.feature,
      ],
    );
    expect(knownWarlockInvocations(withSelections), {
      WarlockInvocation.eldritchMind,
    });
    expect(availableWarlockInvocations(withSelections), isEmpty);
  });

  testWidgets(
    'invocation choices persist, cast at will, and aid concentration',
    (tester) async {
      var character = warlock.buildWarlock(3);
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller([2, 18]);
      Future<void> open({required bool combat}) async {
        await tester.pumpWidget(const SizedBox());
        session = CharacterSession(
          characterState: session.characterState.copyWith(
            pinnedActionKeys: character.initiallyPinnedActionKeys,
          ),
          inventory: session.inventory,
          archivedInventory: session.archivedInventory,
          isInCombat: combat,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              diceRoller: dice,
              onCharacterChanged: (value) => character = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open(combat: false);
      await helpers.tap(tester, find.text('Profile'));
      final choose = find.text('Eldritch Invocations · Choose');
      for (final invocation in [
        'Eldritch Mind',
        'Armor of Shadows',
        'Misty Visions',
      ]) {
        await quick.scrollTap(tester, choose);
        await helpers.tap(tester, find.text(invocation).last);
      }
      expect(choose, findsNothing);
      final armor = character.spells.singleWhere(
        (s) => s.id == WarlockInvocation.armorOfShadows.spellId,
      );
      final image = character.spells.singleWhere(
        (s) => s.id == WarlockInvocation.mistyVisions.spellId,
      );
      character = Character.fromJson(
        character
            .copyWith(
              initiallyPinnedActionKeys: {armor.actionKey, image.actionKey},
            )
            .toJson(),
      );

      await open(combat: true);
      await helpers.tap(tester, find.text('Mage Armor').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.text('Mage Armor').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      await helpers.tap(tester, find.text('Cast on yourself'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);

      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Silent Image').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      expect(session.characterState.concentrationSpellId, image.id);
      expect(session.characterState.concentrationTurnsRemaining, 100);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '4');
      await helpers.tap(tester, find.text('🗡 Damage'));
      await helpers.tap(tester, find.text('Roll Save'));
      expect(dice.index, 2);
      expect(session.characterState.concentrationSpellId, image.id);
    },
  );
}
