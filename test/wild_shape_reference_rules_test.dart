import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/widgets/skill_tile.dart';
import 'package:whetstone/widgets/wild_shape_reference_card.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

String blockText(WidgetTester t) => t
    .widget<Text>(
      find.descendant(
        of: find.byType(WildShapeStatBlock),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  testWidgets(
    'active Hawk skills show gained proficiency and retained Expertise',
    (tester) async {
      final druid = tiger.druid().copyWith(
        level: 15,
        additionalClassLevels: {'Rogue': 7},
        proficiencyBonus: 5,
        abilityScores: {Ability.wisdom: 16, Ability.dexterity: 14},
        skillProficiencies: {'stealth': SkillProficiency.expertise},
      );
      var session = CharacterSession(
        characterState: beasts.formSession(druid, 'Hawk').characterState,
        inventory: [],
        archivedInventory: [],
      );
      final dice = RecordedDice([2]);
      await lucky.show(
        tester,
        druid,
        session,
        dice,
        (value) => session = value,
      );

      Finder skillTile(String id) => find.byWidgetPredicate(
        (widget) => widget is SkillTile && widget.check.skill.id == id,
      );
      final perception = skillTile('perception');
      final check = tester.widget<SkillTile>(perception).check;
      expect(check.proficiency, SkillProficiency.proficient);
      expect(check.modifier, 6);
      expect(
        tester.widget<SkillTile>(skillTile('stealth')).check.proficiency,
        SkillProficiency.expertise,
      );
      await helpers.tap(tester, perception);
      expect(session.timeline.first.title, 'Perception: 16');
      expect(session.timeline.first.detail, contains('Reliable Talent'));
      expect(druid.skillProficiencies, {'stealth': SkillProficiency.expertise});
    },
  );

  for (final (name, expected) in [
    (
      'Hawk',
      ['Beast skills: Perception +6', 'Passive Perception 16', 'Pack Tactics'],
    ),
    ('Pony', ['Beast saving throws: Strength +4']),
    ('Giant Badger', ['Damage Resistances: poison']),
    (
      'Giant Spider',
      [
        'Beast skills: Perception +4, Stealth +7',
        'Web: DC 13 Dexterity saving throw',
        'Web: AC 10, HP 5',
        'Vulnerability to Fire',
      ],
    ),
    (
      'Giant Frog',
      [
        'On hit:',
        'escape DC 11',
        'Swallow:',
        '2d4 Acid damage',
        'Total Cover',
        'At the end of your next turn after swallowing',
      ],
    ),
    ('Giant Toad', ['On hit:', 'escape DC 12', 'Swallow:', '3d6 Acid damage']),
  ]) {
    testWidgets(
      '$name reference exposes existing table rules and creature modifiers',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: WildShapeStatBlock(form: wildShapeFormNamed(name)!),
              ),
            ),
          ),
        );
        for (final text in expected) {
          expect(blockText(t), contains(text), reason: '$name: $text');
        }
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'attackless Seahorse keeps its skills without fabricated saves or resistance sections',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: WildShapeStatBlock(form: wildShapeFormNamed('Seahorse')!),
        ),
      );
      final text = blockText(t);
      for (final absent in [
        'Beast saving throws:',
        'Damage Resistances:',
        'On hit:',
        'Swallow:',
      ]) {
        expect(text, isNot(contains(absent)));
      }
      expect(wildShapeFormNamed('Seahorse')!.combatAttacks, isEmpty);
      expect(text, contains('Beast skills: Perception +2, Stealth +5'));
    },
  );

  testWidgets(
    'full Web rules can be inspected before choosing Spider without any roll or action cost',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final before = s.toJson();
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField).first, 'Giant Spider');
      await t.pumpAndSettle();
      await helpers.tap(t, find.byTooltip('Preview Giant Spider'));
      expect(blockText(t), contains('Immunity to Poison and Psychic damage'));
      await helpers.tap(t, find.text('Close'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.toJson(), before);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'expanded Swallow reference remains scrollable and closes on a narrow large-text phone',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Toad');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final before = s.toJson();
      await helpers.tap(t, find.text('Form details'));
      expect(blockText(t), contains('3d6 Acid damage'));
      await helpers.tap(t, find.text('Close'));
      expect(s.toJson(), before);
      expect(dice.requestedSides, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
}
