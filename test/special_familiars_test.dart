import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/srd_familiar.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'srd_familiars_test.dart' as familiars;
import 'form_movement_test.dart' as movement;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'draconic_spell_grants_test.dart' as helpers;
import 'trait_beast_forms_test.dart' show RecordedDice;

const sourceProfiles = {
  'Imp': (21, 13, 'Tiny Fiend (Devil)', 'Common, Infernal'),
  'Pseudodragon': (
    10,
    14,
    'Tiny Dragon',
    'Understands Common and Draconic but cannot speak',
  ),
  'Quasit': (25, 13, 'Tiny Fiend (Demon)', 'Abyssal, Common'),
  'Skeleton': (
    13,
    14,
    'Medium Undead',
    'Understands Common plus one other language but cannot speak',
  ),
  'Slaad Tadpole': (
    7,
    12,
    'Tiny Aberration',
    'Understands Slaad without speaking it',
  ),
  'Sphinx of Wonder': (24, 13, 'Tiny Celestial', 'Celestial, Common'),
  'Sprite': (10, 15, 'Tiny Fey', 'Common, Elvish, Sylvan'),
  'Venomous Snake': (5, 12, 'Tiny Beast', 'None'),
};

void main() {
  test(
    'the familiar catalog preserves original forms and includes Slaad Tadpole',
    () {
      expect(srdFamiliarForms, [
        ...ordinarySrdFamiliarForms,
        ...sourceProfiles.keys,
      ]);
      expect(srdFamiliarReferences.keys.toList(), srdFamiliarForms);
      expect(srdFamiliarForms.toSet(), hasLength(19));
      for (final entry in sourceProfiles.entries) {
        final ref = srdFamiliarReference(entry.key)!;
        expect((
          ref.hitPoints,
          ref.armourClass,
          ref.description,
          ref.languages,
        ), entry.value);
        expect(ref.senses, contains('Passive Perception'));
      }
      expect(
        srdFamiliarReference('Imp')!.senses,
        contains('unimpeded by magical Darkness'),
      );
      expect(
        srdFamiliarReference('Pseudodragon')!.senses,
        contains('Blindsight 10 ft'),
      );
      expect(srdFamiliarReference('Sprite')!.senses, 'Passive Perception 13');
      expect(
        srdFamiliarReference('Venomous Snake')!.speed,
        '30 ft., swim 30 ft.',
      );
      expect(srdFamiliarReference('Unrecorded Dragon'), isNull);
      expect(() => srdFamiliarReferences.clear(), throwsUnsupportedError);
    },
  );

  for (final entry in sourceProfiles.entries) {
    testWidgets(
      '${entry.key} adds with source type and language and reloads separate damaged HP',
      (t) async {
        final c = tiger.druid();
        var s = movement.tracked(c);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        final actor = s.characterState.toJson();
        final costs = s.usedCombatActions.toSet();
        await familiars.addForm(t, entry.key);
        final familiar = s.srdFamiliars.single;
        expect(familiar.hitPoints.current, entry.value.$1);
        expect(familiar.reference.armourClass, entry.value.$2);
        await familiars.expand(t, familiar.id);
        expect(find.text(entry.value.$3), findsOneWidget);
        expect(find.text('Languages: ${entry.value.$4}'), findsOneWidget);
        await helpers.tap(t, familiars.key('familiar-lose-${familiar.id}'));
        expect(s.srdFamiliars.single.hitPoints.current, entry.value.$1 - 1);
        expect(s.characterState.toJson(), actor);
        expect(s.usedCombatActions, costs);
        expect(s.formHitPoints!.current, 19);
        expect(s.formProfile!.displayName, 'Lantern');
        expect(s.formConditions!.conditions, {'Blinded'});
        expect(dice.requestedSides, isEmpty);
        final doc = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: c, session: s).encode(),
        );
        await lucky.show(t, c, doc.session, dice, (v) => s = v);
        expect(s.srdFamiliars.single.id, familiar.id);
        expect(s.srdFamiliars.single.hitPoints.current, entry.value.$1 - 1);
        expect(find.text('${entry.key} · Familiar'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'older ordinary records keep identical saved data after reference separation',
    (t) async {
      const raw = {
        'id': 'bat-legacy',
        'formName': 'Bat',
        'hitPoints': {'formName': 'Bat', 'maximum': 1, 'current': 0},
        'conditions': ['Blinded'],
      };
      final c = tiger.druid();
      var s = CharacterSession.fromJson(
        movement.tracked(c).toJson()..['srdFamiliars'] = [raw],
      );
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final baseline = writes;
      await familiars.expand(t, 'bat-legacy');
      expect(find.text('Familiar HP 0/1'), findsOneWidget);
      expect(find.text('Familiar conditions: Blinded'), findsOneWidget);
      expect(s.srdFamiliars.single.toJson(), raw);
      expect(writes, baseline);
    },
  );

  testWidgets(
    'special familiar records grant no Wild Shape forms or monster attacks',
    (t) async {
      final c = tiger.druid(8);
      var s = movement.tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
      final weapons = mode.character.weapons.map((w) => w.id).toList();
      await familiars.addForm(t, 'Skeleton');
      expect(s.characterState.wildShapeForm, 'Tiger');
      expect(
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .character
            .weapons
            .map((w) => w.id)
            .toList(),
        weapons,
      );
      for (final name in sourceProfiles.keys.where(
        (name) => name != 'Venomous Snake',
      )) {
        expect(wildShapeFormNamed(name), isNull);
      }
      await helpers.tap(t, find.text('Wild Shape'));
      await t.enterText(find.byType(TextField), 'Skeleton');
      await t.pumpAndSettle();
      expect(find.widgetWithText(SimpleDialogOption, 'Skeleton'), findsNothing);
    },
  );

  testWidgets(
    'ordinary and special familiars keep conditions and removal independent',
    (t) async {
      final c = tiger.druid();
      var s = familiars.tracked(c);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      await familiars.addForm(t, 'Imp');
      final id = s.srdFamiliars.last.id;
      await familiars.expand(t, id);
      await helpers.tap(t, familiars.key('familiar-conditions-$id'));
      await helpers.tap(t, find.text('Charmed'));
      await helpers.tap(t, find.text('Close'));
      expect(s.srdFamiliars.first.conditions, isEmpty);
      expect(s.srdFamiliars.last.conditions, {'Charmed'});
      await helpers.tap(t, familiars.key('familiar-remove-$id'));
      await helpers.tap(t, find.text('Remove'));
      expect(s.srdFamiliars.single.id, 'bat-one');
      expect(s.characterState.activeConditions, isEmpty);
    },
  );

  testWidgets(
    'end of full picker remains cancelable without spending or saving',
    (t) async {
      final c = tiger.druid();
      var s = movement.tracked(c);
      var writes = 0;
      await lucky.show(t, c, s, RecordedDice([]), (v) {
        s = v;
        writes++;
      });
      final baseline = writes;
      await helpers.tap(t, familiars.add);
      await t.ensureVisible(familiars.key('add-familiar-Venomous Snake'));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.srdFamiliars, isEmpty);
      expect(writes, baseline);
    },
  );

  testWidgets('long special name and languages fit narrow large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = tiger.druid();
    var s = movement.tracked(c);
    await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
    await familiars.addForm(t, 'Pseudodragon');
    final id = s.srdFamiliars.single.id;
    await familiars.expand(t, id);
    await t.ensureVisible(
      find.text('Languages: Understands Common and Draconic but cannot speak'),
    );
    await helpers.tap(t, familiars.key('familiar-lose-$id'));
    expect(s.srdFamiliars.single.hitPoints.current, 9);
    expect(t.takeException(), isNull);
  });
}
