import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/feature.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'magic_initiate_replacement_test.dart' as magic;
import 'quick_create_test.dart' as quick;
import 'quick_warlock_progression_test.dart' as warlock;

void main() {
  test(
    'Incorrect captured headings cannot grant high-level spells as Lesson cantrips',
    () {
      for (final invalid in ['Mind Spike', 'Tasha’s Hideous Laughter']) {
        expect(
          () => warlockLessonFeature(
            'magicInitiate',
            choices: [
              'Wizard',
              'intelligence',
              invalid,
              'Fire Bolt',
              'Magic Missile',
            ],
          ),
          throwsArgumentError,
        );
      }
      final valid = warlockLessonFeature(
        'magicInitiate',
        choices: [
          'Wizard',
          'intelligence',
          'Fire Bolt',
          'Mage Hand',
          'Tasha’s Hideous Laughter',
        ],
      );
      final base = warlock.buildWarlock(5);
      final character = withBuiltInSpellGrants(
        base.copyWith(features: [...base.features, valid]),
      );
      final spell = character.spells.singleWhere(
        (spell) => spell.name == 'Tasha’s Hideous Laughter',
      );
      expect(spell.level, 1);
      expect(spell.concentration, isTrue);
    },
  );

  testWidgets(
    'Advancing a Warlock can replace a Lesson spell without refreshing its spent free cast',
    (tester) async {
      final base = warlock.buildWarlock(5);
      var character = withBuiltInSpellGrants(
        base.copyWith(
          features: [
            ...base.features,
            warlockLessonFeature(
              'magicInitiate',
              choices: [
                'Wizard',
                'wisdom',
                'Fire Bolt',
                'Mage Hand',
                'Magic Missile',
              ],
            ),
          ],
        ),
      );
      final initial = CharacterSession.fromCharacter(character);
      final oldId =
          'whetstone:free-cast:${originSpellId(warlockLessonSpellSource, 'Magic Missile')}';
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          resourceValues: {...initial.characterState.resourceValues, oldId: 0},
        ),
        inventory: initial.inventory,
        archivedInventory: [],
      );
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
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '6',
      );
      await tester.pumpAndSettle();
      await magic.selectReplacement(tester, slot: 'lesson', name: 'Shield');
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(character.level, 6);
      final newId =
          'whetstone:free-cast:${originSpellId(warlockLessonSpellSource, 'Shield')}';
      expect(session.characterState.resourceValues[newId], 0);
      expect(session.characterState.resourceValues.containsKey(oldId), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Magic Initiate Lesson grants its own prepared spells and preserves the free cast identity on advancement',
    () {
      final base = warlock.buildWarlock(5);
      final lesson = warlockLessonFeature(
        'magicInitiate',
        choices: [
          'Wizard',
          'wisdom',
          'Fire Bolt',
          'Mage Hand',
          'Magic Missile',
        ],
      );
      final granted = withBuiltInSpellGrants(
        base.copyWith(features: [...base.features, lesson]),
      );
      final spells = granted.spells
          .where(
            (s) => s.id.startsWith('${originGrantPrefix}feat:lesson:spell:'),
          )
          .toList();
      expect(
        spells.map((spell) => spell.name),
        unorderedEquals(['Fire Bolt', 'Mage Hand', 'Magic Missile']),
      );
      expect(
        spells.every(
          (spell) => spell.prepared && spell.castingAbility == Ability.wisdom,
        ),
        isTrue,
      );
      final oldResource = spells
          .singleWhere((s) => s.level == 1)
          .freeCastResourceId;
      expect(
        granted.resources.singleWhere((r) => r.id == oldResource).maximum,
        1,
      );
      final replacement = replaceLessonMagicSpells(lesson, {
        'lesson.spell3': 'Shield',
      }, 1);
      final updated = withBuiltInSpellGrants(
        granted.copyWith(level: 6, features: [...base.features, replacement]),
      );
      final shield = updated.spells.singleWhere(
        (s) => s.id == originSpellId(warlockLessonSpellSource, 'Shield'),
      );
      expect(
        previousOriginFreeCastId(granted, updated, shield.freeCastResourceId),
        oldResource,
      );
      expect(updated.resources.any((r) => r.id == oldResource), isFalse);
      expect(
        () => replaceLessonMagicSpells(lesson, {
          'lesson.spell1': 'Ray of Frost',
          'lesson.spell3': 'Shield',
        }, 1),
        throwsArgumentError,
      );
      final removed = withBuiltInSpellGrants(
        updated.copyWith(features: base.features),
      );
      expect(
        removed.spells.any(
          (s) => s.id.startsWith('${originGrantPrefix}feat:lesson:spell:'),
        ),
        isFalse,
      );
      expect(
        removed.resources.any((r) => r.id == shield.freeCastResourceId),
        isFalse,
      );
    },
  );

  test(
    'Lesson training grants distinct proficiencies without mutating base skills',
    () {
      final base = warlock.buildWarlock(5);
      final options = warlockLessonTrainingOptions(base, 'skilled');
      final skill = standardSkills.firstWhere(
        (skill) => options.containsKey('skill:${skill.id}'),
      );
      final skilled = warlockLessonFeature(
        'skilled',
        choices: [
          'skill:${skill.id}',
          'tool:Herbalism Kit',
          'tool:Disguise Kit',
        ],
      );
      final musician = warlockLessonFeature(
        'musician',
        choices: ['tool:Flute', 'tool:Lute', 'tool:Lyre'],
      );
      final trained = Character.fromJson(
        base.copyWith(features: [...base.features, skilled, musician]).toJson(),
      );
      expect(trained.proficiencyFor(skill), SkillProficiency.proficient);
      expect(trained.skillProficiencies, base.skillProficiencies);
      expect(
        trained.toolProficiencies,
        containsAll(['Herbalism Kit', 'Disguise Kit', 'Flute', 'Lute', 'Lyre']),
      );
      expect(
        warlockLessonTrainingOptions(trained, 'skilled'),
        isNot(contains('skill:${skill.id}')),
      );
      expect(
        warlockLessonTrainingOptions(trained, 'skilled'),
        isNot(contains('tool:Flute')),
      );
      expect(
        trained.copyWith(features: base.features).proficiencyFor(skill),
        SkillProficiency.none,
      );
      expect(
        () => warlockLessonFeature(
          'musician',
          choices: ['tool:Flute', 'tool:Flute', 'tool:Lute'],
        ),
        throwsArgumentError,
      );
    },
  );

  test('Lessons enforce class level, unique feats, and invocation limits', () {
    const invocation = WarlockInvocation.lessonsOfTheFirstOnes;
    final base = warlock.buildWarlock(2);
    final tough = warlockLessonFeature('tough');
    final alert = warlockLessonFeature('alert');
    final lucky = warlockLessonFeature('lucky');
    final selected = base.copyWith(
      features: [
        ...base.features,
        tough,
        tough,
        alert,
        Feature(id: invocation.featureId, name: invocation.label, summary: ''),
        lucky,
        warlockLessonFeature('healer'),
      ],
    );
    final restored = Character.fromJson(selected.toJson());
    expect(selectedWarlockLessonFeats(restored), {'tough', 'alert', 'lucky'});
    expect(selectedWarlockLessonFeats(restored.copyWith(level: 1)), isEmpty);
    expect(availableWarlockInvocations(restored), isEmpty);
    expect(availableWarlockLessonFeats(restored), isNot(contains('alert')));
    expect(restored.hasOriginFeat('tough'), isTrue);
  });

  test('Lesson permanent bonuses and Luck Points are granted and revoked', () {
    final base = warlock.buildWarlock(5);
    final updated = applyWarlockLessonChanges(
      base,
      base.copyWith(
        features: [
          ...base.features,
          warlockLessonFeature('tough'),
          warlockLessonFeature('alert'),
          warlockLessonFeature('lucky'),
        ],
      ),
    );
    final granted = withBuiltInSpellGrants(updated);
    expect(granted.maxHp, base.maxHp + 10);
    expect(granted.currentHp, base.currentHp + 10);
    expect(granted.initiativeModifier, base.initiativeModifier + 3);
    expect(granted.originHpPerLevel, base.originHpPerLevel + 2);
    const luckId = '${originGrantPrefix}luck';
    expect(granted.resources.singleWhere((r) => r.id == luckId).maximum, 3);
    final removed = withBuiltInSpellGrants(
      applyWarlockLessonChanges(
        granted,
        granted.copyWith(features: base.features),
      ),
    );
    expect(removed.maxHp, base.maxHp);
    expect(removed.currentHp, base.currentHp);
    expect(removed.initiativeModifier, base.initiativeModifier);
    expect(removed.resources.any((r) => r.id == luckId), isFalse);
  });

  testWidgets('Profile selects distinct Lessons and updates live bonuses', (
    tester,
  ) async {
    var character = warlock.buildWarlock(2);
    final base = character;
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
    await helpers.tap(tester, find.text('Profile'));
    final choose = find.text('Eldritch Invocations · Choose');
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text('Lessons of the First Ones'));
    await helpers.tap(tester, find.text('Tough'));
    expect(character.maxHp, base.maxHp + 4);
    expect(session.characterState.maxHp, character.maxHp);
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text('Lessons of the First Ones'));
    expect(find.text('Tough'), findsNothing);
    await helpers.tap(tester, find.text('Alert'));
    expect(character.initiativeModifier, base.initiativeModifier + 2);
    expect(
      session.characterState.initiativeModifier,
      character.initiativeModifier,
    );
  });
}
