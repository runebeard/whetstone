import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'package:whetstone/models/character_state.dart';

import 'package:whetstone/models/character.dart';

void main() {
  testWidgets(
    'Draconic Sorcerer 6 may defer or confirm one permanent affinity and keep it on reopen',
    (tester) async {
      var hero = builds.buildSuggestion(BuiltInClass.sorcerer, 5);
      var live = CharacterSession.fromCharacter(hero);
      final selector = find.byKey(
        const ValueKey('advancement-elemental-affinity'),
      );
      Future<void> open(int level) async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: hero,
              initialSession: live,
              onCharacterChanged: (v) => hero = v,
              onSessionChanged: (v) => live = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          level.toString(),
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
      }

      await open(6);
      await quick.scrollTap(tester, selector);
      await helpers.tap(tester, find.text('Cold').last);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(hero.elementalAffinity, isNull);
      await open(6);
      await quick.scrollTap(tester, selector);
      await helpers.tap(tester, find.text('Lightning').last);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: hero, session: live).encode(),
      );
      hero = restored.character;
      live = restored.session;
      expect(hero.elementalAffinity, DraconicAffinity.lightning);
      expect(hero.hasElementalAffinity, isTrue);
      await open(7);
      expect(selector, findsNothing);
      expect(find.text('Elemental Affinity · Lightning'), findsOneWidget);
    },
  );

  testWidgets(
    'Fiend spellcaster unlocks an initial resistance once and does not refresh it on every advance',
    (tester) async {
      var hero = builds.buildSuggestion(BuiltInClass.warlock, 9);
      var live = CharacterSession.fromCharacter(hero);
      Future<void> open(int level) async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: hero,
              initialSession: live,
              onCharacterChanged: (v) => hero = v,
              onSessionChanged: (v) => live = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          level.toString(),
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
      }

      expect(live.characterState.fiendishResilienceAvailable, isFalse);
      await open(10);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(hero.hasFiendishResilience, isTrue);
      expect(live.characterState.fiendishResilienceAvailable, isTrue);
      live = CharacterSession(
        characterState: live.characterState.copyWith(
          fiendishResilienceAvailable: false,
          fiendishResistance: IncomingDamageType.acid,
        ),
        inventory: live.inventory,
        archivedInventory: live.archivedInventory,
      );
      await open(11);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: hero, session: live).encode(),
      );
      expect(restored.character.levelInClass('Warlock'), 11);
      expect(
        restored.session.characterState.fiendishResistance,
        IncomingDamageType.acid,
      );
      expect(
        restored.session.characterState.fiendishResilienceAvailable,
        isFalse,
      );
    },
  );
}
