import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/bard_spells.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/screens/quick_character_creator.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;

void main() {
  testWidgets(
    'Bard ten can add and replace preparations with Magical Secrets',
    (tester) async {
      const selected = BuiltInClass.bard;
      final origin = quickOrigin(selected);
      final before = buildQuickCharacter(
        selected: selected,
        origin: origin,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, origin),
        cantrips: quickDefaultSpells(selected, origin, 0, 3),
        spells: quickDefaultSpells(selected, origin, 1, 14, startingLevel: 9),
        discoveredSpells: ['Fire Bolt', 'Counterspell'],
        subclass: selected.basicRulesSubclass,
        startingLevel: 9,
        abilityIncreases: [
          Ability.charisma,
          Ability.charisma,
          Ability.constitution,
          Ability.constitution,
        ],
        name: 'Lore Bard',
        id: 'advancing-secrets',
      );
      final old = before.spells.firstWhere(
        (spell) =>
            spell.level > 0 && spell.id.startsWith(bardPreparedSpellPrefix),
      );
      final bard = before.copyWith(initiallyPinnedActionKeys: {old.actionKey});
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: bard),
        (value) => saved = value,
      );
      expect(find.text('Choose Bard spell'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '10',
      );
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, find.text('Choose Bard spell'));
      final fire = find.text('Wall of Fire · Level 4');
      await tester.scrollUntilVisible(
        fire,
        280,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, fire);

      await quick.scrollTap(tester, find.text('Replace one Bard spell'));
      final oldOption = find.text('${old.name} · Level ${old.level}');
      await tester.scrollUntilVisible(
        oldOption,
        140,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, oldOption);
      final force = find.text('Wall of Force');
      await tester.scrollUntilVisible(
        force,
        280,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, force);
      await quick.scrollTap(tester, find.text('Save Advancement'));

      final after = Character.fromJson(saved!.toJson());
      expect(after.levelInClass('Bard'), 10);
      final additions = after.spells.where(
        (spell) =>
            spell.name == 'Wall of Fire' || spell.name == 'Wall of Force',
      );
      expect(additions.length, 2);
      expect(
        additions.every(
          (spell) => spell.castingAbility == Ability.charisma && spell.prepared,
        ),
        isTrue,
      );
      expect(after.spells.any((spell) => spell.id == old.id), isFalse);
      final pinned = additions.singleWhere(
        (spell) => spell.name == 'Wall of Force',
      );
      expect(after.initiallyPinnedActionKeys, {pinned.actionKey});
      expect(
        after.spells
            .where((spell) => spell.isBardDiscovery)
            .map((spell) => spell.name),
        ['Fire Bolt', 'Counterspell'],
      );
      expect(after.currentHp, bard.currentHp);
    },
  );

  testWidgets(
    'a Lore Bard can replace one discovery within its new spell tiers',
    (tester) async {
      const selected = BuiltInClass.bard;
      final origin = quickOrigin(selected);
      final previous = magicalDiscoverySpell('Fire Bolt');
      final other = magicalDiscoverySpell('Counterspell');
      final bard = buildQuickCharacter(
        selected: selected,
        origin: origin,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, origin),
        cantrips: quickDefaultSpells(selected, origin, 0, 3),
        spells: quickDefaultSpells(selected, origin, 1, 10, startingLevel: 6),
        discoveredSpells: [previous.name, other.name],
        subclass: selected.basicRulesSubclass,
        startingLevel: 6,
        abilityIncreases: [Ability.charisma, Ability.charisma],
        name: 'Lore Bard',
        id: 'replace-lore',
      ).copyWith(initiallyPinnedActionKeys: {previous.actionKey});
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: bard),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '7',
      );
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, find.text('Replace one Magical Discovery'));
      await helpers.tap(tester, find.text('Fire Bolt · Level 0'));
      final replacement = find.text('Arcane Eye');
      await tester.scrollUntilVisible(
        replacement,
        140,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, replacement);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final after = saved!;
      final eye = after.spells.singleWhere((s) => s.name == 'Arcane Eye');
      expect(after.spells.where((s) => s.isBardDiscovery).map((s) => s.id), [
        eye.id,
        other.id,
      ]);
      expect(after.initiallyPinnedActionKeys, {eye.actionKey});
      expect(eye.level, 4);
      expect(eye.castingAbility, Ability.charisma);
    },
  );

  test(
    'Magical Secrets adds other traditions within Bard levels and limits',
    () {
      const selected = BuiltInClass.bard;
      final origin = quickOrigin(selected);
      const firstSecrets = ['Fireball', 'Wall of Force', 'Counterspell'];
      expect(
        quickSpellOptions(selected, origin, 1, startingLevel: 9),
        isNot(contains('Wall of Force')),
      );
      final options = quickSpellOptions(selected, origin, 1, startingLevel: 10);
      expect(options, containsAll(firstSecrets));
      expect(options, isNot(contains('Disintegrate')));
      for (final (level, prepared, allowedSecrets) in [
        (10, 15, 2),
        (11, 16, 4),
        (12, 16, 5),
        (13, 17, 7),
        (14, 17, 8),
        (15, 18, 10),
        (16, 18, 11),
        (17, 19, 13),
        (18, 20, 15),
      ]) {
        final defaults = quickDefaultSpells(
          selected,
          origin,
          1,
          prepared,
          startingLevel: level,
        );
        Character build(List<String> secrets) => buildQuickCharacter(
          selected: selected,
          origin: origin,
          scores: quickScores(selected),
          skills: quickClassSkills(selected, origin),
          cantrips: quickDefaultSpells(selected, origin, 0, 4),
          spells: [...defaults.take(prepared - secrets.length), ...secrets],
          discoveredSpells: ['Fire Bolt', 'Burning Hands'],
          startingLevel: level,
          subclass: selected.basicRulesSubclass,
          abilityIncreases: [
            Ability.charisma,
            Ability.charisma,
            Ability.constitution,
            Ability.constitution,
            if (level >= 12) ...[Ability.wisdom, Ability.wisdom],
            if (level >= 16) ...[Ability.dexterity, Ability.dexterity],
          ],
          name: 'Bard $level',
          id: 'bard-$level',
        );
        expect(quickBardMagicalSecretLimit(level), allowedSecrets);
        if (level == 10) {
          expect(() => build(firstSecrets), throwsArgumentError);
        }
        final c = build(firstSecrets.take(2).toList());
        expect(
          c.spells
              .where((s) => s.level > 0 && s.id.startsWith('whetstone:quick:'))
              .length,
          prepared,
        );
        expect(
          c.spells.singleWhere((s) => s.name == 'Wall of Force').castingAbility,
          Ability.charisma,
        );
        expect(c.spells.where((s) => s.isBardDiscovery).length, 2);
      }
    },
  );

  testWidgets('Advancing to Lore Bard six can add both discoveries', (
    tester,
  ) async {
    const selected = BuiltInClass.bard;
    final origin = quickOrigin(selected);
    final bard = buildQuickCharacter(
      selected: selected,
      origin: origin,
      scores: quickScores(selected),
      skills: quickClassSkills(selected, origin),
      cantrips: quickDefaultSpells(selected, origin, 0, 3),
      spells: quickDefaultSpells(selected, origin, 1, 9, startingLevel: 5),
      subclass: selected.basicRulesSubclass,
      startingLevel: 5,
      abilityIncreases: [Ability.charisma, Ability.charisma],
      name: 'Lore Bard',
      id: 'advancing-lore',
    );
    Character? saved;
    await routes.open(
      tester,
      CharacterAdvancement(character: bard),
      (value) => saved = value,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '6',
    );
    await quick.scrollTap(
      tester,
      find.text('Apply level-up HP and proficiency'),
    );
    for (final name in ['Acid Splash · Level 0', 'Burning Hands · Level 1']) {
      await quick.scrollTap(
        tester,
        find.text('Choose Magical Discoveries spell'),
      );
      final choice = find.text(name);
      await tester.scrollUntilVisible(
        choice,
        140,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(tester, choice);
    }
    await quick.scrollTap(tester, find.text('Save Advancement'));
    expect(saved?.spells.where((spell) => spell.isBardDiscovery).length, 2);
    expect(saved?.currentHp, bard.currentHp);
  });

  test(
    'Lore Bard six through nine keeps discoveries outside its ordinary preparations',
    () {
      const selected = BuiltInClass.bard;
      final origin = quickOrigin(selected);
      for (final (level, prepared) in [(6, 10), (7, 11), (8, 12), (9, 14)]) {
        final spells = quickDefaultSpells(
          selected,
          origin,
          1,
          prepared,
          startingLevel: level,
        );
        final cantrips = quickDefaultSpells(selected, origin, 0, 3);
        final choices = quickDiscoveryOptions(origin, level, [
          ...spells,
          ...cantrips,
        ]);
        expect(choices, containsAll(['Fire Bolt', 'Counterspell']));
        expect(choices.contains('Wall of Force'), level == 9);
        expect(choices, isNot(contains('Bless')));
        Character build(List<String> discoveries) => buildQuickCharacter(
          selected: selected,
          origin: origin,
          scores: quickScores(selected),
          skills: quickClassSkills(selected, origin),
          cantrips: cantrips,
          spells: spells,
          discoveredSpells: discoveries,
          startingLevel: level,
          subclass: selected.basicRulesSubclass,
          abilityIncreases: [
            Ability.charisma,
            Ability.charisma,
            if (level >= 8) ...[Ability.constitution, Ability.constitution],
          ],
          name: 'Lore Bard $level',
          id: 'lore-$level',
        );
        expect(() => build(['Fire Bolt']), throwsArgumentError);
        expect(() => build(['Bless', 'Fire Bolt']), throwsArgumentError);
        expect(() => build(['Fire Bolt', 'Fire Bolt']), throwsArgumentError);
        final saved = Character.fromJson(
          build(['Fire Bolt', 'Counterspell']).toJson(),
        );
        expect(
          saved.spells
              .where((s) => s.id.startsWith('whetstone:quick:') && !s.isCantrip)
              .length,
          prepared,
        );
        final grants = saved.spells.where((spell) => spell.isBardDiscovery);
        expect(grants.map((spell) => spell.name), [
          'Fire Bolt',
          'Counterspell',
        ]);
        expect(grants.every(saved.isAlwaysPreparedSpell), isTrue);
        expect(
          grants.every((spell) => spell.castingAbility == Ability.charisma),
          isTrue,
        );
      }
    },
  );

  test(
    'Draconic Sorcerer eight records eight HP and separates fourth-level class grants',
    () {
      const selected = BuiltInClass.sorcerer;
      final origin = quickOrigin(selected);
      final c = buildQuickCharacter(
        selected: selected,
        origin: origin,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, origin),
        cantrips: quickDefaultSpells(selected, origin, 0, 5),
        spells: quickDefaultSpells(selected, origin, 1, 12, startingLevel: 8),
        id: 'draconic-eight',
        name: 'Draconic Eight',
        startingLevel: 8,
        subclass: selected.basicRulesSubclass,
        abilityIncreases: const [
          Ability.charisma,
          Ability.charisma,
          Ability.charisma,
          Ability.constitution,
        ],
      );
      expect(c.draconicHpBonus, 8);
      expect(c.spells.where((s) => s.isDraconicGrant).length, 8);
      expect(
        c.spells.singleWhere((s) => s.name == 'Charm Monster').isDraconicGrant,
        isTrue,
      );
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 4).maximum, 2);
    },
  );
  test(
    'fifth-level Bard, Cleric and Sorcerer have nine preparations and third-level slots',
    () {
      for (final (selected, cantrips, managed) in [
        (BuiltInClass.bard, 3, 0),
        (BuiltInClass.cleric, 4, 6),
        (BuiltInClass.sorcerer, 5, 6),
      ]) {
        final origin = quickOrigin(selected);
        final options = quickSpellOptions(
          selected,
          origin,
          1,
          startingLevel: 5,
        );
        final substitutions = {
          BuiltInClass.bard: 'Hypnotic Pattern',
          BuiltInClass.cleric: 'Spirit Guardians',
          BuiltInClass.sorcerer: 'Fireball',
        };
        final chosenThird = substitutions[selected]!;
        expect(options, contains(chosenThird));
        final choices = quickDefaultSpells(
          selected,
          origin,
          1,
          9,
          startingLevel: 5,
        );
        if (!choices.contains(chosenThird)) choices[0] = chosenThird;
        final c = buildQuickCharacter(
          selected: selected,
          origin: origin,
          scores: quickScores(selected),
          skills: quickClassSkills(selected, origin),
          cantrips: quickDefaultSpells(selected, origin, 0, cantrips),
          spells: choices,
          name: 'Fifth',
          id: 'fifth',
          startingLevel: 5,
          subclass: selected.basicRulesSubclass,
          abilityIncreases: const [Ability.constitution, Ability.wisdom],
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
        expect(
          c.spells
              .where((s) => s.isLifeDomainGrant || s.isDraconicGrant)
              .length,
          managed,
        );
        expect(c.spells.singleWhere((s) => s.name == chosenThird).level, 3);
        expect(
          c.resources.singleWhere((r) => spellSlotLevel(r) == 3).maximum,
          2,
        );
        expect(c.proficiencyBonus, 3);
        if (selected == BuiltInClass.bard) {
          expect(c.bardicInspirationDieSides, 8);
          expect(
            c.resources
                .singleWhere((r) => r.id == bardicInspirationResourceId)
                .rechargePeriod,
            RechargePeriod.shortRest,
          );
        }
      }
    },
  );
  for (final selected in [BuiltInClass.bard, BuiltInClass.sorcerer]) {
    test(
      '${selected.label} prepared counts and class resources track the chosen level',
      () {
        final origin = quickOrigin(selected);
        for (final level in [2, 3]) {
          final ordinary = selected == BuiltInClass.bard
              ? level + 3
              : 2 * level;
          final choices = quickDefaultSpells(
            selected,
            origin,
            1,
            ordinary,
            startingLevel: level,
          );
          if (level == 3) {
            final second = quickSpellOptions(
              selected,
              origin,
              1,
              startingLevel: level,
            ).firstWhere((s) => s == 'Invisibility');
            if (!choices.contains(second)) choices[0] = second;
          }
          final c = buildQuickCharacter(
            selected: selected,
            origin: origin,
            scores: quickScores(selected),
            skills: quickClassSkills(selected, origin),
            cantrips: quickDefaultSpells(
              selected,
              origin,
              0,
              quickCantripCount(selected),
            ),
            spells: choices,
            id: 'quick-test',
            name: 'Quick test',
            startingLevel: level,
            subclass: level == 3 ? selected.basicRulesSubclass : null,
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
            ordinary,
          );
          expect(
            c.spells.any((s) => s.name == 'Invisibility' && s.level == 2),
            level == 3,
          );
          if (selected == BuiltInClass.sorcerer) {
            expect(
              c.resources
                  .singleWhere((r) => r.id == sorceryPointsResourceId)
                  .maximum,
              level,
            );
            expect(
              c.spells.where((s) => s.isDraconicGrant).length,
              level == 3 ? 4 : 0,
            );
            expect(c.draconicHpBonus, level == 3 ? 3 : null);
          } else {
            expect(c.bardicInspirationDieSides, 6);
            expect(
              c.resources
                  .singleWhere((r) => r.id == bardicInspirationResourceId)
                  .maximum,
              3,
            );
          }
        }
      },
    );
  }

  testWidgets(
    'third-level Draconic Sorcerer keeps its starting HP and AC through Customize',
    (tester) async {
      Character? saved;
      await routes.open(
        tester,
        const QuickCharacterCreator(),
        (value) => saved = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick-name')),
        'Draconic Sorcerer',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('quick-class')));
      await helpers.tap(tester, find.text('Sorcerer').last);
      await three.level(tester, 3, selected: 'sorcerer');
      await three.chooseSubclass(tester, BuiltInClass.sorcerer);
      await quick.scrollTap(tester, find.byKey(const ValueKey('quick-review')));
      expect(find.textContaining('HP 29 · AC 13'), findsOneWidget);
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('quick-customize')),
      );
      for (var i = 0; i < 8; i++) {
        await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$i')));
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      final c = saved!;
      expect(c.draconicHpBonus, 3);
      expect(c.maxHp, 29);
      expect(c.armourClass, 13);
      expect(c.resources.singleWhere((r) => spellSlotLevel(r) == 2).maximum, 2);
    },
  );
}
