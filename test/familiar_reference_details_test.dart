import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'srd_familiars_test.dart' as familiars;
import 'otherworldly_steeds_test.dart' as steeds;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

const sourceActions = {
  'Imp': 'Sting\nMelee attack • 1d6 + 3 Piercing plus 2d6 Poison',
  'Pseudodragon':
      'Sting\nDC 12 Constitution save • 2d4 Poison and Poisoned for 1 hour; failure by 5+ also Unconscious',
  'Quasit':
      'Rend\nMelee attack • target is Poisoned until the start of the quasit’s next turn',
  'Skeleton': 'Shortbow\nRanged attack • range 80/320 ft',
  'Sphinx of Wonder': 'Rend\nMelee attack • 1d4 + 3 Slashing plus 2d6 Radiant',
  'Sprite':
      'Enchanting Bow\nRanged attack • target is Charmed until the start of the sprite’s next turn',
  'Venomous Snake': 'Bite\nMelee attack • 1d4 + 2 Piercing plus 1d6 Poison',
};

void main() {
  for (final entry in sourceActions.entries) {
    testWidgets(
      '${entry.key} source reference stays read-only beside live familiar/form/Steed state',
      (t) async {
        final c = tiger.druid();
        var s = steeds.tracked(c);
        var writes = 0;
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) {
          s = v;
          writes++;
        });
        await familiars.addForm(t, entry.key);
        final id = s.srdFamiliars.last.id;
        await familiars.expand(t, id);
        final before = s.toJson();
        final count = writes;
        final action = find.text(entry.value);
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        expect(action, findsOneWidget);
        expect(
          find.ancestor(of: action, matching: find.byType(InkWell)),
          findsNothing,
        );
        await t.tap(action);
        await t.pumpAndSettle();
        expect(s.toJson(), before);
        expect(writes, count);
        expect(dice.requestedSides, isEmpty);
        final ref = srdFamiliarReference(entry.key)!;
        for (final note in ref.referenceNotes) {
          expect(find.text(note), findsOneWidget);
        }
        await helpers.tap(t, familiars.key('familiar-lose-$id'));
        expect(s.srdFamiliars.last.hitPoints.current, ref.hitPoints - 1);
        expect(
          s.srdFamiliars.first.toJson(),
          (before['srdFamiliars'] as List).first,
        );
        expect(s.otherworldlySteeds.single.toJson(), steeds.seed.toJson());
        expect(s.characterState.toJson(), before['characterState']);
        expect(s.formHitPoints!.current, 19);
      },
    );
  }

  testWidgets(
    'long reference text leaves large-font familiar controls reachable',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final c = tiger.druid();
      var s = steeds.tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await familiars.addForm(t, 'Quasit');
      final id = s.srdFamiliars.last.id;
      await familiars.expand(t, id);
      await t.ensureVisible(
        find.text(
          'Shape-Shift. Can resemble a bat, centipede, or toad without changing statistics except Speed.',
        ),
      );
      await helpers.tap(t, familiars.key('familiar-lose-$id'));
      await helpers.tap(t, familiars.key('familiar-conditions-$id'));
      await t.scrollUntilVisible(
        find.text('Charmed'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await helpers.tap(t, find.text('Charmed'));
      await helpers.tap(t, find.text('Close'));
      await helpers.tap(t, familiars.key('familiar-remove-$id'));
      await helpers.tap(t, find.text('Keep'));
      expect(s.srdFamiliars.last.hitPoints.current, 24);
      expect(s.srdFamiliars.last.conditions, {'Charmed'});
      expect(t.takeException(), isNull);
    },
  );
}
