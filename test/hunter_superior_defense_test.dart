import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'support/sequence_dice_roller.dart';

const key = ValueKey('superior-hunter-defense');
String marker(IncomingDamageType type) =>
    '$hunterSuperiorDefensePrefix${type.label}';
Character hunter([int level = 15]) => marks.ranger(level);
CharacterState protected(Character c, IncomingDamageType type) =>
    CharacterState.fromCharacter(c).copyWith(
      activeConditions: {marker(type)},
      conditionTurns: {marker(type): 1},
    );
Future<void> open(WidgetTester t) => helpers.tap(t, find.byKey(key));
Future<void> damage(WidgetTester t, String type, int amount) async {
  await helpers.tap(t, find.byType(HpBox));
  await t.enterText(find.byType(TextField), '$amount');
  await helpers.tap(
    t,
    find.byType(DropdownButtonFormField<IncomingDamageType>),
  );
  await helpers.tap(t, find.text(type).last);
  await helpers.tap(t, find.text('🗡 Damage'));
}

void main() {
  test('feature and typed resistance require Hunter Ranger 15', () {
    for (final (c, expected) in [
      (hunter(), true),
      (hunter(14), false),
      (hunter().copyWith(subclasses: {}), false),
      (hunter(20).copyWith(additionalClassLevels: {'Fighter': 6}), false),
    ]) {
      expect(
        withBuiltInSpellGrants(
          c,
        ).features.any((f) => f.name == 'Superior Hunter’s Defense'),
        expected,
      );
      expect(
        protected(
          c,
          IncomingDamageType.fire,
        ).classResistancesFor(c).contains(IncomingDamageType.fire),
        expected,
      );
    }
  });

  test(
    'all known damage types halve once and expire without removing independent resistance',
    () {
      final c = hunter();
      for (final type in IncomingDamageType.values.where(
        (t) => t != IncomingDamageType.other,
      )) {
        final s = protected(c, type);
        final types = s.classResistancesFor(c);
        expect(
          s.damageAfterResistance(15, type, additionalResistances: types),
          7,
        );
        expect(
          s.damageAfterResistance(
            15,
            type,
            additionalResistances: types,
            additionalResistance: type,
          ),
          7,
        );
        expect(
          s.damageAfterResistance(
            15,
            IncomingDamageType.other,
            additionalResistances: types,
          ),
          15,
        );
        final expired = s.advanceConditionTurn();
        expect(expired.hunterSuperiorDefenseMarkers, isEmpty);
        expect(
          expired.damageAfterResistance(15, type, additionalResistance: type),
          7,
        );
      }
    },
  );

  test(
    'normalization drops wrong ownership, invalid types and stale timers; rests end only this effect',
    () {
      final c = hunter();
      final fire = marker(IncomingDamageType.fire);
      final s = protected(c, IncomingDamageType.fire).copyWith(
        activeConditions: {fire, 'Poisoned', superiorDefenseCondition},
      );
      for (final invalid in [
        c.copyWith(level: 14),
        c.copyWith(subclasses: {}),
      ]) {
        expect(
          normalizeRangerEffects(invalid, s).hunterSuperiorDefenseMarkers,
          isEmpty,
        );
      }
      for (final timer in [0, 2]) {
        expect(
          normalizeRangerEffects(
            c,
            s.copyWith(conditionTurns: {fire: timer}),
          ).hunterSuperiorDefenseMarkers,
          isEmpty,
        );
      }
      final unknown = '$hunterSuperiorDefensePrefix Other';
      expect(
        normalizeRangerEffects(
          c,
          s.copyWith(activeConditions: {unknown}, conditionTurns: {unknown: 1}),
        ).hunterSuperiorDefenseMarkers,
        isEmpty,
      );
      for (final type in RestType.values) {
        final rested = RestPlan.forCharacter(
          type: type,
          character: c,
          currentState: s,
        ).updatedState;
        expect(rested.hunterSuperiorDefenseMarkers, isEmpty);
        expect(rested.activeConditions, contains('Poisoned'));
      }
      // This resistance does not require continuing consciousness/concentration.
      final unconscious = normalizeRangerEffects(c, s.copyWith(currentHp: 0));
      expect(
        unconscious.classResistancesFor(c),
        contains(IncomingDamageType.fire),
      );
    },
  );

  testWidgets(
    'confirmed incoming type spends one Reaction and halves before temporary HP',
    (t) async {
      final c = hunter();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(temporaryHp: 4),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final resources = {...s.characterState.resourceValues};
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await open(t);
      expect(find.text('Other or unspecified'), findsNothing);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
      await open(t);
      await helpers.tap(t, find.widgetWithText(SimpleDialogOption, 'Fire'));
      expect(s.usedCombatActions, {CombatActionCost.reaction});
      expect(s.characterState.currentHp, 20);
      expect(s.characterState.temporaryHp, 4);
      expect(s.characterState.resourceValues, resources);
      await damage(t, 'Fire', 15);
      expect(s.characterState.currentHp, 17);
      expect(s.characterState.temporaryHp, 0);
      await damage(t, 'Fire', 5);
      expect(s.characterState.currentHp, 15);
      await damage(t, 'Cold', 3);
      expect(s.characterState.currentHp, 12);
      expect(s.usedCombatActions, {CombatActionCost.reaction});
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('spent Reaction and incapacitation prevent activation', (
    t,
  ) async {
    final c = hunter();
    for (final state in [
      CharacterState.fromCharacter(c),
      CharacterState.fromCharacter(
        c,
      ).copyWith(activeConditions: {'Incapacitated'}),
    ]) {
      final spent = state.activeConditions.isEmpty;
      final s = CharacterSession(
        characterState: state,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {if (spent) CombatActionCost.reaction},
      );
      await lucky.show(t, c, s, SequenceDiceRoller([]), (_) {});
      expect(t.widget<IconButton>(find.byKey(key)).onPressed, isNull);
    }
  });

  testWidgets(
    'reload and portable export retain resistance; own turn clears it',
    (t) async {
      final c = hunter();
      var s = CharacterSession(
        characterState: protected(c, IncomingDamageType.force),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.reaction},
      );
      s = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: c, session: s).encode(),
      ).session;
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await damage(t, 'Force', 9);
      expect(s.characterState.currentHp, 16);
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.characterState.hunterSuperiorDefenseMarkers, isEmpty);
    },
  );

  testWidgets(
    'manual turn-end and confirmed other turn end resistance without refunding Reaction',
    (t) async {
      final c = hunter();
      for (final other in [false, true]) {
        var s = CharacterSession(
          characterState: protected(c, IncomingDamageType.fire),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
          usedCombatActions: {CombatActionCost.reaction},
        );
        await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
        if (other) {
          await helpers.tap(
            t,
            find.byKey(const ValueKey('hunter-another-turn')),
          );
          await helpers.tap(t, find.text('Different turn confirmed'));
        } else {
          await open(t);
          await helpers.tap(t, find.text('Keep resistance'));
          expect(s.characterState.hunterSuperiorDefenseMarkers, isNotEmpty);
          await open(t);
          await helpers.tap(t, find.text('Current turn ended'));
        }
        expect(s.characterState.hunterSuperiorDefenseMarkers, isEmpty);
        expect(s.usedCombatActions, {CombatActionCost.reaction});
      }
    },
  );

  testWidgets('confirmation fits narrow screens with larger text', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = hunter();
    var s = lucky.sessionFor(c, combat: true);
    await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
    await open(t);
    await helpers.tap(t, find.widgetWithText(SimpleDialogOption, 'Fire'));
    expect(s.characterState.hunterSuperiorDefenseTypes, {
      IncomingDamageType.fire,
    });
    expect(t.takeException(), isNull);
  });
}
