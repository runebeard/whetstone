import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' show tap;
import 'quick_paladin_progression_test.dart' show buildPaladin;

void main() {
  test('Blessed Warrior swaps are earned only from Paladin levels', () {
    final base = buildPaladin(2);
    const pair = {'Guidance', 'Sacred Flame'};
    expect(
      () => chooseBlessedWarrior(buildPaladin(1), pair),
      throwsArgumentError,
    );
    final chosen = chooseBlessedWarrior(base, pair);
    expect(chosen.blessedWarriorCantrips, pair);
    expect(blessedWarriorReplacements(chosen), 0);
    final otherClass = chosen.copyWith(
      level: 3,
      additionalClassLevels: {'Fighter': 1},
    );
    expect(blessedWarriorReplacements(otherClass), 0);
    final advanced = Character.fromJson(otherClass.copyWith(level: 5).toJson());
    expect(blessedWarriorReplacements(advanced), 2);
    expect(
      () => chooseBlessedWarrior(advanced, {'Light', 'Spare the Dying'}),
      throwsArgumentError,
    );
    final replaced = chooseBlessedWarrior(advanced, {'Guidance', 'Light'});
    expect(blessedWarriorReplacements(replaced), 1);
    final grants = replaced.spells.where(
      (spell) => spell.id.startsWith(blessedWarriorSpellPrefix),
    );
    expect(grants.map((spell) => spell.name).toSet(), {'Guidance', 'Light'});
    expect(
      grants.every(
        (spell) => spell.level == 0 && spell.castingAbility == Ability.charisma,
      ),
      isTrue,
    );
    expect(
      replaced.spells.where((spell) => spell.id == divineSmiteSpellId),
      hasLength(1),
    );
  });

  testWidgets('Profile confirms the style and pins its two granted cantrips', (
    tester,
  ) async {
    var character = buildPaladin(2);
    var session = CharacterSession.fromCharacter(character);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Profile'));
    final option = find.text('Blessed Warrior · Choose cantrips');
    await tap(tester, option);
    final save = find.widgetWithText(
      FilledButton,
      'Save Blessed Warrior cantrips',
    );
    await tap(tester, find.byKey(const ValueKey('blessed-warrior-Guidance')));
    await tap(
      tester,
      find.byKey(const ValueKey('blessed-warrior-Sacred Flame')),
    );
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tap(tester, find.byKey(const ValueKey('blessed-warrior-style')));
    await tap(tester, save);
    expect(character.blessedWarriorCantrips, {'Guidance', 'Sacred Flame'});
    expect(
      session.characterState.pinnedActionKeys.where(
        (key) => key.contains(blessedWarriorSpellPrefix),
      ),
      hasLength(2),
    );
    expect(
      character.spells
          .singleWhere((spell) => spell.name == 'Sacred Flame')
          .castingAbility,
      Ability.charisma,
    );
    await tap(tester, option);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tap(tester, find.text('Cancel'));
  });
}
