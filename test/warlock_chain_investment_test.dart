import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_warlock_progression_test.dart' show buildWarlock;

void main() {
  const chain = WarlockInvocation.pactOfTheChain;
  const investment = WarlockInvocation.investmentOfTheChainMaster;
  test('Investment requires Pact of the Chain at Warlock level five', () {
    final base = buildWarlock(5);
    expect(availableWarlockInvocations(base), isNot(contains(investment)));
    final c = base.copyWith(features: [...base.features, chain.feature]);
    expect(
      availableWarlockInvocations(c.copyWith(level: 4)),
      isNot(contains(investment)),
    );
    expect(availableWarlockInvocations(c), contains(investment));
    expect(
      warlockInvocationAlternatives(c, replacing: chain),
      isNot(contains(investment)),
    );
  });

  testWidgets(
    'invested summon keeps its speed and tracks separate commands and protection',
    (tester) async {
      final base = buildWarlock(5);
      final c = withBuiltInSpellGrants(
        base.copyWith(
          features: [...base.features, chain.feature, investment.feature],
          initiallyPinnedActionKeys: {'spell:${chain.spellId}'},
        ),
      );
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
        srdFamiliars: [SrdFamiliar.create('manual-rat', 'Rat')],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> chooseFamiliar() async {
        await tap(tester, find.text('Find Familiar').first);
        await tap(tester, find.text('Cast at Will'));
        await tap(
          tester,
          find.byKey(const ValueKey('summon-pact-familiar-Slaad Tadpole')),
        );
      }

      await chooseFamiliar();
      await tap(tester, find.text('Cancel'));
      expect(session.srdFamiliars.single.id, 'manual-rat');
      expect(session.usedCombatActions, isEmpty);
      await chooseFamiliar();
      await tap(tester, find.text('Swim 40 ft.'));
      final slots = initial.characterState.resourceValues[spellSlotId(3)];
      expect(session.characterState.resourceValues[spellSlotId(3)], slots);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(
        session.srdFamiliars.last.pactMovement,
        PactFamiliarMovement.swimming,
      );
      await tap(
        tester,
        find.byKey(const ValueKey('familiar-card-pact-of-the-chain')),
      );
      expect(find.textContaining('Investment · Swim 40 ft.'), findsOneWidget);

      final command = find.widgetWithText(
        TextButton,
        'Command familiar · Bonus Action',
      );
      await tap(tester, command);
      await tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      await tap(tester, command);
      await tap(tester, find.text('Confirm command'));
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(tester.widget<TextButton>(command).onPressed, isNull);

      final damage = find.text('Resolve familiar damage');
      Future<void> enterDamage() async {
        await tap(tester, damage);
        await tester.enterText(find.byType(TextField), '5');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await enterDamage();
      await tap(tester, find.text('Cancel'));
      expect(session.srdFamiliars.last.hitPoints.current, 7);
      await enterDamage();
      await tap(tester, find.text('Use Reaction · 2 damage'));
      expect(session.srdFamiliars.last.hitPoints.current, 5);
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
        CombatActionCost.reaction,
      });
      expect(session.srdFamiliars.first.hitPoints.current, 1);
      final restored = CharacterSession.fromJson(session.toJson());
      expect(
        restored.srdFamiliars.last.pactMovement,
        PactFamiliarMovement.swimming,
      );
      expect(restored.srdFamiliars.last.hitPoints.current, 5);
      expect(restored.usedCombatActions, session.usedCombatActions);
    },
  );
}
