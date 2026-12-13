import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/widgets/ac_box.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets('See Invisibility is self-only and preserves concentration', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'See Invisibility',
      id: 'test-see-invisibility',
    ).withPrepared(true);
    final prior = beta5ReferenceSpell('Detect Magic', id: 'prior-focus');
    final character = seedCharacters.first.copyWith(
      characterClass: 'Wizard',
      level: 3,
      spells: [spell, prior],
      initiallyPinnedActionKeys: {spell.actionKey},
      resources: fullCasterSlots(3),
    );
    var session = CharacterSession(
      characterState: CharacterState.fromCharacter(character).copyWith(
        concentrationSpellId: prior.id,
        concentrationTurnsRemaining: 100,
      ),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    await lucky.show(
      tester,
      character,
      session,
      SequenceDiceRoller([]),
      (value) => session = value,
    );
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    expect(find.text('Another creature'), findsNothing);
    await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
    expect(
      find.text('See Invisibility · See invisible creatures and objects.'),
      findsOneWidget,
    );
    expect(
      session.characterState.conditionTurns[seeInvisibilityCondition],
      600,
    );
    expect(session.characterState.concentrationSpellId, prior.id);
    expect(session.usedCombatActions, {CombatActionCost.action});
    await helpers.tap(tester, find.text('Next Turn'));
    expect(
      session.characterState.conditionTurns[seeInvisibilityCondition],
      599,
    );
    expect(session.characterState.concentrationSpellId, prior.id);
  });

  testWidgets('Darkvision tracks only the self target and accounts for rests', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Darkvision',
      id: 'test-darkvision',
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Druid',
      level: 3,
      spells: [spell],
      initiallyPinnedActionKeys: {spell.actionKey},
      resources: fullCasterSlots(3),
    );
    var session = lucky.sessionFor(character, combat: true);
    Future<void> show(CharacterSession initial) => lucky.show(
      tester,
      character,
      initial,
      SequenceDiceRoller([]),
      (value) => session = value,
    );
    await show(session);
    Future<void> cast(String target, int remaining) async {
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text(target));
      await helpers.tap(tester, find.text('Level 2 · $remaining remaining'));
    }

    const banner = 'Darkvision spell · 150 ft.';
    await cast('Another creature', 2);
    expect(find.text(banner), findsNothing);
    expect(session.characterState.concentrationSpellId, isNull);
    await helpers.tap(tester, find.text('Next Turn'));
    await cast('Yourself', 1);
    expect(find.text(banner), findsOneWidget);
    expect(
      session.characterState.conditionTurns[darkvisionSpellCondition],
      4800,
    );
    expect(session.characterState.concentrationSpellId, isNull);
    await show(CharacterSession.fromJson(session.toJson()));
    expect(find.text(banner), findsOneWidget);
    final short = RestPlan.forCharacter(
      character: character,
      currentState: session.characterState,
      type: RestType.shortRest,
    ).updatedState;
    expect(short.conditionTurns[darkvisionSpellCondition], 4200);
    final long = RestPlan.forCharacter(
      character: character,
      currentState: short,
      type: RestType.longRest,
    ).updatedState;
    expect(long.hasTimedCondition(darkvisionSpellCondition), isFalse);
  });

  testWidgets('Shield of Faith raises only the confirmed self target’s AC', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Shield of Faith',
      id: 'shield-of-faith',
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      armourClass: 14,
      spells: [spell],
      resources: fullCasterSlots(1),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, SequenceDiceRoller([]), (value) {
      session = value;
    });
    int displayedAc() => tester.widget<AcBox>(find.byType(AcBox)).armourClass;
    Future<void> cast(String target, int remaining) async {
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text(target));
      await helpers.tap(tester, find.text('Level 1 · $remaining remaining'));
    }

    await cast('Another creature', 2);
    expect(displayedAc(), 14);
    expect(session.characterState.concentrationSpellId, spell.id);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    await helpers.tap(tester, find.text('Next Turn'));
    await cast('Yourself', 1);
    expect(displayedAc(), 16);
    expect(session.characterState.concentrationTurnsRemaining, 100);
    expect(session.characterState.armourClass, 14);

    final saved = CharacterSession.fromJson(session.toJson()).characterState;
    expect(saved.shieldOfFaithBonusFor(c), 2);
    expect(
      saved.copyWith(clearConcentration: true).shieldOfFaithBonusFor(c),
      0,
    );
    expect(
      saved
          .copyWith(concentrationTurnsRemaining: 1)
          .advanceConcentrationTurn()
          .shieldOfFaithBonusFor(c),
      0,
    );
    expect(saved.copyWith(currentHp: 0).shieldOfFaithBonusFor(c), 0);
    final rested = RestPlan.forCharacter(
      character: c,
      currentState: saved,
      type: RestType.shortRest,
    ).updatedState;
    expect(rested.concentrationSpellId, isNull);
    expect(rested.shieldOfFaithBonusFor(c), 0);
  });

  testWidgets('Barkskin floors AC after modifiers and expires after an hour', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Barkskin',
      id: 'barkskin',
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      armourClass: 10,
      spells: [spell],
      resources: fullCasterSlots(3),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, SequenceDiceRoller([]), (value) {
      session = value;
    });
    int displayedAc() => tester.widget<AcBox>(find.byType(AcBox)).armourClass;
    expect(displayedAc(), 10);
    await helpers.tap(tester, find.text(spell.name).first);
    await helpers.tap(tester, find.text('Cast'));
    await helpers.tap(tester, find.text('Yourself'));
    await helpers.tap(tester, find.text('Level 2 · 2 remaining'));
    expect(displayedAc(), 17);
    expect(session.usedCombatActions, {CombatActionCost.bonusAction});
    expect(session.characterState.resourceValues[spellSlotId(2)], 1);
    expect(session.characterState.armourClass, 10);
    expect(session.characterState.concentrationSpellId, isNull);

    final saved = CharacterSession.fromJson(session.toJson()).characterState;
    expect(saved.armourClassWithSpellEffects(19), 19);
    final shielded = saved.copyWith(
      activeConditions: {barkskinCondition, shieldSpellCondition},
      conditionTurns: {barkskinCondition: 600, shieldSpellCondition: 1},
    );
    expect(shielded.armourClassWithSpellEffects(10), 17);
    expect(shielded.armourClassWithSpellEffects(14), 19);
    final rested = RestPlan.forCharacter(
      character: c,
      currentState: saved,
      type: RestType.shortRest,
    ).updatedState;
    expect(rested.armourClassWithSpellEffects(10), 10);
  });

  testWidgets('Shield spends a Reaction and adds AC until the next turn', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Shield',
      id: 'shield-spell',
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      spells: [spell],
      resources: fullCasterSlots(1),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, SequenceDiceRoller([]), (value) {
      session = value;
    });
    int displayedAc() => tester.widget<AcBox>(find.byType(AcBox)).armourClass;
    Future<void> openCast() async {
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
    }

    final original = displayedAc();
    await openCast();
    await helpers.tap(tester, find.text('Cancel'));
    expect(session.usedCombatActions, isEmpty);
    expect(session.characterState.resourceValues[spellSlotId(1)], 2);
    expect(displayedAc(), original);

    await openCast();
    await helpers.tap(tester, find.text('Targeted by Magic Missile'));
    await helpers.tap(tester, find.text('Level 1 · 2 remaining'));
    expect(session.usedCombatActions, {CombatActionCost.reaction});
    expect(session.characterState.resourceValues[spellSlotId(1)], 1);
    expect(displayedAc(), original + 5);
    expect(session.timeline.first.detail, contains('Magic Missile'));
    final reloaded = CharacterSession.fromJson(session.toJson());
    expect(reloaded.characterState.shieldSpellArmourBonus, 5);
    expect(reloaded.usedCombatActions, {CombatActionCost.reaction});

    await helpers.tap(tester, find.text('Next Turn'));
    expect(displayedAc(), original);
    expect(session.characterState.shieldSpellArmourBonus, 0);
    expect(session.usedCombatActions, isEmpty);
  });

  testWidgets('Mage Armor overlays the saved AC until the effect ends', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Mage Armor',
      id: 'mage-armor',
    ).withPrepared(true);
    final c = seedCharacters.first.copyWith(
      armourClass: 11,
      spells: [spell],
      resources: fullCasterSlots(1),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
    var session = lucky.sessionFor(c, combat: true);
    await lucky.show(tester, c, session, SequenceDiceRoller([]), (value) {
      session = value;
    });
    int displayedAc() => tester.widget<AcBox>(find.byType(AcBox)).armourClass;
    Future<void> selectTarget() async {
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
    }

    expect(displayedAc(), 11);
    await selectTarget();
    await helpers.tap(tester, find.text('Another creature'));
    await helpers.tap(tester, find.text('Level 1 · 2 remaining'));
    expect(displayedAc(), 11);
    expect(session.characterState.activeConditions, isEmpty);

    await helpers.tap(tester, find.text('Next Turn'));
    await selectTarget();
    await helpers.tap(tester, find.text('Wielding a Shield · +2 AC'));
    await helpers.tap(tester, find.text('Cast on yourself'));
    await helpers.tap(tester, find.text('Level 1 · 1 remaining'));
    expect(session.usedCombatActions, {CombatActionCost.action});
    expect(session.characterState.resourceValues[spellSlotId(1)], 0);
    expect(displayedAc(), 15 + c.abilityModifierFor(Ability.dexterity));
    expect(session.characterState.armourClass, 11);
    expect(session.characterState.concentrationSpellId, isNull);

    final restored = CharacterSession.fromJson(session.toJson()).characterState;
    expect(restored.mageArmorClassFor(c), displayedAc());
    expect(restored.conditionTurns[mageArmorCondition], 4800);
    final shortRest = RestPlan.forCharacter(
      character: c,
      currentState: restored,
      type: RestType.shortRest,
    ).updatedState;
    expect(shortRest.conditionTurns[mageArmorCondition], 4200);
    final longRest = RestPlan.forCharacter(
      character: c,
      currentState: restored,
      type: RestType.longRest,
    ).updatedState;
    expect(longRest.mageArmorClassFor(c), isNull);
    expect(longRest.armourClass, 11);
    expect(longRest.mageArmorShieldWielded, isFalse);

    await tester.ensureVisible(find.byType(AcBox));
    await tester.longPress(find.byType(AcBox));
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('No Shield'));
    expect(displayedAc(), 13 + c.abilityModifierFor(Ability.dexterity));
    expect(session.characterState.conditionTurns[mageArmorCondition], 4800);
    await tester.longPress(find.byType(AcBox));
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('End Mage Armor'));
    expect(displayedAc(), 11);
    expect(session.characterState.conditionTurns, isEmpty);
    expect(session.usedCombatActions, {CombatActionCost.action});
  });
}
