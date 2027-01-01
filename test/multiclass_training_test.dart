import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_advancement.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;

void main() {
  testWidgets('advancing into Bard and Rogue requires distinct new skills', (
    tester,
  ) async {
    final fighter = seedCharacters.first.copyWith(
      characterClass: 'Fighter',
      level: 2,
      abilityScores: {
        ...seedCharacters.first.abilityScores,
        Ability.charisma: 14,
        Ability.dexterity: 14,
      },
      skillProficiencies: {'perception': SkillProficiency.expertise},
    );
    Character? updated;
    await routes.open(
      tester,
      CharacterAdvancement(character: fighter),
      (result) => updated = result,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '4',
    );
    await helpers.tap(tester, find.text('Additional class levels'));
    for (final type in ['bard', 'rogue']) {
      final field = find.byKey(ValueKey('advancement-class-$type'));
      await quick.scrollTap(tester, field);
      await tester.enterText(field, '1');
    }
    final save = find.byKey(const ValueKey('save-advancement'));
    await helpers.tap(tester, save);
    expect(updated, isNull);
    expect(
      find.text('Choose a new proficiency for multiclassing into Bard.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final bardChoice = find.byKey(
      const ValueKey('advancement-multiclass-skill-bard'),
    );
    await quick.scrollTap(tester, bardChoice);
    await tester.scrollUntilVisible(
      find.text('Stealth'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await helpers.tap(tester, find.text('Stealth').last);
    final rogueChoice = find.byKey(
      const ValueKey('advancement-multiclass-skill-rogue'),
    );
    final options = tester.widget<DropdownButton<String>>(rogueChoice).items!;
    expect(
      options.map((option) => option.value),
      isNot(contains('perception')),
    );
    expect(options.map((option) => option.value), isNot(contains('stealth')));
    expect(options.map((option) => option.value), isNot(contains('arcana')));
    await quick.scrollTap(tester, rogueChoice);
    await tester.scrollUntilVisible(
      find.text('Sleight of Hand'),
      140,
      scrollable: find.byType(Scrollable).last,
    );
    await helpers.tap(tester, find.text('Sleight of Hand').last);
    await helpers.tap(tester, save);
    expect(updated, isNull);
    expect(
      find.text('Choose a new musical instrument for Bard.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('advancement-multiclass-instrument-bard')),
    );
    await helpers.tap(tester, find.text('Drum').last);
    await helpers.tap(tester, find.byTooltip('Preview level-up'));
    final review = tester
        .widget<Text>(
          find.byKey(const ValueKey('advancement-dnd-level-grants')),
        )
        .data!
        .split('\n');
    for (final row in [
      'Skill proficiency · Stealth',
      'Skill proficiency · Sleight of Hand',
      'Tool proficiency · Drum',
      'Tool proficiency · Thieves’ Tools',
    ]) {
      expect(review.where((s) => s == row), hasLength(1), reason: row);
    }
    expect(review.join(), isNot(contains('Expertise · Perception')));
    expect(updated, isNull);
    await helpers.tap(tester, find.text('Back to choices'));
    await helpers.tap(tester, save);

    final advanced = updated!;
    expect(advanced.level, 4);
    expect(advanced.additionalClassLevels, {'Bard': 1, 'Rogue': 1});
    expect(advanced.currentHp, fighter.currentHp);
    final restored = PortableCharacterDocument.decode(
      PortableCharacterDocument(
        character: advanced,
        session: CharacterSession.fromCharacter(advanced),
      ).encode(),
    ).character;
    expect(restored.skillProficiencies, {
      'perception': SkillProficiency.expertise,
      'stealth': SkillProficiency.proficient,
      'sleight_of_hand': SkillProficiency.proficient,
    });
    expect(restored.toolProficiencies, containsAll(['Drum', 'Thieves’ Tools']));
    expect(
      restored.features
          .singleWhere(
            (feature) => feature.id == 'whetstone:multiclass-gear:rogue',
          )
          .summary,
      contains('Light armour'),
    );
    expect(
      restored.features.map((feature) => feature.id),
      containsAll([
        'whetstone:multiclass-skill:bard',
        'whetstone:multiclass-skill:rogue',
      ]),
    );

    updated = null;
    await routes.open(
      tester,
      CharacterAdvancement(character: restored),
      (result) => updated = result,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '5',
    );
    expect(bardChoice, findsNothing);
    expect(rogueChoice, findsNothing);
    await helpers.tap(tester, save);
    expect(updated!.skillProficiencies, restored.skillProficiencies);
    expect(updated!.toolProficiencies, restored.toolProficiencies);
  });
}
