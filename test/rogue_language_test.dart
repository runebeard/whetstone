import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/rogue_language.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/feature.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_level_three_test.dart' as quick;
import 'rogue_expertise_test.dart' as training;

const control = 'Thieves’ Cant · Choose language';

void main() {
  test(
    'Rogue bonus language preserves known class/origin and independent grants',
    () {
      final initial = quick.third(BuiltInClass.rogue);
      final c = initial.copyWith(
        additionalLanguages: {'Celestial'},
        features: [
          ...initial.features,
          const Feature(
            id: 'whetstone:class:rogue-expertise:1',
            name: 'Expertise',
            summary: 'Already applied.',
          ),
        ],
      );
      final updated = applyRogueLanguage(c, 'Abyssal');
      expect(
        updated.knownLanguages,
        containsAll({...c.knownLanguages, 'Abyssal', 'Thieves’ Cant'}),
      );
      expect(updated.additionalLanguages, {'Celestial', 'Abyssal'});
      expect(
        updated.features.map((f) => f.id),
        containsAll([
          'whetstone:class:rogue-expertise:1',
          rogueLanguageGrantId,
        ]),
      );
      expect(updated.skillProficiencies, c.skillProficiencies);
      expect(updated.origin, c.origin);
      expect(updated.maxHp, c.maxHp);
      expect(updated.subclasses, c.subclasses);
      expect(c.additionalLanguages, {'Celestial'});
      expect(pendingRogueLanguage(updated), isFalse);
      final restored = PortableCharacterDocument.decode(
        PortableCharacterDocument(
          character: updated,
          session: CharacterSession.fromCharacter(updated),
        ).encode(),
      );
      expect(restored.character.toJson(), updated.toJson());
      expect(pendingRogueLanguage(restored.character), isFalse);
    },
  );
  test(
    'non-Rogues, known/invalid languages and repeated grants are rejected',
    () {
      final c = quick.third(BuiltInClass.rogue);
      for (final language in [
        ...c.knownLanguages,
        '',
        'Unknown language',
        'Abyssal ',
      ]) {
        expect(() => applyRogueLanguage(c, language), throwsArgumentError);
      }
      expect(
        () => applyRogueLanguage(
          c.copyWith(characterClass: 'Fighter', level: 20),
          'Abyssal',
        ),
        throwsArgumentError,
      );
      expect(
        () => applyRogueLanguage(applyRogueLanguage(c, 'Abyssal'), 'Sylvan'),
        throwsArgumentError,
      );
    },
  );
  test('one Rogue class level unlocks one grant across later levels', () {
    final c = training
        .rogue(level: 20)
        .copyWith(
          characterClass: 'Fighter',
          additionalClassLevels: {'Rogue': 1},
        );
    expect(pendingRogueLanguage(c), isTrue);
    final chosen = applyRogueLanguage(c, 'Primordial');
    expect(
      pendingRogueLanguage(
        chosen.copyWith(additionalClassLevels: {'Rogue': 6}),
      ),
      isFalse,
    );
    expect(chosen.knownLanguages, contains('Thieves’ Cant'));
  });
  testWidgets(
    'cancel preserves the grant; confirmation saves one language and live state',
    (tester) async {
      final h = training.Harness(training.rogue());
      await h.show(tester);
      final definition = h.character.toJson();
      final session = h.session.toJson();
      final writes = h.writes;
      await helpers.tap(tester, find.text(control));
      expect(
        find.widgetWithText(SimpleDialogOption, 'Thieves’ Cant'),
        findsNothing,
      );
      expect(find.widgetWithText(SimpleDialogOption, 'Common'), findsNothing);
      await helpers.tap(tester, find.text('Cancel'));
      expect(h.character.toJson(), definition);
      expect(h.session.toJson(), session);
      expect(h.writes, writes);
      await helpers.tap(tester, find.text(control));
      await helpers.tap(
        tester,
        find.widgetWithText(SimpleDialogOption, 'Abyssal'),
      );
      expect(h.character.additionalLanguages, contains('Abyssal'));
      expect(
        h.character.features.where((f) => f.id == rogueLanguageGrantId).length,
        1,
      );
      expect(h.session.characterState.currentHp, 12);
      expect(h.session.characterState.temporaryHp, 8);
      expect(h.session.characterState.exhaustionLevel, 1);
      expect(h.session.characterState.resourceValues['custom'], 0);
      expect(h.session.usedCombatActions, isEmpty);
      h.character = Character.fromJson(h.character.toJson());
      h.session = CharacterSession.fromJson(h.session.toJson());
      await h.show(tester);
      expect(find.text(control), findsNothing);
      expect(find.text('Rogue Expertise · Choose skills'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('an exhausted catalog leaves the language grant unused', (
    tester,
  ) async {
    final h = training.Harness(
      training.rogue().copyWith(
        additionalLanguages: rogueLanguageOptions.toSet(),
      ),
    );
    await h.show(tester);
    await helpers.tap(tester, find.text(control));
    expect(
      find.text(
        'No new language is available in this catalog. Your grant remains unused.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SimpleDialogOption), findsOneWidget);
    await helpers.tap(tester, find.text('Cancel'));
    expect(pendingRogueLanguage(h.character), isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('language options remain usable on a narrow large-text phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = training.Harness(training.rogue());
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: CharacterOverview(
          character: h.character,
          initialSession: h.session,
          onCharacterChanged: (v) => h.character = v,
          onSessionChanged: (v) => h.session = v,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Profile'));
    await helpers.tap(tester, find.text(control));
    await helpers.tap(
      tester,
      find.widgetWithText(SimpleDialogOption, 'Undercommon'),
    );
    expect(h.character.additionalLanguages, contains('Undercommon'));
    expect(tester.takeException(), isNull);
  });
}
