import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;

Character magic({bool human = false}) => withOriginGrants(
  origins
      .baseline(
        origins.makeOrigin(
          species: human ? 'human' : 'halfling',
          background: 'sage',
          choices: {
            'background.ability': 'intelligence',
            'background.spell1': 'Mage Hand',
            'background.spell2': 'Prestidigitation',
            'background.spell3': 'Sleep',
            if (human) ...{
              'size': 'Medium',
              'speciesSkill': 'perception',
              'humanFeat': 'magicInitiate',
              'human.magicClass': 'Cleric',
              'human.ability': 'wisdom',
              'human.spell1': 'Guidance',
              'human.spell2': 'Sacred Flame',
              'human.spell3': 'Bless',
            },
          },
        ),
      )
      .copyWith(
        currentHp: 5,
        spells: [
          const Spell(
            id: 'owned',
            name: 'Sleep',
            level: 1,
            prepared: true,
            summary: 'Authored spell',
          ),
        ],
      ),
);
String free(String slot, String name) =>
    'whetstone:free-cast:${originSpellId('feat:$slot', name)}';

Future<void> selectReplacement(
  WidgetTester tester, {
  String slot = 'background',
  int spell = 3,
  String name = 'Silent Image',
}) async {
  tester.testTextInput.hide();
  final field = find.byKey(ValueKey('origin-replacement-$slot-spell$spell'));
  await tester.scrollUntilVisible(
    field,
    300,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 50,
  );
  await helpers.tap(tester, field);
  await helpers.tap(tester, find.text(name).last);
}

void main() {
  testWidgets(
    'invalid progression numbers cannot be saved after scrolling to origin choices',
    (tester) async {
      var c = magic();
      final before = c.toJson();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: s,
            onCharacterChanged: (v) => c = v,
            onSessionChanged: (v) => s = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '21',
      );
      await tester.pumpAndSettle();
      tester.testTextInput.hide();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('origin-replacement-background-spell3')),
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 50,
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(find.byType(CharacterAdvancement), findsOneWidget);
      expect(c.toJson(), before);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Magic Initiate replacements validate gained levels, source, spell level and duplicates',
    () {
      final c = magic();
      for (final changes in [
        {'background.spell3': 'Mirror Image'},
        {'background.spell1': 'Sacred Flame'},
        {'background.spell1': 'Prestidigitation'},
        {'background.spell1': 'Ray of Frost', 'background.spell2': 'Light'},
        {'background.ability': 'wisdom'},
      ]) {
        expect(
          () => replaceMagicInitiateSpells(c, changes, 1),
          throwsArgumentError,
        );
      }
      expect(
        () => replaceMagicInitiateSpells(c, {
          'background.spell3': 'Silent Image',
        }, 0),
        throwsArgumentError,
      );
      expect(
        () => replaceMagicInitiateSpells(origins.baseline(null), {
          'background.spell3': 'Silent Image',
        }, 1),
        throwsArgumentError,
      );
      final noChange = replaceMagicInitiateSpells(c, {}, 0);
      expect(noChange.toJson(), c.toJson());
      final two = replaceMagicInitiateSpells(c, {
        'background.spell1': 'Ray of Frost',
        'background.spell2': 'Light',
      }, 2);
      expect(two.origin!.choices['background.spell1'], 'Ray of Frost');
      expect(two.origin!.choices['background.spell2'], 'Light');
      expect(two.origin!.magicClassFor('background'), 'Wizard');
    },
  );
  test(
    'two Magic Initiate instances have independent replacement budgets and free-cast provenance',
    () {
      final c = magic(human: true);
      final next = replaceMagicInitiateSpells(c, {
        'background.spell3': 'Silent Image',
        'human.spell3': 'Healing Word',
      }, 1);
      expect(
        previousOriginFreeCastId(c, next, free('background', 'Silent Image')),
        free('background', 'Sleep'),
      );
      expect(
        previousOriginFreeCastId(c, next, free('human', 'Healing Word')),
        free('human', 'Bless'),
      );
      expect(
        previousOriginFreeCastId(c, next, 'other-resource'),
        'other-resource',
      );
      expect(
        next.spells
            .singleWhere(
              (s) => s.id == originSpellId('feat:human', 'Healing Word'),
            )
            .castingAbility,
        Ability.wisdom,
      );
      expect(
        next.spells
            .singleWhere(
              (s) => s.id == originSpellId('feat:background', 'Silent Image'),
            )
            .castingAbility,
        Ability.intelligence,
      );
      expect(next.spells.any((s) => s.id == 'owned'), isTrue);
      expect(
        Character.fromJson(next.toJson()).origin!.toJson(),
        next.origin!.toJson(),
      );
    },
  );
  test(
    'replacing a cantrip removes only obsolete origin pins and ownership markers',
    () {
      final old = originSpellId('feat:background', 'Mage Hand');
      var c = magic();
      c = c.copyWith(
        spells: [
          ...c.spells,
          const Spell(
            id: 'manual-cantrip',
            name: 'Mage Hand',
            level: 0,
            prepared: true,
            summary: 'Owned',
          ),
        ],
        initiallyPinnedActionKeys: {'spell:$old', 'spell:manual-cantrip'},
        clericCantripIds: {old, 'manual-cantrip'},
        druidCantripIds: {old, 'manual-cantrip'},
        sorcererSpellIds: {old, 'manual-cantrip'},
      );
      final next = replaceMagicInitiateSpells(c, {
        'background.spell1': 'Ray of Frost',
      }, 1);
      expect(next.clericCantripIds, {'manual-cantrip'});
      expect(next.druidCantripIds, {'manual-cantrip'});
      expect(next.sorcererSpellIds, {'manual-cantrip'});
      expect(next.initiallyPinnedActionKeys, {'spell:manual-cantrip'});
      expect(next.spells.any((s) => s.id == 'manual-cantrip'), isTrue);
      expect(next.abilityScores, c.abilityScores);
      expect(next.maxHp, c.maxHp);
      expect(next.initialInventory, c.initialInventory);
      expect(next.skillProficiencies, c.skillProficiencies);
    },
  );
  for (final remaining in [0, 1]) {
    testWidgets(
      'level-up spell replacement preserves remaining free casts=$remaining and cleans removed spell state',
      (tester) async {
        var c = magic();
        final old = originSpellId('feat:background', 'Sleep');
        c = c.copyWith(
          initiallyPinnedActionKeys: {'spell:$old', 'spell:owned'},
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c).copyWith(
            resourceValues: {free('background', 'Sleep'): remaining},
            concentrationSpellId: old,
            concentrationTurnsRemaining: 10,
            healerKitUsesRemaining: 3,
          ),
          inventory: [],
          archivedInventory: [],
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: c,
              initialSession: s,
              onCharacterChanged: (v) => c = v,
              onSessionChanged: (v) => s = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          '2',
        );
        await tester.pumpAndSettle();
        await selectReplacement(tester);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        expect(c.level, 2);
        expect(c.origin!.choices['background.spell3'], 'Silent Image');
        expect(
          s.characterState.resourceValues[free('background', 'Silent Image')],
          remaining,
        );
        expect(
          s.characterState.resourceValues.containsKey(
            free('background', 'Sleep'),
          ),
          isFalse,
        );
        expect(s.characterState.concentrationSpellId, isNull);
        expect(s.characterState.pinnedActionKeys, {'spell:owned'});
        expect(s.characterState.currentHp, 5);
        expect(s.characterState.maxHp, 10);
        expect(s.characterState.healerKitUsesRemaining, 3);
        expect(c.spells.any((spell) => spell.id == 'owned'), isTrue);
        if (remaining == 1) {
          await helpers.tap(tester, find.text('Spellbook'));
          await helpers.tap(tester, find.text('Silent Image').first);
          await helpers.tap(tester, find.text('Use Free Cast'));
          await helpers.tap(tester, find.text('Confirm illusion'));
          expect(
            s.characterState.resourceValues[free('background', 'Silent Image')],
            0,
          );
          expect(
            s.characterState.concentrationSpellId,
            originSpellId('feat:background', 'Silent Image'),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'canceling advancement discards spell changes and same-level saves offer no replacement',
    (tester) async {
      var c = magic();
      final before = c.origin!.toJson();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(resourceValues: {free('background', 'Sleep'): 0}),
        inventory: [],
        archivedInventory: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: s,
            onCharacterChanged: (v) => c = v,
            onSessionChanged: (v) => s = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Profile'));
      await helpers.tap(tester, find.text('Advance Character'));
      await tester.enterText(
        find.byKey(const ValueKey('advancement-level')),
        '2',
      );
      await tester.pumpAndSettle();
      await selectReplacement(tester);
      await helpers.tap(tester, find.byTooltip('Back'));
      expect(c.level, 1);
      expect(c.origin!.toJson(), before);
      expect(s.characterState.resourceValues[free('background', 'Sleep')], 0);
      await helpers.tap(tester, find.text('Advance Character'));
      expect(
        find.byKey(const ValueKey('origin-replacement-background-spell3')),
        findsNothing,
      );
      await helpers.tap(tester, find.byKey(const ValueKey('save-advancement')));
      expect(c.origin!.toJson(), before);
      expect(s.characterState.resourceValues[free('background', 'Sleep')], 0);
      expect(tester.takeException(), isNull);
    },
  );
}
