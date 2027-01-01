import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_weapon_reference.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'quick_create_test.dart' as starting;
import 'quick_create_level_two_test.dart' as routes;
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/check_roll.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/widgets/beta5_weapon_reference_picker.dart';
import 'package:whetstone/widgets/weapon_editor_dialog.dart';
import 'ranger_favored_enemy_test.dart' as marks;

Future<void> tap(WidgetTester t, Finder finder) async {
  if (t.widget(finder.last) is CheckboxListTile) {
    finder = find.descendant(of: finder, matching: find.byType(Checkbox));
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(finder.last);
  await t.pumpAndSettle();
  await t.tap(finder.last);
  await t.pumpAndSettle();
}

Future<void> choose(WidgetTester t, String name) async {
  await tap(t, find.byKey(const ValueKey('browse-beta5-weapons')));
  await t.enterText(
    find.byKey(const ValueKey('reference-weapon-search')),
    name,
  );
  await t.pumpAndSettle();
  await tap(t, find.text(name));
  await tap(t, find.text('Use weapon details'));
}

Future<void> openEditor(WidgetTester t, void Function(Weapon?) onResult) async {
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              onResult(
                await showDialog<Weapon>(
                  context: context,
                  builder: (_) =>
                      const WeaponEditorDialog(canSelectMastery: true),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tap(t, find.text('Open'));
}

void main() {
  testWidgets(
    'Correcting Fighter 4 to 3 offers a staged mastery release across all copies',
    (tester) async {
      final hero = starting
          .build(BuiltInClass.fighter)
          .copyWith(
            level: 5,
            additionalClassLevels: {'Rogue': 1},
            weapons: [
              for (final name in [
                'Dagger',
                'Spear',
                'Shortbow',
                'Longbow',
                ' longbow ',
              ])
                Weapon(
                  id: name,
                  name: name,
                  attackModifier: 4,
                  damage: '1d6',
                  mastery: WeaponMastery.forWeapon(name.trim()),
                ),
            ],
          );
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (v) => saved = v,
      );
      final field = find.byKey(const ValueKey('advancement-class-rogue'));
      await tester.ensureVisible(field);
      await tester.enterText(field, '2');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Preview level-up'));
      expect(find.text('Limit 4 → 3 · 4 selected'), findsOneWidget);
      await tap(tester, find.text('Back to choices'));
      final drop = find.byKey(
        const ValueKey('advancement-release-mastery-longbow'),
      );
      await tester.scrollUntilVisible(
        drop,
        280,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, drop);
      expect(saved, isNull);
      expect(hero.weapons.where((item) => item.mastery != null), hasLength(5));
      await tap(tester, find.byTooltip('Preview level-up'));
      expect(find.text('Remove mastery · Longbow'), findsOneWidget);
      expect(find.text('Limit 4 → 3 · 3 selected'), findsOneWidget);
      await tap(tester, find.text('Back to choices'));
      await tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = Character.fromJson(saved!.toJson());
      expect(restored.levelInClass('Fighter'), 3);
      expect(restored.weapons, hasLength(5));
      expect(
        restored.weapons.where((w) => w.mastery == null).map((w) => w.id),
        unorderedEquals(['Longbow', ' longbow ']),
      );
      expect(restored.weapons.every((w) => w.damage == '1d6'), isTrue);
    },
  );

  testWidgets(
    'A fourth Fighter mastery can be undone and covers every copy of that weapon',
    (tester) async {
      final fighter = starting
          .build(BuiltInClass.fighter)
          .copyWith(
            level: 3,
            weapons: [
              for (final name in [
                'Dagger',
                'Spear',
                'Shortbow',
                'Longbow',
                ' longbow ',
              ])
                Weapon(
                  id: name,
                  name: name,
                  attackModifier: 4,
                  damage: '1d6',
                  mastery: name.trim().toLowerCase() == 'longbow'
                      ? null
                      : WeaponMastery.forWeapon(name),
                ),
            ],
          );
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: fighter),
        (v) => saved = v,
      );
      final field = find.byKey(const ValueKey('advancement-level'));
      await tester.enterText(field, '4');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final pick = find.byKey(const ValueKey('advancement-mastery-longbow'));
      await tester.scrollUntilVisible(
        pick,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, pick);
      expect(find.text('Weapon Mastery · 4/4'), findsOneWidget);
      await tap(tester, find.byTooltip('Undo mastery for Longbow'));
      expect(find.text('Weapon Mastery · 3/4'), findsOneWidget);
      await tap(tester, pick);
      await tester.scrollUntilVisible(
        field,
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, '3');
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved, isNull);
      expect(find.textContaining('Undo excess Weapon Mastery'), findsOneWidget);
      await tester.enterText(field, '4');
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(
        saved!.weapons.where((w) => w.mastery == WeaponMastery.slow),
        hasLength(2),
      );
      expect(fighter.weapons.where((w) => w.mastery == null), hasLength(2));
    },
  );

  for (final tier in [3, 4]) {
    testWidgets(
      'Fighter $tier with two Rogue levels checks mastery against the Fighter tier',
      (tester) async {
        final hero = starting
            .build(BuiltInClass.fighter)
            .copyWith(
              level: tier + 2,
              additionalClassLevels: {'Rogue': 2},
              weapons: [
                for (final name in ['Spear', 'Dagger', 'Greatsword'])
                  Weapon(
                    id: name,
                    name: name,
                    attackModifier: 4,
                    damage: '1d6',
                    mastery: WeaponMastery.forWeapon(name),
                  ),
              ],
            );
        await tester.pumpWidget(
          MaterialApp(home: CharacterAdvancement(character: hero)),
        );
        await tester.pumpAndSettle();
        final add = find.byKey(const ValueKey('advancement-add-weapon'));
        await tester.scrollUntilVisible(
          add,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(tester, add);
        final dialog = tester.widget<WeaponEditorDialog>(
          find.byType(WeaponEditorDialog),
        );
        expect(dialog.allowsMasteryFor!('Longbow'), tier == 4);
        expect(dialog.allowsMasteryFor!('Dagger'), isTrue);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterEditor(character: hero),
          ),
        );
        await tester.pumpAndSettle();
        for (var step = 0; step < 3; step++) {
          await tap(tester, find.byKey(ValueKey('creator-continue-$step')));
        }
        await tap(tester, find.byKey(const ValueKey('add-weapon')));
        final editor = tester.widget<WeaponEditorDialog>(
          find.byType(WeaponEditorDialog),
        );
        expect(editor.allowsMasteryFor!('Longbow'), tier == 4);
        expect(editor.allowsMasteryFor!('Dagger'), isTrue);
      },
    );
  }

  testWidgets('New spellcaster weapons prefill only with class proficiency', (
    t,
  ) async {
    final wizard = starting.build(BuiltInClass.wizard);
    await t.pumpWidget(MaterialApp(home: CharacterEditor(character: wizard)));
    for (var step = 0; step < 3; step++) {
      await tap(t, find.byKey(ValueKey('creator-continue-$step')));
    }
    await tap(t, find.byKey(const ValueKey('add-weapon')));
    await choose(t, 'Quarterstaff');
    String attack() => t
        .widget<TextFormField>(
          find.byKey(const ValueKey('weapon-attack-modifier')),
        )
        .controller!
        .text;
    expect(
      attack(),
      (wizard.abilityModifierFor(Ability.strength) + wizard.proficiencyBonus)
          .toString(),
    );
    await choose(t, 'Greatsword');
    expect(attack(), isEmpty);
    expect(
      find.byKey(const ValueKey('weapon-reference-reviewed')),
      findsOneWidget,
    );
  });

  testWidgets(
    'Level-up weapon review uses the proposed proficiency and leaves existing entries alone',
    (t) async {
      final fighter = starting
          .build(BuiltInClass.fighter)
          .copyWith(level: 4, proficiencyBonus: 2);
      final original = [...fighter.weapons];
      await t.pumpWidget(
        MaterialApp(home: CharacterAdvancement(character: fighter)),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('advancement-level')), '5');
      await t.enterText(
        find.byKey(const ValueKey('advancement-proficiency')),
        '3',
      );
      await t.pumpAndSettle();
      final add = find.byKey(const ValueKey('advancement-add-weapon'));
      await t.scrollUntilVisible(
        add,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(t, add);
      await choose(t, 'Longbow');
      expect(
        t
            .widget<TextFormField>(
              find.byKey(const ValueKey('weapon-attack-modifier')),
            )
            .controller!
            .text,
        (fighter.abilityModifierFor(Ability.dexterity) + 3).toString(),
      );
      expect(fighter.weapons, orderedEquals(original));
    },
  );

  testWidgets(
    'Druid Warden training fills martial reference modifiers for review',
    (t) async {
      const druid = BuiltInClass.druid;
      final origin = quickOrigin(druid);
      final character = buildQuickCharacter(
        selected: druid,
        origin: origin,
        scores: quickScores(druid),
        skills: quickClassSkills(druid, origin),
        cantrips: quickDefaultSpells(druid, origin, 0, 2),
        spells: quickDefaultSpells(druid, origin, 1, 4),
        primalOrder: PrimalOrder.warden,
        name: 'Warden',
        id: 'warden-test',
      );
      await t.pumpWidget(
        MaterialApp(home: CharacterEditor(character: character)),
      );
      for (var step = 0; step < 3; step++) {
        await tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await tap(t, find.byKey(const ValueKey('add-weapon')));
      final strength = character.abilityModifierFor(Ability.strength);
      final dexterity = character.abilityModifierFor(Ability.dexterity);
      String field(String key) =>
          t.widget<TextFormField>(find.byKey(ValueKey(key))).controller!.text;
      for (final (name, dice, ability) in [
        ('Longsword', '1d8', strength),
        ('Rapier', '1d8', dexterity > strength ? dexterity : strength),
        ('Longbow', '1d8', dexterity),
      ]) {
        await choose(t, name);
        expect(
          field('weapon-attack-modifier'),
          '${ability + character.proficiencyBonus}',
        );
        final damage = DiceExpression.tryParse(field('weapon-damage'))!;
        expect('${damage.diceCount}d${damage.dieSides}', dice);
        expect(damage.modifier, ability);
      }
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('save-weapon')))
            .onPressed,
        isNull,
      );
      expect(character.hasWardenTraining, isTrue);
      expect(
        character.copyWith(primalOrder: PrimalOrder.magician).hasWardenTraining,
        isFalse,
      );
    },
  );

  test('all 39 entries exactly preserve the retained original source', () {
    final source = jsonDecode(
      File(
        'recovery/beta5-reference/original-installed-srd-packs.json',
      ).readAsStringSync(),
    );
    final weapons =
        source['packs']['whetstone-dnd-2024-srd']['weapons'] as List;
    expect(beta5WeaponReferenceData.length, 39);
    for (final weapon in weapons) {
      expect(beta5WeaponReferenceData[weapon['name']], weapon);
    }
  });

  test(
    '37 dice templates retain equipment details without granting mastery or stats',
    () {
      var count = 0;
      for (final name in beta5WeaponReferenceData.keys) {
        final data = beta5WeaponReferenceData[name]!;
        final weapon = beta5ReferenceWeapon(name);
        if (weapon == null) continue;
        count++;
        expect(weapon.damageFormula, data['damageFormula']);
        expect(weapon.versatileDamageFormula, data['versatileDamageDice']);
        expect(weapon.properties, data['properties']);
        expect(weapon.category!.name, data['category']);
        expect(weapon.normalRange, data['normalRange']);
        expect(weapon.longRange, data['longRange']);
        expect(weapon.attackModifier, 0);
        expect(weapon.mastery, isNull);
        expect(weapon.usesStrength, isFalse);
        expect(weapon.ammunitionName, isNull);
      }
      expect(count, 37);
      expect(beta5ReferenceWeapon('Blowgun'), isNull);
      expect(beta5ReferenceWeapon('Unarmed Strike'), isNull);
      expect(() => beta5ReferenceWeapon('Not a weapon'), throwsArgumentError);
    },
  );

  testWidgets('property search and category filter combine and clear', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: Beta5WeaponReferencePicker()));
    await t.enterText(
      find.byKey(const ValueKey('reference-weapon-search')),
      '  finesse ',
    );
    await t.pumpAndSettle();
    final count = beta5WeaponReferenceData.values
        .where((d) => (d['properties'] as List).contains('finesse'))
        .length;
    expect(find.text('$count weapons'), findsOneWidget);
    await tap(t, find.text('All categories'));
    await tap(t, find.text('Simple ranged'));
    expect(find.text('1 weapon'), findsOneWidget);
    expect(find.text('Dart'), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('reference-weapon-search')),
      'no-such-weapon',
    );
    await t.pumpAndSettle();
    expect(find.text('0 weapons'), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('reference-weapon-search')),
      '',
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Simple ranged'));
    await tap(t, find.text('All categories'));
    expect(find.text('39 weapons'), findsOneWidget);
  });

  testWidgets('fixed damage remains accurate reference with no invented roll', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: Beta5WeaponReferencePicker()));
    await t.enterText(
      find.byKey(const ValueKey('reference-weapon-search')),
      'Blowgun',
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Blowgun'));
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('1 Piercing · Martial ranged'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Fixed damage reference only'), findsOneWidget);
    expect(find.textContaining('CC BY 4.0'), findsOneWidget);
    expect(find.text('Use weapon details'), findsNothing);
    await tap(t, find.text('Back'));
    expect(find.text('1 weapon'), findsOneWidget);
  });

  testWidgets(
    'dirty draft is replaced and saving requires base modifiers and review',
    (t) async {
      Weapon? result;
      await openEditor(t, (value) => result = value);
      await t.enterText(
        find.byKey(const ValueKey('weapon-name')),
        'Dirty sword',
      );
      await t.enterText(
        find.byKey(const ValueKey('weapon-attack-modifier')),
        '11',
      );
      await t.enterText(find.byKey(const ValueKey('weapon-damage')), '5d12+9');
      await choose(t, 'Longbow');
      expect(
        t
            .widget<TextFormField>(
              find.byKey(const ValueKey('weapon-attack-modifier')),
            )
            .controller!
            .text,
        isEmpty,
      );
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('weapon-damage')))
            .controller!
            .text,
        '1d8',
      );
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('save-weapon')))
            .onPressed,
        isNull,
      );
      await tap(t, find.byKey(const ValueKey('weapon-reference-reviewed')));
      await tap(t, find.byKey(const ValueKey('save-weapon')));
      expect(result, isNull);
      expect(find.text('-20–20'), findsOneWidget);
      await t.ensureVisible(
        find.byKey(const ValueKey('weapon-attack-modifier')),
      );
      await t.enterText(
        find.byKey(const ValueKey('weapon-attack-modifier')),
        '5',
      );
      await t.ensureVisible(find.byKey(const ValueKey('weapon-damage')));
      await t.enterText(find.byKey(const ValueKey('weapon-damage')), '1d8+3');
      await tap(t, find.byKey(const ValueKey('save-weapon')));
      expect(result!.name, 'Longbow');
      expect(result!.attackModifier, 5);
      expect(result!.damageFormula, '1d8 + 3');
      expect(result!.category, WeaponCategory.martialRanged);
      expect(result!.mastery, isNull);
      expect(result!.usesStrength, isFalse);
      final character = marks
          .ranger(2)
          .copyWith(weapons: [result!], rangerArchery: true);
      final restored = Character.fromJson(
        jsonDecode(jsonEncode(character.toJson())),
      );
      expect(restored.weapons.single.damageFormula, '1d8 + 3');
      expect(restored.attackModifierFor(restored.weapons.single), 7);
      expect(restored.weapons.single.normalRange, 150);
      expect(restored.weapons.single.longRange, 600);
    },
  );

  testWidgets('second template resets confirmation and category', (t) async {
    await openEditor(t, (_) {});
    await choose(t, 'Longbow');
    await tap(t, find.byKey(const ValueKey('weapon-reference-reviewed')));
    await choose(t, 'Battleaxe');
    expect(
      t
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('weapon-reference-reviewed')),
          )
          .value,
      isFalse,
    );
    expect(
      t
          .widget<FilledButton>(find.byKey(const ValueKey('save-weapon')))
          .onPressed,
      isNull,
    );
    final categories = find.byWidgetPredicate(
      (widget) => widget is DropdownButtonFormField<WeaponCategory>,
    );
    expect(
      t
          .widget<DropdownButtonFormField<WeaponCategory>>(categories)
          .initialValue,
      WeaponCategory.martialMelee,
    );
    expect(
      t
          .widget<TextFormField>(
            find.byKey(const ValueKey('weapon-versatile-damage')),
          )
          .controller!
          .text,
      '1d10',
    );
  });

  testWidgets(
    'cancel preview or browser retains draft and existing edits remain manual',
    (t) async {
      await openEditor(t, (_) {});
      await t.enterText(
        find.byKey(const ValueKey('weapon-name')),
        'Keep draft',
      );
      await tap(t, find.byKey(const ValueKey('browse-beta5-weapons')));
      await t.enterText(
        find.byKey(const ValueKey('reference-weapon-search')),
        'Battleaxe',
      );
      await t.pumpAndSettle();
      await tap(t, find.text('Battleaxe'));
      await tap(t, find.text('Back'));
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Keep draft'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('weapon-reference-reviewed')),
        findsNothing,
      );
      await t.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Scaffold(
            body: WeaponEditorDialog(weapon: beta5ReferenceWeapon('Longbow')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('browse-beta5-weapons')), findsNothing);
    },
  );

  testWidgets('catalog and preview fit narrow screens with larger text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const Beta5WeaponReferencePicker(),
      ),
    );
    await t.ensureVisible(
      find.byKey(const ValueKey('reference-weapon-search')),
    );
    await t.enterText(
      find.byKey(const ValueKey('reference-weapon-search')),
      'Longbow',
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Longbow'));
    expect(t.takeException(), isNull);
    await tap(t, find.text('Back'));
    expect(t.takeException(), isNull);
    await t.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const Scaffold(body: WeaponEditorDialog()),
      ),
    );
    await choose(t, 'Longsword');
    await tap(t, find.byKey(const ValueKey('weapon-reference-reviewed')));
    expect(
      t
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('weapon-reference-reviewed')),
          )
          .value,
      isTrue,
    );
    await t.ensureVisible(
      find.byWidgetPredicate(
        (w) => w is DropdownButtonFormField<WeaponCategory>,
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
