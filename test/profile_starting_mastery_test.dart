import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_ranger_five_test.dart' as ranger;

Future<void> profile(
  WidgetTester tester,
  Character c,
  ValueChanged<Character> save,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: CharacterOverview(
        character: c,
        initialSession: CharacterSession.fromCharacter(c),
        onCharacterChanged: save,
        onSessionChanged: (_) {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  await helpers.tap(tester, find.text('Profile'));
}

void main() {
  final button = find.text('Weapon Mastery · Choose weapon');
  testWidgets(
    'original Hunter masteries can be selected from granted starting gear',
    (tester) async {
      var c = ranger.build(5);
      var saves = 0;
      await profile(tester, c, (v) {
        c = v;
        saves++;
      });
      final beforeChoice = saves;
      await helpers.tap(tester, button);
      await helpers.tap(tester, find.text('Keep current choices'));
      expect(saves, beforeChoice);
      for (final weapon in ['Longbow', 'Scimitar']) {
        await helpers.tap(tester, button);
        await helpers.tap(
          tester,
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text(weapon),
          ),
        );
      }
      expect(saves, beforeChoice + 2);
      expect(button, findsNothing);
      expect(
        c.weapons.singleWhere((w) => w.name == 'Longbow').mastery,
        WeaponMastery.slow,
      );
      expect(
        c.weapons.singleWhere((w) => w.name == 'Scimitar').mastery,
        WeaponMastery.nick,
      );
      final restored = Character.fromJson(c.toJson());
      expect(restored.toJson()['weapons'], c.toJson()['weapons']);
    },
  );
  testWidgets(
    'primary class levels control remaining choices on a multiclass sheet',
    (tester) async {
      final source = ranger.build(5);
      // A third-level Fighter has three selections, even at total level five.
      final c = source.copyWith(
        characterClass: 'Fighter',
        additionalClassLevels: {'Ranger': 2},
        weapons: [
          for (final w in source.weapons)
            if (w.name != 'Longbow')
              w.withMastery(WeaponMastery.forWeapon(w.name))
            else
              w,
        ],
      );
      expect(c.weapons.where((w) => w.mastery != null).length, 3);
      await profile(tester, c, (_) {});
      expect(button, findsNothing);
    },
  );
}
