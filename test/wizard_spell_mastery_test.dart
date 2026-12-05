import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;

Spell wizardSpell(String name, String id) =>
    beta5ReferenceSpell(name, id: id, castingAbility: Ability.intelligence);

void main() {
  testWidgets(
    'Wizard mastery saves the spell pair, casts at will once per action, and swaps after rest',
    (tester) async {
      final missile = wizardSpell('Magic Missile', 'magic-missile');
      final disguise = wizardSpell('Disguise Self', 'disguise-self');
      final blur = wizardSpell('Blur', 'blur');
      final shield = wizardSpell('Shield', 'shield');
      var character = Character(
        id: 'wizard-mastery-test',
        name: 'Mastery Wizard',
        characterClass: 'Wizard',
        level: 18,
        currentHp: 80,
        maxHp: 80,
        armourClass: 12,
        initiativeModifier: 2,
        status: 'Exploring',
        spells: [missile, disguise, blur, shield],
        resources: spellSlotsForClass('Wizard', 18),
        initiallyPinnedActionKeys: {missile.actionKey},
      );
      var session = CharacterSession.fromCharacter(character);
      Future<void> open({required bool combat}) async {
        await tester.pumpWidget(const SizedBox());
        session = CharacterSession(
          characterState: session.characterState,
          inventory: [],
          archivedInventory: [],
          isInCombat: combat,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: character,
              initialSession: session,
              onCharacterChanged: (value) => character = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open(combat: false);
      await helpers.tap(tester, find.text('Profile'));
      final mastery = find.text('Spell Mastery · Choose spells');
      await quick.scrollTap(tester, mastery);
      expect(find.text('Shield'), findsNothing);
      await helpers.tap(tester, find.text('Magic Missile'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(character.wizardMasteredSpellIds, isEmpty);
      await quick.scrollTap(tester, mastery);
      await helpers.tap(tester, find.text('Magic Missile'));
      await helpers.tap(tester, find.text('Blur'));
      character = Character.fromJson(character.toJson());
      expect(character.wizardMasteredSpellIds, {missile.id, blur.id});
      expect(
        character.spells
            .where(character.isWizardMasteredSpell)
            .every((s) => s.prepared),
        isTrue,
      );
      expect(
        character.copyWith(level: 17).isWizardMasteredSpell(missile),
        isFalse,
      );

      await open(combat: true);
      await helpers.tap(tester, find.text('Magic Missile').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(1)], 4);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Magic Missile').first);
      await helpers.tap(tester, find.text('Cast at Will'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(1)], 4);
      await helpers.tap(tester, find.text('Next Turn'));
      await helpers.tap(tester, find.text('Magic Missile').first);
      await helpers.tap(tester, find.text('Cast').last);
      await helpers.tap(tester, find.text('Level 2 · 3 remaining'));
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);

      await open(combat: false);
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      await helpers.tap(tester, find.text('Replace Magic Missile'));
      await helpers.tap(tester, find.text('Disguise Self'));
      expect(character.wizardMasteredSpellIds, {disguise.id, blur.id});
      expect(
        character.spells.singleWhere((s) => s.id == missile.id).prepared,
        isFalse,
      );
      expect(
        character.spells.singleWhere((s) => s.id == disguise.id).prepared,
        isTrue,
      );
      expect(session.characterState.resourceValues[spellSlotId(2)], 3);
    },
  );
}
