import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

const vex = Weapon(
  id: 'vex',
  name: 'Shortsword',
  attackModifier: 4,
  damage: '1d6',
  damageFormula: '1d6',
  mastery: WeaponMastery.vex,
);
const other = Weapon(
  id: 'other',
  name: 'Plain blade',
  attackModifier: 4,
  damage: '1d6',
  damageFormula: '1d6',
);

void main() {
  final character = seedCharacters.first.copyWith(
    characterClass: 'Fighter',
    level: 5,
    weapons: [vex, other],
    initiallyPinnedActionKeys: {vex.actionKey, other.actionKey},
  );

  for (final expires in [false, true]) {
    testWidgets(
      'Studied Attacks shares a named follow-up with Vex · expires=$expires',
      (tester) async {
        final fighter = character.copyWith(level: 13);
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(fighter),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          vexTargets: const {'gatekeeper': 2},
        );
        final dice = SequenceDiceRoller([4, 5, 18]);
        Widget app(int generation) => MaterialApp(
          home: CharacterOverview(
            key: ValueKey(generation),
            character: fighter,
            initialSession: session,
            diceRoller: dice,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        );
        final attack = find.byKey(
          ValueKey('attack-attacks-${other.actionKey}'),
        );
        final record = find.text('Studied Attacks · Record miss');
        final choose = find.text('Studied Attacks · Choose target');
        await tester.pumpWidget(app(0));
        await tester.pumpAndSettle();
        expect(record, findsNothing);
        await helpers.tap(tester, attack);
        await helpers.tap(tester, record);
        await helpers.tap(tester, find.text('Track at table'));
        expect(session.studiedAttackTargets, isEmpty);
        expect(dice.index, 1);
        await helpers.tap(tester, record);
        await tester.enterText(find.byType(TextField), 'Gatekeeper');
        await helpers.tap(tester, find.text('Save target'));
        expect(session.studiedAttackTargets, {'Gatekeeper': 2});
        expect(session.attackActionAttacksRemaining, 2);

        await helpers.tap(tester, find.text('Next Turn'));
        expect(session.studiedAttackTargets, {'Gatekeeper': 2});
        await helpers.tap(tester, choose);
        await helpers.tap(
          tester,
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text('Gatekeeper'),
          ),
        );
        session = CharacterSession.fromJson(session.toJson());
        await tester.pumpWidget(app(1));
        await tester.pumpAndSettle();
        expect(find.text('Studied Attacks · Clear Gatekeeper'), findsOneWidget);
        if (expires) {
          await helpers.tap(tester, find.text('Next Turn'));
          expect(dice.index, 1);
          expect(choose, findsNothing);
        } else {
          await helpers.tap(tester, attack);
          expect(dice.index, 3);
          expect(session.timeline.first.title, 'Plain blade Attack: 22');
          expect(
            session.timeline.first.detail,
            contains('Studied Attacks · Gatekeeper'),
          );
          expect(session.timeline.first.detail, contains('Vex · gatekeeper'));
          expect(session.usedCombatActions, {CombatActionCost.action});
        }
        expect(session.studiedAttackTargets, isEmpty);
        expect(session.vexTargets, isEmpty);
        expect(session.armedStudiedAttackTarget, isNull);
      },
    );
  }

  testWidgets('confirmed Vex persists and applies to one selected follow-up', (
    tester,
  ) async {
    var session = CharacterSession(
      characterState: CharacterState.fromCharacter(character),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    final dice = SequenceDiceRoller([12, 4, 16, 8]);
    Widget app(int generation) => MaterialApp(
      home: CharacterOverview(
        key: ValueKey(generation),
        character: character,
        initialSession: session,
        diceRoller: dice,
        onCharacterChanged: (_) {},
        onSessionChanged: (value) => session = value,
      ),
    );
    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();
    await helpers.tap(
      tester,
      find.byKey(ValueKey('attack-attacks-${vex.actionKey}')),
    );
    await helpers.tap(tester, find.text('Hit and dealt damage'));
    await tester.enterText(find.byType(TextField), 'Bandit');
    await helpers.tap(tester, find.text('Save target'));
    expect(session.vexTargets, {'Bandit': 2});
    await helpers.tap(
      tester,
      find.byTooltip('Vex · Confirm next attack target'),
    );
    await helpers.tap(tester, find.text('Bandit'));
    expect(session.armedVexTarget, 'Bandit');

    session = CharacterSession.fromJson(session.toJson());
    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    await helpers.tap(
      tester,
      find.byKey(ValueKey('attack-attacks-${other.actionKey}')),
    );
    expect(dice.index, 3);
    expect(session.timeline.first.title, 'Plain blade Attack: 20');
    expect(session.timeline.first.detail, contains('Vex · Bandit'));
    expect(session.vexTargets, isEmpty);
    expect(session.armedVexTarget, isNull);
  });

  testWidgets(
    'Vex survives the start of the next turn and expires at its end',
    (tester) async {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        vexTargets: const {'Bandit': 2},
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
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.vexTargets, {'Bandit': 2});
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.vexTargets, isEmpty);
      expect(find.byTooltip('Vex · Confirm next attack target'), findsNothing);
    },
  );
}
