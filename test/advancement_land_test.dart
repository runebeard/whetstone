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

void main() {
  testWidgets(
    'Land terrain is staged, saved only on confirmation, and used again at Druid 5',
    (tester) async {
      final original = builds.buildSuggestion(BuiltInClass.druid, 2);
      var hero = original;
      var live = CharacterSession.fromCharacter(original);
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

      final terrain = find.byKey(const ValueKey('advancement-druid-land'));
      Future<void> pick() async {
        await open(3);
        expect(terrain, findsNothing);
        await quick.scrollTap(
          tester,
          find.byKey(const ValueKey('advancement-subclass-druid')),
        );
        await helpers.tap(
          tester,
          find.text(BuiltInClass.druid.basicRulesSubclass).last,
        );
        await quick.scrollTap(tester, terrain);
        await helpers.tap(tester, find.text('Arid').last);
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        expect(find.textContaining('Burning Hands'), findsOneWidget);
        await helpers.tap(tester, find.text('Back to choices'));
      }

      await pick();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(live.characterState.druidLand, isNull);
      expect(hero.spells.where((s) => s.isCircleGrant), isEmpty);
      await pick();
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: hero, session: live).encode(),
      );
      hero = restored.character;
      live = restored.session;
      expect(live.characterState.druidLand, DruidLand.arid);
      expect(
        hero.spells.where((s) => s.isCircleGrant && s.name == 'Burning Hands'),
        hasLength(1),
      );
      await open(5);
      expect(terrain, findsNothing);
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      expect(find.textContaining('Fireball'), findsOneWidget);
      expect(find.textContaining('Burning Hands'), findsNothing);
      await helpers.tap(tester, find.text('Back to choices'));
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(
        hero.spells.where((s) => s.name == 'Fireball' && s.isCircleGrant),
        hasLength(1),
      );
      expect(
        hero.spells.where((s) => s.name == 'Burning Hands' && s.isCircleGrant),
        hasLength(1),
      );
      expect(live.characterState.druidLand, DruidLand.arid);
    },
  );
}
