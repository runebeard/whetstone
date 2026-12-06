import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_warlock_progression_test.dart' show buildWarlock;

void main() {
  testWidgets(
    'Pact of the Chain summons without a slot and replaces one attack',
    (tester) async {
      var character = buildWarlock(
        3,
      ).copyWith(level: 8, additionalClassLevels: {'Fighter': 5});
      final initial = CharacterSession.fromCharacter(character);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        srdFamiliars: [SrdFamiliar.create('manual-rat', 'Rat')],
      );
      Widget app() => MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(tester, find.text('Profile'));
      await tap(tester, find.text('Eldritch Invocations · Choose'));
      await tap(tester, find.text('Pact of the Chain'));
      final spell = character.spells.singleWhere(
        (spell) => spell.id == WarlockInvocation.pactOfTheChain.spellId,
      );
      expect(spell.castingTime, 'Action');
      character = character.copyWith(
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      session = CharacterSession.fromJson({
        ...session.toJson(),
        'characterState': session.characterState
            .copyWith(pinnedActionKeys: {spell.actionKey})
            .toJson(),
        'isInCombat': true,
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final slots = session.characterState.resourceValues[spellSlotId(2)];
      expect(slots, 2);
      Future<void> openFamiliar() async {
        await tap(tester, find.text('Find Familiar').first);
        await tap(tester, find.text('Cast at Will'));
      }

      await openFamiliar();
      await tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(session.srdFamiliars.map((familiar) => familiar.id), [
        'manual-rat',
      ]);
      await openFamiliar();
      await tap(
        tester,
        find.byKey(const ValueKey('summon-pact-familiar-Slaad Tadpole')),
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(2)], slots);
      expect(session.srdFamiliars.map((familiar) => familiar.formName), [
        'Rat',
        'Slaad Tadpole',
      ]);
      final reloaded = CharacterSession.fromJson(session.toJson());
      expect(reloaded.srdFamiliars.last.hitPoints.current, 7);

      final attack = find.widgetWithText(
        OutlinedButton,
        'Pact familiar · Replace one attack',
      );
      expect(tester.widget<OutlinedButton>(attack).onPressed, isNull);
      await tap(tester, find.text('Next Turn'));
      await tap(tester, attack);
      await tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      await tap(tester, attack);
      await tap(tester, find.text('Replace one attack'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.attackActionAttacksRemaining, 1);
      expect(tester.widget<OutlinedButton>(attack).onPressed, isNull);
      expect(
        CharacterSession.fromJson(
          session.toJson(),
        ).pactFamiliarAttackUsedThisTurn,
        isTrue,
      );
      expect(
        session.timeline.first.detail,
        contains('Slaad Tadpole uses its Reaction'),
      );
    },
  );
}
