import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/hp_box.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final field = beta5ReferenceSpell(
    'Antimagic Field',
    id: 'field',
    castingAbility: Ability.intelligence,
  ).withPrepared(true);
  final light = beta5ReferenceSpell(
    'Light',
    id: 'light',
    castingAbility: Ability.intelligence,
  );
  final character = seedCharacters.first.copyWith(
    characterClass: 'Wizard',
    level: 15,
    walkingSpeedOverride: 30,
    maxHp: 40,
    currentHp: 35,
    spells: [field, light],
    resources: fullCasterSlots(15),
    initiallyPinnedActionKeys: {field.actionKey, light.actionKey},
  );

  testWidgets(
    'Antimagic Field suppresses spell benefits, casting and confirmed magical damage',
    (tester) async {
      final initial = CharacterState.fromCharacter(character).copyWith(
        activeConditions: {
          longstriderCondition,
          mageArmorCondition,
          mindBlankCondition,
          warmFireShieldCondition,
        },
        conditionTurns: {
          longstriderCondition: 300,
          mageArmorCondition: 200,
          mindBlankCondition: 500,
          warmFireShieldCondition: 50,
        },
      );
      var session = CharacterSession(
        characterState: initial,
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      expect(find.text('Walking allowance this turn: 40 ft.'), findsOneWidget);
      await helpers.tap(tester, find.text(field.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 8 · 1 remaining'));
      expect(session.characterState.antimagicFieldActive, isTrue);
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(session.characterState.mageArmorClassFor(character), isNull);
      expect(
        session.characterState.immuneToDamage(IncomingDamageType.psychic),
        isFalse,
      );
      expect(
        session.characterState.classResistancesFor(character),
        isNot(contains(IncomingDamageType.cold)),
      );
      expect(find.text('Walking allowance this turn: 30 ft.'), findsOneWidget);
      final restored = CharacterSession.fromJson(session.toJson());
      await lucky.show(tester, character, restored, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Next Turn'));
      expect(session.characterState.conditionTurns[longstriderCondition], 299);
      expect(session.characterState.conditionTurns[mageArmorCondition], 199);
      await helpers.tap(tester, find.text('Light').first);
      await helpers.tap(tester, find.text('Cast'));
      expect(
        find.text(
          'Antimagic Field prevents casting spells. End concentration to cast again.',
        ),
        findsOneWidget,
      );
      expect(session.usedCombatActions, isEmpty);
      await helpers.tap(tester, find.byType(HpBox));
      await tester.enterText(find.byType(TextField), '12');
      await helpers.tap(tester, find.text('🗡 Damage'));
      await helpers.tap(tester, find.text('Suppressed magical effect'));
      expect(session.characterState.currentHp, 35);
      expect(session.characterState.antimagicFieldActive, isTrue);
      await helpers.tap(
        tester,
        find.byTooltip('Concentration: Antimagic Field'),
      );
      await helpers.tap(tester, find.text('End Concentration'));
      expect(session.characterState.antimagicFieldActive, isFalse);
      expect(
        session.characterState.immuneToDamage(IncomingDamageType.psychic),
        isTrue,
      );
      expect(session.characterState.mageArmorClassFor(character), isNotNull);
      expect(
        session.characterState.classResistancesFor(character),
        contains(IncomingDamageType.cold),
      );
      expect(find.text('Walking allowance this turn: 40 ft.'), findsOneWidget);
    },
  );
}
