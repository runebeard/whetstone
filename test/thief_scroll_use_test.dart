import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/inventory_scroll_spells.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  final base = seedCharacters.first;
  final thief = base.copyWith(
    characterClass: 'Rogue',
    level: 13,
    subclasses: {'Rogue': 'Thief'},
    proficiencyBonus: 5,
    abilityScores: {...base.abilityScores, Ability.intelligence: 18},
    skillProficiencies: {'arcana': SkillProficiency.expertise},
    spells: [],
    resources: [],
  );

  test(
    'Thief scroll eligibility unlocks at Rogue 13; Warlock Arcanum extends the casting tier',
    () {
      expect(
        referenceSpellOnScroll(thief.copyWith(level: 12), 'Foresight'),
        isNull,
      );
      final foresight = referenceSpellOnScroll(thief, 'Foresight')!;
      expect(foresight.castingAbility, Ability.intelligence);
      expect(scrollCastingClasses(thief, foresight).single, (
        type: BuiltInClass.rogue,
        requiresCheck: true,
      ));
      final first = referenceSpellOnScroll(thief, 'Comprehend Languages')!;
      expect(scrollCastingClasses(thief, first).single.requiresCheck, isFalse);
      expect(scrollReferenceNamesForTier(thief, 9), contains('Foresight'));
      final warlock = base.copyWith(
        characterClass: 'Warlock',
        level: 16,
        spells: [],
      );
      expect(
        scrollCastingClasses(warlock, foresight).single.requiresCheck,
        isTrue,
      );
      expect(
        scrollCastingClasses(
          warlock.copyWith(level: 17),
          foresight,
        ).single.requiresCheck,
        isFalse,
      );
    },
  );

  testWidgets(
    'Use Magic Device casts higher scrolls with Intelligence Arcana and Reliable Talent',
    (tester) async {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(thief),
        inventory: const [
          InventoryItem(
            name: 'Spell Scroll: Foresight',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([1]);
      await lucky.show(tester, thief, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spell Scroll: Foresight'));
      expect(
        find.textContaining('DC 19 Intelligence (Arcana)'),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Roll Ability Check'));
      await helpers.tap(tester, find.text('Yourself'));
      expect(session.inventory.single.quantity, 0);
      expect(
        session.characterState.hasTimedCondition(foresightCondition),
        isTrue,
      );
      expect(dice.index, 1);
      expect(
        session.timeline.any(
          (event) => event.title == 'Foresight Scroll Check: 24',
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Thief casts a level-one scroll without a check or a spell slot',
    (tester) async {
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(thief),
        inventory: const [
          InventoryItem(
            name: 'Spell Scroll: Comprehend Languages',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, thief, session, dice, (s) => session = s);
      await helpers.tap(
        tester,
        find.text('Spell Scroll: Comprehend Languages'),
      );
      expect(find.text('Roll Ability Check'), findsNothing);
      await helpers.tap(tester, find.text('Cast from Scroll'));
      expect(session.inventory.single.quantity, 0);
      expect(
        session.characterState.hasTimedCondition(comprehendLanguagesCondition),
        isTrue,
      );
      expect(dice.index, 0);
    },
  );

  testWidgets(
    'Warlock can cast a high-level scroll without spending Mystic Arcanum',
    (tester) async {
      final warlock = base.copyWith(
        characterClass: 'Warlock',
        level: 17,
        spells: [],
        resources: [
          ...spellSlotsForClass('Warlock', 17),
          CharacterResource(
            id: mysticArcanumResourceId(9),
            name: 'Level 9 Mystic Arcanum',
            maximum: 1,
            initialValue: 1,
            rechargePeriod: RechargePeriod.longRest,
          ),
        ],
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(warlock),
        inventory: const [
          InventoryItem(
            name: 'Spell Scroll: Foresight',
            quantity: 1,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      final previous = {...session.characterState.resourceValues};
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, warlock, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text('Spell Scroll: Foresight'));
      expect(find.text('Roll Ability Check'), findsNothing);
      await helpers.tap(tester, find.text('Cast from Scroll'));
      await helpers.tap(tester, find.text('Yourself'));
      expect(session.inventory.single.quantity, 0);
      expect(session.characterState.resourceValues, previous);
      expect(
        session.characterState.hasTimedCondition(foresightCondition),
        isTrue,
      );
      expect(dice.index, 0);
    },
  );
}
