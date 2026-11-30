import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'additional_beast_forms_test.dart' as beasts;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  for (final turns in [0, -1]) {
    testWidgets(
      'loaded expired Lion timer=$turns clears form, physical benefits and saved attack limits',
      (t) async {
        final c = tiger.druid();
        final raw = beasts.formSession(c, 'Lion').toJson();
        raw['characterState'] = {
          ...(raw['characterState'] as Map<String, Object?>),
          'wildShapeTurnsRemaining': turns,
        };
        raw['usedCombatActions'] = ['action'];
        raw['beastMultiattackRemaining'] = {'wild-shape-lion': 1};
        raw['beastMultiattackSaveUsed'] = true;
        var s = CharacterSession.fromJson(raw);
        expect(s.validBeastMultiattackFor(c), isEmpty);
        expect(s.validBeastMultiattackSaveUsedFor(c), isFalse);
        final dice = RecordedDice([]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        expect(s.characterState.wildShapeForm, isNull);
        expect(s.beastMultiattackRemaining, isEmpty);
        expect(s.beastMultiattackSaveUsed, isFalse);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(
          (s.characterState.currentHp, s.characterState.temporaryHp),
          (12, 8),
        );
        final view = t.widget<CombatModeView>(find.byType(CombatModeView));
        expect(
          view.character.weapons.map((a) => a.id),
          c.weapons.map((a) => a.id),
        );
        expect(find.text('Roar · Action'), findsNothing);
        expect(find.text('Multiattack · Action'), findsNothing);
        expect(dice.requestedSides, isEmpty);
      },
    );

    testWidgets(
      'live expired timer=$turns clears the form immediately without restoring Action',
      (t) async {
        final c = tiger.druid();
        var s = CharacterSession.fromJson(
          beasts.formSession(c, 'Lion').toJson()
            ..['usedCombatActions'] = ['action']
            ..['beastMultiattackRemaining'] = {'wild-shape-lion': 1}
            ..['beastMultiattackSaveUsed'] = true,
        );
        await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
        t
            .widget<CombatModeView>(find.byType(CombatModeView))
            .onCharacterStateChanged(
              CharacterState.fromJson(
                s.characterState.toJson()..['wildShapeTurnsRemaining'] = turns,
              ),
            );
        await t.pumpAndSettle();
        expect(s.characterState.wildShapeForm, isNull);
        expect(s.usedCombatActions, {CombatActionCost.action});
        expect(s.beastMultiattackRemaining, isEmpty);
        expect(s.beastMultiattackSaveUsed, isFalse);
        expect(find.text('Roar · Action'), findsNothing);
        expect(
          (s.characterState.currentHp, s.characterState.temporaryHp),
          (12, 8),
        );
      },
    );
  }

  testWidgets(
    'a valid indefinite legacy form remains active and can use its paid queue',
    (t) async {
      final c = tiger.druid();
      final raw = beasts.formSession(c, 'Lion').toJson();
      raw['characterState'] = {
        ...(raw['characterState'] as Map<String, Object?>),
      }..remove('wildShapeTurnsRemaining');
      raw['usedCombatActions'] = ['action'];
      raw['beastMultiattackRemaining'] = {'wild-shape-lion': 1};
      var s = CharacterSession.fromJson(raw);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(s.characterState.wildShapeForm, 'Lion');
      expect(s.beastMultiattackRemaining, {'wild-shape-lion': 1});
      await helpers.tap(t, find.text('Roar · Replace one Multiattack attack'));
      await helpers.tap(t, find.text('Eligible target · Save failed'));
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.usedCombatActions, {CombatActionCost.action});
    },
  );

  testWidgets(
    'the last valid form turn expires the form and both Multiattack limits',
    (t) async {
      final c = tiger.druid();
      final raw = beasts.formSession(c, 'Lion').toJson();
      raw['characterState'] = {
        ...(raw['characterState'] as Map<String, Object?>),
        'wildShapeTurnsRemaining': 1,
      };
      raw['usedCombatActions'] = ['action'];
      raw['beastMultiattackRemaining'] = {'wild-shape-lion': 1};
      raw['beastMultiattackSaveUsed'] = true;
      var s = CharacterSession.fromJson(raw);
      await lucky.show(t, c, s, RecordedDice([]), (v) => s = v);
      expect(s.characterState.wildShapeForm, 'Lion');
      await helpers.tap(t, find.text('Next Turn'));
      expect(s.characterState.wildShapeForm, isNull);
      expect(s.beastMultiattackRemaining, isEmpty);
      expect(s.beastMultiattackSaveUsed, isFalse);
      expect(find.text('Roar · Action'), findsNothing);
    },
  );
}
