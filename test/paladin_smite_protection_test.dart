import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/ac_box.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_capstone_test.dart' show quickTwenty;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('Divine Smite grants Half Cover until the next turn', (
    tester,
  ) async {
    var character = quickTwenty(BuiltInClass.paladin);
    final smite = character.spells.singleWhere(
      (spell) => spell.id == divineSmiteSpellId,
    );
    character = character.copyWith(
      initiallyPinnedActionKeys: {smite.actionKey},
    );
    final initial = CharacterSession.fromCharacter(character);
    var session = CharacterSession(
      characterState: initial.characterState,
      inventory: initial.inventory,
      archivedInventory: [],
      isInCombat: true,
    );
    final roller = SequenceDiceRoller([4, 5, 8, 8, 8]);
    final baseAc = session.characterState.armourClass;
    Widget app() => MaterialApp(
      home: CharacterOverview(
        character: character,
        initialSession: session,
        diceRoller: roller,
        onCharacterChanged: (value) => character = value,
        onSessionChanged: (value) => session = value,
      ),
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final ac = find.byType(AcBox);
    expect(tester.widget<AcBox>(ac).armourClass, baseAc);

    Future<void> openFreeCast() async {
      await tap(tester, find.text('Divine Smite').first);
      await tap(tester, find.text('Use Free Cast').last);
    }

    await openFreeCast();
    await tap(tester, find.text('Cancel').last);
    expect(
      session.characterState.activeConditions,
      isNot(contains(smiteOfProtectionCondition)),
    );
    await openFreeCast();
    await tap(tester, find.text('Hit'));
    expect(
      session.characterState.conditionTurns[smiteOfProtectionCondition],
      1,
    );
    expect(tester.widget<AcBox>(ac).armourClass, baseAc + 2);
    expect(session.characterState.armourClass, baseAc);

    session = CharacterSession.fromJson(session.toJson());
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(tester.widget<AcBox>(ac).armourClass, baseAc + 2);
    final aura = character.abilityModifierFor(Ability.charisma).clamp(1, 99);
    Future<void> expectSave(Ability ability, int bonus) async {
      await tap(tester, find.byTooltip('${ability.label} saving throw'));
      final ordinary = find.text('Ordinary save');
      if (ordinary.evaluate().isNotEmpty) await tap(tester, ordinary);
      final modifier = character.savingThrowFor(ability).modifier;
      expect(
        session.timeline.first.title,
        '${ability.label} Save: ${8 + modifier + aura + bonus}',
      );
    }

    await expectSave(Ability.dexterity, 2);
    await expectSave(Ability.constitution, 0);
    await tap(tester, find.text('Next Turn'));
    expect(
      session.characterState.activeConditions,
      isNot(contains(smiteOfProtectionCondition)),
    );
    expect(tester.widget<AcBox>(ac).armourClass, baseAc);
    await expectSave(Ability.dexterity, 0);
  });

  test('Cover adds a live Dexterity bonus after minima and aura bonuses', () {
    final character = quickTwenty(BuiltInClass.paladin).copyWith(
      saveModifierMinimums: {Ability.dexterity: 12},
      savingThrowBonus: 3,
      dexteritySavingThrowBonus: 2,
    );
    expect(character.savingThrowFor(Ability.dexterity).modifier, 17);
    expect(Character.fromJson(character.toJson()).dexteritySavingThrowBonus, 0);
  });
}
