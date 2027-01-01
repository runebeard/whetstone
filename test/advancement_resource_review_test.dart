import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'package:whetstone/models/character_resource.dart';

void main() {
  for (final (type, level, id, left) in [
    (BuiltInClass.warlock, 5, darkOnesOwnLuckResourceId, 0),
    (BuiltInClass.monk, 3, focusResourceId, 1),
    (BuiltInClass.bard, 4, bardicInspirationResourceId, 0),
  ]) {
    testWidgets('$type preserves spent uses through review, save and reload', (
      tester,
    ) async {
      var hero = builds.buildSuggestion(type, level);
      final state = CharacterSession.fromCharacter(hero);
      var live = CharacterSession(
        characterState: state.characterState.copyWith(
          currentHp: 2,
          temporaryHp: 4,
          resourceValues: {...state.characterState.resourceValues, id: left},
        ),
        inventory: state.inventory,
        archivedInventory: const [],
      );
      final target = level == 5 ? 6 : 5;
      final projected = builds
          .buildSuggestion(type, target)
          .resources
          .singleWhere((r) => r.id == id);
      final maximum = projected.maximum;
      final expected = type == BuiltInClass.warlock
          ? projected.initialValue
          : type == BuiltInClass.monk
          ? 3
          : 0;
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
        target.toString(),
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await quick.scrollTap(
        tester,
        find.text('Apply level-up HP and proficiency'),
      );
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      final review = tester.widget<Text>(
        find.byKey(ValueKey('advancement-class-pool-$id')),
      );
      expect(
        review.data,
        endsWith('$expected/$maximum · ${projected.rechargePeriod.label}'),
      );
      await helpers.tap(tester, find.text('Back to choices'));
      expect(
        review.data,
        contains(switch (type) {
          BuiltInClass.monk => '1/3 · Short rest → ',
          BuiltInClass.bard => 'Long rest → ',
          _ => 'New · ',
        }),
      );
      expect(hero.level, level);
      expect(live.characterState.resourceValues[id], left);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final saved = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: hero, session: live).encode(),
      );
      expect(saved.character.level, target);
      final pool = saved.character.resources.singleWhere((r) => r.id == id);
      expect(pool.maximum, maximum);
      expect(pool.rechargePeriod, projected.rechargePeriod);
      expect(saved.session.characterState.resourceValues[id], expected);
      expect(saved.session.characterState.temporaryHp, 4);
    });
  }
  test(
    'Correcting a pool clamps spent uses and handles missing session counts',
    () {
      CharacterResource pool(int max, int initial) => CharacterResource(
        id: focusResourceId,
        name: 'Focus',
        maximum: max,
        initialValue: initial,
        rechargePeriod: RechargePeriod.shortRest,
      );
      final old = pool(5, 3);
      expect(pool(2, 2).afterAdvancement(old, 1), 0);
      expect(pool(6, 6).afterAdvancement(old, null), 4);
      expect(old.afterAdvancement(null, null), 3);
    },
  );
}
