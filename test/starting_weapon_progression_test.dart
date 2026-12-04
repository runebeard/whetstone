import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_equipment.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'ability_improvement_dialog_test.dart' as asi;
import 'quick_create_level_two_test.dart' as routes;
import 'quick_create_level_three_test.dart' as three;
import 'quick_create_test.dart' as quick;
import 'draconic_spell_grants_test.dart' as helpers;

void main() {
  testWidgets(
    'advancing a Hunter updates generated ranged and finesse attacks and keeps mastery',
    (tester) async {
      final original = three.third(BuiltInClass.ranger);
      final c = original.copyWith(
        weapons: [
          for (final w in original.weapons)
            if (w.name == 'Longbow') w.withMastery(WeaponMastery.slow) else w,
        ],
      );
      Character? saved;
      await routes.open(
        tester,
        CharacterAdvancement(character: c),
        (v) => saved = v,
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
      await quick.scrollTap(
        tester,
        find.text('Choose Ability Score Improvement'),
      );
      await asi.select(tester, 'asi-first', 'Dexterity (17)');
      await asi.select(tester, 'asi-second', 'Dexterity (17)');
      await helpers.tap(tester, find.text('Apply Ability Increase'));
      await quick.scrollTap(tester, find.text('Save Advancement'));
      expect(saved!.scoreFor(Ability.dexterity), 19);
      expect(saved!.proficiencyBonus, 3);
      final bow = saved!.weapons.singleWhere((w) => w.name == 'Longbow');
      expect(bow.attackModifier, 7);
      expect(bow.damageFormula, '1d8 + 4');
      expect(bow.mastery, WeaponMastery.slow);
      expect(
        saved!.weapons.singleWhere((w) => w.name == 'Scimitar').attackModifier,
        7,
      );
    },
  );
  testWidgets(
    'editing a built-in score refreshes matching starting weapons once',
    (tester) async {
      final c = three.third(BuiltInClass.ranger);
      Character? saved;
      await routes.open(
        tester,
        CharacterEditor(character: c),
        (v) => saved = v,
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('creator-continue-0')),
      );
      final dex = find.byKey(const ValueKey('ability-dexterity'));
      tester.widget<Stepper>(find.byType(Stepper)).controller!.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        dex,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(dex, '19');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      for (var step = 1; step < 8; step++) {
        await helpers.tap(
          tester,
          find.byKey(ValueKey('creator-continue-$step')),
        );
      }
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      final bow = saved!.weapons.singleWhere((w) => w.name == 'Longbow');
      expect(bow.attackModifier, 6);
      expect(bow.damageFormula, '1d8 + 4');
      expect(
        refreshStartingWeaponModifiers(saved!, saved!).toJson(),
        saved!.toJson(),
      );
    },
  );
  test(
    'preserves manually edited or removed starting weapons during recalculation',
    () {
      final c = three.third(BuiltInClass.ranger);
      final original = c.weapons.singleWhere((w) => w.name == 'Longbow');
      final customized = Weapon(
        id: original.id,
        name: original.name,
        attackModifier: 9,
        damage: '1d8 + 2 Cold',
        damageFormula: '1d8 + 2',
      );
      final changed = c.copyWith(proficiencyBonus: 4, weapons: [customized]);
      final after = refreshStartingWeaponModifiers(c, changed);
      expect(after.weapons, [same(customized)]);
    },
  );
}
