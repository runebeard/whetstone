import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/skill_tile.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Pass without Trace adds ten to Stealth during concentration only',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Pass without Trace',
        id: 'pass-without-trace',
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 3,
        spells: [spell],
        resources: fullCasterSlots(3),
      );
      var session = CharacterSession.fromCharacter(character);
      final dice = SequenceDiceRoller([5, 5, 5]);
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
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(spell.name));
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(session.characterState.resourceValues[spellSlotId(2)], 1);

      session = CharacterSession.fromJson(session.toJson());
      await tester.pumpWidget(app(1));
      await tester.pumpAndSettle();
      Finder skill(String id) => find.byWidgetPredicate(
        (widget) => widget is SkillTile && widget.check.skill.id == id,
      );
      final stealth = tester.widget<SkillTile>(skill('stealth')).check.modifier;
      await helpers.tap(tester, skill('stealth'));
      expect(session.timeline.first.title, 'Stealth: ${5 + stealth + 10}');
      expect(session.timeline.first.detail, contains('Pass without Trace +10'));

      await helpers.tap(tester, skill('acrobatics'));
      expect(
        session.timeline.first.detail ?? '',
        isNot(contains('Pass without Trace')),
      );
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Pass without Trace'),
      );
      await helpers.tap(tester, find.text('End Concentration'));
      await helpers.tap(tester, skill('stealth'));
      expect(session.timeline.first.title, 'Stealth: ${5 + stealth}');
    },
  );
}
