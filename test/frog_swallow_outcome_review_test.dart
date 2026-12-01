import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'frog_toad_swallow_test.dart' as actions;
import 'lucky_feat_test.dart' as lucky;
import 'swallow_tracker_test.dart' as tracker;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Finder get review => find.text('Resolve Frog Swallow outcome');

void main() {
  testWidgets(
    'saved Frog outcome cancels without reroll or costs and a later survivor confirmation clears only the target',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        tracker.tracked(c, 'Giant Frog', resolved: true).toJson()
          ..['usedCombatActions'] = ['action', 'bonusAction', 'reaction'],
      );
      final before = s.characterState.toJson();
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, review);
      expect(
        find.textContaining('Review the recorded damage in Session Timeline'),
        findsOneWidget,
      );
      await helpers.tap(t, find.text('Resolve outcome later'));
      expect(s.beastSwallow!.occupied, isTrue);
      expect(s.beastSwallow!.acidResolved, isTrue);
      await helpers.tap(t, review);
      await helpers.tap(t, find.text('Target survived · Disgorge'));
      expect(s.beastSwallow!.occupied, isFalse);
      expect(review, findsNothing);
      expect(s.usedCombatActions, CombatActionCost.values.toSet());
      expect(s.characterState.toJson(), before);
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'deferring a real Acid roll and reopening its portable save resolves the outcome without duplicate damage',
    (t) async {
      final c = tiger.druid();
      var s = tracker.tracked(c, 'Giant Frog');
      final dice = RecordedDice([2, 3]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, actions.acid);
      await actions.confirmAcid(t);
      await helpers.tap(t, find.text('Resolve outcome later'));
      final doc = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, doc.session, dice, (v) => s = v);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      await helpers.tap(t, review);
      await helpers.tap(t, find.text('Target survived · Disgorge'));
      expect(s.beastSwallow!.occupied, isFalse);
      expect(
        s.timeline.where(
          (e) => e.title.startsWith('Giant Frog Swallow Acid Damage:'),
        ),
        hasLength(1),
      );
      expect(dice.requestedSides, [4, 4]);
      expect(s.usedCombatActions, isEmpty);
    },
  );

  testWidgets(
    'confirming a killed target retains the saved slot and completed Acid through the next turn',
    (t) async {
      final c = tiger.druid();
      var s = tracker.tracked(c, 'Giant Frog', resolved: true);
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, review);
      await helpers.tap(t, find.text('Target killed · Keep slot occupied'));
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.beastSwallow!.occupied, isTrue);
      expect(s.beastSwallow!.acidResolved, isTrue);
      expect(t.widget<OutlinedButton>(actions.acid).onPressed, isNull);
      expect(dice.requestedSides, isEmpty);
    },
  );

  for (final state in ['empty Frog', 'untracked Frog', 'resolved Toad']) {
    testWidgets('outcome review is unavailable for $state', (t) async {
      final c = tiger.druid();
      var s = state == 'empty Frog'
          ? tracker.tracked(c, 'Giant Frog', occupied: false)
          : state == 'untracked Frog'
          ? beasts.formSession(c, 'Giant Frog')
          : tracker.tracked(c, 'Giant Toad', resolved: true);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(review, findsNothing);
    });
  }

  testWidgets('reopened Frog outcome fits a narrow phone with large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = tracker.tracked(c, 'Giant Frog', resolved: true);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await helpers.tap(t, review);
    await helpers.tap(t, find.text('Target survived · Disgorge'));
    expect(s.beastSwallow!.occupied, isFalse);
    expect(t.takeException(), isNull);
  });
}
