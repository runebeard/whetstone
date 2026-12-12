import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/book_of_shadows_picker.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_warlock_progression_test.dart' as warlock;
import 'support/sequence_dice_roller.dart';

const book = {
  'Fire Bolt',
  'Druidcraft',
  'Thaumaturgy',
  'Alarm',
  'Detect Magic',
};

Character tomeWarlock() {
  final base = warlock.buildWarlock(1);
  return base.copyWith(
    features: [...base.features, WarlockInvocation.pactOfTheTome.feature],
    spells: base.spells.where((spell) => !book.contains(spell.name)).toList(),
  );
}

void main() {
  test(
    'Tome choices use any class and exclude prepared spells and higher rituals',
    () {
      final character = tomeWarlock();
      final options = pactTomeSpellOptions(
        character.copyWith(
          spells: [
            ...character.spells,
            beta5ReferenceSpell('Druidcraft').withPrepared(true),
            beta5ReferenceSpell('Alarm'),
          ],
        ),
      );
      expect(options['Druidcraft'], isNull);
      expect(options['Fire Bolt'], 0);
      expect(options['Alarm'], 1);
      expect(options['Augury'], isNull);
      expect(options['Magic Missile'], isNull);
      expect(isCompletePactTomeSelection(options, book), isFalse);
      expect(
        isCompletePactTomeSelection(pactTomeSpellOptions(character), book),
        isTrue,
      );
    },
  );

  test(
    'a complete book survives saved characters and clears with invocation loss',
    () {
      final character = tomeWarlock();
      final prepared = withBuiltInSpellGrants(
        character.copyWith(
          spells: [
            ...character.spells,
            for (final name in book) pactTomeSpell(name),
          ],
          initiallyPinnedActionKeys: {pactTomeSpell('Alarm').actionKey},
        ),
      );
      final decoded = Character.fromJson(prepared.toJson());
      final tome = pactTomeSpells(decoded);
      expect(tome.map((spell) => spell.name).toSet(), book);
      expect(
        tome.every(
          (spell) =>
              spell.prepared &&
              spell.isClassGrant &&
              !spell.isInvocationSpell &&
              spell.castingAbility == Ability.charisma,
        ),
        isTrue,
      );
      final bolt = tome.singleWhere((spell) => spell.name == 'Fire Bolt');
      expect(bolt.damageFormula, '1d10');
      expect(bolt.damageType, 'Fire');
      expect(bolt.deriveAttackModifier, isTrue);
      expect(bolt.scaleCantripDamage, isTrue);
      expect(tome.where((spell) => spell.ritual).length, 2);
      final lost = withBuiltInSpellGrants(
        decoded.copyWith(
          features: character.features
              .where(
                (feature) =>
                    feature.id != WarlockInvocation.pactOfTheTome.featureId,
              )
              .toList(),
        ),
      );
      expect(lost.spells.where((spell) => spell.isPactTomeSpell), isEmpty);
      expect(lost.initiallyPinnedActionKeys, isEmpty);
    },
  );

  testWidgets(
    'completed rests offer a book and cancelling keeps prior choices',
    (tester) async {
      var character = tomeWarlock();
      var session = CharacterSession.fromCharacter(character);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (value) => character = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Short Rest'));
      await helpers.tap(tester, find.text('Take Short Rest'));
      expect(find.text('Book of Shadows'), findsOneWidget);
      final conjure = find.widgetWithText(FilledButton, 'Conjure Book');
      expect(tester.widget<FilledButton>(conjure).onPressed, isNull);
      for (final name in book.take(3)) {
        await tester.enterText(find.byType(TextField), name);
        await tester.pumpAndSettle();
        final choice = find.widgetWithText(CheckboxListTile, name);
        expect(choice, findsOneWidget, reason: name);
        await helpers.tap(tester, choice);
      }
      await helpers.tap(tester, find.text('Rituals · 0/2'));
      for (final name in book.skip(3)) {
        await tester.enterText(find.byType(TextField), name);
        await tester.pumpAndSettle();
        final choice = find.widgetWithText(CheckboxListTile, name);
        expect(choice, findsOneWidget, reason: name);
        await helpers.tap(tester, choice);
      }
      await helpers.tap(tester, conjure);
      expect(
        pactTomeSpells(character).map((spell) => spell.name).toSet(),
        book,
      );
      expect(session.characterState.resourceValues[spellSlotId(1)], 1);
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      await helpers.tap(tester, find.text('Skip'));
      expect(find.text('Book of Shadows'), findsNothing);
      expect(
        pactTomeSpells(character).map((spell) => spell.name).toSet(),
        book,
      );
      expect(
        session.timeline.where(
          (event) => event.title == 'Book of Shadows conjured',
        ),
        hasLength(1),
      );
    },
  );

  testWidgets('Tome rituals cost no slot and death removes the book and pins', (
    tester,
  ) async {
    var character = tomeWarlock();
    final ritual = pactTomeSpell('Detect Magic');
    character = withBuiltInSpellGrants(
      character.copyWith(
        spells: [
          ...character.spells,
          for (final name in book) pactTomeSpell(name),
        ],
        initiallyPinnedActionKeys: {ritual.actionKey},
      ),
    );
    final initial = CharacterSession.fromCharacter(character);
    var session = initial;
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          key: const ValueKey('ritual'),
          character: character,
          initialSession: initial,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Spellbook'));
    await helpers.tap(tester, find.text('Detect Magic').first);
    await helpers.tap(tester, find.text('Cast as Ritual'));
    expect(session.characterState.resourceValues[spellSlotId(1)], 1);
    expect(session.characterState.concentrationSpellId, ritual.id);

    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          key: const ValueKey('death'),
          character: character,
          initialSession: CharacterSession(
            characterState: session.characterState.copyWith(
              currentHp: 0,
              deathSaveFailures: 2,
            ),
            inventory: session.inventory,
            archivedInventory: [],
            isInCombat: true,
          ),
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
          diceRoller: SequenceDiceRoller([5]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.byKey(const ValueKey('roll-death-save')));
    expect(session.characterState.deathSaveFailures, 3);
    expect(character.spells.where((spell) => spell.isPactTomeSpell), isEmpty);
    expect(
      session.characterState.pinnedActionKeys,
      isNot(contains(ritual.actionKey)),
    );
    expect(session.characterState.concentrationSpellId, isNull);
  });

  testWidgets(
    'book stays usable on a small screen with large text and keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 295);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: BookOfShadowsPicker(
            options: pactTomeSpellOptions(tomeWarlock()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byType(TextField),
        75,
        scrollable: scrollable,
      );
      await tester.enterText(find.byType(TextField), 'Druidcraft');
      await tester.pumpAndSettle();
      final option = find.widgetWithText(CheckboxListTile, 'Druidcraft');
      await tester.scrollUntilVisible(option, 75, scrollable: scrollable);
      await tester.pumpAndSettle();
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Druidcraft').hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(option).value, isTrue);
      expect(tester.takeException(), isNull);
      expect(
        find.widgetWithText(TextButton, 'Skip').hitTestable(),
        findsOneWidget,
      );
    },
  );
}
