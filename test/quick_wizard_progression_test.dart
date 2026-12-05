import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;

const wizard = BuiltInClass.wizard;

void main() {
  test(
    'Evoker starts at levels six through eighteen with level-legal book entries',
    () {
      final origin = quickOrigin(wizard);
      for (final (level, prepared) in [
        (6, 10),
        (7, 11),
        (8, 12),
        (9, 14),
        (10, 15),
        (11, 16),
        (12, 16),
        (13, 17),
        (14, 18),
        (15, 19),
        (16, 21),
        (17, 22),
        (18, 23),
      ]) {
        final book = quickDefaultSpells(
          wizard,
          origin,
          1,
          4 + 2 * level,
          startingLevel: level,
        );
        final savant = <String>[];
        final tier = (level + 1) ~/ 2;
        for (var index = 0; index < tier; index++) {
          savant.add(
            quickWizardSavantOptions(
              origin,
              level,
              selectionIndex: index,
            ).firstWhere(
              (name) => !book.contains(name) && !savant.contains(name),
            ),
          );
        }
        final cantripCount = level >= 10 ? 5 : 4;
        final character = buildQuickCharacter(
          selected: wizard,
          origin: origin,
          scores: quickScores(wizard),
          skills: quickClassSkills(wizard, origin),
          cantrips: quickDefaultSpells(wizard, origin, 0, cantripCount),
          spells: book,
          savantSpells: savant,
          startingLevel: level,
          subclass: wizard.basicRulesSubclass,
          abilityIncreases: [
            Ability.intelligence,
            Ability.intelligence,
            if (level >= 8) ...[Ability.constitution, Ability.constitution],
            if (level >= 12) ...[Ability.wisdom, Ability.wisdom],
            if (level >= 16) ...[Ability.dexterity, Ability.dexterity],
          ],
          name: 'Evoker $level',
          id: 'evoker-$level',
        );
        final owned = Character.fromJson(
          character.toJson(),
        ).spells.where((spell) => spell.id.startsWith('whetstone:quick:'));
        expect(
          owned.where((s) => s.level == 0).length,
          cantripCount,
          reason: 'Level $level',
        );
        expect(
          owned.where((s) => s.level > 0).length,
          book.length + tier,
          reason: 'Level $level',
        );
        expect(
          owned.where((s) => s.level > 0 && s.prepared).length,
          prepared,
          reason: 'Level $level',
        );
        expect(
          owned.where((s) => s.level == tier),
          isNotEmpty,
          reason: 'Level $level',
        );
        expect(character.resources.map(spellSlotLevel), contains(tier));
        for (final (index, name) in savant.indexed) {
          final spell = owned.singleWhere((s) => s.name == name);
          expect(spell.level, lessThanOrEqualTo(index < 2 ? 2 : index + 1));
        }
      }
    },
  );

  test(
    'Evoker five gains two ordinary third-level choices and one new Savant spell',
    () {
      final origin = quickOrigin(wizard);
      final ordinary = quickDefaultSpells(
        wizard,
        origin,
        1,
        14,
        startingLevel: 5,
      );
      final lower = quickWizardSavantOptions(
        origin,
        5,
      ).where((name) => !ordinary.contains(name)).take(2).toList();
      final valid = [...lower, 'Lightning Bolt'];
      Character attempt(List<String> choices) => buildQuickCharacter(
        selected: wizard,
        origin: origin,
        scores: quickScores(wizard),
        skills: quickClassSkills(wizard, origin),
        cantrips: quickDefaultSpells(wizard, origin, 0, 4),
        spells: ordinary,
        savantSpells: choices,
        name: 'Evoker Five',
        id: 'evoker-five',
        startingLevel: 5,
        subclass: wizard.basicRulesSubclass,
        abilityIncreases: const [Ability.intelligence, Ability.constitution],
      );
      expect(() => attempt(lower), throwsArgumentError);
      expect(() => attempt(['Lightning Bolt', ...lower]), throwsArgumentError);
      final c = attempt(valid);
      final spells = c.spells.where(
        (s) => s.level > 0 && s.id.startsWith('whetstone:quick:'),
      );
      expect(spells.length, 17);
      expect(spells.where((s) => s.prepared).length, 9);
      expect(spells.where((s) => s.level == 3).length, 3);
      expect(
        c.spells.singleWhere((s) => s.name == 'Lightning Bolt').prepared,
        isFalse,
      );
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 3).maximum, 2);
    },
  );
  testWidgets('Evoker Savant choices survive the detailed creator', (
    tester,
  ) async {
    Character? saved;
    await routes.open(
      tester,
      const QuickCharacterCreator(),
      (value) => saved = value,
    );
    await tester.enterText(find.byKey(const ValueKey('quick-name')), 'Evoker');
    await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
    await helpers.tap(tester, find.text('Wizard').last);
    await three.level(tester, 3, selected: 'wizard');
    await three.chooseSubclass(tester, wizard);
    final origin = quickOrigin(wizard);
    final book = quickDefaultSpells(wizard, origin, 1, 10, startingLevel: 3);
    final bonus = quickWizardSavantOptions(
      origin,
      3,
    ).where((name) => !book.contains(name)).take(2);
    for (final (i, name) in bonus.indexed) {
      final field = find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'quick-savant-$i-',
            ),
      );
      await quick.scrollTap(tester, field);
      await helpers.tap(tester, find.text(name).last);
    }
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-customize')),
    );
    for (var i = 0; i < 8; i++) {
      await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$i')));
    }
    await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
    final owned = saved!.spells.where(
      (spell) => spell.level > 0 && spell.id.startsWith('whetstone:quick:'),
    );
    expect(owned.length, 12);
    expect(owned.where((spell) => spell.prepared).length, 6);
    expect(owned.map((spell) => spell.name), containsAll(bonus));
  });
  test('Wizard two adds two book entries and prepares five', () {
    final origin = quickOrigin(wizard);
    final c = buildQuickCharacter(
      selected: wizard,
      origin: origin,
      scores: quickScores(wizard),
      skills: quickClassSkills(wizard, origin),
      cantrips: quickDefaultSpells(wizard, origin, 0, 3),
      spells: quickDefaultSpells(wizard, origin, 1, 8, startingLevel: 2),
      name: 'Wizard Two',
      id: 'wizard-two',
      startingLevel: 2,
    );
    final book = c.spells.where(
      (s) => s.level > 0 && s.id.startsWith('whetstone:quick:'),
    );
    expect(book.length, 8);
    expect(book.where((s) => s.prepared).length, 5);
    expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 1).maximum, 3);
  });
  test(
    'Wizard three has ten ordinary spells and two distinct Evocation Savant additions',
    () {
      final origin = quickOrigin(wizard);
      final book = quickDefaultSpells(wizard, origin, 1, 10, startingLevel: 3);
      final evocations = quickWizardSavantOptions(
        origin,
        3,
      ).where((n) => !book.contains(n)).toList();
      Character attempt(List<String> bonus, {List<String>? ordinary}) =>
          buildQuickCharacter(
            selected: wizard,
            origin: origin,
            scores: quickScores(wizard),
            skills: quickClassSkills(wizard, origin),
            cantrips: quickDefaultSpells(wizard, origin, 0, 3),
            spells: ordinary ?? book,
            savantSpells: bonus,
            subclass: wizard.basicRulesSubclass,
            name: 'Evoker',
            id: 'evoker',
            startingLevel: 3,
          );
      expect(() => attempt([]), throwsArgumentError);
      expect(
        () => attempt([evocations.first, evocations.first]),
        throwsArgumentError,
      );
      expect(
        () => attempt(['Invisibility', evocations.first]),
        throwsArgumentError,
      );
      final c = attempt(evocations.take(2).toList());
      final owned = c.spells.where(
        (s) => s.level > 0 && s.id.startsWith('whetstone:quick:'),
      );
      expect(owned.length, 12);
      expect(owned.where((s) => s.prepared).length, 6);
      expect(
        owned.where((s) => !s.prepared).map((s) => s.name),
        containsAll(evocations.take(2)),
      );
      expect(c.subclasses, {'Wizard': 'Evoker'});
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum, 2);
    },
  );
}
