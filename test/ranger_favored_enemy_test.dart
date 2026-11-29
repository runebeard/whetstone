import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'orc_endurance_test.dart' as hp;
import 'support/sequence_dice_roller.dart';

Character ranger(int level) => withBuiltInSpellGrants(
  origins
      .baseline(null)
      .copyWith(
        characterClass: 'Ranger',
        level: level,
        maxHp: 20,
        currentHp: 20,
        subclasses: {if (level >= 3) 'Ranger': 'Hunter'},
        resources: [
          ...spellSlotsForClass('Ranger', level),
          ...BuiltInClass.ranger.classResources(level, charismaModifier: 0),
        ],
      ),
);
Future<void> target(WidgetTester tester, String name) async {
  await tester.enterText(
    find.byKey(const ValueKey('hunters-mark-cast-target')),
    name,
  );
  await helpers.tap(tester, find.text('Mark visible creature'));
}

Future<void> concentration(WidgetTester tester) =>
    helpers.tap(tester, find.byTooltip('Concentration: Hunter’s Mark'));

void main() {
  testWidgets(
    'upcast selection cancellation preserves the previous concentration and slot casts keep free uses',
    (tester) async {
      final c = ranger(9).copyWith(
        spells: [
          ...ranger(9).spells,
          const Spell(
            id: 'focus',
            name: 'Detect Magic',
            level: 1,
            prepared: true,
            concentration: true,
            summary: 'Other focus',
          ),
        ],
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          concentrationSpellId: 'focus',
          concentrationTarget: 'Room',
          concentrationTurnsRemaining: 40,
        ),
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text('Hunter’s Mark'));
      await helpers.tap(tester, find.text('Cast'));
      await target(tester, 'Ogre');
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.concentrationSpellId, 'focus');
      expect(s.characterState.concentrationTarget, 'Room');
      expect(s.characterState.resourceValues[spellSlotId(3)], 2);
      await helpers.tap(tester, find.text('Hunter’s Mark'));
      await helpers.tap(tester, find.text('Cast'));
      await target(tester, 'Ogre');
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(s.characterState.resourceValues[spellSlotId(3)], 1);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 4);
      expect(s.characterState.concentrationSlotLevel, 3);
      expect(s.characterState.concentrationTurnsRemaining, 4800);
      expect(s.characterState.concentrationTarget, 'Ogre');
    },
  );
  testWidgets(
    'an exhausted Favored Enemy pool offers no target or free concentration reset',
    (tester) async {
      final c = ranger(1);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {favoredEnemyResourceId: 0}),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('resource-$favoredEnemyResourceId-0')),
      );
      expect(
        find.byKey(const ValueKey('hunters-mark-cast-target')),
        findsNothing,
      );
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.usedCombatActions, isEmpty);
    },
  );
  testWidgets(
    'Relentless Hunter does not protect concentration on another spell',
    (tester) async {
      final c = ranger(13).copyWith(
        spells: [
          ...ranger(13).spells,
          const Spell(
            id: 'focus',
            name: 'Detect Magic',
            level: 1,
            prepared: true,
            concentration: true,
            summary: 'Other focus',
          ),
        ],
      );
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(concentrationSpellId: 'focus'),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await hp.damage(tester, 4);
      expect(find.text('Roll Save'), findsOneWidget);
      await helpers.tap(tester, find.text('Skip'));
      expect(s.characterState.concentrationSpellId, 'focus');
    },
  );
  test(
    'Elf Trance advances four hours of timed concentration on Long Rest',
    () {
      final base = ranger(5);
      final elf = base.copyWith(
        origin: quickOrigin(BuiltInClass.ranger, species: 'elf'),
      );
      final state = CharacterState.fromCharacter(elf).copyWith(
        concentrationSpellId: huntersMarkSpellId,
        concentrationTurnsRemaining: 14400,
        activeConditions: {deathWardCondition},
        conditionTurns: {deathWardCondition: 9600},
      );
      final rest = RestPlan.forCharacter(
        type: RestType.longRest,
        character: elf,
        currentState: state,
      ).updatedState;
      expect(rest.concentrationTurnsRemaining, 12000);
      expect(rest.conditionTurns[deathWardCondition], 7200);
    },
  );
  test(
    'Favored Enemy scales with Ranger levels and preserves legacy entries and spent definition uses',
    () {
      for (final (level, uses) in [
        (0, 0),
        (1, 2),
        (4, 2),
        (5, 3),
        (8, 3),
        (9, 4),
        (13, 5),
        (17, 6),
        (20, 6),
      ]) {
        expect(favoredEnemyUses(level), uses);
      }
      final c = withRangerSpellGrants(
        ranger(5).copyWith(
          resources: [
            const CharacterResource(
              id: favoredEnemyResourceId,
              name: 'Old Favored Enemy',
              maximum: 2,
              initialValue: 1,
              rechargePeriod: RechargePeriod.longRest,
            ),
          ],
          spells: [
            const Spell(
              id: 'manual-mark',
              name: "Hunter's Mark",
              level: 1,
              prepared: false,
              summary: 'Manual entry',
            ),
          ],
        ),
      );
      expect(
        c.spells.map((s) => s.id),
        containsAll(['manual-mark', huntersMarkSpellId]),
      );
      expect(c.resources.single.maximum, 3);
      expect(c.resources.single.initialValue, 2);
      expect(
        c.isAlwaysPreparedSpell(
          c.spells.singleWhere((s) => s.id == huntersMarkSpellId),
        ),
        isTrue,
      );
      expect(withRangerSpellGrants(c).toJson(), c.toJson());
      final removed = withRangerSpellGrants(
        c.copyWith(characterClass: 'Fighter'),
      );
      expect(removed.spells.map((s) => s.id), ['manual-mark']);
      expect(removed.resources, isEmpty);
    },
  );
  test('Hunter’s Mark uses Ranger class levels in a mixed build', () {
    final mixed = withRangerSpellGrants(
      origins
          .baseline(null)
          .copyWith(
            characterClass: 'Fighter',
            level: 20,
            additionalClassLevels: {'Ranger': 1},
          ),
    );
    expect(
      mixed.resources
          .singleWhere((r) => r.id == favoredEnemyResourceId)
          .maximum,
      2,
    );
    expect(
      mixed.spells.singleWhere((s) => s.id == huntersMarkSpellId).prepared,
      isTrue,
    );
  });
  test(
    'Quick Create Ranger has two selected spells plus always-prepared Hunter’s Mark',
    () {
      final selected = BuiltInClass.ranger;
      final o = quickOrigin(selected);
      final c = buildQuickCharacter(
        selected: selected,
        origin: o,
        scores: quickScores(selected),
        skills: quickClassSkills(selected, o),
        cantrips: [],
        spells: quickDefaultSpells(selected, o, 1, 2),
        name: 'Ranger',
        id: 'ranger',
      );
      expect(c.spells.where((s) => s.level == 1 && !s.isOriginGrant).length, 3);
      expect(
        c.resources.singleWhere((r) => r.id == favoredEnemyResourceId).maximum,
        2,
      );
    },
  );
  testWidgets(
    'free casting confirms a target, spends a Bonus Action once and survives reload',
    (tester) async {
      final c = ranger(1);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('resource-$favoredEnemyResourceId-2')),
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 2);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('resource-$favoredEnemyResourceId-2')),
      );
      await target(tester, 'Ogre');
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      expect(s.characterState.resourceValues[spellSlotId(1)], 2);
      expect(s.characterState.concentrationSpellId, huntersMarkSpellId);
      expect(s.characterState.concentrationTarget, 'Ogre');
      expect(s.characterState.concentrationTurnsRemaining, 600);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      s = CharacterSession.fromJson(s.toJson());
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('resource-$favoredEnemyResourceId-1')),
      );
      expect(
        find.byKey(const ValueKey('hunters-mark-cast-target')),
        findsNothing,
      );
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      expect(dice.index, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'moving the mark requires a defeated target and costs only the next Bonus Action',
    (tester) async {
      final c = ranger(5);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          concentrationSpellId: huntersMarkSpellId,
          concentrationTarget: 'Ogre',
          concentrationTurnsRemaining: 500,
          resourceValues: {favoredEnemyResourceId: 1},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await concentration(tester);
      await helpers.tap(tester, find.text('Move Target'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.concentrationTarget, 'Ogre');
      expect(s.usedCombatActions, isEmpty);
      await concentration(tester);
      await helpers.tap(tester, find.text('Move Target'));
      await helpers.tap(tester, find.text('Previous target at 0 HP'));
      await tester.enterText(find.byType(TextFormField), 'Wolf');
      await helpers.tap(tester, find.text('Save'));
      expect(s.characterState.concentrationTarget, 'Wolf');
      expect(s.characterState.concentrationTurnsRemaining, 500);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
    },
  );
  for (final (level, critical, rolls, total) in [
    (5, false, [4], 4),
    (20, true, [2, 5], 7),
  ]) {
    testWidgets(
      'confirmed mark damage Ranger $level critical=$critical has no extra casting cost',
      (tester) async {
        final c = ranger(level);
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            concentrationSpellId: huntersMarkSpellId,
            concentrationTarget: 'Ogre',
            concentrationTurnsRemaining: 600,
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: CombatActionCost.values.toSet(),
        );
        final dice = SequenceDiceRoller(rolls);
        await lucky.show(tester, c, s, dice, (v) => s = v);
        await concentration(tester);
        await helpers.tap(tester, find.text('Roll marked-target damage'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.index, 0);
        await concentration(tester);
        await helpers.tap(tester, find.text('Roll marked-target damage'));
        await helpers.tap(
          tester,
          find.text(
            critical
                ? 'Critical hit · Roll mark damage'
                : 'Normal hit · Roll mark damage',
          ),
        );
        expect(dice.index, rolls.length);
        expect(s.usedCombatActions, CombatActionCost.values.toSet());
        expect(
          s.characterState.resourceValues[favoredEnemyResourceId],
          favoredEnemyUses(level),
        );
        final event = s.timeline.first;
        expect(event.title, 'Hunter’s Mark damage: $total');
        expect(event.detail, contains(critical ? '2d10' : '1d6'));
        expect(s.characterState.currentHp, 20);
      },
    );
  }
  for (final level in [12, 13]) {
    testWidgets('Relentless Hunter damage protection starts at Ranger $level', (
      tester,
    ) async {
      final c = ranger(level);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          concentrationSpellId: huntersMarkSpellId,
          concentrationTurnsRemaining: 600,
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller(level == 12 ? [2] : []);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await hp.damage(tester, 4);
      if (level == 12) {
        await helpers.tap(tester, find.text('Roll Save'));
        expect(s.characterState.concentrationSpellId, isNull);
      } else {
        expect(find.text('Roll Save'), findsNothing);
        expect(s.characterState.concentrationSpellId, huntersMarkSpellId);
        await hp.damage(tester, 20);
        expect(s.characterState.concentrationSpellId, isNull);
      }
      expect(dice.index, level == 12 ? 1 : 0);
    });
  }
  test(
    'rest advances marked duration and only Long Rest refills Favored Enemy',
    () {
      final c = ranger(5);
      final state = CharacterState.fromCharacter(c).copyWith(
        concentrationSpellId: huntersMarkSpellId,
        concentrationTarget: 'Ogre',
        concentrationTurnsRemaining: 600,
        resourceValues: {favoredEnemyResourceId: 1},
      );
      final short = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: state,
      ).updatedState;
      expect(short.concentrationSpellId, isNull);
      expect(short.concentrationTarget, isNull);
      expect(short.resourceValues[favoredEnemyResourceId], 1);
      final long = RestPlan.forCharacter(
        type: RestType.longRest,
        character: c,
        currentState: state.copyWith(concentrationTurnsRemaining: 14400),
      ).updatedState;
      expect(long.resourceValues[favoredEnemyResourceId], 3);
      expect(long.concentrationSpellId, isNull);
      expect(long.concentrationTarget, isNull);
      final upcastShort = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: c,
        currentState: state.copyWith(concentrationTurnsRemaining: 4800),
      ).updatedState;
      expect(upcastShort.concentrationTurnsRemaining, 4200);
      expect(upcastShort.concentrationTarget, 'Ogre');
      expect(upcastShort.resourceValues[favoredEnemyResourceId], 1);
      expect(huntersMarkTurns(1), 600);
      expect(huntersMarkTurns(3), 4800);
      expect(huntersMarkTurns(5), 14400);
    },
  );
  testWidgets(
    'Ranger advancement increases capacity without refilling spent uses',
    (tester) async {
      final c = ranger(4);
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {favoredEnemyResourceId: 1}),
        inventory: [],
        archivedInventory: [],
      );
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 2);
      expect(tester.takeException(), isNull);
    },
  );
}
