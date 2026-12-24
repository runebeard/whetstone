import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'metamagic_test.dart' as magic;

const swift = Spell(
  id: 'swift',
  name: 'Swift Ward',
  level: 1,
  prepared: true,
  castingTime: 'Bonus Action',
  summary: 'A ward.',
);
const guard = Spell(
  id: 'guard',
  name: 'Guard',
  level: 1,
  prepared: true,
  castingTime: 'Reaction',
  summary: 'A reaction.',
);

void main() {
  for (final first in [swift, magic.ward, magic.burst, magic.ray]) {
    testWidgets('one tracked casting slot per turn after ${first.name}', (
      tester,
    ) async {
      final next = first == swift ? magic.ward : swift;
      final spells = [first, next];
      final c = magic.sorcerer().copyWith(
        spells: spells,
        initiallyPinnedActionKeys: {for (final s in spells) s.actionKey},
      );
      var session = CharacterSession(
        characterState: CharacterSession.fromCharacter(c).characterState,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              key: UniqueKey(),
              character: c,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> cast(Spell spell) async {
        await helpers.tap(tester, find.text(spell.name).first);
        if (find.text('Cast').evaluate().isNotEmpty) {
          await helpers.tap(tester, find.text('Cast').last);
        }
      }

      await open();
      await cast(first);
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.castingSlotSpentThisTurn, isFalse);
      await cast(first);
      await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
      expect(session.castingSlotSpentThisTurn, isTrue);
      final costs = session.usedCombatActions;
      session = CharacterSession.fromJson(session.toJson());
      await open();
      await cast(next);
      expect(find.textContaining('already spent a spell slot'), findsOneWidget);
      expect(session.characterState.resourceValues[spellSlotId(1)], 3);
      expect(session.usedCombatActions, costs);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.castingSlotSpentThisTurn, isFalse);
      await cast(next);
      await helpers.tap(tester, find.text('Level 1 · 3 remaining'));
      expect(session.characterState.resourceValues[spellSlotId(1)], 2);
    });
  }

  for (final reactionFirst in [true, false]) {
    testWidgets(
      'off-turn reaction does not share the casting limit, first=$reactionFirst',
      (tester) async {
        final character = magic.sorcerer().copyWith(
          spells: [guard, swift],
          initiallyPinnedActionKeys: {guard.actionKey, swift.actionKey},
        );
        var session = CharacterSession(
          characterState: CharacterSession.fromCharacter(
            character,
          ).characterState,
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final (index, spell)
            in (reactionFirst ? [guard, swift] : [swift, guard]).indexed) {
          await helpers.tap(tester, find.text(spell.name).first);
          await helpers.tap(tester, find.text('Cast').last);
          final option = find.text('Level 1 · ${4 - index} remaining');
          if (spell == guard) {
            if (!reactionFirst) {
              await helpers.tap(tester, option);
              expect(find.text('Guard slot level'), findsOneWidget);
            }
            await helpers.tap(tester, find.text('Another creature’s turn'));
          }
          await helpers.tap(tester, option);
          expect(
            session.castingSlotSpentThisTurn,
            spell != guard || !reactionFirst,
          );
          expect(
            session.levelledSpellCastThisTurn,
            spell != guard || !reactionFirst,
          );
        }
        expect(session.usedCombatActions, {
          CombatActionCost.reaction,
          CombatActionCost.bonusAction,
        });
        expect(session.characterState.resourceValues[spellSlotId(1)], 2);
      },
    );
  }
}
