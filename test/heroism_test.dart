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
  for (final self in [true, false]) {
    testWidgets(
      'Heroism renews the caster’s temporary HP only on self: $self',
      (tester) async {
        final spell = beta5ReferenceSpell(
          'Heroism',
          id: 'test-heroism',
          castingAbility: Ability.charisma,
        ).withPrepared(true);
        final base = seedCharacters.first;
        final character = base.copyWith(
          characterClass: 'Bard',
          level: 3,
          abilityScores: {...base.abilityScores, Ability.charisma: 16},
          spells: [spell],
          initiallyPinnedActionKeys: {spell.actionKey},
          resources: fullCasterSlots(3),
        );
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(character).copyWith(
            activeConditions: {'Frightened'},
            conditionTurns: {'Frightened': 12},
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        Future<void> show(CharacterSession initial) => lucky.show(
          tester,
          character,
          initial,
          SequenceDiceRoller([]),
          (value) => session = value,
        );
        await show(session);
        Future<void> openCast() async {
          await helpers.tap(tester, find.text('Heroism').first);
          await helpers.tap(tester, find.text('Cast'));
        }

        await openCast();
        await helpers.tap(tester, find.text('Cancel'));
        expect(session.usedCombatActions, isEmpty);
        expect(session.characterState.resourceValues[spellSlotId(1)], 4);

        await openCast();
        await helpers.tap(
          tester,
          find.text(self ? 'Yourself' : 'Another creature'),
        );
        await helpers.tap(tester, find.text('Level 1 · 4 remaining'));
        expect(session.usedCombatActions, {CombatActionCost.action});
        expect(session.characterState.resourceValues[spellSlotId(1)], 3);
        expect(session.characterState.concentrationTurnsRemaining, 10);
        expect(session.characterState.temporaryHp, 0);
        expect(
          session.characterState.conditionProtectionsFor(
            character,
          )['Frightened'],
          self ? 'Heroism' : null,
        );

        await show(CharacterSession.fromJson(session.toJson()));
        await helpers.tap(tester, find.text('Next Turn'));
        expect(session.characterState.temporaryHp, self ? 3 : 0);
        await helpers.tap(tester, find.text('Next Turn'));
        expect(session.characterState.temporaryHp, self ? 3 : 0);
        expect(session.characterState.currentHp, character.currentHp);

        await helpers.tap(tester, find.byTooltip('Concentration: Heroism'));
        await helpers.tap(tester, find.text('End Concentration'));
        expect(
          session.characterState.conditionProtectionsFor(character),
          isEmpty,
        );
        expect(session.characterState.activeConditions, contains('Frightened'));
        expect(session.characterState.temporaryHp, self ? 3 : 0);
      },
    );
  }
}
