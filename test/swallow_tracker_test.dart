import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/beast_swallow_state.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/main.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/character_definition_repository.dart';
import 'package:whetstone/persistence/character_session_repository.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'frog_toad_swallow_test.dart' as actions;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;
import 'wild_shape_fresh_instance_test.dart' as fresh;

CharacterSession tracked(
  Character c,
  String form, {
  bool occupied = true,
  int wait = 0,
  bool resolved = false,
}) => CharacterSession.fromJson(
  beasts.formSession(c, form).toJson()
    ..['beastSwallow'] = BeastSwallowState(
      formName: form,
      occupied: occupied,
      turnsUntilAcid: wait,
      acidResolved: resolved,
    ).toJson(),
);

void main() {
  test(
    'tracker separates Frog one-time digestion from Toad per-turn reset',
    () {
      const due = BeastSwallowState(
        formName: 'Giant Frog',
        occupied: true,
        turnsUntilAcid: 1,
      );
      expect(due.canResolveAcid, isFalse);
      final next = due.advanceTurn(repeats: false);
      expect(next.canResolveAcid, isTrue);
      final spent = next.resolveAcid();
      expect(spent.advanceTurn(repeats: false).canResolveAcid, isFalse);
      expect(spent.advanceTurn(repeats: true).canResolveAcid, isTrue);
      expect(
        BeastSwallowState.fromJson(spent.toJson()).toJson(),
        spent.toJson(),
      );
    },
  );

  test('malformed or impossible tracker fields fail clearly', () {
    final raw = const BeastSwallowState(formName: 'Giant Frog').toJson();
    for (final invalid in [
      true,
      [],
      {},
      {...raw, 'occupied': 1},
      {...raw, 'turnsUntilAcid': 2},
      {...raw, 'turnsUntilAcid': -1},
      {...raw, 'acidResolved': 'yes'},
      {...raw, 'acidResolved': true},
      {...raw, 'occupied': true, 'turnsUntilAcid': 1, 'acidResolved': true},
    ]) {
      expect(() => BeastSwallowState.fromJson(invalid), throwsFormatException);
    }
  });

  for (final form in ['Giant Frog', 'Giant Toad']) {
    final id = form == 'Giant Frog' ? 'giant-frog' : 'giant-toad';
    testWidgets(
      '$form successful Swallow saves occupancy and blocks Bite and another Swallow without extra costs',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, form);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, actions.swallow);
        await actions.confirmSwallow(t);
        expect(s.beastSwallow!.occupied, isTrue);
        expect(s.beastSwallow!.turnsUntilAcid, form == 'Giant Frog' ? 1 : 0);
        expect(t.widget<OutlinedButton>(actions.swallow).onPressed, isNull);
        await beasts.attack(t, id);
        expect(
          find.text('Bite is unavailable while a target is swallowed.'),
          findsOneWidget,
        );
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(dice.requestedSides, isEmpty);
        expect(s.characterState.activeConditions, isEmpty);
      },
    );

    testWidgets(
      '$form fresh transformation starts an empty tracked slot and cannot roll Acid without a target',
      (t) async {
        final c = tiger.druid();
        var s = lucky.sessionFor(c, combat: true);
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await fresh.pick(t, form);
        expect(s.beastSwallow!.formName, form);
        expect(s.beastSwallow!.occupied, isFalse);
        expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
        expect(find.text('Track an existing swallowed target'), findsNothing);
      },
    );

    testWidgets(
      '$form occupied slot and resolved Acid survive portable/session reload outside combat',
      (t) async {
        final c = tiger.druid();
        final original = CharacterSession.fromJson(
          tracked(c, form, resolved: true).toJson()..['isInCombat'] = false,
        );
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: original).encode(),
        );
        expect(doc.session.validBeastSwallowFor(c)!.occupied, isTrue);
        expect(doc.session.beastSwallow!.acidResolved, isTrue);
        expect(
          doc.session.toJson()['beastSwallow'],
          original.beastSwallow!.toJson(),
        );
        var s = CharacterSession.fromJson(
          doc.session.toJson()..['isInCombat'] = true,
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
        expect(t.widget<OutlinedButton>(actions.swallow).onPressed, isNull);
      },
    );
  }

  testWidgets(
    'Frog waits for next own turn, records Acid before outcome and never repeats for the same target',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c, 'Giant Frog', wait: 1);
      final dice = RecordedDice([2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.beastSwallow!.canResolveAcid, isTrue);
      expect(dice.requestedSides, isEmpty);
      await helpers.tap(t, actions.acid);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.beastSwallow!.acidResolved, isFalse);
      await helpers.tap(t, actions.acid);
      await actions.confirmAcid(t);
      expect(s.beastSwallow!.acidResolved, isTrue);
      expect(s.timeline.first.title, 'Giant Frog Swallow Acid Damage: 5');
      await helpers.tap(t, find.text('Resolve outcome later'));
      await helpers.tap(t, find.text('Next Turn'));
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      expect(s.beastSwallow!.occupied, isTrue);
      expect(dice.requestedSides, [4, 4]);
    },
  );

  for (final survived in [true, false]) {
    testWidgets(
      'Frog target survived=$survived clears only the confirmed surviving target',
      (t) async {
        final c = tiger.druid();
        var s = tracked(c, 'Giant Frog');
        final before = s.characterState.toJson();
        await lucky.show(t, c, s, RecordedDice([2, 3]), (v) => s = v);
        await helpers.tap(t, actions.acid);
        await actions.confirmAcid(t);
        await helpers.tap(
          t,
          find.text(
            survived
                ? 'Target survived · Disgorge'
                : 'Target killed · Keep slot occupied',
          ),
        );
        expect(s.beastSwallow!.occupied, !survived);
        expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
        expect(s.usedCombatActions, isEmpty);
        expect(s.characterState.toJson(), before);
        if (survived) {
          expect(s.timeline.first.title, 'Giant Frog survivor disgorged');
          expect(s.timeline.first.detail, contains('exits Prone'));
        }
      },
    );
  }

  testWidgets(
    'Toad Acid is once per own turn and new-turn reset never rolls automatically',
    (t) async {
      final c = tiger.druid();
      var s = tracked(c, 'Giant Toad');
      final dice = RecordedDice([1, 2, 3, 4, 5, 6]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, actions.acid);
      await actions.confirmAcid(t);
      expect(s.timeline.first.title, 'Giant Toad Swallow Acid Damage: 6');
      expect(s.beastSwallow!.occupied, isTrue);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      // A restored free Action is not a fresh own turn.
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(dice.requestedSides, [6, 6, 6]);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNotNull);
      await helpers.tap(t, actions.acid);
      await actions.confirmAcid(t);
      expect(s.timeline.first.title, 'Giant Toad Swallow Acid Damage: 15');
      expect(s.beastSwallow!.occupied, isTrue);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.requestedSides, [6, 6, 6, 6, 6, 6]);
    },
  );

  for (final effect in [
    'beast-swallow:Giant Toad',
    'weapon:wild-shape-giant-toad',
  ]) {
    testWidgets(
      'occupied Toad blocks readied $effect before spending Reaction or plan',
      (t) async {
        final c = tiger.druid();
        var s = CharacterSession.fromJson(
          tracked(c, 'Giant Toad').toJson()
            ..['usedCombatActions'] = ['action']
            ..['readiedAction'] = 'Act when target approaches'
            ..['readiedEffect'] = effect,
        );
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Trigger'));
        expect(s.readiedEffect, effect);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  for (final form in ['Giant Frog', 'Giant Toad']) {
    testWidgets(
      '$form encounter restart keeps occupancy and respects once-only versus per-turn Acid',
      (t) async {
        final c = tiger.druid();
        var s = tracked(c, form, resolved: true);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('End Combat'));
        expect(s.beastSwallow!.acidResolved, isTrue);
        await lucky.show(
          t,
          c,
          CharacterSession.fromJson(s.toJson()),
          dice,
          (v) => s = v,
        );
        expect(s.beastSwallow!.acidResolved, isTrue);
        await helpers.tap(t, find.text('Combat'));
        await helpers.tap(t, find.byIcon(Icons.check));
        expect(s.beastSwallow!.occupied, isTrue);
        expect(s.beastSwallow!.acidResolved, form == 'Giant Frog');
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  for (final rest in ['Short Rest', 'Long Rest']) {
    testWidgets(
      '$rest preserves the tracker on cancel and follows the existing form rest lifecycle on completion',
      (t) async {
        final c = tiger.druid();
        final base = tracked(c, 'Giant Toad', resolved: true);
        var s = CharacterSession.fromJson(
          base.toJson()
            ..['isInCombat'] = false
            ..['characterState'] = base.characterState
                .copyWith(
                  resourceValues: {
                    ...base.characterState.resourceValues,
                    wildShapeResourceId: 0,
                  },
                )
                .toJson(),
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Cancel'));
        expect(s.beastSwallow!.occupied, isTrue);
        expect(s.beastSwallow!.acidResolved, isTrue);
        await helpers.tap(t, find.text(rest));
        await helpers.tap(t, find.text('Take $rest'));
        if (rest == 'Long Rest') {
          expect(s.characterState.wildShapeForm, isNull);
          expect(s.beastSwallow, isNull);
        } else {
          expect(s.beastSwallow!.occupied, isTrue);
          expect(s.beastSwallow!.acidResolved, isTrue);
        }
      },
    );
  }

  testWidgets(
    'tracked Toad Acid preserves pending Bite critical and queued D20 mode',
    (t) async {
      final c = tiger.druid(10).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Toad').toJson()
          ..['actionSurge'] = 'available',
      );
      final dice = RecordedDice([20, 1, 2, 3, 1, 2, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-toad');
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await helpers.tap(t, actions.swallow);
      await actions.confirmSwallow(t);
      await helpers.tap(t, actions.acid);
      await actions.confirmAcid(t);
      expect(s.beastSwallow!.acidResolved, isTrue);
      await beasts.damage(t, 'giant-toad');
      expect(s.timeline.first.title, 'Giant Toad Bite Critical Damage: 15');
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(s.actionSurge, ActionSurgeState.spent);
    },
  );

  testWidgets('occupied Toad cannot spend Retaliation on Bite', (t) async {
    final c = tiger
        .druid(18)
        .copyWith(
          additionalClassLevels: {'Barbarian': 10},
          subclasses: {'Barbarian': 'Path of the Berserker'},
        );
    var s = tracked(c, 'Giant Toad');
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    expect(
      t
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Retaliation · Reaction'),
          )
          .onPressed,
      isNull,
    );
    expect(s.usedCombatActions, isEmpty);
  });

  testWidgets(
    'manual departure cancels freely then clears only the slot without restoring paid actions',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        tracked(c, 'Giant Toad', resolved: true).toJson()
          ..['usedCombatActions'] = ['action', 'bonusAction', 'reaction'],
      );
      final before = s.characterState.toJson();
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Target left · Clear Swallow'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.beastSwallow!.occupied, isTrue);
      await helpers.tap(t, find.text('Target left · Clear Swallow'));
      await helpers.tap(t, find.text('Target left · Clear slot'));
      expect(s.beastSwallow!.occupied, isFalse);
      expect(s.usedCombatActions, CombatActionCost.values.toSet());
      expect(s.characterState.toJson(), before);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      await helpers.tap(t, find.text('Next Turn'));
      expect(t.widget<OutlinedButton>(actions.swallow).onPressed, isNotNull);
    },
  );

  for (final (label, wait, resolved) in [
    ('Waiting for next turn', 1, false),
    ('Acid due at this ending turn', 0, false),
    ('Acid already resolved', 0, true),
  ]) {
    testWidgets(
      'legacy Frog adopts an existing target with $label and no new costs',
      (t) async {
        final c = tiger.druid();
        var s = beasts.formSession(c, 'Giant Frog');
        final before = s.characterState.toJson();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNotNull);
        await helpers.tap(t, find.text('Track an existing swallowed target'));
        await helpers.tap(t, find.text('Cancel'));
        expect(s.beastSwallow, isNull);
        await helpers.tap(t, find.text('Track an existing swallowed target'));
        await helpers.tap(t, find.text(label));
        expect(s.beastSwallow!.occupied, isTrue);
        expect(s.beastSwallow!.turnsUntilAcid, wait);
        expect(s.beastSwallow!.acidResolved, resolved);
        expect(s.usedCombatActions, isEmpty);
        expect(s.characterState.toJson(), before);
        expect(find.text('Track an existing swallowed target'), findsNothing);
      },
    );
  }

  for (final boundary in [
    'revert',
    'incapacitated',
    'expiry',
    'new instance',
  ]) {
    testWidgets('$boundary clears the old occupied slot without an Acid roll', (
      t,
    ) async {
      final c = tiger.druid();
      var s = tracked(c, 'Giant Toad');
      if (boundary == 'expiry') {
        s = CharacterSession.fromJson(
          s.toJson()
            ..['characterState'] = (s.characterState.toJson()
              ..['wildShapeTurnsRemaining'] = 1),
        );
      }
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      if (boundary == 'expiry') {
        await helpers.tap(t, find.text('Next Turn'));
      } else if (boundary == 'new instance') {
        await fresh.pick(t, 'Giant Toad');
      } else {
        final view = t.widget<CombatModeView>(find.byType(CombatModeView));
        view.onCharacterStateChanged(
          boundary == 'revert'
              ? s.characterState.copyWith(clearWildShape: true)
              : s.characterState.copyWith(activeConditions: {'Incapacitated'}),
        );
        await t.pumpAndSettle();
      }
      if (boundary == 'new instance') {
        expect(s.beastSwallow!.occupied, isFalse);
        expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      } else {
        expect(s.beastSwallow, isNull);
      }
      expect(
        (s.characterState.currentHp, s.characterState.temporaryHp),
        (12, 8),
      );
      expect(dice.requestedSides, isEmpty);
    });
  }

  test(
    'foreign and class-ineligible trackers normalize without granting a legacy fallback',
    () {
      final c = tiger.druid();
      final base = beasts.formSession(c, 'Giant Toad');
      final foreign = CharacterSession.fromJson(
        base.toJson()
          ..['beastSwallow'] = const BeastSwallowState(
            formName: 'Giant Frog',
            occupied: true,
          ).toJson(),
      );
      expect(foreign.validBeastSwallowFor(c)!.occupied, isFalse);
      expect(foreign.validBeastSwallowFor(c)!.formName, 'Giant Toad');
      expect(foreign.validBeastSwallowFor(tiger.druid(7)), isNull);
    },
  );

  testWidgets(
    'Vault editing preserves occupied/resolved tracker and Bite block',
    (t) async {
      final c = tiger.druid().copyWith(
        id: 'swallow-tracker-save',
        name: 'Swallow Saved',
      );
      final repo = InMemoryCharacterSessionRepository();
      final defs = InMemoryCharacterDefinitionRepository();
      await repo.saveSessions({c.id: tracked(c, 'Giant Toad', resolved: true)});
      await defs.saveCatalog(CharacterDefinitionCatalog(characters: {c.id: c}));
      await t.pumpWidget(
        WhetstoneApp(
          repository: repo,
          definitionRepository: defs,
          diceRoller: RecordedDice([]),
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.text('Swallow Saved'));
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Edit Character'));
      for (var step = 0; step < 8; step++) {
        await helpers.tap(t, find.byKey(ValueKey('creator-continue-$step')));
      }
      await t.enterText(
        find.byKey(const ValueKey('character-name')),
        'Swallow Retained',
      );
      await helpers.tap(t, find.byKey(const ValueKey('creator-save')));
      final saved = (await repo.loadSessions())[c.id]!.beastSwallow!;
      expect((saved.occupied, saved.acidResolved), (true, true));
      await helpers.tap(t, find.text('Swallow Retained'));
      await beasts.attack(t, 'giant-toad');
      expect(
        find.text('Bite is unavailable while a target is swallowed.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'tracked Frog Acid and survivor outcome fit a narrow phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = tracked(c, 'Giant Frog');
      await lucky.show(t, c, s, RecordedDice([2, 3]), (v) => s = v);
      await helpers.tap(t, actions.acid);
      await actions.confirmAcid(t);
      await helpers.tap(t, find.text('Target survived · Disgorge'));
      expect(s.beastSwallow!.occupied, isFalse);
      expect(t.takeException(), isNull);
    },
  );
}
