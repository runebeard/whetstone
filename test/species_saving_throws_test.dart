import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/origin_combat_traits.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Character hero(
  String species, {
  String characterClass = 'Fighter',
  int level = 1,
}) => withOriginGrants(
  origins
      .baseline(
        origins.makeOrigin(
          species: species,
          characterClass: characterClass,
          choices: {'lineage': 'Wood Elf', 'speciesAbility': 'wisdom'},
        ),
      )
      .copyWith(
        level: level,
        resources: BuiltInClass.named(
          characterClass,
        )!.classResources(level, charismaModifier: 0),
      ),
);

void main() {
  for (final species in ['dwarf', 'elf']) {
    testWidgets('$species can use a timed poison ward for an eligible save', (
      tester,
    ) async {
      final c = hero(species);
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(
          activeConditions: {poisonProtectionCondition},
          conditionTurns: {poisonProtectionCondition: 1},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller([2, 18, 10]);
      await lucky.show(tester, c, session, dice, (value) => session = value);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      expect(
        find.text('Avoid/end Charmed'),
        species == 'elf' ? findsOneWidget : findsNothing,
      );
      await helpers.tap(tester, find.text('Avoid/end Poisoned'));
      expect(dice.index, 2);
      expect(
        session.timeline.first.detail,
        contains(poisonProtectionCondition),
      );
      if (species == 'dwarf') {
        expect(session.timeline.first.detail, contains('Dwarven Resilience'));
      }
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      expect(
        find.text('Avoid/end Poisoned'),
        species == 'dwarf' ? findsOneWidget : findsNothing,
      );
      await helpers.tap(tester, find.text('Ordinary save'));
      expect(dice.index, 3);
    });
  }

  testWidgets(
    'cancelling a species trigger preserves the queued roll mode for an ordinary save',
    (tester) async {
      final c = hero('dwarf');
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([3, 18]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(tester, find.text('Disadvantage'));
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(dice.index, 0);
      expect(find.byTooltip('Next d20 roll: Disadvantage'), findsOneWidget);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      await helpers.tap(tester, find.text('Ordinary save'));
      expect(dice.index, 2);
      expect(find.textContaining('Disadvantage: 3, 18'), findsOneWidget);
    },
  );
  testWidgets(
    'Dwarven Resilience and Danger Sense together cancel Disadvantage once',
    (tester) async {
      final c = hero('dwarf', characterClass: 'Barbarian', level: 2);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([8]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
      await helpers.tap(tester, find.text('Disadvantage'));
      await helpers.tap(tester, find.byTooltip('Dexterity saving throw'));
      await helpers.tap(tester, find.text('Avoid/end Poisoned'));
      expect(dice.index, 1);
      expect(s.usedCombatActions, isEmpty);
    },
  );
  for (final species in ['dwarf', 'elf', 'halfling']) {
    final benefit = speciesSaveBenefit(species)!;
    for (final mode in ['Normal', 'Disadvantage', 'Advantage']) {
      testWidgets('$species ${benefit.$2} save combines with selected $mode', (
        tester,
      ) async {
        final c = hero(species);
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller(mode == 'Disadvantage' ? [8] : [2, 18]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        if (mode != 'Normal') {
          await helpers.tap(tester, find.byTooltip('Next d20 roll: Normal'));
          await helpers.tap(tester, find.text(mode));
        }
        await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
        expect(dice.index, 0);
        await helpers.tap(tester, find.text('Avoid/end ${benefit.$2}'));
        expect(dice.index, mode == 'Disadvantage' ? 1 : 2);
        expect(s.usedCombatActions, isEmpty);
        expect(
          s.timeline.any((e) => e.detail?.contains(benefit.$1) ?? false),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets(
      '$species cancelling or selecting an ordinary save does not grant its conditional benefit',
      (tester) async {
        final c = hero(species);
        var s = lucky.sessionFor(c, combat: true);
        final dice = SequenceDiceRoller([9]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
        await helpers.tap(tester, find.text('Cancel'));
        expect(dice.index, 0);
        expect(s.timeline, isEmpty);
        await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
        await helpers.tap(tester, find.text('Ordinary save'));
        expect(dice.index, 1);
        expect(s.usedCombatActions, isEmpty);
      },
    );
  }
  testWidgets(
    'Halfling Luck rerolls each natural one once within Brave Advantage',
    (tester) async {
      final c = hero('halfling');
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([1, 1, 19]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      await helpers.tap(tester, find.text('Avoid/end Frightened'));
      expect(dice.index, 3);
      expect(find.textContaining('Advantage: 1, 19'), findsOneWidget);
    },
  );
  testWidgets(
    'Fey Ancestry Advantage is retained by Indomitable without another trigger prompt',
    (tester) async {
      final c = hero('elf', level: 9);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([2, 3, 4, 18]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      await helpers.tap(tester, find.text('Avoid/end Charmed'));
      await helpers.tap(tester, find.text('Reroll Failed Save'));
      expect(dice.index, 4);
      expect(s.characterState.resourceValues[indomitableResourceId], 0);
      expect(find.text('Avoid/end Charmed'), findsNothing);
    },
  );
  testWidgets(
    'Dwarven Resilience Advantage is retained by a Monk saving-throw reroll',
    (tester) async {
      final c = hero('dwarf', characterClass: 'Monk', level: 14);
      var s = lucky.sessionFor(c, combat: true);
      final dice = SequenceDiceRoller([2, 3, 4, 18]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
      await helpers.tap(tester, find.text('Avoid/end Poisoned'));
      await helpers.tap(
        tester,
        find.text('Spend 1 Focus · Reroll Failed Save'),
      );
      expect(dice.index, 4);
      expect(s.characterState.resourceValues[focusResourceId], 13);
      expect(find.text('Avoid/end Poisoned'), findsNothing);
    },
  );
}
