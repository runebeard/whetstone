import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'additional_beast_forms_test.dart' as beasts;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  test(
    'Hawk matches the exact original individual export rather than the published SRD Hawk',
    () {
      final doc = jsonDecode(
        File(
          'recovery/beta5-reference/original-druid8-hawk.character.json',
        ).readAsStringSync(),
      );
      expect(doc['character']['name'], 'Recovery-Druid-Eight');
      final source = (doc['session']['controlledCreatures'] as List).single;
      final f = wildShapeFormNamed('Hawk')!;
      expect(source['name'], f.name);
      expect(source['size'], 'Tiny');
      expect(source['maximumHp'], 7);
      expect(f.armourClass, source['armourClass']);
      expect(f.strength, source['abilityScores']['strength']);
      expect(f.dexterity, source['abilityScores']['dexterity']);
      expect(f.constitution, source['abilityScores']['constitution']);
      expect(f.speed, '${source['speed']} ft., fly ${source['flySpeed']} ft.');
      expect(f.senses, source['senses']);
      final attack = (source['actions'] as List).single;
      expect(f.combatAttack!.attackModifier, attack['attackModifier']);
      expect(f.combatAttack!.damageFormula, attack['damageFormula']);
      expect(
        f.combatAttack!.damageType,
        (attack['damageType'] as String).toLowerCase(),
      );
      expect(attack['summary'], contains('1d8 + 2'));
      expect(f.bloodiedTargetDamageFormula, '1d8 + 2');
      expect(
        (source['traits'] as List).any(
          (t) => (t as String).startsWith('Pack Tactics.'),
        ),
        isTrue,
      );
      expect(f.packTactics, isTrue);
      expect(f.skillModifiers['perception'], 6);
      expect(source['traits'], contains('Skills: Perception +6.'));
      expect(wildShapeFormAvailableAt(f, 7), isFalse);
      expect(wildShapeFormAvailableAt(f, 8), isTrue);
    },
  );

  testWidgets(
    'choosing original Hawk uses its exact profile, normal costs, Pack Tactics and Bloodied critical dice',
    (t) async {
      final c = tiger.druid();
      var s = lucky.sessionFor(c, combat: true);
      final uses = s.characterState.resourceValues[wildShapeResourceId]!;
      final dice = RecordedDice([3, 20, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await t.enterText(find.byType(TextField), 'hawk');
      await t.pumpAndSettle();
      expect(find.text('Blood Hawk'), findsOneWidget);
      await helpers.tap(t, find.text('Hawk'));
      final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
      expect(mode.formArmourClass, 12);
      expect(mode.character.scoreFor(Ability.dexterity), 14);
      expect(s.characterState.resourceValues[wildShapeResourceId], uses - 1);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      await beasts.attack(t, 'hawk');
      await helpers.tap(t, find.text('Yes'));
      expect(s.timeline.first.title, 'Hawk Beak Attack: 24');
      await beasts.damage(t, 'hawk');
      await helpers.tap(t, find.text('Target already Bloodied'));
      expect(s.timeline.first.title, 'Hawk Beak Critical Damage: 11');
      expect(dice.requestedSides, [20, 20, 8, 8]);
      expect(s.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.bonusAction,
      });
    },
  );

  testWidgets('typed Hawk cannot bypass the Fly Speed class gate', (t) async {
    final c = tiger.druid(7);
    var s = lucky.sessionFor(c, combat: true);
    final resources = s.characterState.resourceValues;
    final dice = RecordedDice([]);
    await lucky.show(t, c, s, dice, (v) => s = v);
    await helpers.tap(t, find.byTooltip('Wild Shape'));
    await t.enterText(find.byType(TextField), 'hawk');
    await t.pumpAndSettle();
    expect(find.text('Hawk'), findsNothing);
    await helpers.tap(t, find.text('Use another known form'));
    expect(
      find.text('Flying Wild Shape forms require Druid level 8.'),
      findsOneWidget,
    );
    expect(s.characterState.wildShapeForm, isNull);
    expect(s.characterState.resourceValues, resources);
    expect(s.usedCombatActions, isEmpty);
    expect(dice.requestedSides, isEmpty);
  });
}
