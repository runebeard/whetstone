import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/content/ranger_training.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as two;
import 'quick_create_ranger_progression_test.dart' as ranger;
import 'quick_create_test.dart' as quick;

const selected = BuiltInClass.ranger;
Character build(
  int level, {
  CharacterOrigin? origin,
  List<String>? spells,
  bool finalize = true,
  Map<Ability, int>? scores,
  List<Ability> increases = const [Ability.dexterity, Ability.dexterity],
}) {
  final o = origin ?? quickOrigin(selected, species: 'orc');
  return buildQuickCharacter(
    selected: selected,
    origin: o,
    scores: scores ?? quickScores(selected),
    startingLevel: level,
    finalize: finalize,
    subclass: 'Hunter',
    abilityIncreases: increases,
    skills: quickClassSkills(selected, o, startingLevel: level),
    cantrips: [],
    spells:
        spells ??
        quickDefaultSpells(
          selected,
          o,
          1,
          quickSpellCount(selected, startingLevel: level),
          startingLevel: level,
        ),
    id: 'ranger-five',
    name: 'Recovery Ranger',
  );
}

void main() {
  test('Ranger nine and ten receive third-level slots and Tireless at ten', () {
    for (final level in [9, 10]) {
      final c = build(
        level,
        increases: const [
          Ability.dexterity,
          Ability.dexterity,
          Ability.dexterity,
          Ability.wisdom,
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
        9,
      );
      expect(c.spells.singleWhere((s) => s.name == 'Plant Growth').level, 3);
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 3).maximum, 2);
      expect(
        c.resources.where((r) => r.id == tirelessResourceId).length,
        level == 10 ? 1 : 0,
      );
      expect(
        c.resources.singleWhere((r) => r.id == favoredEnemyResourceId).maximum,
        4,
      );
    }
  });
  test(
    'Hunter levels six through eight preserve choices, slots and qualifying features',
    () {
      for (final level in [6, 7, 8]) {
        final c = build(
          level,
          increases: [
            Ability.dexterity,
            Ability.dexterity,
            if (level >= 8) ...[Ability.dexterity, Ability.wisdom],
          ],
        );
        final choices = c.spells.where(
          (s) => s.id.startsWith('whetstone:quick:ranger:'),
        );
        expect(choices.length, level == 6 ? 6 : 7);
        expect(
          c.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum,
          level == 6 ? 2 : 3,
        );
        expect(
          c.resources
              .singleWhere((r) => r.id == favoredEnemyResourceId)
              .maximum,
          3,
        );
        expect(c.attacksPerAction, 2);
        expect(c.hasDefensiveTactics, level >= 7);
        if (level == 8) {
          expect(c.scoreFor(Ability.dexterity), 20);
          expect(c.maxHp, 68);
          expect(c.armourClass, 17);
          expect(
            c.features
                .where((f) => f.name == 'Ability Score Improvement')
                .length,
            2,
          );
        }
      }
    },
  );
  test(
    'Orc Criminal Hunter reproduces original Ranger Five scores and prepared list',
    () {
      final c = build(5);
      final reference =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-quick-ranger5.character.json',
                ).readAsStringSync(),
              )['character']
              as Map;
      expect(c.toJson()['abilityScores'], reference['abilityScores']);
      expect(
        [c.maxHp, c.armourClass, c.initiativeModifier, c.proficiencyBonus],
        [
          for (final key in [
            'maxHp',
            'armourClass',
            'initiativeModifier',
            'proficiencyBonus',
          ])
            reference[key],
        ],
      );
      expect(
        c.skillProficiencies.keys,
        unorderedEquals((reference['skillProficiencies'] as Map).keys),
      );
      final trained = applyRangerTraining(
        c,
        2,
        {'perception'},
        {'Common Sign Language', 'Draconic'},
      );
      expect(
        trained.toJson()['skillProficiencies'],
        reference['skillProficiencies'],
      );
      expect(c.scoreFor(Ability.dexterity), 19);
      expect(
        c.spells
            .where((s) => s.id.startsWith('whetstone:quick:') && s.prepared)
            .map((s) => s.name),
        unorderedEquals([
          for (final spell in reference['spells']) spell['name'],
        ]),
      );
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum, 2);
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 1).maximum, 4);
      expect(
        c.resources.singleWhere((r) => r.id == favoredEnemyResourceId).maximum,
        3,
      );
    },
  );
  test(
    'both starting levels accept split increases for every supported origin',
    () {
      for (final level in [4, 5]) {
        for (final species in originSpecies.keys) {
          for (final background in originBackgrounds.keys) {
            final o = quickOrigin(
              selected,
              species: species,
              background: background,
            );
            final c = build(
              level,
              origin: o,
              increases: [Ability.constitution, Ability.wisdom],
            );
            expect(
              c.scoreFor(Ability.constitution),
              14 + (o.abilityBonuses[Ability.constitution] ?? 0),
            );
            expect(
              c.maxHp,
              10 +
                  (level - 1) * 6 +
                  level *
                      (c.abilityModifierFor(Ability.constitution) +
                          o.hpPerLevel),
            );
            expect(c.proficiencyBonus, level == 4 ? 2 : 3);
            expect(c.spells.map((s) => s.name).toSet().length, c.spells.length);
          }
        }
      }
    },
  );
  test(
    'requires two increases and enforces final caps and slot eligibility',
    () {
      expect(
        () => build(5, increases: [Ability.dexterity]),
        throwsArgumentError,
      );
      expect(
        () =>
            build(5, scores: {...quickScores(selected), Ability.dexterity: 17}),
        throwsArgumentError,
      );
      expect(
        () => build(
          4,
          spells: [
            'Cure Wounds',
            'Goodberry',
            'Longstrider',
            'Alarm',
            'Spike Growth',
          ],
        ),
        throwsArgumentError,
      );
    },
  );
  testWidgets('choosing a different skill survives the move to Ranger five', (
    tester,
  ) async {
    Character? saved;
    await two.open(tester, const QuickCharacterCreator(), (v) => saved = v);
    await tester.enterText(
      find.byKey(const ValueKey('quick-name')),
      'Custom Hunter',
    );
    await ranger.selectRanger(tester);
    final skillField = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('quick-skill-0-'),
    );
    await quick.scrollTap(tester, skillField);
    await helpers.tap(tester, find.text('Investigation').last);
    await three.level(tester, 5, selected: 'ranger');
    await three.chooseSubclass(tester, selected);
    for (var i = 0; i < 2; i++) {
      await quick.scrollTap(tester, find.byKey(ValueKey('quick-increase-$i')));
      await helpers.tap(tester, find.text('Dexterity').last);
    }
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-style-Ranger')),
    );
    await helpers.tap(tester, find.text('Archery').last);
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-create')));
    expect(saved!.hasRangerArchery, isTrue);
    expect(saved!.unspentStyleGrants, isEmpty);
    expect(saved!.skillProficiencies.containsKey('investigation'), isTrue);
    expect(saved!.skillProficiencies.containsKey('nature'), isFalse);
  });
  testWidgets(
    'changing a level-five draft to manual drops the Ranger increases',
    (tester) async {
      await two.open(
        tester,
        CharacterEditor(
          initialDraft: build(5, finalize: false),
          draftAbilityIncreases: const [Ability.dexterity, Ability.dexterity],
        ),
        (_) {},
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('built-in-class-picker')),
      );
      await tester.scrollUntilVisible(
        find.text('Manual'),
        -150,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, find.text('Manual').last);
      await tester.enterText(
        find.byKey(const ValueKey('character-class')),
        'Scout',
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('creator-continue-0')),
      );
      final dex = tester.widget<TextFormField>(
        find.byKey(const ValueKey('ability-dexterity')),
      );
      expect(dex.controller!.text, '15');
      expect(find.textContaining('(+2 advancement)'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('level five quick choices survive the detailed creator', (
    tester,
  ) async {
    Character? saved;
    await two.open(tester, const QuickCharacterCreator(), (v) => saved = v);
    await tester.enterText(
      find.byKey(const ValueKey('quick-name')),
      'Hunter Five',
    );
    await ranger.selectRanger(tester);
    await three.level(tester, 5, selected: 'ranger');
    await three.chooseSubclass(tester, selected);
    for (var i = 0; i < 2; i++) {
      await quick.scrollTap(tester, find.byKey(ValueKey('quick-increase-$i')));
      await helpers.tap(tester, find.text('Dexterity').last);
    }
    await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
    expect(find.text('Hunter Five · Level 5 Ranger'), findsOneWidget);
    await quick.scrollTap(
      tester,
      find.byKey(const ValueKey('quick-customize')),
    );
    for (var i = 0; i < 8; i++) {
      await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$i')));
    }
    await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
    final expected = build(5, origin: quickOrigin(selected));
    expect(saved!.abilityScores, expected.abilityScores);
    expect(saved!.skillProficiencies, expected.skillProficiencies);
    expect(saved!.toJson()['features'], expected.toJson()['features']);
    expect(saved!.maxHp, expected.maxHp);
    expect(saved!.initiativeModifier, expected.initiativeModifier);
    expect(saved!.toJson()['spells'], expected.toJson()['spells']);
    expect(saved!.toJson()['resources'], expected.toJson()['resources']);
  });
}
