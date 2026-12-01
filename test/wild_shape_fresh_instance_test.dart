import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

Future<void> pick(WidgetTester t, String name) async {
  await helpers.tap(t, find.text('Wild Shape'));
  await t.enterText(find.byType(TextField), name);
  await t.pumpAndSettle();
  await helpers.tap(t, find.widgetWithText(SimpleDialogOption, name));
}

void main() {
  for (final form in ['Octopus', 'Giant Hyena']) {
    final key = form == 'Octopus'
        ? 'beast-daily:Octopus:ink-cloud'
        : 'beast-daily:Giant Hyena:rampage';
    testWidgets(
      'paid $form-to-same-form transformation refreshes form daily use without refunding combat costs',
      (t) async {
        final c = tiger.druid();
        var s = CharacterSession.fromJson(
          beasts.formSession(c, form).toJson()
            ..['usedCombatActions'] = ['action', 'reaction']
            ..['usedBeastDailyAbilities'] = [key],
        );
        final uses = s.characterState.resourceValues[wildShapeResourceId]!;
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await pick(t, form);
        expect(s.characterState.wildShapeForm, form);
        expect(s.usedBeastDailyAbilities, isEmpty);
        expect(s.usedCombatActions, CombatActionCost.values.toSet());
        expect(s.characterState.resourceValues[wildShapeResourceId], uses - 1);
        expect(
          (s.characterState.currentHp, s.characterState.temporaryHp),
          (12, 8),
        );
        expect(s.characterState.wildShapeTurnsRemaining, 2400);
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        expect(doc.session.usedBeastDailyAbilities, isEmpty);
        expect(doc.session.usedCombatActions, CombatActionCost.values.toSet());
      },
    );

    testWidgets(
      'cancelling $form replacement preserves its spent daily use and costs',
      (t) async {
        final c = tiger.druid();
        var s = CharacterSession.fromJson(
          beasts.formSession(c, form).toJson()
            ..['usedCombatActions'] = ['reaction']
            ..['usedBeastDailyAbilities'] = [key],
        );
        final before = s.toJson();
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        await helpers.tap(t, find.text('Wild Shape'));
        await helpers.tap(t, find.text('Cancel'));
        expect(s.toJson(), before);
      },
    );
  }

  testWidgets(
    'same-Ape transformation clears spent Rock and old Multiattack while retaining ordinary Extra Attack and Action Surge',
    (t) async {
      final c = tiger.druid(13).copyWith(additionalClassLevels: {'Fighter': 5});
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Ape').toJson()
          ..['usedCombatActions'] = ['action']
          ..['beastMultiattackRemaining'] = {'wild-shape-ape': 1}
          ..['attackActionAttacksRemaining'] = 1
          ..['expendedBeastAttacks'] = ['wild-shape-ape-rock']
          ..['actionSurge'] = 'available',
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await pick(t, 'Ape');
      expect(s.expendedBeastAttacks, isEmpty);
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.attackActionAttacksRemaining, 1);
      expect(s.actionSurge, ActionSurgeState.available);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
    },
  );

  testWidgets(
    'same-Lion transformation clears the old optional Roar replacement queue',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Lion').toJson()
          ..['usedCombatActions'] = ['action']
          ..['beastMultiattackRemaining'] = {'wild-shape-lion': 1}
          ..['beastMultiattackSaveUsed'] = true,
      );
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await pick(t, 'Lion');
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.beastMultiattackSaveUsed, isFalse);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
    },
  );

  testWidgets(
    'a new instance of the same Beast cannot inherit its previous Bite critical',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-hyena');
      await pick(t, 'Giant Hyena');
      await beasts.damage(t, 'giant-hyena');
      expect(s.timeline.first.title, 'Giant Hyena Bite Damage: 6');
      expect(dice.requestedSides, [20, 6, 6]);
    },
  );

  testWidgets(
    'ending and later re-entering a form discards its previous pending critical',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-hyena');
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(
            s.characterState.copyWith(clearWildShape: true),
          );
      await t.pumpAndSettle();
      await pick(t, 'Giant Hyena');
      await beasts.damage(t, 'giant-hyena');
      expect(s.timeline.first.title, 'Giant Hyena Bite Damage: 6');
      expect(dice.requestedSides, [20, 6, 6]);
    },
  );

  testWidgets(
    'ordinary HP/temp HP updates preserve the current form critical and do not start a new instance',
    (t) async {
      final c = tiger.druid();
      var s = beasts.formSession(c, 'Giant Hyena');
      final dice = RecordedDice([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'giant-hyena');
      t
          .widget<CombatModeView>(find.byType(CombatModeView))
          .onCharacterStateChanged(s.characterState.copyWith(temporaryHp: 9));
      await t.pumpAndSettle();
      await beasts.damage(t, 'giant-hyena');
      expect(s.timeline.first.title, 'Giant Hyena Bite Critical Damage: 13');
      expect(s.characterState.temporaryHp, 9);
    },
  );

  testWidgets(
    'a blocked managed-name replacement preserves active daily uses and all paid costs',
    (t) async {
      final c = tiger.druid().copyWith(
        knownWildShapeForms: [
          'Cat',
          'Frog',
          'Rat',
          'Wolf',
          'Weasel',
          'Spider',
          'Octopus',
          'Riding Horse',
        ],
      );
      var s = CharacterSession.fromJson(
        beasts.formSession(c, 'Giant Hyena').toJson()
          ..['usedBeastDailyAbilities'] = ['beast-daily:Giant Hyena:rampage'],
      );
      final before = s.toJson();
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await helpers.tap(t, find.text('Wild Shape'));
      await t.enterText(find.byType(TextField), 'Giant Hyena');
      await helpers.tap(t, find.text('Use another known form'));
      expect(
        find.text('Choose one of your saved known forms.'),
        findsOneWidget,
      );
      expect(s.toJson(), before);
    },
  );
}
