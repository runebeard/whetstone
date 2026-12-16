import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/quick_create.dart';
import 'package:whetstone/content/wizard_signature_spells.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;

Character quickTwenty(BuiltInClass selected, {bool finalize = true}) {
  final origin = quickOrigin(selected);
  final cantrips = quickDefaultSpells(
    selected,
    origin,
    0,
    quickCantripCount(selected, startingLevel: 20),
  );
  final spells = quickDefaultSpells(
    selected,
    origin,
    1,
    quickSpellCount(selected, startingLevel: 20),
    startingLevel: 20,
  );
  final savant = <String>[];
  for (var index = 0; index < quickWizardSavantCount(selected, 20); index++) {
    savant.add(
      quickWizardSavantOptions(
        origin,
        20,
        selectionIndex: index,
      ).firstWhere((name) => !spells.contains(name) && !savant.contains(name)),
    );
  }
  return buildQuickCharacter(
    id: 'twenty-${selected.name}',
    name: '${selected.label} 20',
    selected: selected,
    origin: origin,
    scores: quickScores(selected),
    skills: quickClassSkills(selected, origin),
    cantrips: cantrips,
    spells: spells,
    savantSpells: savant,
    discoveredSpells: selected == BuiltInClass.bard
        ? quickDiscoveryOptions(origin, 20, [
            ...cantrips,
            ...spells,
          ]).take(2).toList()
        : const [],
    startingLevel: 20,
    subclass: selected.basicRulesSubclass,
    abilityIncreases: [
      for (final ability in Ability.values.take(
        selected.abilityImprovementLevels.length,
      )) ...[ability, ability],
    ],
    finalize: finalize,
  );
}

void main() {
  test('all twelve classes can start at level twenty', () {
    for (final chosen in BuiltInClass.values) {
      final c = Character.fromJson(quickTwenty(chosen).toJson());
      expect(c.level, 20);
      expect(c.proficiencyBonus, 6);
      expect(c.currentHp, c.maxHp);
      expect(c.canChooseEpicBoon, isTrue);
      final book = c.spells.where(
        (s) => s.level > 0 && s.id.startsWith('whetstone:quick:'),
      );
      if (chosen == BuiltInClass.wizard) {
        expect(book.length, 53);
        expect(book.where((s) => s.prepared).length, 25);
      } else {
        expect(book.length, quickSpellCount(chosen, startingLevel: 20));
      }
    }
  });

  test(
    'starting Monk and Barbarian capstones update scores and derived values once',
    () {
      for (final (chosen, first, second, capstone) in [
        (
          BuiltInClass.barbarian,
          Ability.strength,
          Ability.constitution,
          'Primal Champion',
        ),
        (BuiltInClass.monk, Ability.dexterity, Ability.wisdom, 'Body and Mind'),
      ]) {
        final before = applyNewCharacterOrigin(
          quickTwenty(chosen, finalize: false),
        );
        final after = quickTwenty(chosen);
        expect(after.scoreFor(first), before.scoreFor(first) + 4);
        expect(after.scoreFor(second), before.scoreFor(second) + 4);
        expect(
          after.features.where((feature) => feature.name == capstone).length,
          1,
        );
        expect(
          after.maxHp - before.maxHp,
          chosen == BuiltInClass.barbarian ? 40 : 0,
        );
        expect(
          after.initiativeModifier - before.initiativeModifier,
          chosen == BuiltInClass.monk ? 2 : 0,
        );
        if (chosen == BuiltInClass.monk) {
          expect(after.armourClass - before.armourClass, 4);
        }
      }
    },
  );

  testWidgets(
    'Words of Creation permits two nearby targets for one Ninth-level slot',
    (tester) async {
      var bard = quickTwenty(BuiltInClass.bard);
      final words = bard.spells.where((s) => s.isBardCreationWord);
      expect(words.map((s) => s.name), ['Power Word Heal', 'Power Word Kill']);
      expect(words.every(bard.isAlwaysPreparedSpell), isTrue);
      final heal = words.first;
      bard = bard.copyWith(initiallyPinnedActionKeys: {heal.actionKey});
      final initial = CharacterSession.fromCharacter(bard);
      var session = CharacterSession(
        characterState: initial.characterState,
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: bard,
            initialSession: session,
            onCharacterChanged: (value) => bard = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> prepare() async {
        await helpers.tap(tester, find.text('Power Word Heal').first);
        await helpers.tap(tester, find.text('Cast').last);
      }

      await prepare();
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[spellSlotId(9)], 1);
      await prepare();
      await helpers.tap(tester, find.text('Two eligible targets'));
      await helpers.tap(tester, find.text('Level 9 · 1 remaining'));
      expect(session.characterState.resourceValues[spellSlotId(9)], 0);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(
        session.timeline.any(
          (e) => e.detail?.contains('Two eligible targets confirmed') ?? false,
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'two Signature Spells stay prepared and use separate Short Rest charges',
    (tester) async {
      final fireball = beta5ReferenceSpell(
        'Fireball',
        id: 'fireball',
        castingAbility: Ability.intelligence,
      );
      final fear = beta5ReferenceSpell(
        'Fear',
        id: 'fear',
        castingAbility: Ability.intelligence,
      );
      final shield = beta5ReferenceSpell(
        'Shield',
        id: 'shield',
        castingAbility: Ability.intelligence,
      );
      var wizard = quickTwenty(
        BuiltInClass.wizard,
      ).copyWith(spells: [fireball, fear, shield]);
      var session = CharacterSession.fromCharacter(wizard);
      Future<void> open({required bool combat}) async {
        await tester.pumpWidget(const SizedBox());
        session = CharacterSession(
          characterState: session.characterState.copyWith(
            pinnedActionKeys: wizard.initiallyPinnedActionKeys,
          ),
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: wizard,
              initialSession: session,
              onCharacterChanged: (value) => wizard = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open(combat: false);
      await helpers.tap(tester, find.text('Profile'));
      await quick.scrollTap(
        tester,
        find.text('Signature Spells · Choose spells'),
      );
      expect(find.text('Shield'), findsNothing);
      await helpers.tap(tester, find.text('Fireball'));
      await helpers.tap(tester, find.text('Fear'));
      wizard = Character.fromJson(
        wizard
            .copyWith(
              initiallyPinnedActionKeys: {fireball.actionKey, fear.actionKey},
            )
            .toJson(),
      );
      expect(wizard.wizardSignatureSpellIds, {fireball.id, fear.id});
      expect(
        wizard.spells
            .where(wizard.isWizardSignatureSpell)
            .every((s) => s.prepared),
        isTrue,
      );

      await open(combat: true);
      await helpers.tap(tester, find.text('Fireball').first);
      await helpers.tap(tester, find.text('Signature Spell · Free Cast'));
      await helpers.tap(tester, find.text('Successful save'));
      expect(
        session.characterState.resourceValues[signatureSpellResourceId(
          fireball,
        )],
        0,
      );
      expect(
        session.characterState.resourceValues[signatureSpellResourceId(fear)] ??
            1,
        1,
      );
      expect(session.characterState.resourceValues[spellSlotId(3)], 3);
      final restored = RestPlan.forCharacter(
        type: RestType.shortRest,
        character: wizard,
        currentState: session.characterState,
      );
      expect(
        restored.updatedState.resourceValues[signatureSpellResourceId(
          fireball,
        )],
        1,
      );
    },
  );
}
