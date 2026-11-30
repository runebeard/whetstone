import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  testWidgets(
    'Wild Shape name search ignores case and preserves class-level eligibility and costs',
    (t) async {
      final c = tiger.druid(2);
      var s = lucky.sessionFor(c, combat: true);
      final before = s.characterState.resourceValues[wildShapeResourceId]!;
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField), '  WOLF  ');
      await t.pumpAndSettle();
      expect(find.text('Wolf'), findsOneWidget);
      expect(find.text('Giant Wolf Spider'), findsOneWidget);
      expect(find.text('Dire Wolf'), findsNothing);
      expect(find.text('Giant Badger'), findsNothing);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.text('Wolf'));
      expect(s.characterState.wildShapeForm, 'Wolf');
      expect(s.characterState.resourceValues[wildShapeResourceId], before - 1);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'cancelling a filtered picker preserves live state and reopening clears the query',
    (t) async {
      final c = tiger.druid(2);
      var s = lucky.sessionFor(c, combat: true);
      final before = s.characterState.toJson();
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField), 'unmatched beast');
      await t.pumpAndSettle();
      expect(find.textContaining('No suggested forms match.'), findsOneWidget);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.characterState.toJson(), before);
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      expect(find.text('Giant Badger'), findsOneWidget);
      expect(
        t.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
      expect(dice.requestedSides, isEmpty);
    },
  );

  testWidgets(
    'Wild Shape search selects a distant form on a phone with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      final dice = RecordedDice([]);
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
            initialSession: s,
            onCharacterChanged: (_) {},
            onSessionChanged: (v) => s = v,
            diceRoller: dice,
          ),
        ),
      );
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField), 'pteranodon');
      await t.pumpAndSettle();
      await helpers.tap(t, find.text('Pteranodon'));
      expect(s.characterState.wildShapeForm, 'Pteranodon');
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(t.takeException(), isNull);
    },
  );
}
