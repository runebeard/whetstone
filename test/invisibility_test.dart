import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'barbarian_frenzy_test.dart' show blade, tap;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final slot in [2, 3]) {
    testWidgets('Self Invisibility in slot $slot ends after an attack roll', (
      tester,
    ) async {
      final invisible = beta5ReferenceSpell(
        'Invisibility',
        id: 'invisibility',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Ranger',
        level: 14,
        weapons: [blade],
        spells: [invisible],
        initiallyPinnedActionKeys: {blade.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          concentrationSpellId: invisible.id,
          concentrationSlotLevel: slot,
          concentrationTurnsRemaining: 600,
          activeConditions: {naturesVeilCondition},
          conditionTurns: {naturesVeilCondition: 2},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 16, 1]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Concentration: Invisibility'));
      await tap(
        tester,
        find.text(
          slot == 3
              ? 'Track yourself and other targets'
              : 'Track Invisibility on yourself',
        ),
      );
      expect(session.characterState.hasSelfInvisibilityFor(character), isTrue);

      await tap(tester, find.text('⚡ Init'));
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('initiative-die-result')))
            .data,
        '16',
      );
      await tap(tester, find.text('Close'));
      expect(dice.index, 2);
      await tap(
        tester,
        find.byKey(ValueKey('attack-attacks-${blade.actionKey}')),
      );
      expect(dice.index, 3);
      expect(session.characterState.hasSelfInvisibilityFor(character), isFalse);
      expect(
        session.characterState.activeConditions,
        contains(naturesVeilCondition),
      );
      final saved = CharacterSession.fromJson(session.toJson());
      expect(
        saved.characterState.concentrationSpellId,
        slot == 3 ? invisible.id : null,
      );
      expect(
        saved.characterState.concentrationTarget,
        slot == 3 ? 'Other targets · Self ended' : null,
      );
      expect(
        saved.timeline.any((event) => event.title == 'Your Invisibility ended'),
        isTrue,
      );
    });
  }
}
