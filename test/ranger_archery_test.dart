import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/druidic_warrior.dart';
import 'package:whetstone/content/paladin_spells.dart';
import 'package:whetstone/content/ranger_fighting_style.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'druidic_warrior_test.dart' as warrior;
import 'horde_breaker_test.dart' as horde;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'ranger_training_test.dart' as training;
import 'support/sequence_dice_roller.dart';

const bow = Weapon(
  id: 'archery-bow',
  name: 'Practice Bow',
  attackModifier: 5,
  damage: '1d8+3',
  damageFormula: '1d8+3',
  damageType: 'piercing',
  category: WeaponCategory.martialRanged,
  range: '150/600 feet',
);
Character archer() => withBuiltInSpellGrants(
  chooseRangerArchery(
    marks.ranger(2).copyWith(weapons: [bow]),
    confirmedBaseModifiers: true,
  ),
);
Future<void> open(WidgetTester t) =>
    helpers.tap(t, find.byKey(const ValueKey('ranger-archery')));
Future<void> confirm(WidgetTester t) async {
  await helpers.tap(
    t,
    find.byKey(const ValueKey('ranger-archery-confirmation')),
  );
  await helpers.tap(t, find.byKey(const ValueKey('choose-ranger-archery')));
}

void main() {
  for (final (source, level) in [('Fighter', 1), ('Paladin', 2)]) {
    testWidgets(
      '$source grants Archery once and keeps attacks and damage separate',
      (tester) async {
        var c = marks
            .ranger(2)
            .copyWith(
              characterClass: source,
              level: level,
              weapons: [bow],
              subclasses: {},
            );
        var session = lucky.sessionFor(c);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: c,
              initialSession: session,
              onCharacterChanged: (value) => c = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await open(tester);
        expect(find.text('$source Fighting Style · Archery'), findsOneWidget);
        await confirm(tester);
        expect(c.archerySource, source);
        expect(c.hasRangerArchery, isFalse);
        expect(c.twoWeaponFightingOptions, isNot(contains(source)));
        expect(c.archeryOptions, isEmpty);
        final saved = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: session).encode(),
        ).character;
        expect(saved.attackModifierFor(bow), 7);
        expect(saved.weapons.single.attackModifier, 5);
        expect(saved.weapons.single.damageFormula, bow.damageFormula);
        expect(
          saved.copyWith(characterClass: 'Wizard').attackModifierFor(bow),
          5,
        );
        expect(
          chooseArchery(saved, source, confirmedBaseModifiers: true),
          same(saved),
        );
        if (source == 'Paladin') {
          expect(
            () => chooseBlessedWarrior(saved, {'Guidance', 'Light'}),
            throwsArgumentError,
          );
        }
      },
    );
  }
  test(
    'Champion can take a second distinct style at Fighter ten and retains the first',
    () {
      final fighter = marks
          .ranger(2)
          .copyWith(
            characterClass: 'Fighter',
            level: 9,
            subclasses: {'Fighter': 'Champion'},
            twoWeaponFightingClass: 'Fighter',
          );
      expect(fighter.archeryOptions, isEmpty);
      final champion = chooseArchery(
        fighter.copyWith(level: 10),
        'Champion',
        confirmedBaseModifiers: true,
      );
      expect(champion.hasArchery, isTrue);
      expect(champion.hasTwoWeaponFighting, isTrue);
      final restored = Character.fromJson(champion.toJson());
      expect(restored.hasTwoWeaponFighting, isTrue);
      expect(restored.copyWith(level: 9).hasTwoWeaponFighting, isTrue);
      expect(restored.copyWith(level: 9).hasArchery, isFalse);
      expect(
        fighter.copyWith(level: 10, subclasses: {}).archeryOptions,
        isEmpty,
      );
    },
  );

  test(
    'Archery uses the selected class and leaves the other class grant intact',
    () {
      final both = marks
          .ranger(2)
          .copyWith(level: 3, additionalClassLevels: {'Fighter': 1});
      expect(both.archeryOptions, ['Fighter', 'Ranger']);
      final archer = chooseArchery(
        both,
        'Fighter',
        confirmedBaseModifiers: true,
      );
      expect(archer.twoWeaponFightingOptions, ['Ranger']);
      expect(
        archer.copyWith(twoWeaponFightingClass: 'Ranger').hasTwoWeaponFighting,
        isTrue,
      );
      expect(
        archer.copyWith(twoWeaponFightingClass: 'Fighter').hasTwoWeaponFighting,
        isFalse,
      );
      expect(
        () => chooseRangerArchery(archer, confirmedBaseModifiers: true),
        throwsArgumentError,
      );
    },
  );
  test(
    'choice requires Ranger two, explicit base review and no Druidic Warrior alternative',
    () {
      expect(
        () =>
            chooseRangerArchery(marks.ranger(1), confirmedBaseModifiers: true),
        throwsArgumentError,
      );
      expect(
        () =>
            chooseRangerArchery(marks.ranger(2), confirmedBaseModifiers: false),
        throwsArgumentError,
      );
      expect(
        () => chooseRangerArchery(
          warrior.warrior(),
          confirmedBaseModifiers: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => chooseDruidicWarrior(
          archer(),
          {'Guidance', 'Starry Wisp'},
          confirmedStyle: true,
          replacementAvailable: false,
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'Ranged categories and known older names qualify; thrown Melee and unknown weapons do not',
    () {
      final c = archer();
      for (final (name, category, expected) in [
        ('Practice Bow', WeaponCategory.martialRanged, 7),
        ('Dart', WeaponCategory.simpleRanged, 7),
        ('Longbow', null, 7),
        ('Dagger', WeaponCategory.simpleMelee, 5),
        ('Handaxe', null, 5),
        ('Custom bow', null, 5),
        ('Longbow', WeaponCategory.martialMelee, 5),
      ]) {
        final weapon = Weapon(
          id: name,
          name: name,
          attackModifier: 5,
          damage: '1d8',
          category: category,
          range: '20/60 feet',
        );
        expect(c.attackModifierFor(weapon), expected, reason: name);
        expect(weapon.attackModifier, 5);
      }
    },
  );

  test(
    'only attack bonus changes, applies once, and uses Ranger level rather than total',
    () {
      final c = archer();
      expect(c.attackModifierFor(bow), 7);
      expect(
        chooseRangerArchery(
          c,
          confirmedBaseModifiers: true,
        ).attackModifierFor(bow),
        7,
      );
      expect(c.damageFormulaFor(bow), bow.damageFormula);
      final spell = Spell(
        id: 'test-bolt',
        name: 'Test Bolt',
        level: 0,
        prepared: true,
        summary: 'Spell attack',
        rollModifier: 5,
        deriveAttackModifier: false,
      );
      expect(c.attackModifierFor(spell), 5);
      expect(c.copyWith(level: 1).attackModifierFor(bow), 5);
      expect(
        c
            .copyWith(level: 20, additionalClassLevels: {'Fighter': 19})
            .attackModifierFor(bow),
        5,
      );
      expect(
        c
            .copyWith(level: 20, additionalClassLevels: {'Fighter': 18})
            .attackModifierFor(bow),
        7,
      );
    },
  );

  test(
    'definition copies, old defaults and portable export preserve the choice and unmodified bases',
    () {
      final c = archer();
      final session = CharacterSession.fromCharacter(c);
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: session).encode(),
      );
      expect(restored.character.rangerArchery, isTrue);
      expect(restored.character.weapons.single.attackModifier, 5);
      expect(
        restored.character.attackModifierFor(restored.character.weapons.single),
        7,
      );
      expect(c.copyWith(name: 'Renamed').rangerArchery, isTrue);
      expect(
        Character.fromJson(c.toJson()..remove('rangerArchery')).rangerArchery,
        isFalse,
      );
      expect(
        withBuiltInSpellGrants(c.copyWith(level: 1)).features.any(
          (f) => f.id == 'whetstone:ranger:fighting-style-archery',
        ),
        isFalse,
      );
    },
  );

  testWidgets(
    'Profile cancellation is free; confirmed choice preserves state and boosts the actual attack',
    (t) async {
      var c = marks.ranger(2).copyWith(weapons: [bow]);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(currentHp: 8, resourceValues: {favoredEnemyResourceId: 0}),
        inventory: [],
        archivedInventory: [],
      );
      await training.show(t, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(t, find.text('Profile'));
      await open(t);
      expect(
        t
            .widget<FilledButton>(
              find.byKey(const ValueKey('choose-ranger-archery')),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(t, find.text('Cancel'));
      expect(c.rangerArchery, isFalse);
      await open(t);
      await confirm(t);
      expect(c.rangerArchery, isTrue);
      expect(find.text('Druidic Warrior · Choose cantrips'), findsNothing);
      expect(s.characterState.currentHp, 8);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 0);
      expect(s.usedCombatActions, isEmpty);
      s = CharacterSession.fromJson(s.toJson()..['isInCombat'] = true);
      await lucky.show(t, c, s, SequenceDiceRoller([10]), (v) => s = v);
      await helpers.tap(
        t,
        find.byKey(ValueKey('attack-attacks-${bow.actionKey}')),
      );
      expect(
        t.widget<Text>(find.byKey(const ValueKey('latest-roll-total'))).data,
        '17',
      );
      expect(c.weapons.single.attackModifier, 5);
    },
  );

  testWidgets(
    'an existing Druidic Warrior does not offer Archery as a second style',
    (t) async {
      final c = warrior.warrior();
      await lucky.show(
        t,
        c,
        lucky.sessionFor(c),
        SequenceDiceRoller([]),
        (_) {},
      );
      await helpers.tap(t, find.text('Profile'));
      expect(find.byKey(const ValueKey('ranger-archery')), findsNothing);
      expect(find.text('Druidic Warrior · Choose cantrips'), findsOneWidget);
    },
  );

  testWidgets(
    'Horde Breaker uses the same Archery bonus without doubling it or spending another Action',
    (t) async {
      final c = horde.hunter(weapon: bow).copyWith(rangerArchery: true);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([10, 11]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await horde.attack(t, weapon: bow);
      await horde.confirm(t);
      expect(find.textContaining('Attack total 18'), findsOneWidget);
      await helpers.tap(t, find.text('Miss'));
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 2);
      expect(s.hordeBreakerUsedThisTurn, isTrue);
    },
  );

  testWidgets(
    'detailed editing retains Archery without baking it into weapon numbers',
    (t) async {
      final c = archer();
      Character? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Open'),
                onPressed: () async {
                  result = await Navigator.push<Character>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CharacterEditor(character: c),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await helpers.tap(t, find.text('Open'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      expect(result!.rangerArchery, isTrue);
      expect(result!.weapons.single.attackModifier, 5);
      expect(result!.attackModifierFor(result!.weapons.single), 7);
    },
  );

  testWidgets('Archery choice remains usable at phone width with larger text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    var c = marks.ranger(2);
    var s = lucky.sessionFor(c);
    await training.show(t, c, s, (v) => c = v, (v) => s = v);
    await helpers.tap(t, find.text('Profile'));
    await open(t);
    await confirm(t);
    expect(c.rangerArchery, isTrue);
    expect(t.takeException(), isNull);
  });
}
