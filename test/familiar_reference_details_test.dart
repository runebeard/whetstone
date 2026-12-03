import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'srd_familiars_test.dart' as familiars;
import 'otherworldly_steeds_test.dart' as steeds;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

const sourceActions = {
  'Bat': 'Bite\nMelee attack • reach 5 ft',
  'Cat': 'Scratch\nMelee attack • reach 5 ft',
  'Frog': 'Bite\nMelee attack • reach 5 ft',
  'Hawk':
      'Beak\nMelee attack • 1d8 + 2 damage instead if the target is Bloodied',
  'Lizard': 'Bite\nMelee attack • reach 5 ft',
  'Octopus': 'Tentacles\nMelee attack • reach 5 ft',
  'Owl': 'Talons\nMelee attack • reach 5 ft',
  'Rat': 'Bite\nMelee attack • reach 5 ft',
  'Raven': 'Beak\nMelee attack • reach 5 ft',
  'Spider': 'Bite\nMelee attack • includes 1 Piercing damage',
  'Weasel': 'Bite\nMelee attack • reach 5 ft',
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

const ordinarySenses = {
  'Bat': 'Blindsight 60 ft; Passive Perception 11',
  'Cat': 'Darkvision 60 ft; Passive Perception 13',
  'Frog': 'Darkvision 30 ft; Passive Perception 11',
  'Hawk': 'Passive Perception 16',
  'Lizard': 'Darkvision 30 ft; Passive Perception 9',
  'Octopus': 'Darkvision 30 ft; Passive Perception 12',
  'Owl': 'Darkvision 120 ft; Passive Perception 15',
  'Rat': 'Darkvision 30 ft; Passive Perception 12',
  'Raven': 'Passive Perception 13',
  'Spider': 'Darkvision 30 ft; Passive Perception 10',
  'Weasel': 'Darkvision 60 ft; Passive Perception 13',
};

void main() {
  testWidgets(
    'old ordinary saves gain source details without changing zero/custom HP or conditions',
    (t) async {
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        steeds.tracked(c).toJson()
          ..['srdFamiliars'] = [
            {
              'id': 'old-bat',
              'formName': 'Bat',
              'hitPoints': {'formName': 'Bat', 'maximum': 3, 'current': 0},
              'conditions': ['Prone'],
            },
            {
              'id': 'old-cat',
              'formName': 'Cat',
              'hitPoints': {'formName': 'Cat', 'maximum': 2, 'current': 1},
              'conditions': ['Blinded'],
            },
          ],
      );
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final before = s.toJson();
      final count = writes;
      await familiars.expand(t, 'old-bat');
      expect(
        find.text('Senses: Blindsight 60 ft; Passive Perception 11'),
        findsOneWidget,
      );
      expect(find.text('Familiar HP 0/3'), findsOneWidget);
      await familiars.expand(t, 'old-cat');
      expect(find.text('Climb 40 ft.'), findsOneWidget);
      expect(
        find.text('Jumper. Jump distance uses Dexterity rather than Strength.'),
        findsOneWidget,
      );
      expect(s.toJson(), before);
      expect(writes, count);
      final portable = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      );
      expect(
        portable.session.srdFamiliars.map((f) => f.toJson()).toList(),
        s.srdFamiliars.map((f) => f.toJson()).toList(),
      );
      await helpers.tap(t, familiars.key('familiar-restore-old-bat'));
      expect(s.srdFamiliars.first.hitPoints.current, 1);
      expect(s.srdFamiliars.first.hitPoints.maximum, 3);
      expect(s.srdFamiliars.first.conditions, {'Prone'});
      expect(s.srdFamiliars.last.hitPoints.current, 1);
      expect(s.srdFamiliars.last.conditions, {'Blinded'});
    },
  );

  testWidgets(
    'long Octopus rules keep large-text HP and condition controls usable',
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
      await familiars.addForm(t, 'Octopus');
      final id = s.srdFamiliars.last.id;
      await familiars.expand(t, id);
      await t.ensureVisible(
        find.text(
          'Ink Cloud (1/Day). Reaction when a creature ends its turn nearby underwater.',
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
      expect(s.srdFamiliars.last.hitPoints.current, 2);
      expect(s.srdFamiliars.last.conditions, {'Charmed'});
      expect(t.takeException(), isNull);
    },
  );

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
        if (ordinarySenses[entry.key] case final senses?) {
          expect(find.text('Senses: $senses'), findsOneWidget);
        }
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
