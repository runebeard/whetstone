import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;

void main() {
  test(
    'Druid nine and ten gain fifth-level slots and the fourth cantrip at ten',
    () {
      const selected = BuiltInClass.druid;
      final o = quickOrigin(selected);
      for (final level in [9, 10]) {
        final c = buildQuickCharacter(
          selected: selected,
          origin: o,
          scores: quickScores(selected, startingLevel: level),
          skills: quickClassSkills(selected, o, startingLevel: level),
          cantrips: quickDefaultSpells(selected, o, 0, level == 9 ? 3 : 4),
          spells: quickDefaultSpells(
            selected,
            o,
            1,
            level == 9 ? 14 : 15,
            startingLevel: level,
          ),
          name: 'Land Druid',
          id: 'land-druid',
          startingLevel: level,
          subclass: selected.basicRulesSubclass,
          abilityIncreases: const [
            Ability.wisdom,
            Ability.wisdom,
            Ability.wisdom,
            Ability.dexterity,
          ],
        );
        expect(
          c.spells
              .where(
                (s) =>
                    s.prepared &&
                    s.level > 0 &&
                    s.id.startsWith('whetstone:quick:'),
              )
              .length,
          level == 9 ? 14 : 15,
        );
        expect(
          c.spells.singleWhere((s) => s.name == 'Greater Restoration').level,
          5,
        );
        expect(
          c.resources.singleWhere((r) => spellSlotLevel(r) == 5).maximum,
          level == 9 ? 1 : 2,
        );
        expect(c.proficiencyBonus, 4);
      }
    },
  );
  testWidgets(
    'Druid level seven can finish Elemental Fury from Profile without changing live state',
    (tester) async {
      var c = Character(
        id: 'druid-seven',
        name: 'Druid Seven',
        characterClass: 'Druid',
        level: 7,
        currentHp: 20,
        maxHp: 48,
        armourClass: 11,
        initiativeModifier: 0,
        status: 'Exploring',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: CharacterSession.fromCharacter(c),
            onCharacterChanged: (value) => c = value,
            onSessionChanged: (_) {},
          ),
        ),
      );
      await helpers.tap(tester, find.text('Profile'));
      final choose = find.text('Elemental Fury · Choose option');
      await quick.scrollTap(tester, choose);
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.elementalFury, isNull);
      await quick.scrollTap(tester, choose);
      await helpers.tap(tester, find.text('Primal Strike'));
      expect(c.elementalFury, ElementalFury.primalStrike);
      expect(
        Character.fromJson(c.toJson()).elementalFury,
        ElementalFury.primalStrike,
      );
      expect(c.currentHp, 20);
      expect(choose, findsNothing);
    },
  );
  test(
    'the original level-eight Druid can be rebuilt with both improvements and all eighteen spells',
    () {
      final reference =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-quick-druid8-tiger.character.json',
                ).readAsStringSync(),
              )['character']
              as Map;
      const selected = BuiltInClass.druid;
      final suggested = quickOrigin(selected);
      final origin = CharacterOrigin.fromJson({
        ...suggested.toJson(),
        'choices': {
          ...suggested.choices,
          'background.spell2': 'Light',
          'background.spell3': 'Cure Wounds',
        },
      });
      final c = buildQuickCharacter(
        selected: selected,
        origin: origin,
        scores: quickScores(selected, startingLevel: 8),
        skills: quickClassSkills(selected, origin, startingLevel: 8),
        cantrips: const ['Produce Flame', 'Druidcraft', 'Elementalism'],
        spells: const [
          'Healing Word',
          'Moonbeam',
          'Call Lightning',
          'Blight',
          'Entangle',
          'Spike Growth',
          'Dispel Magic',
          'Charm Monster',
          'Thunderwave',
          'Lesser Restoration',
          'Conjure Animals',
          'Confusion',
        ],
        id: 'druid-eight',
        name: 'Druid Eight',
        startingLevel: 8,
        subclass: selected.basicRulesSubclass,
        abilityIncreases: const [
          Ability.wisdom,
          Ability.wisdom,
          Ability.wisdom,
          Ability.dexterity,
        ],
      );
      final saved = c.toJson();
      for (final key in [
        'abilityScores',
        'maxHp',
        'armourClass',
        'proficiencyBonus',
        'skillProficiencies',
      ]) {
        expect(saved[key], reference[key], reason: key);
      }
      expect(
        c.spells.map((s) => (s.name, s.level)),
        unorderedEquals([
          for (final spell in reference['spells'])
            (spell['name'], spell['level']),
        ]),
      );
      expect(
        c.features
            .where((f) => f.name == 'Ability Score Improvement')
            .map((f) => f.summary),
        [
          'Druid level 4 · Wisdom +2',
          'Druid level 8 · Wisdom +1, Dexterity +1',
        ],
      );
      expect(c.resources.singleWhere((r) => r.name == 'Wild Shape').maximum, 3);
    },
  );

  testWidgets(
    'Druid eight hands both improvement choices and tier-four spells to Customize',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Druid Eight',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Druid').last);
      await three.level(tester, 8, selected: 'druid');
      await three.chooseSubclass(tester, BuiltInClass.druid);
      for (final (i, name) in [
        'Wisdom',
        'Wisdom',
        'Wisdom',
        'Dexterity',
      ].indexed) {
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-increase-$i')),
        );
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
      final c = saved!;
      expect(c.level, 8);
      expect(c.scoreFor(Ability.wisdom), 20);
      expect(c.scoreFor(Ability.dexterity), 15);
      expect(c.maxHp, 59);
      expect(c.spells.where((s) => s.level == 4).length, 3);
      expect(
        c.features.where((f) => f.name == 'Ability Score Improvement').length,
        2,
      );
    },
  );
  testWidgets(
    'Druid five preserves a custom cantrip and learns third-level spells',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Druid Five',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Druid').last);
      final cantripField = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('quick-cantrip-0-'),
      );
      await quick.scrollTap(tester, cantripField);
      await helpers.tap(tester, find.text('Poison Spray').last);
      await three.level(tester, 5, selected: 'druid');
      await three.chooseSubclass(tester, BuiltInClass.druid);
      for (var i = 0; i < 2; i++) {
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-increase-$i')),
        );
        await helpers.tap(tester, find.text('Wisdom').last);
      }
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
      final character = saved!;
      expect(character.level, 5);
      expect(character.proficiencyBonus, 3);
      final spells = character.spells.where(
        (s) => s.id.startsWith('whetstone:quick:druid:'),
      );
      expect(spells.where((s) => s.level == 0).length, 3);
      expect(spells.where((s) => s.level > 0 && s.prepared).length, 9);
      expect(
        spells.any((s) => s.name == 'Poison Spray' && s.level == 0),
        isTrue,
      );
      expect(
        spells.any((s) => s.name == 'Call Lightning' && s.level == 3),
        isTrue,
      );
      expect(
        character.resources.singleWhere((r) => spellSlotLevel(r) == 3).maximum,
        2,
      );
    },
  );
  test('Druid 2 and 3 use their own prepared counts and spell slots', () {
    const selected = BuiltInClass.druid;
    final origin = quickOrigin(selected);
    for (final level in [2, 3]) {
      final spellCount = quickSpellCount(selected, startingLevel: level);
      final choice = quickDefaultSpells(
        selected,
        origin,
        1,
        spellCount,
        startingLevel: level,
      );
      final character = buildQuickCharacter(
        selected: selected,
        origin: origin,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, origin),
        cantrips: quickDefaultSpells(selected, origin, 0, 2),
        spells: choice,
        name: 'Druid',
        id: 'druid',
        startingLevel: level,
        subclass: level == 3 ? selected.basicRulesSubclass : null,
      );
      expect(choice.length, level + 3);
      expect(character.knownWildShapeForms, isEmpty);
      expect(
        character.resources.singleWhere((r) => r.name == 'Wild Shape').maximum,
        2,
      );
      expect(
        character.resources
            .where((r) => spellSlotLevel(r) != null)
            .map((r) => r.maximum),
        level == 2 ? [3] : [4, 2],
      );
      expect(
        character.spells.where((s) => s.level == 2).isNotEmpty,
        level == 3,
      );
    }
  });

  testWidgets(
    'Level-three Land Druid keeps second-level spells and Wild Shape through Customize',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Third-level Druid',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Druid').last);
      await three.level(tester, 3, selected: 'druid');
      await three.chooseSubclass(tester, BuiltInClass.druid);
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
      expect(saved!.primalOrder, PrimalOrder.warden);
      expect(saved!.subclasses, {'Druid': 'Circle of the Land'});
      expect(
        saved!.spells.any(
          (s) => s.name == 'Moonbeam' && s.level == 2 && s.prepared,
        ),
        isTrue,
      );
      expect(saved!.knownWildShapeForms, isEmpty);
      expect(
        saved!.resources.singleWhere((r) => r.name == 'Wild Shape').maximum,
        2,
      );
    },
  );
}
