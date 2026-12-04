import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'companion_hp_maximum_test.dart' as companions;
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'character_origins_test.dart' as origins;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

Character giant({
  int level = 5,
  String species = 'goliath',
  bool managed = true,
  String characterClass = 'Fighter',
}) => withOriginGrants(
  origins
      .baseline(
        origins.makeOrigin(
          species: species,
          choices: {'lineage': 'Cloud'},
          managed: managed,
          characterClass: characterClass,
        ),
      )
      .copyWith(
        level: level,
        resources: BuiltInClass.named(
          characterClass,
        )!.classResources(level, charismaModifier: 0),
      ),
);

CharacterSession active(Character c, {int exhaustion = 0, int turns = 100}) {
  final base = lucky.sessionFor(c, combat: true);
  return CharacterSession.fromJson(
    base.toJson()
      ..['characterState'] = base.characterState
          .copyWith(
            activeConditions: {largeFormCondition},
            conditionTurns: {largeFormCondition: turns},
            exhaustionLevel: exhaustion,
            resourceValues: {'${originGrantPrefix}large-form': 0},
          )
          .toJson()
      ..['usedCombatActions'] = ['bonusAction'],
  );
}

void speed(int feet) =>
    expect(find.text('Walking Speed: $feet ft.'), findsOneWidget);
void allowance(int feet) =>
    expect(find.text('Walking allowance this turn: $feet ft.'), findsOneWidget);

void main() {
  testWidgets(
    'Large Form combines with Exhaustion before Dash and ending it refunds no action or use',
    (t) async {
      final c = giant();
      var s = active(c, exhaustion: 1);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      speed(40);
      allowance(40);
      await helpers.tap(t, find.text('Dash +40 ft.'));
      allowance(80);
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      s = loaded.session;
      await lucky.show(t, loaded.character, s, dice, (v) => s = v);
      speed(40);
      allowance(80);
      await helpers.tap(
        t,
        find.byKey(const ValueKey('origin-trait-large-form')),
      );
      await helpers.tap(t, find.text('End Large Form'));
      speed(30);
      allowance(60);
      expect(
        s.characterState.activeConditions,
        isNot(contains(largeFormCondition)),
      );
      expect(
        s.characterState.resourceValues['${originGrantPrefix}large-form'],
        0,
      );
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
      expect(dice.requestedSides, isEmpty);
    },
  );
  testWidgets(
    'Large Form expiry changes the reference without restoring its spent use',
    (t) async {
      final c = giant();
      var s = active(c, turns: 1);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(45);
      await helpers.tap(t, find.text('Next Turn'));
      speed(35);
      allowance(35);
      expect(
        s.characterState.activeConditions,
        isNot(contains(largeFormCondition)),
      );
      expect(
        s.characterState.resourceValues['${originGrantPrefix}large-form'],
        0,
      );
    },
  );
  testWidgets(
    'confirmed turn Speed is not boosted twice and clears to the current Large Form reference',
    (t) async {
      final c = giant();
      var s = CharacterSession.fromJson(
        active(c, exhaustion: 1).toJson()
          ..['turnMovement'] = {
            'dashes': 1,
            'walkingSpeeds': {'owner': 45},
          },
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(45);
      allowance(90);
      await helpers.tap(t, find.text('Next Turn'));
      speed(40);
      allowance(40);
      expect(s.characterState.activeConditions, contains(largeFormCondition));
      expect(s.characterState.exhaustionLevel, 1);
    },
  );
  for (final (level, species, managed, expected) in [
    (4, 'goliath', true, 35),
    (5, 'dwarf', true, 30),
    (5, 'goliath', false, 35),
  ]) {
    testWidgets(
      'unqualified Large Form gives no bonus level=$level species=$species managed=$managed',
      (t) async {
        final c = giant(level: level, species: species, managed: managed);
        var s = active(c);
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        speed(expected);
        allowance(expected);
        expect(
          s.characterState.activeConditions,
          isNot(contains(largeFormCondition)),
        );
      },
    );
  }
  testWidgets(
    'an active Beast keeps its separate card instead of an unconfirmed owner-origin bonus',
    (t) async {
      final c = giant(
        level: 8,
        characterClass: 'Druid',
      ).copyWith(maxHp: 20, currentHp: 12);
      final base = companions.damaged();
      var s = CharacterSession.fromJson(
        base.toJson()
          ..['characterState'] = base.characterState
              .copyWith(
                activeConditions: {
                  ...base.characterState.activeConditions,
                  largeFormCondition,
                },
                conditionTurns: {
                  ...base.characterState.conditionTurns,
                  largeFormCondition: 100,
                },
                exhaustionLevel: 1,
              )
              .toJson(),
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(40);
      allowance(40);
      expect(s.formCardStats!.walkingSpeed, 45);
      s = CharacterSession.fromJson(
        s.toJson()
          ..['characterState'] = s.characterState
              .copyWith(clearWildShape: true)
              .toJson(),
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(40);
      expect(c.origin!.speed, 35);
    },
  );
  testWidgets(
    'Large Form Speed fits narrow large text while preserving its origin base',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = giant();
      var s = active(c, exhaustion: 1);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      speed(40);
      allowance(40);
      await helpers.tap(t, find.text('Edit turn walking Speed'));
      expect(
        t
            .widget<TextFormField>(
              find.byKey(const ValueKey('turn-walking-speed')),
            )
            .controller!
            .text,
        '40',
      );
      await helpers.tap(t, find.text('Cancel'));
      expect(c.origin!.speed, 35);
      expect(t.takeException(), isNull);
    },
  );
  for (final combat in [false, true]) {
    testWidgets(
      'Large Form activation aligns walking Speed with Profile combat=$combat',
      (t) async {
        final c = giant();
        var s = lucky.sessionFor(c, combat: combat);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        speed(35);
        final before = s.toJson();
        final button = find.byKey(const ValueKey('origin-trait-large-form'));
        await helpers.tap(t, button);
        await helpers.tap(t, find.text('Close'));
        expect(s.toJson(), before);
        await helpers.tap(t, button);
        await helpers.tap(t, find.text('Activate Large Form'));
        speed(45);
        expect(c.origin!.speed, 35);
        expect(
          s.characterState.resourceValues['${originGrantPrefix}large-form'],
          0,
        );
        expect(
          s.usedCombatActions,
          combat ? {CombatActionCost.bonusAction} : isEmpty,
        );
        if (combat) {
          allowance(45);
          await helpers.tap(t, find.text('Dash +45 ft.'));
          allowance(90);
        } else {
          await helpers.tap(t, find.text('Profile'));
          expect(
            find.textContaining('Large (Large Form) · Speed 45 feet'),
            findsOneWidget,
          );
        }
        expect(dice.requestedSides, isEmpty);
      },
    );
  }
}
