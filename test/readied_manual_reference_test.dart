import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'companion_hp_maximum_test.dart' as companions;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  testWidgets(
    'manual Ready matches original costs and triggers without dice after portable reload',
    (t) async {
      final c = tiger.druid();
      var s = companions.damaged();
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final before = s.toJson();
      final costs = s.usedCombatActions.toSet();
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(
        find.byType(TextField),
        'When the door opens, warn the ally',
      );
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      expect(s.usedCombatActions, {...costs, CombatActionCost.action});
      expect(s.readiedEffect, '');
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      s = loaded.session;
      await lucky.show(t, loaded.character, s, dice, (v) => s = v);
      expect(s.readiedAction, 'When the door opens, warn the ally');
      await helpers.tap(t, find.text('Trigger'));
      expect(s.readiedAction, isNull);
      expect(s.readiedEffect, isNull);
      expect(s.usedCombatActions, {
        ...costs,
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(s.timeline.first.title, 'Readied action triggered');
      expect(s.timeline.first.detail, 'When the door opens, warn the ally');
      for (final key in [
        'characterState',
        'inventory',
        'srdFamiliars',
        'otherworldlySteeds',
        'formHitPoints',
        'formConditions',
        'formProfile',
        'formCardStats',
      ]) {
        expect(s.toJson()[key], before[key], reason: key);
      }
      expect(dice.requestedSides, isEmpty);
      expect(find.text('Trigger'), findsNothing);
    },
  );

  testWidgets(
    'cancel manual Ready spends nothing and legacy pending plans expire without rolls',
    (t) async {
      final c = tiger.druid();
      var s = companions.damaged();
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      final before = s.toJson();
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Do not save this plan');
      await helpers.tap(t, find.text('Cancel'));
      expect(s.toJson(), before);
      s = CharacterSession.fromJson(
        {
          ...s.toJson(),
          'readiedAction': 'Legacy table response',
          'usedCombatActions': ['action'],
        }..remove('readiedEffect'),
      );
      await lucky.show(t, c, s, dice, (v) => s = v);
      expect(find.text('Trigger'), findsOneWidget);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.readiedAction, isNull);
      expect(s.readiedEffect, isNull);
      expect(s.usedCombatActions, isEmpty);
      expect(dice.requestedSides, isEmpty);
      expect(find.text('Trigger'), findsNothing);
    },
  );
}
