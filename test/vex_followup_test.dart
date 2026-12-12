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
