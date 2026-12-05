import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';

void main() {
  test(
    'Fiend spells prepare automatically according to Warlock class level',
    () {
      final base = seedCharacters.first.copyWith(
        characterClass: 'Fighter',
        subclasses: {'Warlock': 'Fiend Patron'},
      );
      for (final (warlockLevel, count) in [
        (2, 0),
        (3, 4),
        (5, 6),
        (7, 8),
        (9, 10),
      ]) {
        final c = withBuiltInSpellGrants(
          base.copyWith(
            level: 8 + warlockLevel,
            additionalClassLevels: {'Warlock': warlockLevel},
          ),
        );
        final spells = c.spells.where((s) => s.isFiendGrant);
        expect(spells.length, count);
        expect(
          spells.every(
            (s) => s.prepared && s.castingAbility == Ability.charisma,
          ),
          isTrue,
        );
        expect(spells.every(c.isAlwaysPreparedSpell), isTrue);
        expect(
          withBuiltInSpellGrants(
            Character.fromJson(c.toJson()),
          ).spells.map((s) => s.id),
          c.spells.map((s) => s.id),
        );
        if (spells.isNotEmpty) {
          final pinned = c.copyWith(
            initiallyPinnedActionKeys: {spells.first.actionKey},
          );
          final changed = withBuiltInSpellGrants(
            pinned.copyWith(subclasses: {}),
          );
          expect(
            changed.spells.where((s) => !s.isPatronContact).map((s) => s.id),
            base.spells.map((s) => s.id),
          );
          expect(
            changed.spells.where((s) => s.isPatronContact).length,
            warlockLevel >= 9 ? 1 : 0,
          );
          expect(changed.initiallyPinnedActionKeys, isEmpty);
        }
      }
    },
  );
}
