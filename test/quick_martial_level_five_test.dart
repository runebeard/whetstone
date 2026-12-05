import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as two;
import 'quick_create_test.dart' as quick;

void main() {
  test(
    'martial starts at levels nine through eighteen preserve each improvement',
    () {
      for (final selected in two.classes) {
        for (var level = 9; level <= 18; level++) {
          final origin = quickOrigin(selected);
          final milestones = [
            4,
            if (selected == BuiltInClass.fighter) 6,
            8,
            if (selected == BuiltInClass.rogue && level >= 10) 10,
            if (level >= 12) 12,
            if (selected == BuiltInClass.fighter && level >= 14) 14,
            if (level >= 16) 16,
          ];
          final character = buildQuickCharacter(
            selected: selected,
            origin: origin,
            scores: quickScores(selected),
            skills: quickClassSkills(selected, origin),
            cantrips: const [],
            spells: const [],
            startingLevel: level,
            name: '${selected.label} $level',
            id: '${selected.name}-$level',
            subclass: selected.basicRulesSubclass,
            abilityIncreases: [
              for (final ability in Ability.values.take(milestones.length)) ...[
                ability,
                ability,
              ],
            ],
          );
          final reopened = Character.fromJson(character.toJson());
          expect(
            reopened.features
                .where((f) => f.name == 'Ability Score Improvement')
                .map((f) => f.id),
            milestones.map(
              (at) =>
                  'whetstone:quick:${selected.name}:ability-improvement:$at',
            ),
          );
          expect(reopened.proficiencyBonus, 2 + (level - 1) ~/ 4);
          expect(reopened.currentHp, reopened.maxHp);
          expect(
            reopened.spells.where(
              (spell) => spell.id.startsWith('whetstone:quick:'),
            ),
            isEmpty,
          );
          expect(
            reopened.attacksPerAction,
            selected == BuiltInClass.rogue
                ? 1
                : (selected == BuiltInClass.fighter && level >= 11 ? 3 : 2),
          );
        }
      }
    },
  );

  test('martial builds gain their level-six through eight milestones', () {
    for (final selected in two.classes) {
      for (final level in [6, 7, 8]) {
        final origin = quickOrigin(selected);
        final count =
            (level >= 8 ? 2 : 1) + (selected == BuiltInClass.fighter ? 1 : 0);
        const increases = [
          Ability.constitution,
          Ability.charisma,
          Ability.wisdom,
          Ability.intelligence,
          Ability.dexterity,
          Ability.strength,
        ];
        final c = buildQuickCharacter(
          selected: selected,
          origin: origin,
          scores: quickScores(selected),
          skills: quickClassSkills(selected, origin),
          cantrips: const [],
          spells: const [],
          startingLevel: level,
          name: 'Martial Eight',
          id: 'martial-eight',
          subclass: selected.basicRulesSubclass,
          abilityIncreases: increases.take(2 * count).toList(),
        );
        expect(
          c.features.where((f) => f.name == 'Ability Score Improvement').length,
          count,
        );
        expect(c.subclasses[selected.label], selected.basicRulesSubclass);
        expect(c.proficiencyBonus, 3);
        if (selected == BuiltInClass.barbarian) {
          expect(
            c.resources.singleWhere((r) => r.id == rageResourceId).maximum,
            4,
          );
        }
        if (selected == BuiltInClass.monk) {
          expect(
            c.resources.singleWhere((r) => r.id == focusResourceId).maximum,
            level,
          );
          expect(
            c.resources
                .singleWhere((r) => r.id == wholenessOfBodyResourceId)
                .maximum,
            greaterThanOrEqualTo(1),
          );
        }
      }
    }
  });
  for (final selected in two.classes) {
    test(
      '${selected.label} levels four and five retain subclass and grants',
      () {
        for (final level in [4, 5]) {
          for (final species in originSpecies.keys) {
            for (final background in originBackgrounds.keys) {
              final origin = quickOrigin(
                selected,
                species: species,
                background: background,
              );
              final c = buildQuickCharacter(
                selected: selected,
                origin: origin,
                scores: quickScores(selected),
                skills: quickClassSkills(selected, origin),
                cantrips: const [],
                spells: const [],
                name: 'Martial',
                id: 'martial',
                startingLevel: level,
                subclass: selected.basicRulesSubclass,
                abilityIncreases: const [
                  Ability.constitution,
                  Ability.constitution,
                ],
              );
              final finalCon = c.abilityModifierFor(Ability.constitution);
              expect(
                c.maxHp,
                selected.hitDie +
                    (level - 1) * (selected.hitDie ~/ 2 + 1) +
                    level * (finalCon + origin.hpPerLevel),
              );
              expect(c.proficiencyBonus, level == 5 ? 3 : 2);
              expect(c.subclasses[selected.label], selected.basicRulesSubclass);
              expect(
                c.attacksPerAction,
                level == 5 && selected != BuiltInClass.rogue ? 2 : 1,
              );
              if (selected == BuiltInClass.fighter) {
                expect(
                  c.resources
                      .singleWhere((r) => r.name == 'Second Wind')
                      .maximum,
                  3,
                );
              }
              if (selected == BuiltInClass.monk) {
                expect(
                  c.resources
                      .singleWhere((r) => r.name == 'Focus Points')
                      .maximum,
                  level,
                );
              }
              final saved = PortableCharacterDocument.decode(
                PortableCharacterDocument(
                  character: c,
                  session: CharacterSession.fromCharacter(c),
                ).encode(),
              ).character;
              expect(saved.toJson(), c.toJson());
              expect(
                saved.features.any(
                  (f) =>
                      f.summary ==
                      '${selected.label} level 4 · Constitution +2',
                ),
                isTrue,
              );
            }
          }
        }
      },
    );
  }

  testWidgets(
    'Quick Fighter at five carries its increases into detailed creation',
    (tester) async {
      Character? saved;
      await two.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Fifth-level Champion',
      );
      await three.level(tester, 5);
      await three.chooseSubclass(tester, BuiltInClass.fighter);
      for (final (index, name) in ['Strength', 'Constitution'].indexed) {
        await quick.scrollTap(
          tester,
          find.byKey(ValueKey('quick-increase-$index')),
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
      expect(saved!.proficiencyBonus, 3);
      expect(saved!.subclasses, {'Fighter': 'Champion'});
      expect(saved!.level, 5);
      expect(
        saved!.features.any(
          (f) => f.summary == 'Fighter level 4 · Strength +1, Constitution +1',
        ),
        isTrue,
      );
    },
  );
}
