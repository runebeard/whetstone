import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as three;

import 'quick_create_test.dart' as quick;

void main() {
  testWidgets(
    'Warlock additions and swap retain Pact Magic and pins on reload',
    (tester) async {
      final base = three.third(BuiltInClass.warlock);
      final previous = base.spells.firstWhere(
        (spell) =>
            spell.id.contains(':quick:warlock:spell:') && !spell.isCantrip,
      );
      final current = base.copyWith(
        initiallyPinnedActionKeys: {previous.actionKey},
      );
      var advanced = current;
      final retained = current.spells.firstWhere(
        (s) => s.id != previous.id && !s.isCantrip,
      );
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

      await quick.scrollTap(tester, find.text('Choose Warlock spell'));
      final addition = await pick();
      await quick.scrollTap(tester, find.text('Replace one Warlock spell'));
      expect(await pick(), previous.name);
      final replacement = await pick();
      await quick.scrollTap(tester, find.text('Choose Warlock cantrip'));
      final cantrip = await pick();
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(advanced.toJson());
      expect(saved.level, 4);
      expect(saved.currentHp, 7);
      expect(saved.spells.any((s) => s.id == previous.id), isFalse);
      expect(
        saved.initiallyPinnedActionKeys,
        isNot(contains(previous.actionKey)),
      );
      for (final name in [cantrip, addition, replacement]) {
        final spell = saved.spells.singleWhere((s) => s.name == name);
        expect(spell.id, contains(':quick:warlock:spell:'));
        expect(spell.castingAbility, Ability.charisma);
        if (name == replacement) {
          expect(saved.initiallyPinnedActionKeys, contains(spell.actionKey));
        }
      }
      final restored = CharacterSession.fromJson(session.toJson());
      final state = restored.characterState;
      expect(state.currentHp, 7);
      expect(state.temporaryHp, 3);
      expect(state.concentrationSpellId, retained.id);

      expect(state.resourceValues[spellSlotId(2)], 1);

      expect(restored.inventory.single.name, 'Field notes');
      expect(restored.inventory.single.quantity, 2);
      expect(
        state.pinnedActionKeys,
        contains(
          saved.spells.singleWhere((s) => s.name == replacement).actionKey,
        ),
      );
    },
  );
}
