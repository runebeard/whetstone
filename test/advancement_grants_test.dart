import 'package:whetstone/models/ability.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/advancement_grants.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  test(
    'Both directions of a class correction show the previous benefit and the effective result',
    () {
      for (final (type, tier, benefit, lower, higher) in [
        (BuiltInClass.fighter, 11, 'Extra Attack', '2 attacks', '3 attacks'),
        (BuiltInClass.bard, 10, 'Bardic Inspiration', '1d8', '1d10'),
        (BuiltInClass.monk, 10, 'Flurry of Blows', '2 strikes', '3 strikes'),
        (BuiltInClass.paladin, 18, 'Aura of Protection', '10 ft', '30 ft'),
        (
          BuiltInClass.barbarian,
          17,
          'Brutal Strike',
          '1d10 · 1 effect',
          '2d10 · 2 effects',
        ),
      ]) {
        final template = builds.buildSuggestion(type, 3);
        Character at(int rank) => template.copyWith(
          level: 20,
          additionalClassLevels: {'Cleric': 20 - rank},
        );
        final before = at(tier - 1);
        final after = at(tier);
        expect(
          newClassGrants(before, after, includePreviousValues: true),
          contains('$benefit · $lower → $higher'),
        );
        expect(
          newClassGrants(after, before, includePreviousValues: true),
          contains('$benefit · $higher → $lower'),
        );
        expect(newClassGrants(before, after), contains('$benefit · $higher'));
        expect(
          newClassGrants(after, after, includePreviousValues: true),
          isEmpty,
        );
      }
    },
  );

  for (final (kind, thresholds) in [
    (
      BuiltInClass.cleric,
      {
        2: 'Turn Undead',
        5: 'Sear Undead',
        7: 'Blessed Strikes · Divine Strike',
        10: 'Divine Intervention',
        14: 'Improved Blessed Strikes · 2d8',
        20: 'Greater Divine Intervention',
      },
    ),
    (
      BuiltInClass.druid,
      {
        2: 'Wild Companion',
        5: 'Wild Resurgence',
        7: 'Elemental Fury · Primal Strike',
        15: 'Improved Elemental Fury · 2d8',
        18: 'Beast Spells',
        20: 'Archdruid',
      },
    ),
    (
      BuiltInClass.paladin,
      {
        3: 'Divine Sense',
        5: 'Faithful Steed',
        6: 'Aura of Protection · 10 ft',
        9: 'Abjure Foes',
        10: 'Aura of Courage',
        11: 'Radiant Strikes · 1d8',
        14: 'Restoring Touch',
        18: 'Aura of Protection · 30 ft',
      },
    ),
  ]) {
    test(
      '${kind.label} divine and primal grants are conditional on the class split',
      () {
        final hero = builds.buildSuggestion(kind, 3);
        Character split(int rank) => hero.copyWith(
          level: 20,
          additionalClassLevels: {if (rank < 20) 'Fighter': 20 - rank},
          blessedStrikes: kind == BuiltInClass.cleric
              ? BlessedStrikes.divineStrike
              : null,
          elementalFury: kind == BuiltInClass.druid
              ? ElementalFury.primalStrike
              : null,
        );
        for (final feature in thresholds.entries) {
          final previous = split(feature.key - 1);
          final next = Character.fromJson(split(feature.key).toJson());
          expect(newClassGrants(previous, next), contains(feature.value));
          expect(newClassGrants(next, next), isEmpty);
          if (!feature.value.startsWith('Aura of Protection · 30')) {
            expect(
              removedClassBenefits(next, previous),
              contains(feature.value.split(' · ').first),
            );
          }
        }
        if (kind == BuiltInClass.druid) {
          expect(
            newClassGrants(
              split(14),
              split(
                15,
              ).copyWith(elementalFury: ElementalFury.potentSpellcasting),
            ),
            contains('Improved Elemental Fury · 300 ft'),
          );
          expect(
            newClassGrants(
              split(14),
              split(15).copyWith(clearElementalFury: true),
            ).join(),
            isNot(contains('Improved Elemental Fury')),
          );
        }
        if (kind == BuiltInClass.cleric) {
          expect(
            newClassGrants(
              split(13),
              split(
                14,
              ).copyWith(blessedStrikes: BlessedStrikes.potentSpellcasting),
            ),
            contains('Improved Blessed Strikes · Temporary HP'),
          );
          expect(
            newClassGrants(
              split(13),
              split(14).copyWith(clearBlessedStrikes: true),
            ).join(),
            isNot(contains('Improved Blessed Strikes')),
          );
        }
      },
    );
  }

  for (final (type, unlocks) in [
    (
      BuiltInClass.bard,
      {
        2: 'Jack of All Trades',
        3: 'Bonus Proficiencies',
        5: 'Font of Inspiration',
        6: 'Magical Discoveries',
        7: 'Countercharm',
        10: 'Magical Secrets',
        18: 'Superior Inspiration',
        20: 'Words of Creation',
      },
    ),
    (
      BuiltInClass.sorcerer,
      {2: 'Font of Magic', 7: 'Sorcery Incarnate', 20: 'Arcane Apotheosis'},
    ),
    (
      BuiltInClass.warlock,
      {
        11: 'Mystic Arcanum · Level 6',
        13: 'Mystic Arcanum · Level 6, Level 7',
        15: 'Mystic Arcanum · Level 6, Level 7, Level 8',
        17: 'Mystic Arcanum · Level 6, Level 7, Level 8, Level 9',
        20: 'Eldritch Master',
      },
    ),
  ]) {
    test(
      '${type.label} casting features use class levels even at total level twenty',
      () {
        final base = builds.buildSuggestion(type, 3);
        Character split(int rank) => base.copyWith(
          level: 20,
          additionalClassLevels: {if (rank < 20) 'Fighter': 20 - rank},
        );
        for (final entry in unlocks.entries) {
          final before = split(entry.key - 1);
          final after = Character.fromJson(split(entry.key).toJson());
          expect(
            newClassGrants(before, after).where((name) => name == entry.value),
            hasLength(1),
            reason: entry.value,
          );
          if (!entry.value.contains(' · ')) {
            expect(removedClassBenefits(after, before), contains(entry.value));
          }
        }
      },
    );
  }

  test(
    'Ranger benefits follow the split even when old grants remain on the draft',
    () {
      final ranger = builds.buildSuggestion(BuiltInClass.ranger, 3);
      Character at(int tier) => ranger.copyWith(
        level: 20,
        additionalClassLevels: {if (tier < 20) 'Fighter': 20 - tier},
      );
      for (final (level, label) in [
        (6, 'Roving'),
        (11, 'Superior Hunter’s Prey'),
        (15, 'Superior Hunter’s Defense'),
        (17, 'Precise Hunter'),
        (18, 'Feral Senses'),
        (20, 'Foe Slayer'),
      ]) {
        final previous = at(level - 1);
        final next = withBuiltInSpellGrants(at(level));
        expect(
          newClassGrants(previous, next).where((name) => name == label),
          hasLength(1),
        );
        final corrected = next.copyWith(
          additionalClassLevels: previous.additionalClassLevels,
        );
        expect(removedClassBenefits(next, corrected), contains(label));
        expect(
          newClassGrants(next, Character.fromJson(next.toJson())),
          isEmpty,
        );
      }
    },
  );

  test(
    'Subclass correction flags just the withdrawn automatic spell grants',
    () {
      final hero = withBuiltInSpellGrants(
        builds.buildSuggestion(BuiltInClass.warlock, 5),
      );
      final lower = hero.copyWith(
        additionalClassLevels: {'Fighter': 3},
        subclasses: {'Fighter': 'Champion'},
      );
      final previous = hero.spells
          .where((spell) => spell.isFiendGrant)
          .map((spell) => spell.name)
          .toSet();
      expect(previous, isNotEmpty);
      final removed = removedClassBenefits(hero, lower);
      final spells = removed.singleWhere(
        (label) => label.startsWith('Granted spells · '),
      );
      for (final name in previous) {
        expect(spells, contains(name));
      }
      for (final spell in hero.spells.where((spell) => !spell.isFiendGrant)) {
        expect(spells, isNot(contains(spell.name)));
      }
      expect(removedClassBenefits(hero, hero), isEmpty);
    },
  );

  for (final (type, gates) in [
    (
      BuiltInClass.fighter,
      {
        2: 'Tactical Mind',
        5: 'Tactical Shift',
        9: 'Tactical Master',
        13: 'Studied Attacks',
        15: 'Superior Critical',
      },
    ),
    (
      BuiltInClass.monk,
      {
        3: 'Deflect Attacks',
        4: 'Slow Fall · Reduce damage by 20',
        5: 'Stunning Strike',
        6: 'Empowered Strikes',
        9: 'Acrobatic Movement',
        10: 'Flurry of Blows · 3 strikes',
        13: 'Deflect Energy',
        14: 'Disciplined Survivor',
        15: 'Perfect Focus',
        18: 'Superior Defense',
        20: 'Body and Mind',
      },
    ),
    (
      BuiltInClass.barbarian,
      {
        2: 'Danger Sense',
        3: 'Primal Knowledge',
        7: 'Instinctive Pounce',
        9: 'Brutal Strike · 1d10 · 1 effect',
        11: 'Relentless Rage',
        13: 'Improved Brutal Strike',
        15: 'Persistent Rage',
        17: 'Brutal Strike · 2d10 · 2 effects',
        18: 'Indomitable Might',
        20: 'Primal Champion',
      },
    ),
  ]) {
    test(
      '${type.label} review follows its own level and sees each upgrade exactly once',
      () {
        final base = builds.buildSuggestion(type, 3);
        Character at(int rank) => base.copyWith(
          level: 20,
          additionalClassLevels: {if (rank < 20) 'Cleric': 20 - rank},
        );
        for (final gate in gates.entries) {
          final before = at(gate.key - 1);
          final after = Character.fromJson(at(gate.key).toJson());
          expect(
            newClassGrants(before, after).where((g) => g == gate.value),
            hasLength(1),
            reason: gate.value,
          );
          expect(newClassGrants(after, after), isEmpty);
          if (!gate.value.contains(' · ')) {
            expect(removedClassBenefits(after, before), contains(gate.value));
          }
        }
      },
    );
  }

  test(
    'Rogue advancement tracks class thresholds and keeps Evasion from Monk',
    () {
      final starting = builds.buildSuggestion(BuiltInClass.rogue, 3);
      for (final (level, label) in [
        (2, 'Cunning Action'),
        (3, 'Steady Aim'),
        (5, 'Uncanny Dodge'),
        (5, 'Cunning Strike'),
        (7, 'Reliable Talent'),
        (7, 'Evasion'),
        (11, 'Improved Cunning Strike'),
        (14, 'Devious Strikes'),
        (15, 'Slippery Mind'),
        (18, 'Elusive'),
      ]) {
        Character split(int tier) => starting.copyWith(
          level: 20,
          additionalClassLevels: {'Fighter': 20 - tier},
        );
        final before = split(level - 1);
        final after = Character.fromJson(split(level).toJson());
        expect(newClassGrants(before, after), contains(label));
        expect(removedClassBenefits(after, before), contains(label));
        expect(newClassGrants(after, after), isEmpty);
      }
      final both = starting.copyWith(
        level: 14,
        additionalClassLevels: {'Monk': 7},
      );
      final changed = both.copyWith(additionalClassLevels: {'Monk': 8});
      expect(removedClassBenefits(both, changed), isNot(contains('Evasion')));
      expect(removedClassBenefits(both, changed), contains('Reliable Talent'));
    },
  );

  for (final (type, tier, name) in [
    (BuiltInClass.wizard, 3, 'Potent Cantrip'),
    (BuiltInClass.wizard, 6, 'Sculpt Spells'),
    (BuiltInClass.wizard, 14, 'Overchannel'),
    (BuiltInClass.wizard, 10, 'Empowered Evocation'),
    (BuiltInClass.bard, 3, 'Cutting Words'),
    (BuiltInClass.bard, 14, 'Peerless Skill'),
    (BuiltInClass.cleric, 3, 'Disciple of Life'),
    (BuiltInClass.cleric, 3, 'Preserve Life'),
    (BuiltInClass.cleric, 6, 'Blessed Healer'),
    (BuiltInClass.cleric, 17, 'Supreme Healing'),
    (BuiltInClass.monk, 3, 'Open Hand Technique'),
    (BuiltInClass.rogue, 3, 'Fast Hands'),
    (BuiltInClass.rogue, 13, 'Use Magic Device'),
    (BuiltInClass.monk, 17, 'Quivering Palm'),
    (BuiltInClass.monk, 11, 'Fleet Step'),
    (BuiltInClass.paladin, 3, 'Sacred Weapon'),
    (BuiltInClass.paladin, 7, 'Aura of Devotion'),
    (BuiltInClass.paladin, 15, 'Smite of Protection'),
    (BuiltInClass.paladin, 20, 'Holy Nimbus'),
    (BuiltInClass.warlock, 3, 'Dark One’s Blessing'),
    (BuiltInClass.ranger, 11, 'Superior Hunter’s Prey'),
    (BuiltInClass.ranger, 15, 'Superior Hunter’s Defense'),
    (BuiltInClass.druid, 6, 'Natural Recovery'),
    (BuiltInClass.druid, 14, 'Nature’s Sanctuary'),
    (BuiltInClass.barbarian, 3, 'Frenzy'),
    (BuiltInClass.barbarian, 6, 'Mindless Rage'),
    (BuiltInClass.barbarian, 10, 'Retaliation'),
    (BuiltInClass.fighter, 3, 'Remarkable Athlete'),
    (BuiltInClass.fighter, 10, 'Heroic Warrior'),
    (BuiltInClass.fighter, 18, 'Survivor'),
  ]) {
    test(
      '$name follows subclass level through gain, correction and reload',
      () {
        final base = builds.buildSuggestion(BuiltInClass.sorcerer, 2);
        Character split(int rank) => base.copyWith(
          level: 20,
          additionalClassLevels: {type.label: rank},
          subclasses: {if (rank >= 3) type.label: type.basicRulesSubclass},
        );
        final before = split(tier - 1);
        final after = Character.fromJson(split(tier).toJson());
        expect(progressionBenefits(before), isNot(contains(name)));
        expect(progressionBenefits(after), contains(name));
        expect(newClassGrants(before, after).join(), contains(name));
        expect(removedClassBenefits(after, before), contains(name));
        expect(newClassGrants(after, after), isEmpty);
        expect(
          progressionBenefits(
            after.copyWith(subclasses: {type.label: 'Other'}),
          ),
          isNot(contains(name)),
        );
      },
    );
  }

  test(
    'Sorcerer levels never inflate Rage damage or Bardic Inspiration and an existing language is not a grant',
    () {
      final first = builds
          .buildSuggestion(BuiltInClass.barbarian, 3)
          .copyWith(
            level: 9,
            additionalClassLevels: {'Bard': 4, 'Sorcerer': 2},
          );
      final other = first.copyWith(
        level: 10,
        additionalClassLevels: {'Bard': 4, 'Sorcerer': 3},
      );
      final noGain = newClassGrants(first, other).join();
      expect(noGain, isNot(contains('Rage damage')));
      expect(noGain, isNot(contains('Bardic Inspiration')));
      final improved = other.copyWith(
        level: 17,
        additionalClassLevels: {'Bard': 5, 'Sorcerer': 3},
      );
      expect(
        newClassGrants(other, improved),
        containsAll(['Rage damage · +3', 'Bardic Inspiration · 1d8']),
      );
    },
  );

  test('Rogue 15 and Monk 14 preview only new saving throw proficiencies', () {
    for (final type in [BuiltInClass.rogue, BuiltInClass.monk]) {
      final tier = type == BuiltInClass.rogue ? 15 : 14;
      final start = builds
          .buildSuggestion(type, 3)
          .copyWith(
            level: tier - 1,
            savingThrowProficiencies: {Ability.strength, Ability.dexterity},
          );
      final after = start.copyWith(level: tier);
      final entry = newClassGrants(
        start,
        after,
      ).singleWhere((v) => v.startsWith('Saving throw proficiency'));
      expect(entry, contains('Wisdom'));
      expect(entry, contains('Charisma'));
      expect(entry, isNot(contains('Strength')));
      expect(entry, isNot(contains('Dexterity')));
      expect(entry.contains('Constitution'), type == BuiltInClass.monk);
    }
  });
  testWidgets(
    'Champion level ten preview marks only the unassigned second Fighting Style',
    (tester) async {
      final hero = builds
          .buildSuggestion(BuiltInClass.fighter, 3)
          .copyWith(level: 9, defenseStyleClass: 'Fighter');
      await routes.open(tester, CharacterAdvancement(character: hero), (_) {});
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '10',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      Future<void> review(bool pending) async {
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        final outstanding = find.byKey(
          const ValueKey('advancement-outstanding-choices'),
        );
        expect(outstanding, pending ? findsOneWidget : findsNothing);
        if (pending) {
          expect(
            tester.widget<Text>(outstanding).data,
            contains('Champion · Fighting Style'),
          );
        }
        await helpers.tap(tester, find.text('Back to choices'));
      }

      await review(true);
      await quick.scrollTap(
        tester,
        find.byKey(const ValueKey('advancement-style-Champion')),
      );
      await helpers.tap(tester, find.text('Archery').last);
      await review(false);
      expect(hero.archerySource, isNull);
    },
  );

  test('unspent subclass choices follow class tiers and saved selections', () {
    final ranger = builds
        .buildSuggestion(BuiltInClass.ranger, 3)
        .copyWith(
          level: 8,
          additionalClassLevels: {'Fighter': 2},
          subclasses: {'Ranger': 'Hunter'},
        );
    expect(outstandingClassChoices(ranger), contains('Hunter’s Prey'));
    expect(
      outstandingClassChoices(ranger),
      isNot(contains('Defensive Tactics')),
    );
    expect(
      outstandingClassChoices(ranger),
      isNot(contains('Fighter subclass')),
    );
    final more = ranger.copyWith(
      level: 10,
      additionalClassLevels: {'Fighter': 3},
    );
    expect(
      outstandingClassChoices(more),
      containsAll(['Hunter’s Prey', 'Defensive Tactics', 'Fighter subclass']),
    );
    final picked = more.copyWith(
      hunterPrey: HunterPrey.hordeBreaker,
      hunterDefense: HunterDefense.multiattackDefense,
      subclasses: {'Ranger': 'Hunter', 'Fighter': 'Champion'},
    );
    final review = outstandingClassChoices(Character.fromJson(picked.toJson()));
    expect(review, isNot(contains('Hunter’s Prey')));
    expect(review, isNot(contains('Defensive Tactics')));
    expect(review, isNot(contains('Fighter subclass')));
  });

  testWidgets(
    'saved nonstandard subclass remains visible and can be restored before saving',
    (tester) async {
      final hero = builds
          .buildSuggestion(BuiltInClass.fighter, 3)
          .copyWith(subclasses: {'Fighter': 'Old Vanguard'});
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      final chooser = find.byKey(
        const ValueKey('advancement-subclass-fighter'),
      );
      await quick.scrollTap(tester, chooser);
      await helpers.tap(tester, find.text('Choose later').last);
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      expect(
        find.byKey(const ValueKey('advancement-outstanding-choices')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('advancement-outstanding-choices')),
            )
            .data,
        contains('Fighter subclass'),
      );
      await helpers.tap(tester, find.text('Back to choices'));
      await quick.scrollTap(tester, chooser);
      await helpers.tap(tester, find.text('Old Vanguard · Saved').last);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved!.subclasses, hero.subclasses);
    },
  );

  for (final type in BuiltInClass.values) {
    test(
      '${type.label} only reports the new subclass and new automatic spell grants once',
      () {
        final hero = builds.buildSuggestion(type, 3);
        final before = hero.copyWith(
          level: 2,
          subclasses: {},
          spells: [],
          resources: [],
        );
        final after = before.copyWith(
          level: 3,
          subclasses: hero.subclasses,
          resources: type.classResources(
            3,
            charismaModifier: 2,
            subclass: type.basicRulesSubclass,
          ),
        );
        final delta = newClassGrants(before, after);
        expect(delta, contains('${type.label} · ${type.basicRulesSubclass}'));
        expect(
          newClassGrants(after, Character.fromJson(after.toJson())),
          isEmpty,
        );
        final earlier = withBuiltInSpellGrants(
          before,
        ).spells.map((s) => s.id).toSet();
        for (final spell in withBuiltInSpellGrants(after).spells) {
          if (spell.isClassGrant && !earlier.contains(spell.id)) {
            expect(delta.join(', '), contains(spell.name));
          }
        }
      },
    );
  }
  test(
    'a split level does not activate a primary subclass early or stack Extra Attack',
    () {
      final draft = builds
          .buildSuggestion(BuiltInClass.fighter, 3)
          .copyWith(
            level: 6,
            additionalClassLevels: {'Ranger': 4},
            subclasses: {'Ranger': 'Hunter'},
          );
      final leveled = draft.copyWith(
        level: 7,
        additionalClassLevels: {'Ranger': 5},
      );
      expect(
        newClassGrants(draft, leveled),
        contains('Extra Attack · 2 attacks'),
      );
      expect(
        newClassGrants(draft, leveled).join(),
        isNot(contains('Champion')),
      );
      final champion = leveled.copyWith(
        level: 10,
        subclasses: {'Ranger': 'Hunter', 'Fighter': 'Champion'},
      );
      final gains = newClassGrants(leveled, champion).join();
      expect(gains, contains('Champion critical range'));
      expect(gains, isNot(contains('Extra Attack')));
      expect(gains, isNot(contains('Hunter’s Prey')));
    },
  );
  testWidgets(
    'advancement preview displays level gains without editing the original',
    (tester) async {
      final hero = builds.buildSuggestion(BuiltInClass.fighter, 3);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      final grants = tester.widget<Text>(
        find.byKey(const ValueKey('advancement-dnd-level-grants')),
      );
      expect(grants.data, contains('Extra Attack · 2 attacks'));
      expect(grants.data, isNot(contains('Champion critical range')));
      await helpers.tap(tester, find.text('Back to choices'));
      expect(saved, isNull);
      expect(hero.level, 3);
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.attacksPerAction, 2);
    },
  );
}
