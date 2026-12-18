import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/widgets/beta5_spell_reference_picker.dart';
import 'package:whetstone/widgets/spell_editor_dialog.dart';

Future<void> tap(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text).last);
  await t.pumpAndSettle();
  await t.tap(find.text(text).last);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('class search and level filter combine and allow clearing', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: Beta5SpellReferencePicker()));
    await t.enterText(
      find.byKey(const ValueKey('reference-spell-search')),
      '  ranger  ',
    );
    await t.pumpAndSettle();
    final rangerCount = beta5SpellReferenceData.values
        .where((d) => (d['classes'] as List).contains('Ranger'))
        .length;
    expect(find.text('$rangerCount spells'), findsOneWidget);
    await tap(t, 'All levels');
    await tap(t, 'Level 5');
    final count = beta5SpellReferenceData.values
        .where(
          (d) => d['level'] == 5 && (d['classes'] as List).contains('Ranger'),
        )
        .length;
    expect(find.text('$count spells'), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('reference-spell-search')),
      'zzz-none',
    );
    await t.pumpAndSettle();
    expect(find.text('0 spells'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('reference-spell-search')), '');
    await t.pumpAndSettle();
    await tap(t, 'Level 5');
    await tap(t, 'All levels');
    expect(find.text('339 spells'), findsOneWidget);
  });

  for (final reference in ['Wish', 'Ice Storm']) {
    testWidgets('selecting $reference replaces stale automation and pin', (
      t,
    ) async {
      SpellEditorResult? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<SpellEditorResult>(
                    context: context,
                    builder: (_) => const SpellEditorDialog(),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tap(t, 'Open');
      for (final field in {
        'spell-roll-modifier': '11',
        'spell-damage': '6d12',
        'spell-damage-type': 'Fire',
      }.entries) {
        final f = find.byKey(ValueKey(field.key));
        await t.ensureVisible(f);
        await t.enterText(f, field.value);
      }
      await t.ensureVisible(find.byKey(const ValueKey('spell-pinned')));
      await t.tap(find.byKey(const ValueKey('spell-pinned')));
      await t.pumpAndSettle();
      await tap(t, 'Browse Beta 5 spells');
      await t.enterText(
        find.byKey(const ValueKey('reference-spell-search')),
        reference,
      );
      await t.pumpAndSettle();
      await tap(t, reference);
      await tap(t, 'Use spell details');
      await t.tap(find.byKey(const ValueKey('save-spell')));
      await t.pumpAndSettle();
      expect(result!.spell.name, reference);
      expect(result!.spell.rollModifier, isNull);
      expect(
        result!.spell.damageFormula,
        reference == 'Ice Storm' ? '2d10' : null,
      );
      expect(
        result!.spell.damageType,
        reference == 'Ice Storm' ? 'bludgeoning' : null,
      );
      expect(result!.spell.isIceStorm, reference == 'Ice Storm');
      expect(result!.pinned, isFalse);
    });
  }

  test(
    'all 339 references preserve actual original casting and rules text',
    () {
      final source = jsonDecode(
        File(
          'recovery/beta5-reference/original-installed-srd-packs.json',
        ).readAsStringSync(),
      );
      final spells =
          source['packs']['whetstone-dnd-2024-srd']['spells'] as List;
      expect(beta5SpellReferenceData.length, 339);
      for (final raw in spells) {
        final spell = beta5ReferenceSpell(raw['name'] as String);
        expect(spell.level, raw['level'], reason: spell.name);
        expect(spell.castingTime, raw['castingTime'], reason: spell.name);
        expect(spell.range, raw['range'], reason: spell.name);
        expect(spell.duration, raw['duration'], reason: spell.name);
        expect(spell.concentration, raw['concentration'], reason: spell.name);
        expect(spell.ritual, raw['ritual'], reason: spell.name);
        expect(spell.summary, contains(raw['description'] as String));
        for (final key in [
          'higherLevelDescription',
          'cantripUpgradeDescription',
        ]) {
          if (raw[key] != null) {
            expect(spell.summary, contains(raw[key] as String));
          }
        }
        final expectedDamage = switch (spell.name) {
          'Chill Touch' => '1d10',
          'Poison Spray' => '1d12',
          'Burning Hands' => '3d6',
          'Fireball' || 'Lightning Bolt' => '8d6',
          'Shatter' => '3d8',
          'Thunderwave' => '2d8',
          'Ice Storm' => '2d10',
          'Insect Plague' => '4d10',
          'Wall of Fire' || 'Cloudkill' => '5d8',
          'Flame Strike' => '5d6',
          'Meteor Swarm' => '20d6',
          'Wall of Thorns' => '7d8',
          'Blade Barrier' => '6d10',
          'Incendiary Cloud' => '10d8',
          _ => null,
        };
        expect(spell.damageFormula, expectedDamage, reason: spell.name);
        expect(spell.rollModifier, isNull);
        expect(
          spell.deriveAttackModifier,
          {'Chill Touch', 'Poison Spray'}.contains(spell.name),
        );
        expect(spell.prepared, isFalse);
      }
    },
  );

  test(
    'material costs, consumption, ritual and concentration stay explicit',
    () {
      expect(
        beta5ReferenceSpell('Revivify').hasCostlyOrConsumedMaterial,
        isTrue,
      );
      expect(
        beta5ReferenceSpell('Find Familiar').hasCostlyOrConsumedMaterial,
        isTrue,
      );
      final guidance = beta5ReferenceSpell('Guidance');
      expect(guidance.concentration, isTrue);
      expect(guidance.duration, 'up to 1 minute');
      expect(beta5ReferenceSpell('Alarm').ritual, isTrue);
      expect(() => beta5ReferenceSpell('not a spell'), throwsArgumentError);
    },
  );

  test('reference text and flags survive character serialization', () {
    final c = Character(
      id: 'reference-test',
      name: 'Caster',
      characterClass: 'Wizard',
      level: 17,
      maxHp: 80,
      currentHp: 70,
      armourClass: 12,
      initiativeModifier: 0,
      status: '',
      abilityScores: {for (final a in Ability.values) a: 10},
      proficiencyBonus: 6,
      skillProficiencies: {},
      weapons: [],
      spells: [beta5ReferenceSpell('Wish'), beta5ReferenceSpell('Revivify')],
    );
    final restored = Character.fromJson(jsonDecode(jsonEncode(c.toJson())));
    expect(
      restored.spells.map((s) => s.summary),
      c.spells.map((s) => s.summary),
    );
    expect(restored.spells.last.components, c.spells.last.components);
  });

  testWidgets(
    'search, preview cancellation and selection return full details',
    (t) async {
      Spell? selected;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  selected = await Navigator.push<Spell>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const Beta5SpellReferencePicker(),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tap(t, 'Open');
      expect(find.text('339 spells'), findsOneWidget);
      await t.enterText(
        find.byKey(const ValueKey('reference-spell-search')),
        'wish',
      );
      await t.pumpAndSettle();
      await tap(t, 'Wish');
      await tap(t, 'Back');
      expect(selected, isNull);
      await tap(t, 'Wish');
      await tap(t, 'Use spell details');
      expect(selected!.name, 'Wish');
      expect(selected!.level, 9);
      expect(selected!.summary, contains('CC BY 4.0'));
    },
  );

  testWidgets(
    'new spell reference fills editor and saves without damage automation',
    (t) async {
      SpellEditorResult? selected;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  selected = await showDialog<SpellEditorResult>(
                    context: context,
                    builder: (_) => const SpellEditorDialog(),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tap(t, 'Open');
      await t.enterText(find.byKey(const ValueKey('spell-name')), 'Old draft');
      await tap(t, 'Browse Beta 5 spells');
      await t.enterText(
        find.byKey(const ValueKey('reference-spell-search')),
        'arcane eye',
      );
      await t.pumpAndSettle();
      await tap(t, 'Arcane Eye');
      await tap(t, 'Use spell details');
      expect(find.text('Level 4'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('save-spell')));
      await t.pumpAndSettle();
      expect(selected!.spell.name, 'Arcane Eye');
      expect(selected!.spell.level, 4);
      expect(selected!.spell.concentration, isTrue);
      expect(selected!.spell.damageFormula, isNull);
      expect(selected!.spell.castingAbility, isNull);
      expect(selected!.spell.prepared, isFalse);
      expect(selected!.pinned, isFalse);
    },
  );

  testWidgets(
    'cancel browser retains manual draft; existing spell edits stay manual',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: SpellEditorDialog())),
      );
      await t.enterText(find.byKey(const ValueKey('spell-name')), 'Keep draft');
      await tap(t, 'Browse Beta 5 spells');
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Keep draft'), findsOneWidget);
      await t.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Scaffold(
            body: SpellEditorDialog(spell: beta5ReferenceSpell('Wish')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('browse-beta5-spells')), findsNothing);
    },
  );

  testWidgets('reference search fits a narrow screen with larger text', (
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
        home: const Beta5SpellReferencePicker(),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.byKey(const ValueKey('reference-spell-search')));
    await t.enterText(
      find.byKey(const ValueKey('reference-spell-search')),
      'Wish',
    );
    await t.pumpAndSettle();
    await tap(t, 'Wish');
    expect(t.takeException(), isNull);
  });
}
