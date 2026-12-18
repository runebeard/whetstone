import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Ordinary Aura of Life persists resistance and records ally recovery',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Aura of Life',
        id: 'aura',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 7,
        spells: [spell],
        resources: fullCasterSlots(7),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      expect(session.characterState.concentrationTurnsRemaining, 100);
      final saved = CharacterSession.fromJson(session.toJson());
      expect(saved.characterState.concentrationResistancesFor(character), {
        IncomingDamageType.necrotic,
      });
      await lucky.show(tester, character, saved, dice, (s) => session = s);
      await helpers.tap(tester, find.byTooltip('Concentration: Aura of Life'));
      await helpers.tap(tester, find.text('Record ally recovery'));
      await helpers.tap(tester, find.text('Confirm recovery'));
      expect(
        session.timeline.first.title,
        'Aura of Life · Ally recovered 1 HP',
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(4)], 0);
    },
  );

  testWidgets('Ordinary Death Ward uses a slot and prevents dropping to zero', (
    tester,
  ) async {
    final spell = beta5ReferenceSpell(
      'Death Ward',
      id: 'ward',
      castingAbility: Ability.wisdom,
    ).withPrepared(true);
    final character = seedCharacters.first.copyWith(
      characterClass: 'Cleric',
      level: 7,
      spells: [spell],
      resources: fullCasterSlots(7),
      initiallyPinnedActionKeys: {spell.actionKey},
    );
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
    await helpers.tap(tester, find.text('Yourself'));
    await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
    expect(session.characterState.conditionTurns[deathWardCondition], 4800);
    expect(session.characterState.resourceValues[spellSlotId(4)], 0);
    final state = CharacterSession.fromJson(session.toJson()).characterState;
    final damaged = state.takeDamage(state.currentHp + state.temporaryHp);
    expect(damaged.currentHp, 1);
    expect(damaged.hasTimedCondition(deathWardCondition), isFalse);
  });

  testWidgets(
    'Power Word Heal restores self HP, clears conditions, and spends a Reaction to stand',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Power Word Heal',
        id: 'word',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Cleric',
        level: 17,
        spells: [spell],
        resources: fullCasterSlots(17),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final raw = session.toJson();
      raw['characterState'] = session.characterState
          .copyWith(
            currentHp: 5,
            activeConditions: {'Poisoned', 'Prone', 'Deafened'},
            conditionTurns: {'Poisoned': 5},
          )
          .toJson();
      session = CharacterSession.fromJson(raw);
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Yourself'));
      await helpers.tap(tester, find.text('Level 9 · 1 remaining'));
      expect(session.characterState.currentHp, session.characterState.maxHp);
      expect(session.characterState.activeConditions, {'Prone', 'Deafened'});
      expect(
        session.characterState.conditionTurns.containsKey('Poisoned'),
        isFalse,
      );
      await helpers.tap(tester, find.text('Stand with Reaction'));
      expect(session.characterState.activeConditions, {'Deafened'});
      expect(session.usedCombatActions, {
        CombatActionCost.action,
        CombatActionCost.reaction,
      });
      expect(session.characterState.resourceValues[spellSlotId(9)], 0);
    },
  );
}
