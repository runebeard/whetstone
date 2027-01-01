import 'package:whetstone/models/spell_slots.dart';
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
  for (final (type, tier) in [
    (BuiltInClass.monk, 17),
    (BuiltInClass.wizard, 14),
    (BuiltInClass.wizard, 10),
  ]) {
    testWidgets(
      'Correcting ${type.label} $tier clears only ineligible pending features after save',
      (tester) async {
        final template = builds.buildSuggestion(type, tier);
        var hero = template.copyWith(
          level: tier + 1,
          additionalClassLevels: const {'Fighter': 1},
          resources: [
            ...template.resources,
            ...BuiltInClass.fighter.classResources(1, charismaModifier: 0),
          ],
        );
        final wizard = type == BuiltInClass.wizard;
        var live = CharacterSession(
          characterState: CharacterSession.fromCharacter(hero).characterState,
          inventory: [],
          archivedInventory: [],
          quiveringPalmTarget: wizard ? null : 'Ogre',
          overchannelArmed: wizard && tier >= 14,
          overchannelBacklashes: wizard && tier >= 14 ? 1 : 0,
          empoweredEvocationUsedSpellIds: wizard ? {'ice'} : const {},
        );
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
        final field = find.byKey(const ValueKey('advancement-class-fighter'));
        await quick.scrollTap(tester, field);
        await tester.enterText(field, '2');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        await helpers.tap(tester, find.text('Back to choices'));
        if (wizard) {
          expect(live.empoweredEvocationUsedSpellIds, contains('ice'));
          expect(live.overchannelArmed, tier == 14);
        } else {
          expect(live.quiveringPalmTarget, 'Ogre');
        }
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        final saved = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: hero, session: live).encode(),
        );
        expect(saved.character.levelInClass(type.label), tier - 1);
        expect(saved.session.quiveringPalmTarget, isNull);
        expect(saved.session.overchannelArmed, isFalse);
        expect(saved.session.overchannelBacklashes, 0);
        expect(
          saved.session.empoweredEvocationUsedSpellIds,
          wizard && tier == 14 ? contains('ice') : isEmpty,
        );
      },
    );
  }

  testWidgets(
    'Wizard 3 / Fighter 1 correction warns before dropping level two slots',
    (tester) async {
      final mage = builds.buildSuggestion(BuiltInClass.wizard, 3);
      var hero = mage.copyWith(
        level: 4,
        additionalClassLevels: const {'Fighter': 1},
        resources: [
          ...mage.resources,
          ...BuiltInClass.fighter.classResources(1, charismaModifier: 0),
        ],
      );
      final state = CharacterSession.fromCharacter(hero);
      final lost = spellSlotId(2);
      var live = CharacterSession(
        characterState: state.characterState.copyWith(
          resourceValues: {
            ...state.characterState.resourceValues,
            lost: 1,
            spellSlotId(1): 2,
          },
        ),
        inventory: state.inventory,
        archivedInventory: const [],
      );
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
      final field = find.byKey(const ValueKey('advancement-class-fighter'));
      await quick.scrollTap(tester, field);
      await tester.enterText(field, '2');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      final warning = tester.widget<Text>(
        find.byKey(ValueKey('advancement-removed-slot-$lost')),
      );
      expect(warning.data, contains('1/2 · Removed'));
      await helpers.tap(tester, find.text('Back to choices'));
      expect(live.characterState.resourceValues[lost], 1);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final saved = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: hero, session: live).encode(),
      );
      expect(saved.character.levelInClass('Wizard'), 2);
      expect(saved.character.resources.any((pool) => pool.id == lost), isFalse);
      expect(
        saved.session.characterState.resourceValues.containsKey(lost),
        isFalse,
      );
      expect(saved.session.characterState.resourceValues[spellSlotId(1)], 1);
    },
  );

  testWidgets('Fiend Warlock 4 to 5 carries a spent Pact slot across tiers', (
    tester,
  ) async {
    var hero = builds.buildSuggestion(BuiltInClass.warlock, 4);
    final id = spellSlotId(2);
    const left = 1;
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
    final target = 5;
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
    expect(
      find.byKey(const ValueKey('advancement-pact-transition')),
      findsOneWidget,
    );
    expect(find.text('Level 3 Pact Magic Slots · 1/2'), findsOneWidget);
    expect(find.byKey(ValueKey('advancement-removed-slot-$id')), findsNothing);
    await helpers.tap(tester, find.text('Back to choices'));
    expect(hero.level, 4);
    expect(live.characterState.resourceValues[id], left);
    await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
    final saved = PortableCharacterDocument.decode(
      PortableCharacterDocument(character: hero, session: live).encode(),
    );
    expect(saved.character.level, 5);
    expect(saved.session.characterState.resourceValues[spellSlotId(3)], 1);
  });

  testWidgets(
    'Correcting Monk 6 to 5 removes Wholeness only after saving and grants Fighter Action Surge',
    (tester) async {
      final monk = builds.buildSuggestion(BuiltInClass.monk, 6);
      var hero = monk.copyWith(
        level: 7,
        additionalClassLevels: const {'Fighter': 1},
        resources: [
          ...monk.resources,
          ...BuiltInClass.fighter.classResources(1, charismaModifier: 0),
        ],
      );
      final state = CharacterSession.fromCharacter(hero);
      const lost = wholenessOfBodyResourceId;
      final original = hero.resources.singleWhere((r) => r.id == lost);
      var live = CharacterSession(
        characterState: state.characterState.copyWith(
          resourceValues: {
            ...state.characterState.resourceValues,
            lost: 0,
            focusResourceId: 4,
          },
        ),
        inventory: state.inventory,
        archivedInventory: const [],
      );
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
      final field = find.byKey(const ValueKey('advancement-class-fighter'));
      await quick.scrollTap(tester, field);
      await tester.enterText(field, '2');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.byTooltip('Preview level-up'));
      final removed = tester.widget<Text>(
        find.byKey(const ValueKey('advancement-removed-pool-$lost')),
      );
      expect(removed.data, contains('0/${original.maximum} · Removed'));
      expect(
        find.byKey(
          const ValueKey('advancement-class-pool-$actionSurgeResourceId'),
        ),
        findsOneWidget,
      );
      await helpers.tap(tester, find.text('Back to choices'));
      expect(live.characterState.resourceValues[lost], 0);
      expect(hero.levelInClass('Monk'), 6);
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      final saved = PortableCharacterDocument.decode(
        PortableCharacterDocument(character: hero, session: live).encode(),
      );
      expect(saved.character.levelInClass('Monk'), 5);
      expect(saved.character.subclasses, monk.subclasses);
      expect(saved.character.resources.any((r) => r.id == lost), isFalse);
      expect(
        saved.session.characterState.resourceValues.containsKey(lost),
        isFalse,
      );
      expect(
        saved.session.characterState.resourceValues[actionSurgeResourceId],
        1,
      );
      expect(saved.session.characterState.resourceValues[focusResourceId], 3);
    },
  );
  for (final (type, level, id, left) in [
    (BuiltInClass.fighter, 3, secondWindResourceId, 0),
    (BuiltInClass.wizard, 13, overchannelResourceId, 0),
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
      final target = level >= 5 ? level + 1 : 5;
      final projected = builds
          .buildSuggestion(type, target)
          .resources
          .singleWhere((r) => r.id == id);
      final maximum = projected.maximum;
      final expected = type == BuiltInClass.fighter
          ? 1
          : type == BuiltInClass.warlock || type == BuiltInClass.wizard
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
        endsWith('$expected/$maximum · ${projected.classRecoveryLabel}'),
      );
      await helpers.tap(tester, find.text('Back to choices'));
      expect(
        review.data,
        contains(switch (type) {
          BuiltInClass.fighter =>
            '0/2 · 1 per Short rest · All on Long rest → 1/3',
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
