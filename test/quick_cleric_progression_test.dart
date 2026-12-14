import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;

const cleric = BuiltInClass.cleric;

void main() {
  testWidgets(
    'Life Cleric preparation preserves domain spells during rest and advancement',
    (tester) async {
      final origin = quickOrigin(cleric);
      final initial = buildQuickCharacter(
        selected: cleric,
        origin: origin,
        scores: quickScores(cleric),
        skills: quickClassSkills(cleric, origin),
        cantrips: quickDefaultSpells(cleric, origin, 0, 3),
        spells: quickDefaultSpells(cleric, origin, 1, 6, startingLevel: 3),
        startingLevel: 3,
        subclass: 'Life Domain',
        name: 'Life Cleric',
        id: 'prepared-life-cleric',
      );
      var current = initial;
      final domain = initial.spells
          .where((spell) => spell.isLifeDomainGrant)
          .map((spell) => spell.id)
          .toSet();
      final ordinary = initial.spells
          .where(
            (spell) => spell.prepared && spell.level > 0 && !spell.isClassGrant,
          )
          .toList();
      final fresh = preparedCatalogOptions(cleric, initial).firstWhere(
        (name) => !initial.spells.any((spell) => spell.name == name),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: initial,
            initialSession: CharacterSession.fromCharacter(initial),
            onCharacterChanged: (value) => current = value,
            onSessionChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Review prepared Cleric spells'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      final search = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      for (final name in [ordinary.first.name, fresh]) {
        await tester.enterText(search, name);
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.widgetWithText(CheckboxListTile, name));
      }
      await helpers.tap(tester, find.text('Save preparations'));
      expect(
        current.spells.any((spell) => spell.id == ordinary.first.id),
        isFalse,
      );
      expect(
        current.spells
            .singleWhere((spell) => spell.name == fresh)
            .castingAbility,
        Ability.wisdom,
      );
      expect(
        current.spells
            .where((spell) => spell.isLifeDomainGrant)
            .map((spell) => spell.id)
            .toSet(),
        domain,
      );

      Character? advanced;
      await routes.open(
        tester,
        CharacterAdvancement(character: current),
        (value) => advanced = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, find.text('Choose Cleric spell'));
      expect(find.text('Mass Healing Word · Level 3'), findsNothing);
      final spell = find.text('Spirit Guardians · Level 3');
      await tester.scrollUntilVisible(
        spell,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, spell);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(advanced?.levelInClass('Cleric'), 5);
      expect(
        advanced?.spells
            .singleWhere((spell) => spell.name == 'Spirit Guardians')
            .prepared,
        isTrue,
      );
      expect(
        advanced?.spells.where((spell) => domain.contains(spell.id)).length,
        domain.length,
      );
    },
  );

  testWidgets(
    'level-eight Life Cleric has fourth-level slots and can finish Blessed Strikes from Profile',
    (tester) async {
      final origin = quickOrigin(cleric);
      var c = buildQuickCharacter(
        selected: cleric,
        origin: origin,
        scores: quickScores(cleric),
        skills: quickClassSkills(cleric, origin),
        cantrips: quickDefaultSpells(cleric, origin, 0, 4),
        spells: quickDefaultSpells(cleric, origin, 1, 12, startingLevel: 8),
        startingLevel: 8,
        subclass: cleric.basicRulesSubclass,
        abilityIncreases: const [
          Ability.wisdom,
          Ability.wisdom,
          Ability.dexterity,
          Ability.constitution,
        ],
        name: 'Life Eight',
        id: 'life-eight',
      );
      expect(c.spells.where((s) => s.isLifeDomainGrant).length, 8);
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 4).maximum, 2);
      final before = c;
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: CharacterSession.fromCharacter(c),
            onCharacterChanged: (v) => c = v,
            onSessionChanged: (_) {},
          ),
        ),
      );
      await helpers.tap(tester, find.text('Profile'));
      final button = find.text('Blessed Strikes · Choose option');
      await quick.scrollTap(tester, button);
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.blessedStrikes, isNull);
      await quick.scrollTap(tester, button);
      await helpers.tap(tester, find.text('Divine Strike'));
      expect(
        Character.fromJson(c.toJson()).blessedStrikes,
        BlessedStrikes.divineStrike,
      );
      expect(c.maxHp, before.maxHp);
      expect(c.resources.map((r) => r.id), before.resources.map((r) => r.id));
      expect(button, findsNothing);
    },
  );
  test('Life Domain spells are separate from ordinary Cleric preparations', () {
    final origin = quickOrigin(cleric);
    for (final level in [2, 3]) {
      final expected = level + 3;
      final options = quickSpellOptions(
        cleric,
        origin,
        1,
        startingLevel: level,
      );
      expect(options.contains('Cure Wounds'), level == 2);
      expect(options.contains('Lesser Restoration'), isFalse);
      expect(options.contains('Spiritual Weapon'), level == 3);
      final c = buildQuickCharacter(
        selected: cleric,
        origin: origin,
        scores: quickScores(cleric),
        skills: quickClassSkills(cleric, origin),
        cantrips: quickDefaultSpells(cleric, origin, 0, 4),
        spells: quickDefaultSpells(
          cleric,
          origin,
          1,
          expected,
          startingLevel: level,
        ),
        name: 'Cleric',
        id: 'cleric',
        startingLevel: level,
        subclass: level == 3 ? 'Life Domain' : null,
        divineOrder: DivineOrder.thaumaturge,
      );
      expect(
        c.spells
            .where(
              (s) =>
                  s.prepared &&
                  s.id.startsWith('whetstone:quick:') &&
                  s.level > 0,
            )
            .length,
        expected,
      );
      expect(
        c.spells.where((s) => s.isLifeDomainGrant).length,
        level == 3 ? 4 : 0,
      );
      expect(c.clericCantripIds.length, 4);
      expect(
        c.resources.singleWhere((r) => r.id == clericChannelDivinityId).maximum,
        2,
      );
    }
  });
  testWidgets(
    'Level-three Life Cleric preserves the Divine Order and class grants through Customize',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Life Cleric',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Cleric').last);
      await three.level(tester, 3, selected: 'cleric');
      await three.chooseSubclass(tester, cleric);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      for (var i = 0; i < 8; i++) {
        await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$i')));
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      expect(saved!.level, 3);
      expect(saved!.subclasses, {'Cleric': 'Life Domain'});
      expect(saved!.divineOrder, DivineOrder.protector);
      expect(
        saved!.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum,
        2,
      );
      expect(saved!.spells.where((s) => s.isLifeDomainGrant).length, 4);
    },
  );
}
