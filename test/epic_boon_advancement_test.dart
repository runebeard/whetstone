import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/epic_boon.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_create_level_three_test.dart' as three;

void main() {
  testWidgets(
    'Advancing to Fighter 19 saves a Boon once with live HP and a new resource',
    (tester) async {
      final fighter = three.third(BuiltInClass.fighter);
      var hero = fighter.copyWith(
        level: 18,
        abilityScores: {...fighter.abilityScores, Ability.constitution: 15},
        maxHp: 160,
        currentHp: 130,
      );
      var session = CharacterSession.fromCharacter(hero);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: hero,
            initialSession: session,
            onCharacterChanged: (value) => hero = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      expect(find.text('Choose Epic Boon'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '19',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(tester, find.text('Choose Epic Boon'));
      expect(find.text('Boon of Spell Recall'), findsNothing);
      await helpers.tap(tester, find.text('Boon of Fate'));
      await helpers.tap(tester, find.text('Constitution · 15 → 16'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      final saved = Character.fromJson(hero.toJson());
      expect(saved.epicBoon, EpicBoon.fate);
      expect(saved.epicBoonAbility, Ability.constitution);
      expect(saved.scoreFor(Ability.constitution), 16);
      expect(saved.currentHp, 130);
      expect(saved.maxHp, 160 + fighter.originHpPerLevel + 19);
      expect(saved.canChooseEpicBoon, false);
      expect(
        saved.resources.where((r) => r.id == boonOfFateResource.id),
        hasLength(1),
      );
      final restored = CharacterSession.fromJson(
        session.toJson(),
      ).characterState;
      expect(restored.currentHp, 130);
      expect(restored.resourceValues[boonOfFateResource.id], 1);
    },
  );
}
