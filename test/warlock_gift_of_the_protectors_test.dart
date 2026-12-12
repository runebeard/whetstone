import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'orc_endurance_test.dart' as health;
import 'quick_warlock_progression_test.dart' as warlock;
import 'warlock_pact_tome_test.dart' as tome;

const gift = WarlockInvocation.giftOfTheProtectors;
const pact = WarlockInvocation.pactOfTheTome;

Character gifted({bool conjured = true}) {
  final base = warlock.buildWarlock(9);
  return withBuiltInSpellGrants(
    base.copyWith(
      features: [...base.features, pact.feature, gift.feature],
      spells: [
        ...base.spells,
        if (conjured)
          for (final name in tome.book) pactTomeSpell(name),
      ],
      warlockInvocationThroughLevel: 8,
      initiallyPinnedActionKeys: {gift.feature.actionKey},
      abilityScores: {...base.abilityScores, Ability.charisma: 14},
    ),
  );
}

void main() {
  test('the Gift requires a level nine Warlock with Pact of the Tome', () {
    final base = warlock.buildWarlock(9);
    expect(availableWarlockInvocations(base), isNot(contains(gift)));
    final withPact = base.copyWith(features: [...base.features, pact.feature]);
    expect(availableWarlockInvocations(withPact), contains(gift));
    expect(
      availableWarlockInvocations(withPact.copyWith(level: 8)),
      isNot(contains(gift)),
    );
    expect(
      warlockInvocationAlternatives(withPact, replacing: pact),
      isNot(contains(gift)),
    );
    final c = gifted();
    expect(giftOfTheProtectorsCapacity(c), 2);
    expect(replaceableWarlockInvocations(c), contains(gift));
    expect(replaceableWarlockInvocations(c), isNot(contains(pact)));
    expect(
      () => replaceWarlockInvocation(c, pact, WarlockInvocation.eldritchMind),
      throwsArgumentError,
    );
    final replaced = withBuiltInSpellGrants(
      replaceWarlockInvocation(c, gift, WarlockInvocation.eldritchMind),
    );
    expect(
      replaced.resources.any(
        (resource) => resource.id == giftOfTheProtectorsId,
      ),
      isFalse,
    );
  });

  testWidgets(
    'names share a pool, survive reload, and renew only on Long Rest',
    (tester) async {
      var c = gifted();
      var session = CharacterSession.fromCharacter(c);
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: CharacterOverview(
              character: c,
              initialSession: session,
              onCharacterChanged: (value) => c = value,
              onSessionChanged: (value) => session = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
      }

      Future<void> page() =>
          helpers.tap(tester, find.text('Gift of the Protectors').last);
      await open();
      await page();
      await helpers.tap(tester, find.text('Sign my name'));
      await page();
      await helpers.tap(
        tester,
        find.text('Record another creature’s signature'),
      );
      await tester.enterText(find.byType(TextField), 'Juniper');
      await helpers.tap(tester, find.text('Confirm signature'));
      await page();
      expect(find.textContaining('2 of 2 names signed'), findsOneWidget);
      expect(find.text('Record another creature’s signature'), findsNothing);
      await helpers.tap(tester, find.text('Record protection for Juniper'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.characterState.resourceValues[giftOfTheProtectorsId], 1);
      await page();
      await helpers.tap(tester, find.text('Record protection for Juniper'));
      await helpers.tap(tester, find.text('Confirm protection · 1 HP'));
      expect(session.characterState.resourceValues[giftOfTheProtectorsId], 0);
      expect(session.characterState.currentHp, c.currentHp);

      session = CharacterSession.fromJson(session.toJson());
      await open();
      await page();
      expect(find.textContaining('2 of 2 names signed'), findsOneWidget);
      expect(find.text('Record protection for Juniper'), findsNothing);
      await helpers.tap(tester, find.text('Close'));
      await helpers.tap(tester, find.text('Explore'));
      await helpers.tap(tester, find.text('Short Rest'));
      await helpers.tap(tester, find.text('Take Short Rest'));
      await helpers.tap(tester, find.text('Skip'));
      expect(session.characterState.resourceValues[giftOfTheProtectorsId], 0);
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      await helpers.tap(tester, find.text('Skip'));
      expect(session.characterState.resourceValues[giftOfTheProtectorsId], 1);
      expect(session.characterState.giftOfTheProtectorsNames, {
        giftOfTheProtectorsSelf,
        'Juniper',
      });
    },
  );

  for (final fatal in [false, true]) {
    testWidgets('self signature handles tracked damage, instant death=$fatal', (
      tester,
    ) async {
      final c = gifted();
      final initial = CharacterSession.fromCharacter(c);
      var session = CharacterSession(
        characterState: initial.characterState.copyWith(
          currentHp: 2,
          giftOfTheProtectorsNames: {giftOfTheProtectorsSelf, 'Juniper'},
        ),
        inventory: initial.inventory,
        archivedInventory: [],
        isInCombat: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await health.damage(tester, fatal ? c.maxHp + 2 : 4);
      if (fatal) {
        expect(find.text('Confirm protection · 1 HP'), findsNothing);
        expect(session.characterState.currentHp, 0);
        expect(session.characterState.resourceValues[giftOfTheProtectorsId], 1);
        // The HP dialog leaves instant death to the table after bypassing protection.
      } else {
        await helpers.tap(tester, find.text('Confirm protection · 1 HP'));
        expect(session.characterState.currentHp, 1);
        expect(session.characterState.resourceValues[giftOfTheProtectorsId], 0);
      }
      expect(session.usedCombatActions, isEmpty);
    });
  }
}
