import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final spell = beta5ReferenceSpell(
    'Resilient Sphere',
    id: 'sphere',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 7,
    walkingSpeedOverride: 30,
    maxHp: 30,
    currentHp: 20,
    spells: [spell],
    resources: fullCasterSlots(7),
    initiallyPinnedActionKeys: {spell.actionKey},
  );

  testWidgets(
    'Self sphere protects against outside damage and rolls only by action',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Self'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      expect(
        session.characterState.hasSelfResilientSphereFor(character),
        isTrue,
      );
      expect(session.characterState.concentrationTurnsRemaining, 10);
      expect(find.text('Walking allowance this turn: 0 ft.'), findsOneWidget);
      expect(find.text('Record movement'), findsNothing);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '12');
      await helpers.tap(tester, find.text('🗡 Damage'));
      await helpers.tap(tester, find.text('Outside sphere'));
      expect(session.characterState.currentHp, 20);
      expect(session.characterState.concentrationSpellId, spell.id);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Resilient Sphere'),
      );
      await helpers.tap(tester, find.text('Roll sphere · Action'));
      expect(find.text('Roll sphere · Feet (1–15)'), findsOneWidget);
      await helpers.tap(tester, find.text('Save'));
      expect(session.usedCombatActions, contains(CombatActionCost.action));
      expect(session.timeline.first.title, 'Resilient Sphere · Rolled 15 ft.');
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Resilient Sphere'),
      );
      await helpers.tap(tester, find.text('Destroyed by Disintegrate'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(find.text('Walking allowance this turn: 30 ft.'), findsOneWidget);
    },
  );

  testWidgets(
    'An unwilling target that succeeds on its save spends the slot but remains free',
    (tester) async {
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Unwilling creature'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      await helpers.tap(tester, find.text('Save succeeded'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.resourceValues[spellSlotId(4)], 0);
      expect(session.usedCombatActions, contains(CombatActionCost.action));
    },
  );
}
