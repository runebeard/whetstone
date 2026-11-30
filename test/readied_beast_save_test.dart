import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

const effect = 'beast-save:wild-shape-constrictor-snake:Constrict';

void main() {
  testWidgets(
    'Ready offers Constrict and portable reload preserves its plan and prepaid Action',
    (t) async {
      final c = tiger.druid(2);
      var s = beasts.formSession(c, 'Constrictor Snake');
      final dice = RecordedDice([]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.text('Use an Action'));
      await helpers.tap(t, find.text('Ready'));
      await t.enterText(find.byType(TextField), 'Constrict when it approaches');
      await helpers.tap(t, find.byType(DropdownButtonFormField<String>));
      await helpers.tap(t, find.text('Constrict (target save)').last);
      await helpers.tap(t, find.widgetWithText(FilledButton, 'Ready'));
      expect(s.readiedEffect, effect);
      expect(s.readiedAction, 'Constrict when it approaches');
      expect(s.usedCombatActions, {CombatActionCost.action});
      final loaded = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      await lucky.show(t, c, loaded.session, dice, (v) => s = v);
      await helpers.tap(t, find.text('Trigger'));
      expect(find.textContaining('Spend one Reaction'), findsOneWidget);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.readiedEffect, effect);
      expect(s.usedCombatActions, {CombatActionCost.action});
      expect(dice.requestedSides, isEmpty);
    },
  );

  for (final failed in [false, true]) {
    testWidgets(
      'readied Constrict failure=$failed spends only Reaction and preserves available Action Surge',
      (t) async {
        final c = tiger
            .druid(4)
            .copyWith(additionalClassLevels: {'Fighter': 2});
        var s = CharacterSession(
          characterState: beasts
              .formSession(c, 'Constrictor Snake')
              .characterState,
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: {CombatActionCost.action},
          actionSurge: ActionSurgeState.available,
          readiedAction: 'Constrict when approached',
          readiedEffect: effect,
        );
        final dice = RecordedDice(failed ? [1, 2, 3] : []);
        await lucky.show(
          t,
          c,
          CharacterSession.fromJson(s.toJson()),
          dice,
          (v) => s = v,
        );
        final resources = s.characterState.resourceValues;
        await helpers.tap(t, find.text('Trigger'));
        await helpers.tap(t, find.text('Cancel'));
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.readiedEffect, effect);
        expect(dice.index, 0);
        await helpers.tap(t, find.text('Trigger'));
        await helpers.tap(
          t,
          find.text(
            failed
                ? 'Eligible target · Save failed'
                : 'Eligible target · Save succeeded',
          ),
        );
        expect(s.usedCombatActions, {
          CombatActionCost.action,
          CombatActionCost.reaction,
        });
        expect(s.actionSurge, ActionSurgeState.available);
        expect(s.readiedAction, isNull);
        expect(s.readiedEffect, isNull);
        expect(
          s.timeline.first.title,
          failed ? 'Constrict Damage: 6' : 'Constrict · Target saved',
        );
        expect(s.timeline.first.detail, contains('Reaction spent'));
        expect(s.characterState.resourceValues, resources);
        expect(dice.requestedSides, failed ? [4, 4, 4] : []);
      },
    );
  }

  testWidgets(
    'a stale readied Beast ability never consumes Reaction after form loss or change',
    (t) async {
      final c = tiger.druid(4);
      for (final form in ['Crocodile', 'Constrictor Snake']) {
        var state = beasts.formSession(c, form).characterState;
        if (form == 'Constrictor Snake') {
          state = state.copyWith(clearWildShape: true);
        }
        var s = CharacterSession(
          characterState: state,
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: {CombatActionCost.action},
          readiedAction: 'Constrict when approached',
          readiedEffect: effect,
        );
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await helpers.tap(t, find.text('Trigger'));
        expect(
          find.text('The readied Beast ability is no longer available.'),
          findsOneWidget,
        );
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.readiedEffect, effect);
        expect(dice.requestedSides, isEmpty);
      }
    },
  );

  testWidgets('readied save confirmation fits a phone with large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final c = tiger.druid(2);
    final s = CharacterSession(
      characterState: beasts.formSession(c, 'Constrictor Snake').characterState,
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
      usedCombatActions: {CombatActionCost.action},
      readiedAction: 'Constrict when approached',
      readiedEffect: effect,
    );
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
          onSessionChanged: (_) {},
          diceRoller: dice,
        ),
      ),
    );
    await helpers.tap(t, find.text('Trigger'));
    await helpers.tap(t, find.text('Cancel'));
    expect(dice.requestedSides, isEmpty);
    expect(t.takeException(), isNull);
  });
}
