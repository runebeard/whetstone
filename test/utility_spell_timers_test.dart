import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final character = seedCharacters.first.copyWith(
    characterClass: 'Bard',
    level: 11,
    resources: fullCasterSlots(11),
  );
  const conditions = {
    trueSeeingCondition: 600,
    tonguesCondition: 600,
    comprehendLanguagesCondition: 600,
    speakWithAnimalsCondition: 100,
    speakWithPlantsCondition: 100,
    telepathicBondCondition: 600,
    nondetectionCondition: 4800,
    passwallCondition: 600,
    ropeTrickCondition: 600,
  };

  test(
    'Utility spell guidance follows saved timers, expires and preserves unrelated effects',
    () {
      final state = CharacterState.fromCharacter(character).copyWith(
        activeConditions: {...conditions.keys, 'Poisoned'},
        conditionTurns: conditions,
      );
      final restored = CharacterState.fromJson(state.toJson());
      expect(restored.timedSpellGuidance.length, 9);
      final next = restored.advanceConditionTurn();
      expect(next.conditionTurns[speakWithAnimalsCondition], 99);
      expect(next.conditionTurns[trueSeeingCondition], 599);
      final rest = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: character,
        currentState: next,
      ).updatedState;
      expect(rest.timedSpellGuidance, hasLength(1));
      expect(rest.conditionTurns[nondetectionCondition], 4199);
      expect(rest.activeConditions, contains('Poisoned'));
    },
  );

  for (final (name, level, duration, ritual, target) in [
    ('True Seeing', 6, 600, false, true),
    ('Tongues', 3, 600, false, true),
    ('Comprehend Languages', 1, 600, true, false),
    ('Speak with Animals', 1, 100, true, false),
    ('Speak with Plants', 3, 100, false, false),
    ('Telepathic Bond', 5, 600, true, true),
    ('Nondetection', 3, 4800, false, true),
    ('Passwall', 5, 600, false, false),
    ('Rope Trick', 2, 600, false, false),
  ]) {
    testWidgets('$name tracks its duration and correct casting cost', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'utility',
        castingAbility: Ability.charisma,
      ).withPrepared(true);
      final caster = character.copyWith(spells: [spell]);
      var session = CharacterSession.fromCharacter(caster);
      final initialResource =
          session.characterState.resourceValues[spellSlotId(level)]!;
      await lucky.show(
        tester,
        caster,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text('Spellbook'));
      await helpers.tap(tester, find.text(name).first);
      await helpers.tap(tester, find.text(ritual ? 'Cast as Ritual' : 'Cast'));
      if (target) {
        await helpers.tap(
          tester,
          find.text(
            name == 'Telepathic Bond' ? 'Include yourself' : 'Yourself',
          ),
        );
      }
      if (!ritual) {
        await helpers.tap(
          tester,
          find.text('Level $level · $initialResource remaining'),
        );
      }
      expect(session.characterState.conditionTurns[name], duration);
      expect(
        session.characterState.resourceValues[spellSlotId(level)],
        initialResource - (ritual ? 0 : 1),
      );
      expect(session.characterState.concentrationSpellId, isNull);
      expect(
        CharacterSession.fromJson(
          session.toJson(),
        ).characterState.timedSpellGuidance,
        hasLength(1),
      );
    });
  }
}
