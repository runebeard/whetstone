import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'frog_toad_swallow_test.dart' as swallow;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  for (final form in ['Giant Frog', 'Giant Toad']) {
    testWidgets(
      '$form Ready picker persists Swallow; cancel preserves plan and trigger spends Reaction only',
      (t) async {
        final c = tiger
            .druid(10)
            .copyWith(additionalClassLevels: {'Fighter': 2});
        var s = beasts.formSession(c, form);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Use an Action'));
        await helpers.tap(t, find.text('Ready'));
        await t.enterText(
          find.byType(TextField),
          'Swallow when the grappled target struggles',
        );
        await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
        await helpers.tap(t, find.text('Swallow (grappled target)').last);
        await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.readiedEffect, 'beast-swallow:$form');
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        s = CharacterSession.fromJson(
          doc.session.toJson()..['actionSurge'] = 'available',
        );
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Trigger'));
        expect(find.textContaining('Spend one Reaction'), findsOneWidget);
        await helpers.tap(t, find.text('Cancel'));
        expect(s.readiedEffect, 'beast-swallow:$form');
        expect(s.usedCombatActions, {CombatActionCost.action});
        await helpers.tap(t, find.text('Trigger'));
        await swallow.confirmSwallow(t);
        expect(s.usedCombatActions, {
          CombatActionCost.action,
          CombatActionCost.reaction,
        });
        expect(s.actionSurge, ActionSurgeState.available);
        expect(s.readiedAction, isNull);
        expect(s.readiedEffect, isNull);
        expect(s.timeline.first.title, '$form Swallow');
        expect(s.timeline.first.detail, contains('Reaction spent'));
        expect(s.characterState.activeConditions, isEmpty);
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  for (final currentForm in ['Giant Toad', 'Cat', null]) {
    testWidgets(
      'stale Frog Swallow in $currentForm preserves plan and Reaction without costs',
      (t) async {
        final c = tiger.druid();
        final base = beasts.formSession(c, currentForm ?? 'Giant Frog');
        var s = CharacterSession.fromJson(
          base.toJson()
            ..['characterState'] = (currentForm == null
                ? base.characterState.copyWith(clearWildShape: true).toJson()
                : base.characterState.toJson())
            ..['usedCombatActions'] = ['action']
            ..['readiedAction'] = 'Swallow on trigger'
            ..['readiedEffect'] = 'beast-swallow:Giant Frog',
        );
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Trigger'));
        expect(
          find.text('The readied Swallow is no longer available.'),
          findsOneWidget,
        );
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.readiedEffect, 'beast-swallow:Giant Frog');
        expect(dice.requestedSides, isEmpty);
      },
    );
  }

  testWidgets(
    'readied Swallow does not consume a pending Bite critical or queued D20 mode',
    (t) async {
      final c = tiger.druid(10).copyWith(additionalClassLevels: {'Fighter': 2});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Frog').toJson()
          ..['readiedAction'] = 'Swallow after the Bite'
          ..['readiedEffect'] = 'beast-swallow:Giant Frog'
          ..['actionSurge'] = 'available',
      );
      final dice = RecordedDice([20, 1, 2]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-frog');
      await helpers.tap(t, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(t, find.text('Advantage'));
      await helpers.tap(t, find.text('Trigger'));
      await swallow.confirmSwallow(t);
      expect(dice.requestedSides, [20]);
      await beasts.damage(t, 'giant-frog');
      expect(s.timeline.first.title, 'Giant Frog Bite Critical Damage: 5');
      expect(find.byTooltip('Next d20 roll: Advantage'), findsOneWidget);
    },
  );
}
