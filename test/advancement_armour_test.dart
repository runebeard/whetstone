import 'package:whetstone/models/character.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;

import 'package:whetstone/screens/character_advancement.dart';
import 'quick_create_level_two_test.dart' as routes;
import 'package:whetstone/content/origin_equipment.dart';

void main() {
  for (final type in [
    BuiltInClass.monk,
    BuiltInClass.barbarian,
    BuiltInClass.sorcerer,
  ]) {
    testWidgets(
      '${type.label} progression applies the reviewed AC to both session and sheet after reopening',
      (tester) async {
        final draconic = type == BuiltInClass.sorcerer;
        var hero = builds.buildSuggestion(type, draconic ? 2 : 3);
        final original = hero;
        var live = CharacterSession.fromCharacter(hero);
        await tester.pumpWidget(
          MaterialApp(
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
          draconic ? '3' : '20',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
        final control = find.byKey(const ValueKey('advancement-apply-armour'));
        if (draconic) {
          expect(control, findsNothing);
          await quick.scrollTap(
            tester,
            find.byKey(const ValueKey('advancement-subclass-sorcerer')),
          );
          await helpers.tap(tester, find.text(type.basicRulesSubclass).last);
        }
        expect(tester.widget<CheckboxListTile>(control).value, isFalse);
        await quick.scrollTap(tester, control);
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        expect(find.textContaining('Starting equipment AC'), findsOneWidget);
        await helpers.tap(tester, find.text('Back to choices'));
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        final restored = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: hero, session: live).encode(),
        );
        final expected = startingArmourClass(restored.character);
        expect(expected, greaterThan(original.armourClass));
        expect(restored.character.armourClass, expected);
        expect(restored.session.characterState.armourClass, expected);
      },
    );
  }
  testWidgets(
    'a custom armour class is preserved when the new calculation is declined',
    (tester) async {
      final hero = builds
          .buildSuggestion(BuiltInClass.monk, 3)
          .copyWith(armourClass: 22);
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: hero),
        (c) => saved = c,
      );
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '20',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('advancement-apply-armour')),
            )
            .value,
        isFalse,
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(saved!.armourClass, 22);
    },
  );
}
