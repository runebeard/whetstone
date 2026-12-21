import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/petrification_progress.dart';
import 'package:whetstone/models/polymorph_effect.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Flesh to Stone counts nonconsecutive saves and records permanent petrification after concentration',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Flesh to Stone',
        id: 'stone',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 11,
        spells: [spell],
        resources: fullCasterSlots(11),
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
      await helpers.tap(tester, find.text('Level 6 · 1 remaining'));
      await tester.enterText(find.byType(TextField).first, 'Guard');
      await helpers.tap(tester, find.text('Failed save'));
      expect(
        session.characterState.concentrationTarget,
        'Restrained · 1 failed / 0 successful saves',
      );
      expect(session.characterState.concentrationAffectedTargets, {'Guard'});
      expect(session.characterState.concentrationTurnsRemaining, 10);
      final concentration = find.byTooltip('Concentration: Flesh to Stone');
      for (final save in ['Successful save', 'Failed save', 'Failed save']) {
        await helpers.tap(tester, find.text('Next Turn'));
        await helpers.tap(tester, concentration);
        await helpers.tap(
          tester,
          find.text('Record end-of-turn Constitution save'),
        );
        await helpers.tap(tester, find.text(save));
      }
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      final progress = PetrificationProgress.fromLabel(
        saved.characterState.concentrationTarget,
      )!;
      expect(progress.petrified, isTrue);
      expect(progress.failures, 3);
      expect(progress.successes, 1);
      for (var i = 0; i < 7; i++) {
        await helpers.tap(tester, find.text('Next Turn'));
      }
      expect(session.characterState.concentrationSpellId, isNull);
      expect(
        session.timeline.any(
          (event) =>
              event.title == 'Flesh to Stone · Petrification lasting' &&
              event.detail!.contains('Guard'),
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Polymorph saves Beast temporary HP separately and ends when depleted',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Polymorph',
        id: 'poly',
        castingAbility: Ability.wisdom,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Druid',
        level: 7,
        spells: [spell],
        resources: fullCasterSlots(7),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final hp = session.characterState.currentHp;
      await lucky.show(
        tester,
        character,
        session,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 4 · 1 remaining'));
      await tester.enterText(find.byType(TextField).first, 'Scout');
      await helpers.tap(tester, find.text('Failed save'));
      await helpers.tap(tester, find.text('Wolf · 11 temporary HP'));
      expect(session.characterState.concentrationTurnsRemaining, 600);
      expect(
        PolymorphEffect.fromLabel(
          session.characterState.concentrationTarget,
        )!.remaining,
        11,
      );
      expect(session.characterState.concentrationAffectedTargets, {'Scout'});
      expect(session.characterState.currentHp, hp);
      final saved = CharacterSession.fromJson(session.toJson());
      await lucky.show(
        tester,
        character,
        saved,
        SequenceDiceRoller([]),
        (s) => session = s,
      );
      await helpers.tap(tester, find.byTooltip('Concentration: Polymorph'));
      await helpers.tap(tester, find.text('Update Beast temporary HP'));
      await tester.enterText(find.byType(TextField).first, '0');
      await helpers.tap(tester, find.text('Save'));
      expect(session.characterState.concentrationSpellId, isNull);
      expect(session.characterState.currentHp, hp);
    },
  );
}
