import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'package:whetstone/content/quick_create.dart';

import 'quick_create_test.dart' as quick;

import 'quick_create_level_three_test.dart' as three;
import 'quick_create_level_two_test.dart' as routes;

const wizard = BuiltInClass.wizard;
Character startingWizard() {
  final origin = quickOrigin(wizard);
  const level = 3;
  final book = quickDefaultSpells(
    wizard,
    origin,
    1,
    4 + 2 * level,
    startingLevel: level,
  );
  final savant = <String>[];
  final tier = (level + 1) ~/ 2;
  for (var index = 0; index < tier; index++) {
    savant.add(
      quickWizardSavantOptions(
        origin,
        level,
        selectionIndex: index,
      ).firstWhere((name) => !book.contains(name) && !savant.contains(name)),
    );
  }
  final cantripCount = quickCantripCount(wizard, startingLevel: level);
  final character = buildQuickCharacter(
    selected: wizard,
    origin: origin,
    scores: quickScores(wizard),
    skills: quickClassSkills(wizard, origin),
    cantrips: quickDefaultSpells(wizard, origin, 0, cantripCount),
    spells: book,
    savantSpells: savant,
    startingLevel: level,
    subclass: wizard.basicRulesSubclass,
    name: 'Evoker $level',
    id: 'wizard',
  );
  return character;
}

void main() {
  testWidgets('A legacy spell needs explicit ownership and survives reload', (
    tester,
  ) async {
    final wizardBase = startingWizard();
    const imported = Spell(
      id: 'legacy:book:old',
      name: 'Warding Letters',
      level: 1,
      prepared: false,
      summary: 'Preserve this note.',
    );
    final current = wizardBase.copyWith(
      spells: [
        ...wizardBase.spells,
        imported,
        const Spell(
          id: 'legacy:wisdom',
          name: 'Other prayer',
          level: 1,
          prepared: false,
          summary: '',
          castingAbility: Ability.wisdom,
        ),
        const Spell(
          id: 'legacy:ninth',
          name: 'Beyond this tier',
          level: 9,
          prepared: false,
          summary: '',
        ),
        const Spell(
          id: 'legacy:sorc',
          name: 'A different list',
          level: 1,
          prepared: false,
          summary: '',
          castingAbility: Ability.intelligence,
        ),
        const Spell(
          id: 'legacy:unclaimed',
          name: 'Other notebook',
          level: 1,
          prepared: false,
          summary: '',
        ),
      ],
      sorcererSpellIds: {'legacy:sorc'},
    );
    final old = current.toJson()..remove('wizardBookIds');
    Character? result;
    await routes.open(
      tester,
      CharacterAdvancement(character: Character.fromJson(old)),
      (v) => result = v,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '4',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await quick.scrollTap(
      tester,
      find.text('Apply level-up HP and proficiency'),
    );
    await quick.scrollTap(
      tester,
      find.text('Review imported spellbook entries'),
    );
    expect(
      find.byKey(const ValueKey('wizard-book-legacy:wisdom')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('wizard-book-legacy:ninth')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('wizard-book-legacy:sorc')), findsNothing);
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('wizard-book-legacy:book:old')),
    );
    await quick.scrollTap(tester, find.text('Wizard preparations · 0/1'));
    await helpers.tap(
      tester,
      find.widgetWithText(CheckboxListTile, 'Warding Letters').last,
    );
    await quick.scrollTap(tester, find.text('Save Advancement'));
    final saved = Character.fromJson(result!.toJson());
    expect(saved.wizardBookIds, {imported.id});
    final prepared = saved.spells.singleWhere((s) => s.id == imported.id);
    expect(prepared.prepared, true);
    expect(prepared.summary, imported.summary);
    expect(
      saved.spells
          .where((s) => s.id.startsWith('legacy:') && s.id != imported.id)
          .any((s) => s.prepared),
      false,
    );
    expect(saved.copyWith(currentHp: 1).wizardBookIds, {imported.id});
  });

  testWidgets('Bard can add a class cantrip without changing existing spells', (
    tester,
  ) async {
    final current = three.third(BuiltInClass.bard);
    Character? saved;
    await routes.open(
      tester,
      CharacterAdvancement(character: current),
      (value) => saved = value,
    );
    await tester.enterText(
      find.byKey(const ValueKey('advancement-level')),
      '4',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await quick.scrollTap(
      tester,
      find.text('Apply level-up HP and proficiency'),
    );
    await quick.scrollTap(tester, find.text('Choose Bard cantrip'));
    await helpers.tap(tester, find.byType(SimpleDialogOption).first);
    await quick.scrollTap(tester, find.text('Save Advancement'));
    final restored = Character.fromJson(saved!.toJson());
    expect(
      restored.spells.map((s) => s.id),
      containsAll(current.spells.map((s) => s.id)),
    );
    final added = restored.spells.singleWhere(
      (s) => !current.spells.any((old) => old.id == s.id),
    );
    expect(added.isCantrip, isTrue);
    expect(added.castingAbility, Ability.charisma);
  });

  testWidgets(
    'Wizard stores ordinary book gains separately from new preparations',
    (tester) async {
      final current = startingWizard();
      final retained = current.spells.firstWhere(
        (s) => s.level > 0 && s.prepared,
      );
      var advanced = current;
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(current).copyWith(
          currentHp: 7,
          temporaryHp: 3,
          concentrationSpellId: retained.id,
          resourceValues: {spellSlotId(2): 1},
        ),
        inventory: const [
          InventoryItem(
            name: 'Field notes',
            quantity: 2,
            weightPerItem: 0,
            category: ItemCategory.consumable,
          ),
        ],
        archivedInventory: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: current,
            initialSession: session,
            onCharacterChanged: (v) => advanced = v,
            onSessionChanged: (v) => session = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '4',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      Future<String> pick() async {
        final option = find.byType(SimpleDialogOption).first;
        final text = tester
            .widget<Text>(
              find.descendant(of: option, matching: find.byType(Text)).first,
            )
            .data!;
        await helpers.tap(tester, option);
        return text.split(' · Level').first;
      }

      await quick.scrollTap(tester, find.text('Choose Wizard spell'));
      final first = await pick();
      await quick.scrollTap(tester, find.text('Choose Wizard spell'));
      final second = await pick();
      await quick.scrollTap(tester, find.text('Choose Wizard cantrip'));
      final cantrip = await pick();
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(advanced.toJson());
      expect(saved.level, 4);
      expect(saved.spells.singleWhere((s) => s.name == first).prepared, isTrue);
      expect(
        saved.spells.singleWhere((s) => s.name == second).prepared,
        isFalse,
      );
      expect(
        saved.spells.singleWhere((s) => s.name == cantrip).castingAbility,
        Ability.intelligence,
      );
      expect(
        saved.spells.map((s) => s.id),
        containsAll(current.spells.map((s) => s.id)),
      );
      final state = CharacterSession.fromJson(session.toJson()).characterState;
      expect(state.currentHp, 7);
      expect(state.concentrationSpellId, retained.id);
      expect(state.resourceValues[spellSlotId(2)], 2);

      // Level four earns no Savant spell. At five it is separate from the two book picks.
      Character? fifth;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await routes.open(
        tester,
        CharacterAdvancement(character: saved),
        (value) => fifth = value,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '5',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await quick.scrollTap(tester, find.text('Choose Wizard spell'));
      final ordinary = await pick();
      await quick.scrollTap(tester, find.text('Choose Wizard spell'));
      final other = await pick();
      await quick.scrollTap(
        tester,
        find.textContaining('Choose Evocation Savant spell'),
      );
      final bonus = await pick();
      expect(
        quickWizardSavantOptions(current.origin!, 5, selectionIndex: 2),
        contains(bonus),
      );
      expect({ordinary, other, bonus}.length, 3);
      await quick.scrollTap(tester, find.text('Wizard preparations · 2/2'));
      await helpers.tap(tester, find.widgetWithText(CheckboxListTile, bonus));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final reopened = Character.fromJson(fifth!.toJson());
      expect(reopened.spells.length, saved.spells.length + 3);
      expect(
        reopened.spells.singleWhere((s) => s.name == second).prepared,
        isFalse,
      );
      for (final name in [ordinary, bonus]) {
        expect(
          reopened.spells.singleWhere((s) => s.name == name).prepared,
          true,
        );
      }
      expect(
        reopened.spells.singleWhere((s) => s.name == other).prepared,
        false,
      );
      expect(
        reopened.spells.singleWhere((s) => s.id == retained.id).prepared,
        true,
      );
    },
  );
}
