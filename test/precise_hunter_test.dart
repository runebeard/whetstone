import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'horde_breaker_test.dart' as horde;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'support/sequence_dice_roller.dart';

Character ranger() => marks.ranger(17).copyWith(weapons: [horde.blade]);
CharacterState markedState(Character c) =>
    CharacterState.fromCharacter(c).copyWith(
      concentrationSpellId: huntersMarkSpellId,
      concentrationTarget: 'Ogre',
      concentrationTurnsRemaining: 600,
    );
CharacterSession markedSession(Character c) => CharacterSession(
  characterState: markedState(c),
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
);
Future<void> open(WidgetTester t) =>
    helpers.tap(t, find.byKey(const ValueKey('precise-hunter')));
Future<void> arm(WidgetTester t) async {
  await open(t);
  await helpers.tap(t, find.text('Next attack targets marked creature'));
}

bool armed(WidgetTester t) => t
    .widget<IconButton>(find.byKey(const ValueKey('precise-hunter')))
    .tooltip!
    .contains('Tap to clear');

void main() {
  test(
    'eligibility requires seventeen Ranger levels and an active named mark',
    () {
      final c = ranger();
      final state = markedState(c);
      expect(preciseHunterTarget(c, state), 'Ogre');
      for (final invalid in [
        state.copyWith(currentHp: 0),
        state.copyWith(activeConditions: {'Incapacitated'}),
        state.copyWith(concentrationTarget: '  '),
        CharacterState.fromJson(
          state.toJson()..['concentrationTurnsRemaining'] = 0,
        ),
        state.copyWith(concentrationSpellId: 'unknown'),
        state.copyWith(clearConcentration: true),
      ]) {
        expect(preciseHunterTarget(c, invalid), isNull);
      }
      expect(preciseHunterTarget(c.copyWith(level: 16), state), isNull);
      expect(
        preciseHunterTarget(
          c.copyWith(level: 20, additionalClassLevels: {'Fighter': 4}),
          state,
        ),
        isNull,
      );
      expect(
        preciseHunterTarget(
          c.copyWith(level: 20, additionalClassLevels: {'Fighter': 3}),
          state,
        ),
        'Ogre',
      );
      final other = c.copyWith(
        spells: [
          const Spell(
            id: huntersMarkSpellId,
            name: 'Detect Magic',
            level: 1,
            prepared: true,
            summary: 'Other concentration',
          ),
        ],
      );
      expect(preciseHunterTarget(other, state), isNull);
    },
  );

  testWidgets(
    'one confirmed weapon attack gains Advantage with ordinary action accounting',
    (t) async {
      final c = ranger();
      var s = markedSession(c);
      final before = s.characterState.resourceValues;
      final dice = SequenceDiceRoller([8, 18, 6]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await arm(t);
      expect(armed(t), isTrue);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.index, 0);
      await horde.attack(t);
      expect(dice.index, 2);
      expect(s.timeline.first.title, 'Horde blade Attack: 23');
      expect(s.timeline.first.detail, contains('Precise Hunter · Ogre'));
      expect(armed(t), isFalse);
      expect(s.attackActionAttacksRemaining, 1);
      expect(s.characterState.resourceValues, before);
      await horde.attack(t);
      expect(dice.index, 3);
      expect(s.timeline.first.title, 'Horde blade Attack: 11');
      expect(s.timeline.first.detail, isNot(contains('Precise Hunter')));
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  for (final mode in ['Advantage', 'Disadvantage']) {
    testWidgets(
      'Precise Hunter combines with selected $mode without stacking',
      (t) async {
        final c = ranger();
        var s = markedSession(c);
        final dice = SequenceDiceRoller(mode == 'Advantage' ? [8, 18] : [8]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
        await helpers.tap(t, find.text(mode));
        await arm(t);
        await horde.attack(t);
        expect(dice.index, mode == 'Advantage' ? 2 : 1);
        expect(
          s.timeline.first.title,
          mode == 'Advantage'
              ? 'Horde blade Attack: 23'
              : 'Horde blade Attack: 13',
        );
        expect(s.timeline.first.detail, contains('Precise Hunter · Ogre'));
        expect(armed(t), isFalse);
      },
    );
  }

  testWidgets('cancel and explicitly clear confirmation spend nothing', (
    t,
  ) async {
    final c = ranger();
    var s = markedSession(c);
    final before = s.toJson();
    await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
    await open(t);
    await helpers.tap(t, find.text('Cancel'));
    expect(armed(t), isFalse);
    await arm(t);
    await open(t);
    expect(armed(t), isFalse);
    expect(s.toJson(), before);
  });

  testWidgets(
    'another D20 test clears the pending target and gains no Advantage',
    (t) async {
      final c = ranger();
      var s = markedSession(c);
      final dice = SequenceDiceRoller([8, 10]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await arm(t);
      await helpers.tap(t, find.byTooltip('Strength saving throw'));
      expect(dice.index, 1);
      expect(armed(t), isFalse);
      expect(s.timeline.first.detail, isNot(contains('Precise Hunter')));
      await horde.attack(t);
      expect(dice.index, 2);
    },
  );

  testWidgets(
    'Next Turn and session reopen require fresh target confirmation',
    (t) async {
      final c = ranger();
      var s = markedSession(c);
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await arm(t);
      await helpers.tap(t, find.text('Next Turn'));
      expect(armed(t), isFalse);
      await arm(t);
      await lucky.show(
        t,
        c,
        CharacterSession.fromJson(s.toJson()),
        SequenceDiceRoller([]),
        (v) => s = v,
      );
      expect(armed(t), isFalse);
      expect(s.characterState.concentrationTarget, 'Ogre');
    },
  );

  testWidgets('unarmed Damage attack uses the shared benefit once', (t) async {
    final c = ranger();
    var s = markedSession(c);
    final dice = SequenceDiceRoller([5, 15]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await arm(t);
    await helpers.tap(t, find.widgetWithText(OutlinedButton, 'Unarmed Strike'));
    await helpers.tap(t, find.text('Damage').last);
    expect(dice.index, 2);
    expect(armed(t), isFalse);
    await helpers.tap(t, find.text('Miss'));
    expect(s.timeline.first.detail, contains('Precise Hunter · Ogre'));
    expect(s.attackActionAttacksRemaining, 1);
  });

  testWidgets(
    'a pinned spell attack gains Advantage without spending Favored Enemy uses',
    (t) async {
      const ray = Spell(
        id: 'manual-ray',
        name: 'Practice ray',
        castingTime: 'Action',
        level: 0,
        prepared: true,
        rollModifier: 5,
        summary: 'Manual attack cantrip',
      );
      final c = ranger().copyWith(spells: [...ranger().spells, ray]);
      var s = CharacterSession(
        characterState: markedState(
          c,
        ).copyWith(pinnedActionKeys: {ray.actionKey}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final before = s.characterState.resourceValues;
      final dice = SequenceDiceRoller([8, 18]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await arm(t);
      await helpers.tap(
        t,
        find.byKey(ValueKey('attack-attacks-${ray.actionKey}')),
      );
      expect(dice.index, 2);
      expect(s.timeline.first.title, 'Practice ray Attack: 23');
      expect(s.timeline.first.detail, contains('Precise Hunter · Ogre'));
      expect(s.characterState.resourceValues, before);
      expect(s.characterState.concentrationSpellId, huntersMarkSpellId);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'blocked ammunition and cancelled unarmed choices preserve confirmation',
    (t) async {
      const bow = Weapon(
        id: 'empty-bow',
        name: 'Empty bow',
        attackModifier: 5,
        damage: '1d6+3',
        damageFormula: '1d6+3',
        ammunitionName: 'Arrows',
      );
      final c = ranger().copyWith(weapons: [bow]);
      var s = markedSession(c);
      final dice = SequenceDiceRoller([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await arm(t);
      await horde.attack(t, weapon: bow);
      expect(armed(t), isTrue);
      expect(dice.index, 0);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(
        t,
        find.widgetWithText(OutlinedButton, 'Unarmed Strike'),
      );
      await helpers.tap(t, find.text('Cancel').last);
      expect(armed(t), isTrue);
      expect(dice.index, 0);
      expect(s.usedCombatActions, isEmpty);
    },
  );

  testWidgets('ending concentration removes the confirmed-target control', (
    t,
  ) async {
    final c = ranger();
    var s = markedSession(c);
    await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
    await arm(t);
    await marks.concentration(t);
    await helpers.tap(t, find.text('End Concentration'));
    expect(s.characterState.concentrationSpellId, isNull);
    expect(find.byKey(const ValueKey('precise-hunter')), findsNothing);
    expect(s.usedCombatActions, isEmpty);
  });

  testWidgets(
    'Horde Breaker does not inherit the original attack target confirmation',
    (t) async {
      final c = horde.hunter(level: 17);
      var s = markedSession(c);
      final dice = SequenceDiceRoller([8, 18, 6]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await arm(t);
      await horde.attack(t);
      await horde.confirm(t);
      await helpers.tap(t, find.text('Another target'));
      expect(dice.index, 3);
      expect(s.timeline.first.detail, isNot(contains('Precise Hunter')));
      expect(s.hordeBreakerUsedThisTurn, isTrue);
      await helpers.tap(t, find.text('Miss'));
      expect(armed(t), isFalse);
    },
  );

  testWidgets('target confirmation works at phone width with larger text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final c = ranger();
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.6)),
          child: child!,
        ),
        home: CharacterOverview(
          character: c,
          initialSession: markedSession(c),
          onCharacterChanged: (_) {},
          onSessionChanged: (_) {},
          diceRoller: SequenceDiceRoller([]),
        ),
      ),
    );
    await arm(t);
    expect(armed(t), isTrue);
    expect(t.takeException(), isNull);
  });
}
