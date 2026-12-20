import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/druidic_warrior.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'ranger_training_test.dart' as training;
import 'support/sequence_dice_roller.dart';

Character ranger([int level = 2]) => marks
    .ranger(level)
    .copyWith(
      abilityScores: {
        for (final a in Ability.values) a: a == Ability.wisdom ? 16 : 10,
      },
    );
Character warrior({
  Set<String> names = const {'Starry Wisp', 'Poison Spray'},
  int level = 2,
}) => withBuiltInSpellGrants(
  chooseDruidicWarrior(
    ranger(level),
    names,
    confirmedStyle: true,
    replacementAvailable: false,
  ),
);
Future<void> open(WidgetTester tester) =>
    helpers.tap(tester, find.text('Druidic Warrior · Choose cantrips'));
Future<void> pick(WidgetTester tester, String name) =>
    helpers.tap(tester, find.byKey(ValueKey('druidic-warrior-$name')));
Future<void> save(WidgetTester tester) =>
    helpers.tap(tester, find.text('Save Druidic Warrior cantrips'));

void main() {
  test(
    'legacy replacement flags migrate to one credit and explicit budgets win',
    () {
      final c = warrior();
      final legacy = CharacterState.fromCharacter(c).toJson()
        ..['druidicWarriorReplacementAvailable'] = true;
      expect(
        CharacterState.fromJson(legacy).druidicWarriorReplacementsRemaining,
        1,
      );
      expect(
        CharacterState.fromJson({
          ...legacy,
          'druidicWarriorReplacementsRemaining': 0,
        }).druidicWarriorReplacementAvailable,
        isFalse,
      );
      expect(
        CharacterState.fromJson({
          ...legacy,
          'druidicWarriorReplacementsRemaining': 999,
        }).druidicWarriorReplacementsRemaining,
        19,
      );
      final three = CharacterState.fromCharacter(
        c,
      ).copyWith(druidicWarriorReplacementsRemaining: 3);
      expect(
        three
            .copyWith(druidicWarriorReplacementAvailable: true)
            .druidicWarriorReplacementsRemaining,
        3,
      );
      expect(
        three
            .copyWith(druidicWarriorReplacementAvailable: false)
            .druidicWarriorReplacementsRemaining,
        0,
      );
    },
  );

  test(
    'skipped Ranger levels grant individual credits; other classes and new style choices do not',
    () {
      final c = warrior();
      expect(earnedDruidicWarriorReplacements(c, c.copyWith(level: 5)), 3);
      expect(
        earnedDruidicWarriorReplacements(
          c,
          c.copyWith(level: 5, additionalClassLevels: {'Fighter': 3}),
        ),
        0,
      );
      expect(earnedDruidicWarriorReplacements(c.copyWith(level: 5), c), 0);
      expect(earnedDruidicWarriorReplacements(ranger(), warrior(level: 5)), 0);
    },
  );

  test(
    'rests and portable saves retain pending credits; invalid ownership clears them',
    () {
      final c = warrior(level: 5);
      final state = CharacterState.fromCharacter(
        c,
      ).copyWith(druidicWarriorReplacementsRemaining: 3);
      for (final type in RestType.values) {
        expect(
          RestPlan.forCharacter(
            type: type,
            character: c,
            currentState: state,
          ).updatedState.druidicWarriorReplacementsRemaining,
          3,
        );
      }
      final doc = PortableCharacterDocument(
        character: c,
        session: CharacterSession(
          characterState: state,
          inventory: [],
          archivedInventory: [],
        ),
      );
      expect(
        PortableCharacterDocument.decode(
          doc.encode(),
        ).session.characterState.druidicWarriorReplacementsRemaining,
        3,
      );
      expect(
        normalizeRangerEffects(
          c.copyWith(druidicWarriorCantrips: {}),
          state,
        ).druidicWarriorReplacementsRemaining,
        0,
      );
    },
  );

  testWidgets(
    'skipping three Ranger levels preserves three optional replacements and unchanged saves spend none',
    (tester) async {
      var c = warrior();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {favoredEnemyResourceId: 0}),
        inventory: [],
        archivedInventory: [],
      );
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(s.characterState.druidicWarriorReplacementsRemaining, 3);
      // Ranger 5 raises maximum uses by one; the two spent uses stay spent.
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      await open(tester);
      await save(tester);
      expect(s.characterState.druidicWarriorReplacementsRemaining, 3);
      await open(tester);
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.druidicWarriorReplacementsRemaining, 3);
      for (final (old, replacement, remaining) in [
        ('Poison Spray', 'Guidance', 2),
        ('Guidance', 'Resistance', 1),
        ('Starry Wisp', 'Druidcraft', 0),
      ]) {
        await open(tester);
        await pick(tester, old);
        await pick(tester, replacement);
        await save(tester);
        expect(s.characterState.druidicWarriorReplacementsRemaining, remaining);
        expect(c.druidicWarriorCantrips, contains(replacement));
        expect(s.characterState.resourceValues[favoredEnemyResourceId], 1);
      }
      expect(s.characterState.druidicWarriorReplacementAvailable, isFalse);
      expect(c.druidicWarriorCantrips, {'Resistance', 'Druidcraft'});
      await open(tester);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Save Druidic Warrior cantrips'),
      );
      expect(button.onPressed, isNull);
    },
  );

  testWidgets(
    'casting managed Guidance tracks one minute without spending a spell slot',
    (tester) async {
      final c = warrior(names: {'Guidance', 'Starry Wisp'});
      var s = lucky.sessionFor(c);
      final before = {...s.characterState.resourceValues};
      await lucky.show(tester, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text('Guidance'));
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Athletics').last);
      expect(
        s.characterState.concentrationSpellId,
        druidicWarriorSpellId('Guidance'),
      );
      expect(s.characterState.concentrationTurnsRemaining, 10);
      expect(s.characterState.resourceValues, before);
      expect(s.usedCombatActions, isEmpty);
    },
  );
  test(
    'valid selection creates two protected Wisdom Ranger cantrips without another free-cast pool',
    () {
      final c = warrior();
      final spells = c.spells
          .where((s) => s.id.startsWith(druidicWarriorSpellPrefix))
          .toList();
      expect(spells.length, 2);
      expect(
        spells.every(
          (s) =>
              s.level == 0 &&
              s.castingAbility == Ability.wisdom &&
              s.isClassGrant,
        ),
        isTrue,
      );
      expect(spells.every(c.isAlwaysPreparedSpell), isTrue);
      expect(c.resources.map((r) => r.id), ranger().resources.map((r) => r.id));
      expect(withBuiltInSpellGrants(c).toJson(), c.toJson());
      final higher = withBuiltInSpellGrants(c.copyWith(level: 5));
      expect(
        higher.damageFormulaFor(
          higher.spells.singleWhere((s) => s.name == 'Starry Wisp'),
        ),
        '2d8',
      );
    },
  );
  test(
    'initial selection validates Ranger level, style confirmation and Druid cantrip membership',
    () {
      for (final names in [
        <String>{},
        {'Guidance'},
        {'Guidance', 'Fire Bolt'},
        {'Hunter’s Mark', 'Guidance'},
      ]) {
        expect(
          () => chooseDruidicWarrior(
            ranger(),
            names,
            confirmedStyle: true,
            replacementAvailable: false,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => chooseDruidicWarrior(
          ranger(1),
          {'Guidance', 'Poison Spray'},
          confirmedStyle: true,
          replacementAvailable: false,
        ),
        throwsArgumentError,
      );
      expect(
        () => chooseDruidicWarrior(
          ranger(),
          {'Guidance', 'Poison Spray'},
          confirmedStyle: false,
          replacementAvailable: false,
        ),
        throwsArgumentError,
      );
    },
  );
  test(
    'replacement requires a Ranger-level allowance and retains at least one previous cantrip',
    () {
      final c = warrior();
      expect(
        () => chooseDruidicWarrior(
          c,
          {'Starry Wisp', 'Guidance'},
          confirmedStyle: true,
          replacementAvailable: false,
        ),
        throwsArgumentError,
      );
      expect(
        () => chooseDruidicWarrior(
          c,
          {'Guidance', 'Resistance'},
          confirmedStyle: true,
          replacementAvailable: true,
        ),
        throwsArgumentError,
      );
      expect(
        chooseDruidicWarrior(
          c,
          {'Starry Wisp', 'Guidance'},
          confirmedStyle: true,
          replacementAvailable: true,
        ).druidicWarriorCantrips,
        {'Starry Wisp', 'Guidance'},
      );
      expect(unlockDruidicWarriorReplacement(c, c.copyWith(level: 3)), isTrue);
      expect(
        unlockDruidicWarriorReplacement(
          c,
          c.copyWith(level: 3, additionalClassLevels: {'Fighter': 1}),
        ),
        isFalse,
      );
    },
  );
  test(
    'normalization preserves manual same-name spells and retained pins while removing stale managed grants',
    () {
      final c = warrior();
      final key = druidicWarriorSpell('Starry Wisp').actionKey;
      final manual = const Spell(
        id: 'manual-wisp',
        name: 'Starry Wisp',
        level: 0,
        prepared: true,
        summary: 'Manual entry',
        castingAbility: Ability.intelligence,
      );
      final pinned = c.copyWith(
        spells: [...c.spells, manual],
        initiallyPinnedActionKeys: {key, manual.actionKey},
      );
      final reopened = withBuiltInSpellGrants(pinned);
      expect(reopened.initiallyPinnedActionKeys, {key, manual.actionKey});
      expect(reopened.spells.where((s) => s.name == 'Starry Wisp').length, 2);
      final lower = withBuiltInSpellGrants(pinned.copyWith(level: 1));
      expect(
        lower.spells.any((s) => s.id.startsWith(druidicWarriorSpellPrefix)),
        isFalse,
      );
      expect(
        lower.spells.singleWhere((s) => s.id == manual.id).castingAbility,
        Ability.intelligence,
      );
      expect(lower.initiallyPinnedActionKeys, {manual.actionKey});
      expect(lower.druidicWarriorCantrips, c.druidicWarriorCantrips);
    },
  );
  test(
    'portable export, copies and older documents preserve or default the new choice safely',
    () {
      final c = warrior();
      final s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(druidicWarriorReplacementAvailable: true),
        inventory: [],
        archivedInventory: [],
      );
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(
        restored.character.druidicWarriorCantrips,
        c.druidicWarriorCantrips,
      );
      expect(
        restored.session.characterState.druidicWarriorReplacementAvailable,
        isTrue,
      );
      expect(
        c.copyWith(name: 'Renamed').druidicWarriorCantrips,
        c.druidicWarriorCantrips,
      );
      expect(
        Character.fromJson(
          c.toJson()..remove('druidicWarriorCantrips'),
        ).druidicWarriorCantrips,
        isEmpty,
      );
    },
  );
  test(
    'rests preserve pending replacement decisions and do not grant new ones',
    () {
      final c = warrior();
      for (final available in [false, true]) {
        for (final type in RestType.values) {
          final result = RestPlan.forCharacter(
            type: type,
            character: c,
            currentState: CharacterState.fromCharacter(
              c,
            ).copyWith(druidicWarriorReplacementAvailable: available),
          ).updatedState;
          expect(result.druidicWarriorReplacementAvailable, available);
        }
      }
    },
  );
  testWidgets(
    'initial selection requires style confirmation, cancellation is free and saved choices pin cantrips',
    (tester) async {
      var c = ranger();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(currentHp: 8, resourceValues: {favoredEnemyResourceId: 0}),
        inventory: [],
        archivedInventory: [],
      );
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await open(tester);
      await pick(tester, 'Starry Wisp');
      await pick(tester, 'Poison Spray');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Save Druidic Warrior cantrips',
              ),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(tester, find.text('Cancel'));
      expect(c.druidicWarriorCantrips, isEmpty);
      await open(tester);
      await pick(tester, 'Starry Wisp');
      await pick(tester, 'Poison Spray');
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('druidic-warrior-style')),
      );
      await save(tester);
      expect(c.druidicWarriorCantrips, {'Starry Wisp', 'Poison Spray'});
      expect(
        s.characterState.pinnedActionKeys,
        containsAll(
          c.spells
              .where((v) => v.id.startsWith(druidicWarriorSpellPrefix))
              .map((v) => v.actionKey),
        ),
      );
      expect(s.characterState.currentHp, 8);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 0);
      expect(s.usedCombatActions, isEmpty);
    },
  );
  testWidgets(
    'Ranger advancement unlocks one replacement without refilling Favored Enemy',
    (tester) async {
      var c = warrior();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {favoredEnemyResourceId: 0}),
        inventory: [],
        archivedInventory: [],
      );
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '3',
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(s.characterState.druidicWarriorReplacementAvailable, isTrue);
      expect(s.characterState.resourceValues[favoredEnemyResourceId], 0);
      await open(tester);
      await pick(tester, 'Poison Spray');
      await pick(tester, 'Guidance');
      await save(tester);
      expect(c.druidicWarriorCantrips, {'Starry Wisp', 'Guidance'});
      expect(s.characterState.druidicWarriorReplacementAvailable, isFalse);
    },
  );
  testWidgets(
    'replacing a concentrating managed cantrip clears only its concentration and pin',
    (tester) async {
      var c = warrior(names: {'Guidance', 'Starry Wisp'});
      final old = druidicWarriorSpell('Guidance');
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          concentrationSpellId: old.id,
          concentrationTarget: 'Ally',
          concentrationTurnsRemaining: 5,
          pinnedActionKeys: {old.actionKey, 'custom-action'},
          druidicWarriorReplacementAvailable: true,
        ),
        inventory: [],
        archivedInventory: [],
      );
      await training.show(tester, c, s, (v) => c = v, (v) => s = v);
      await helpers.tap(tester, find.text('Profile'));
      await open(tester);
      await pick(tester, 'Guidance');
      await pick(tester, 'Poison Spray');
      await save(tester);
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.characterState.pinnedActionKeys, contains('custom-action'));
      expect(s.characterState.pinnedActionKeys, isNot(contains(old.actionKey)));
      expect(c.spells.any((v) => v.id == old.id), isFalse);
    },
  );
  testWidgets(
    'managed Starry Wisp attacks with Wisdom and no slot or free-cast expenditure',
    (tester) async {
      final base = warrior();
      final spell = base.spells.singleWhere(
        (v) => v.id == druidicWarriorSpellId('Starry Wisp'),
      );
      final c = base.copyWith(initiallyPinnedActionKeys: {spell.actionKey});
      var s = lucky.sessionFor(c, combat: true);
      final before = {...s.characterState.resourceValues};
      final dice = SequenceDiceRoller([10]);
      await lucky.show(tester, c, s, dice, (v) => s = v);
      await helpers.tap(
        tester,
        find.byKey(ValueKey('attack-attacks-${spell.actionKey}')),
      );
      expect(s.timeline.first.title, 'Starry Wisp Attack: 15');
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.characterState.resourceValues, before);
      expect(dice.index, 1);
    },
  );
  testWidgets('the cantrip picker fits a phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var c = ranger();
    var s = lucky.sessionFor(c);
    await training.show(tester, c, s, (v) => c = v, (v) => s = v);
    await helpers.tap(tester, find.text('Profile'));
    await open(tester);
    await pick(tester, 'Starry Wisp');
    await pick(tester, 'Poison Spray');
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('druidic-warrior-style')),
    );
    await save(tester);
    expect(c.druidicWarriorCantrips.length, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets('detailed editing preserves the chosen cantrips', (tester) async {
    final c = warrior();
    Character? result;
    await tester.pumpWidget(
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
    await helpers.tap(tester, find.text('Open'));
    for (var step = 0; step < 8; step++) {
      await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$step')));
    }
    await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
    expect(result!.druidicWarriorCantrips, c.druidicWarriorCantrips);
    expect(
      result!.spells
          .where((v) => v.id.startsWith(druidicWarriorSpellPrefix))
          .length,
      2,
    );
  });
}
