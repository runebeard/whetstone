import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_equipment.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/origin_spell_metadata.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_origin.dart';
import 'package:whetstone/models/character_resource.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/origin_dice_roller.dart';
import 'package:whetstone/models/skill.dart';
import 'package:whetstone/models/spell.dart';
import 'package:whetstone/screens/character_origin_editor.dart';
import 'package:whetstone/screens/character_editor.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/screens/character_advancement.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'support/sequence_dice_roller.dart';

CharacterOrigin makeOrigin({
  String species = 'dwarf',
  String background = 'soldier',
  String characterClass = 'Fighter',
  String gear = 'A',
  String backgroundGear = 'A',
  Map<String, String> choices = const {},
  Map<Ability, int>? bonuses,
  bool recordedOnly = false,
  bool managed = true,
}) => CharacterOrigin(
  speciesId: species,
  backgroundId: background,
  abilityBonuses:
      bonuses ??
      {for (final a in originBackgrounds[background]!.abilities) a: 1},
  choices: {'backgroundTool': 'Dice Set', ...choices},
  languages: const ['Elvish', 'Dwarvish'],
  equipmentClass: characterClass,
  classEquipment: gear,
  backgroundEquipment: backgroundGear,
  recordedOnly: recordedOnly,
  managedGrants: managed,
);
Character baseline(CharacterOrigin? origin) => seedCharacters.first.copyWith(
  characterClass: origin?.equipmentClass ?? 'Fighter',
  origin: origin,
  level: 1,
  additionalClassLevels: {},
  subclasses: {},
  abilityScores: {for (final a in Ability.values) a: 10},
  maxHp: 10,
  currentHp: 10,
  armourClass: 10,
  initiativeModifier: 0,
  proficiencyBonus: 2,
  skillProficiencies: {},
  spells: [],
  features: [],
  resources: [],
  weapons: [],
  initialInventory: [],
  initiallyPinnedActionKeys: {},
);

void main() {
  for (final human in [false, true]) {
    testWidgets(
      'Heroic Warrior fills one shared Inspiration pool · human=$human',
      (tester) async {
        final character = withOriginGrants(
          baseline(
            human
                ? makeOrigin(species: 'human', choices: {'humanFeat': 'tough'})
                : null,
          ).copyWith(level: 10, subclasses: {'Fighter': 'Champion'}),
        );
        final pool = character.resources.singleWhere(
          (resource) => resource.id == heroicInspirationResourceId,
        );
        expect(pool.maximum, 1);
        expect(pool.initialValue, human ? 1 : 0);
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(
            character,
          ).copyWith(resourceValues: {heroicInspirationResourceId: 0}),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        var generation = 0;
        Future<void> show() async {
          await tester.pumpWidget(
            MaterialApp(
              home: CharacterOverview(
                key: ValueKey(generation++),
                character: character,
                initialSession: session,
                onCharacterChanged: (_) {},
                onSessionChanged: (value) => session = value,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await show();
        await helpers.tap(tester, find.text('Next Turn'));
        expect(
          session.characterState.resourceValues[heroicInspirationResourceId],
          1,
        );
        await helpers.tap(tester, find.text('Next Turn'));
        expect(
          session.timeline.where(
            (event) =>
                event.title == 'Heroic Warrior · Heroic Inspiration gained',
          ),
          hasLength(1),
        );
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('resource-$heroicInspirationResourceId-1')),
        );
        expect(
          session.characterState.resourceValues[heroicInspirationResourceId],
          0,
        );
        expect(session.usedCombatActions, isEmpty);

        session = CharacterSession.fromJson(session.toJson());
        await show();
        expect(
          session.characterState.resourceValues[heroicInspirationResourceId],
          0,
        );
        await helpers.tap(tester, find.text('Next Turn'));
        expect(
          session.characterState.resourceValues[heroicInspirationResourceId],
          1,
        );
      },
    );
  }

  for (final action in ['confirm', 'cancel', 'incapacitated']) {
    testWidgets('Alert uses the recorded first Initiative · $action', (
      tester,
    ) async {
      final character = baseline(
        makeOrigin(background: 'criminal'),
      ).copyWith(initiativeModifier: 2);
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(character).copyWith(
          activeConditions: action == 'incapacitated' ? {'Incapacitated'} : {},
        ),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
        usedCombatActions: {CombatActionCost.reaction},
      );
      final dice = SequenceDiceRoller([10, 11]);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: character,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      await helpers.tap(tester, find.text('⚡ Init'));
      await helpers.tap(tester, find.text('Record Initiative'));
      final swap = find.widgetWithText(FilledButton, 'Swap Initiative');
      if (action == 'incapacitated') {
        expect(swap, findsNothing);
      } else if (action == 'cancel') {
        await helpers.tap(tester, find.text('Keep Initiative'));
      } else {
        final name = find.byType(TextField).first;
        final initiative = find.byType(TextField).last;
        await tester.enterText(name, 'Laurel');
        await tester.enterText(initiative, '-');
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(swap).onPressed, isNull);
        await tester.enterText(initiative, '-2');
        await tester.pumpAndSettle();
        await helpers.tap(tester, swap);
        expect(session.timeline.first.title, 'Alert · Initiative swapped');
        expect(session.timeline.first.detail, contains('Laurel: -2 → 12'));
      }
      expect(session.combatInitiative, action == 'confirm' ? -2 : 12);
      expect(
        CharacterSession.fromJson(session.toJson()).combatInitiative,
        session.combatInitiative,
      );
      expect(session.usedCombatActions, {CombatActionCost.reaction});
      expect(dice.index, 1);
      await helpers.tap(tester, find.text('⚡ Init'));
      await helpers.tap(tester, find.text('Record Initiative'));
      expect(swap, findsNothing);
    });
  }

  for (final adjustDexterity in [false, true]) {
    testWidgets(
      'recording a legacy origin preserves manual Initiative adjustDexterity=$adjustDexterity',
      (tester) async {
        final c = baseline(null).copyWith(initiativeModifier: 9, currentHp: 6);
        final recorded = makeOrigin(
          background: 'criminal',
          recordedOnly: true,
          managed: false,
        );
        Character? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await Navigator.push<Character>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CharacterEditor(character: c),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await helpers.tap(tester, find.text('Open'));
        await helpers.tap(tester, find.byKey(const ValueKey('choose-origin')));
        Navigator.of(
          tester.element(find.byType(CharacterOriginEditor)),
        ).pop(recorded);
        await tester.pumpAndSettle();
        for (var n = 0; n < 8; n++) {
          if (n == 1 && adjustDexterity) {
            tester.widget<Stepper>(find.byType(Stepper)).controller!.jumpTo(0);
            await tester.pumpAndSettle();
            await tester.scrollUntilVisible(
              find.byKey(const ValueKey('ability-dexterity')),
              200,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.enterText(
              find.byKey(const ValueKey('ability-dexterity')),
              '12',
            );
          }
          tester.testTextInput.hide();
          await helpers.tap(
            tester,
            find.byKey(ValueKey('creator-continue-$n')),
          );
        }
        await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
        expect(result, isNotNull);
        expect(result!.initiativeModifier, adjustDexterity ? 10 : 9);
        expect(result!.maxHp, c.maxHp);
        expect(result!.currentHp, 6);
        expect(
          result!.scoreFor(Ability.constitution),
          c.scoreFor(Ability.constitution),
        );
        expect(result!.scoreFor(Ability.dexterity), adjustDexterity ? 12 : 10);
        expect(result!.skillProficiencies, c.skillProficiencies);
        expect(result!.initialInventory, isEmpty);
        expect(result!.resources, isEmpty);
        expect(result!.origin!.recordedOnly, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
  test('origin skill choices leave enough distinct class skills available', () {
    final o = makeOrigin(
      species: 'human',
      background: 'sage',
      characterClass: 'Wizard',
      choices: {
        'size': 'Medium',
        'speciesSkill': 'nature',
        'humanFeat': 'skilled',
        'human.training1': 'skill:insight',
        'human.training2': 'skill:investigation',
        'human.training3': 'skill:medicine',
        'background.ability': 'intelligence',
        'background.spell1': 'Mage Hand',
        'background.spell2': 'Prestidigitation',
        'background.spell3': 'Shield',
      },
    );
    expect(o.validate(), contains('class skill choices'));
  });
  testWidgets('Gnome Cunning applies Advantage to live mental saves', (
    tester,
  ) async {
    final c = withOriginGrants(
      baseline(
        makeOrigin(
          species: 'gnome',
          choices: {'lineage': 'Rock Gnome', 'speciesAbility': 'intelligence'},
        ),
      ),
    );
    final dice = SequenceDiceRoller([2, 18]);
    var session = CharacterSession(
      characterState: CharacterState.fromCharacter(c),
      inventory: [],
      archivedInventory: [],
      isInCombat: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: c,
          initialSession: session,
          onCharacterChanged: (_) {},
          onSessionChanged: (s) => session = s,
          diceRoller: dice,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.byTooltip('Wisdom saving throw'));
    expect(find.textContaining('Advantage: 2, 18'), findsOneWidget);
    expect(dice.index, 2);
    expect(tester.takeException(), isNull);
  });
  test(
    'High Elf replacement validates list and preserves other spells and pools',
    () {
      final o = makeOrigin(
        species: 'elf',
        choices: {
          'lineage': 'High Elf',
          'speciesAbility': 'wisdom',
          'speciesSkill': 'perception',
        },
      );
      final c = withOriginGrants(
        baseline(o).copyWith(
          level: 5,
          spells: [
            const Spell(
              id: 'own',
              name: 'Prestidigitation',
              level: 0,
              prepared: true,
              summary: 'Owned',
            ),
          ],
          initiallyPinnedActionKeys: {
            originSpell(
              'species',
              'Prestidigitation',
              Ability.wisdom,
            ).actionKey,
          },
        ),
      );
      final updated = replaceHighElfCantrip(c, 'Ray of Frost');
      expect(updated.origin!.highElfCantrip, 'Ray of Frost');
      expect(updated.spells.any((s) => s.id == 'own'), isTrue);
      expect(
        updated.spells.where((s) => s.isOriginGrant).map((s) => s.name),
        containsAll(['Ray of Frost', 'Detect Magic', 'Misty Step']),
      );
      expect(
        updated.spells
            .singleWhere((s) => s.name == 'Ray of Frost')
            .castingAbility,
        Ability.wisdom,
      );
      expect(
        updated.resources.map((r) => (r.id, r.maximum)),
        c.resources.map((r) => (r.id, r.maximum)),
      );
      expect(updated.initiallyPinnedActionKeys, isEmpty);
      expect(
        Character.fromJson(updated.toJson()).origin!.highElfCantrip,
        'Ray of Frost',
      );
      expect(() => replaceHighElfCantrip(c, 'Bless'), throwsArgumentError);
      expect(
        () => replaceHighElfCantrip(c, 'Sacred Flame'),
        throwsArgumentError,
      );
      expect(
        () => replaceHighElfCantrip(baseline(makeOrigin()), 'Mage Hand'),
        throwsArgumentError,
      );
      expect(
        makeOrigin(
          species: 'elf',
          choices: {
            'lineage': 'High Elf',
            'speciesAbility': 'wisdom',
            'speciesSkill': 'perception',
            'highElfCantrip': 'Bless',
          },
        ).validate(),
        isNotNull,
      );
    },
  );

  for (final keep in [false, true]) {
    testWidgets('High Elf replacement follows completed Long Rest keep=$keep', (
      tester,
    ) async {
      var c = withOriginGrants(
        baseline(
          makeOrigin(
            species: 'elf',
            choices: {
              'lineage': 'High Elf',
              'speciesAbility': 'wisdom',
              'speciesSkill': 'perception',
            },
          ),
        ),
      );
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(c).copyWith(currentHp: 3),
        inventory: [],
        archivedInventory: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (value) => c = value,
            onSessionChanged: (value) => session = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(find.text('High Elf · Long Rest cantrip'), findsNothing);
      expect(session.characterState.currentHp, 3);
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Take Long Rest'));
      expect(find.text('High Elf · Long Rest cantrip'), findsOneWidget);
      await helpers.tap(
        tester,
        find.text(keep ? 'Keep current cantrip' : 'Mage Hand'),
      );
      expect(c.origin!.highElfCantrip, keep ? 'Prestidigitation' : 'Mage Hand');
      expect(session.characterState.currentHp, c.maxHp);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (rolls, monk, total) in [
    ([10, 3], false, 3),
    ([10, 1, 4], false, 4),
    ([10, 1, 1], false, 1),
    ([20, 1, 2, 4], false, 6),
    ([10, 1, 6], true, 6),
  ]) {
    testWidgets('Tavern Brawler unarmed damage rolls=$rolls Monk=$monk', (
      tester,
    ) async {
      final o = makeOrigin(
        species: 'human',
        characterClass: monk ? 'Monk' : 'Fighter',
        choices: {
          'size': 'Medium',
          'speciesSkill': 'perception',
          'humanFeat': 'tavernBrawler',
          if (monk) 'classTool1': 'Flute',
        },
      );
      final c = withOriginGrants(baseline(o));
      var session = CharacterSession(
        characterState: CharacterState.fromCharacter(c),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final dice = SequenceDiceRoller(rolls);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterOverview(
            character: c,
            initialSession: session,
            onCharacterChanged: (_) {},
            onSessionChanged: (value) => session = value,
            diceRoller: dice,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await helpers.tap(
        tester,
        find.widgetWithText(OutlinedButton, 'Unarmed Strike'),
      );
      if (monk) {
        await helpers.tap(tester, find.text('Eligible · Use Martial Arts'));
      }
      await helpers.tap(tester, find.text('Damage').last);
      await helpers.tap(tester, find.text('Hit · Apply unarmed damage'));
      if (find.text('Tavern Brawler · Push').evaluate().isNotEmpty) {
        await helpers.tap(tester, find.text('Skip Push'));
      }
      expect(session.timeline.first.title, 'Unarmed Strike Damage: $total');
      expect(session.timeline.first.detail, contains(monk ? 'd6' : 'd4'));
      if (rolls.contains(1)) {
        expect(
          session.timeline.first.detail,
          contains('Tavern Brawler rerolls'),
        );
      }
      expect(dice.index, rolls.length);
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(tester.takeException(), isNull);
    });
  }
  test(
    'inactive choices from an older species cannot grant extra benefits',
    () {
      final o = makeOrigin(
        choices: {'lineage': 'Infernal', 'speciesSkill': 'arcana'},
      );
      expect(o.resistances, {'poison'});
      expect(o.skillIds, {'athletics', 'intimidation'});
      final wood = makeOrigin(
        species: 'halfling',
        choices: {'lineage': 'Wood Elf'},
      );
      expect(wood.speed, 30);
      expect(
        makeOrigin(
          species: 'halfling',
          choices: {'lineage': 'Drow'},
        ).darkvision,
        0,
      );
    },
  );
  for (final name in ['Shield', 'Bless', 'Find Familiar']) {
    testWidgets(
      'origin $name free cast respects action, pool and concentration',
      (tester) async {
        final bg = name == 'Bless' ? 'acolyte' : 'sage';
        var c = withOriginGrants(
          baseline(
            makeOrigin(
              background: bg,
              choices: {
                'background.ability': 'wisdom',
                'background.spell1': bg == 'acolyte' ? 'Guidance' : 'Mage Hand',
                'background.spell2': bg == 'acolyte'
                    ? 'Sacred Flame'
                    : 'Prestidigitation',
                'background.spell3': name,
              },
            ),
          ),
        );
        final spell = c.spells.singleWhere((s) => s.name == name);
        c = c.copyWith(initiallyPinnedActionKeys: {spell.actionKey});
        final pool = c.resources.singleWhere((r) => r.id.endsWith(spell.id));
        var session = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [],
          archivedInventory: [],
          isInCombat: true,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: c,
              initialSession: session,
              onCharacterChanged: (_) {},
              onSessionChanged: (s) => session = s,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text(name).first);
        await helpers.tap(tester, find.text('Use Free Cast').last);
        if (name == 'Shield') {
          expect(session.characterState.resourceValues[pool.id], 1);
          expect(session.usedCombatActions, isEmpty);
          await helpers.tap(tester, find.text('Hit by an attack'));
          expect(session.characterState.shieldSpellArmourBonus, 5);
        }
        if (name == 'Find Familiar') {
          expect(
            find.text(
              'Complete this origin spell’s longer casting outside combat.',
            ),
            findsOneWidget,
          );
          expect(session.usedCombatActions, isEmpty);
          expect(session.characterState.resourceValues[pool.id] ?? 1, 1);
        } else {
          expect(session.characterState.resourceValues[pool.id], 0);
          expect(session.usedCombatActions, {
            name == 'Shield'
                ? CombatActionCost.reaction
                : CombatActionCost.action,
          });
          if (name == 'Bless') {
            expect(session.characterState.concentrationSpellId, spell.id);
            expect(session.characterState.concentrationTurnsRemaining, 10);
          }
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'new detailed creator keeps origin choices through all nine steps',
    (tester) async {
      Character? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<Character>(
                    context,
                    MaterialPageRoute(builder: (_) => const CharacterEditor()),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('built-in-class-picker')),
      );
      await helpers.tap(tester, find.text('Fighter').last);
      await helpers.tap(tester, find.byKey(const ValueKey('choose-origin')));
      // The separate editor is covered below; return its validated result here.
      Navigator.of(
        tester.element(find.byType(CharacterOriginEditor)),
      ).pop(makeOrigin());
      await tester.pumpAndSettle();
      for (var n = 0; n < 8; n++) {
        if (n == 2) {
          expect(
            find.widgetWithText(CheckboxListTile, 'Athletics'),
            findsNothing,
          );
          await helpers.tap(
            tester,
            find.widgetWithText(CheckboxListTile, 'Acrobatics'),
          );
          await helpers.tap(
            tester,
            find.widgetWithText(CheckboxListTile, 'Perception'),
          );
        }
        tester.testTextInput.hide();
        await helpers.tap(tester, find.byKey(ValueKey('creator-continue-$n')));
        expect(tester.widget<Stepper>(find.byType(Stepper)).currentStep, n + 1);
      }
      await tester.enterText(
        find.byKey(const ValueKey('character-name')),
        'Origin Hero',
      );
      tester.testTextInput.hide();
      await helpers.tap(tester, find.byKey(const ValueKey('creator-save')));
      expect(result, isNotNull);
      expect(result!.origin!.speciesId, 'dwarf');
      expect(result!.maxHp, 11);
      expect(
        result!.skillProficiencies.keys,
        containsAll(['athletics', 'intimidation', 'acrobatics', 'perception']),
      );
      expect(
        result!.initialInventory
            .singleWhere((i) => i.name == 'Gold Pieces')
            .quantity,
        18,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final species in ['dwarf', 'human']) {
    testWidgets(
      '$species HP bonus survives advancement without regranting equipment',
      (tester) async {
        final o = makeOrigin(
          species: species,
          choices: species == 'human'
              ? {
                  'size': 'Medium',
                  'speciesSkill': 'perception',
                  'humanFeat': 'tough',
                }
              : {},
        );
        final original = applyNewCharacterOrigin(baseline(o));
        Character? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await Navigator.push<Character>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CharacterAdvancement(character: original),
                      ),
                    );
                  },
                  child: const Text('Advance'),
                ),
              ),
            ),
          ),
        );
        await helpers.tap(tester, find.text('Advance'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          '2',
        );
        await tester.pumpAndSettle();
        await helpers.tap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        expect(result, isNotNull);
        expect(result!.level, 2);
        expect(result!.maxHp, original.maxHp + 6 + o.hpPerLevel);
        expect(
          result!.initialInventory.map((i) => i.toJson()).toList(),
          original.initialInventory.map((i) => i.toJson()).toList(),
        );
        expect(result!.abilityScores, original.abilityScores);
        expect(tester.takeException(), isNull);
      },
    );
  }
  test('origin catalog validates nine species and four backgrounds', () {
    expect(originSpecies.length, 9);
    expect(originBackgrounds.length, 4);
    expect(originFeats.length, 10);
    final choices = {
      'dragonborn': <String, String>{'lineage': 'Silver'},
      'dwarf': <String, String>{},
      'elf': {
        'lineage': 'Wood Elf',
        'speciesAbility': 'wisdom',
        'speciesSkill': 'perception',
      },
      'gnome': {'lineage': 'Forest Gnome', 'speciesAbility': 'intelligence'},
      'goliath': {'lineage': 'Cloud'},
      'halfling': <String, String>{},
      'human': {
        'size': 'Medium',
        'speciesSkill': 'perception',
        'humanFeat': 'tough',
      },
      'orc': <String, String>{},
      'tiefling': {
        'size': 'Small',
        'lineage': 'Infernal',
        'speciesAbility': 'charisma',
      },
    };
    for (final species in originSpecies.keys) {
      final o = makeOrigin(species: species, choices: choices[species]!);
      expect(o.validate(), isNull, reason: species);
      expect(CharacterOrigin.fromJson(o.toJson()).toJson(), o.toJson());
    }
    for (final bg in originBackgrounds.keys) {
      final o = makeOrigin(
        background: bg,
        choices: {
          'background.ability': 'wisdom',
          'background.spell1': bg == 'acolyte' ? 'Guidance' : 'Mage Hand',
          'background.spell2': bg == 'acolyte'
              ? 'Sacred Flame'
              : 'Prestidigitation',
          'background.spell3': bg == 'acolyte' ? 'Bless' : 'Shield',
        },
      );
      expect(o.validate(), isNull, reason: bg);
    }
  });

  test(
    'origin rejects invalid score distributions, choices and duplicate training',
    () {
      expect(
        makeOrigin(
          bonuses: {Ability.strength: 2, Ability.dexterity: 2},
        ).validate(),
        isNotNull,
      );
      expect(
        makeOrigin(
          bonuses: {Ability.wisdom: 2, Ability.dexterity: 1},
        ).validate(),
        isNotNull,
      );
      expect(makeOrigin(species: 'dragonborn').validate(), isNotNull);
      expect(makeOrigin(characterClass: 'Unknown').validate(), isNotNull);
      expect(
        makeOrigin(gear: 'C', characterClass: 'Wizard').validate(),
        isNotNull,
      );
      expect(
        makeOrigin(
          species: 'human',
          choices: {
            'size': 'Medium',
            'speciesSkill': 'athletics',
            'humanFeat': 'tough',
          },
        ).validate(),
        isNotNull,
      );
      expect(
        makeOrigin(
          species: 'human',
          choices: {
            'size': 'Medium',
            'speciesSkill': 'perception',
            'humanFeat': 'savageAttacker',
          },
        ).validate(),
        isNotNull,
      );
      expect(
        makeOrigin(
          species: 'human',
          choices: {
            'size': 'Medium',
            'speciesSkill': 'perception',
            'humanFeat': 'skilled',
            'human.training1': 'skill:stealth',
            'human.training2': 'tool:Imaginary Tool',
            'human.training3': 'skill:arcana',
          },
        ).validate(),
        isNotNull,
      );
    },
  );

  test(
    'Rogue Criminal replaces duplicate tool training and Monk avoids overlap',
    () {
      expect(
        makeOrigin(background: 'criminal', characterClass: 'Rogue').validate(),
        isNotNull,
      );
      final o = makeOrigin(
        background: 'criminal',
        characterClass: 'Rogue',
        choices: {'backgroundToolReplacement': 'Forgery Kit'},
      );
      expect(o.validate(), isNull);
      expect(
        o.toolProficiencies,
        containsAll(['Thieves’ Tools', 'Forgery Kit']),
      );
      expect(
        makeOrigin(
          characterClass: 'Monk',
          background: 'sage',
          choices: {'classTool1': 'Calligrapher’s Supplies'},
        ).validate(),
        isNotNull,
      );
    },
  );

  test('Magic Initiate checks class list, level and repeated list', () {
    final good = {
      'background.ability': 'wisdom',
      'background.spell1': 'Guidance',
      'background.spell2': 'Sacred Flame',
      'background.spell3': 'Bless',
    };
    expect(makeOrigin(background: 'acolyte', choices: good).validate(), isNull);
    expect(
      makeOrigin(
        background: 'acolyte',
        choices: {...good, 'background.spell3': 'Shield'},
      ).validate(),
      isNotNull,
    );
    expect(
      makeOrigin(
        background: 'acolyte',
        choices: {...good, 'background.spell2': 'Guidance'},
      ).validate(),
      isNotNull,
    );
    expect(
      makeOrigin(
        background: 'acolyte',
        species: 'human',
        choices: {
          ...good,
          'size': 'Medium',
          'speciesSkill': 'perception',
          'humanFeat': 'magicInitiate',
          'human.magicClass': 'Cleric',
          'human.ability': 'charisma',
        },
      ).validate(),
      isNotNull,
    );
  });

  test(
    'creation applies background scores, Dwarf HP, trained skills and gear',
    () {
      final c = applyNewCharacterOrigin(baseline(makeOrigin()));
      expect(c.scoreFor(Ability.strength), 11);
      expect(c.scoreFor(Ability.constitution), 11);
      expect(c.maxHp, 11);
      expect(c.currentHp, 11);
      expect(c.armourClass, 16);
      expect(c.skillProficiencies['athletics'], SkillProficiency.proficient);
      expect(
        c.initialInventory.singleWhere((i) => i.name == 'Gold Pieces').quantity,
        18,
      );
      expect(
        c.initialInventory.singleWhere((i) => i.name == 'Rations').quantity,
        10,
      );
      expect(
        c.weapons.map((w) => w.name),
        containsAll(['Greatsword', 'Flail', 'Javelin', 'Shortbow', 'Spear']),
      );
      expect(
        c.initialInventory.singleWhere((i) => i.name == 'Arrows').quantity,
        20,
      );
      expect(
        c.initialInventory.singleWhere((i) => i.name == 'Arrows').weightPerItem,
        .05,
      );
      expect(
        Character.fromJson(c.toJson()).origin!.toJson(),
        c.origin!.toJson(),
      );
      expect(withOriginGrants(c).toJson(), c.toJson());
    },
  );

  test(
    'Human Tough and Alert creation benefits include Constitution and Dexterity',
    () {
      final tough = applyNewCharacterOrigin(
        baseline(
          makeOrigin(
            species: 'human',
            choices: {
              'size': 'Medium',
              'speciesSkill': 'perception',
              'humanFeat': 'tough',
            },
            bonuses: {Ability.constitution: 2, Ability.dexterity: 1},
          ),
        ),
      );
      expect(tough.maxHp, 13);
      expect(tough.origin!.hpPerLevel, 2);
      final alert = applyNewCharacterOrigin(
        baseline(
          makeOrigin(
            species: 'human',
            background: 'criminal',
            choices: {
              'size': 'Medium',
              'speciesSkill': 'perception',
              'humanFeat': 'tough',
            },
            bonuses: {Ability.dexterity: 2, Ability.constitution: 1},
          ),
        ),
      );
      expect(alert.initiativeModifier, 3);
      expect(alert.scoreFor(Ability.dexterity), 12);
    },
  );

  test(
    'new origin cannot silently replace class skills or exceed score cap',
    () {
      final c = baseline(makeOrigin());
      expect(
        () => applyNewCharacterOrigin(
          c.copyWith(
            skillProficiencies: {'athletics': SkillProficiency.expertise},
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyNewCharacterOrigin(
          c.copyWith(abilityScores: {...c.abilityScores, Ability.strength: 20}),
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'all twelve classes have equipment and gold choices, Fighter has three',
    () {
      expect(startingClassGear.length, 12);
      for (final entry in startingClassGear.entries) {
        final choices = <String, String>{
          'classTool1': 'Flute',
          'classTool2': 'Drum',
          'classTool3': 'Lute',
        };
        for (final gear in entry.value.keys) {
          final o = makeOrigin(
            characterClass: entry.key,
            gear: gear,
            choices: choices,
          );
          expect(o.validate(), isNull, reason: '${entry.key} $gear');
          expect(originStartingItems(o).containsKey('Gold Pieces'), isTrue);
          expect(
            startingInventory(
              o,
            ).every((i) => i.quantity > 0 && i.weightPerItem >= 0),
            isTrue,
          );
        }
      }
      final gold = originStartingItems(
        makeOrigin(gear: 'C', backgroundGear: 'B'),
      );
      expect(gold, {'Gold Pieces': 205});
      expect(startingItemWeight('Flute'), 1);
      expect(startingItemWeight('Calligrapher’s Supplies'), 5);
      expect(startingItemWeight('Gold Pieces'), .02);
    },
  );

  test('starting armor and shield agree with the selected AC calculation', () {
    for (final type in ['Fighter', 'Paladin', 'Cleric', 'Druid']) {
      for (final wear in [true, false]) {
        final origin = makeOrigin(
          characterClass: type,
          gear: 'A',
          choices: {'equipArmour': wear ? 'yes' : 'no'},
        );
        final c = applyNewCharacterOrigin(baseline(origin));
        final inventory = Character.fromJson(c.toJson()).initialInventory;
        final worn = inventory.where((item) => item.equipped);
        expect(worn.every((item) => item.isKnownArmour), isTrue);
        expect(
          worn.length,
          wear ? (type == 'Fighter' ? 1 : 2) : 0,
          reason: '$type equipped=$wear',
        );
        if (wear) expect(c.armourClass, startingArmourClass(c));
      }
    }
  });

  test(
    'weapons derive finesse, ammunition and versatile damage from final scores',
    () {
      final c = applyNewCharacterOrigin(
        baseline(makeOrigin(gear: 'B')).copyWith(
          abilityScores: {
            for (final a in Ability.values) a: a == Ability.dexterity ? 15 : 10,
          },
        ),
      );
      final bow = c.weapons.singleWhere((w) => w.name == 'Longbow');
      expect(bow.attackModifier, 5);
      expect(bow.damageFormula, '1d8 + 3');
      expect(bow.ammunitionName, 'Arrows');
      expect(bow.normalRange, 150);
      expect(bow.longRange, 600);
      expect(
        c.weapons.singleWhere((w) => w.name == 'Scimitar').usesStrength,
        isFalse,
      );
      expect(c.armourClass, 15);
      final spear = c.weapons.singleWhere((w) => w.name == 'Spear');
      expect(spear.versatileDamageFormula, isNotNull);
      final manual = applyNewCharacterOrigin(
        baseline(makeOrigin(choices: {'equipArmour': 'no'})).copyWith(
          armourClass: 19,
          initialInventory: [
            const InventoryItem(
              name: 'Rations',
              quantity: 2,
              weightPerItem: 2,
              category: ItemCategory.equipment,
            ),
          ],
        ),
      );
      expect(manual.armourClass, 19);
      expect(
        manual.initialInventory
            .singleWhere((i) => i.name == 'Rations')
            .quantity,
        12,
      );
    },
  );

  test(
    'origin spells unlock by total level and preserve authored same-name spells',
    () {
      final o = makeOrigin(
        species: 'elf',
        choices: {
          'lineage': 'High Elf',
          'speciesAbility': 'intelligence',
          'speciesSkill': 'perception',
        },
      );
      for (final (level, count) in [(1, 1), (3, 2), (5, 3)]) {
        final c = withOriginGrants(
          baseline(o).copyWith(
            level: level,
            spells: [
              const Spell(
                id: 'manual',
                name: 'Misty Step',
                level: 2,
                prepared: true,
                summary: 'Authored spell',
              ),
            ],
          ),
        );
        expect(c.spells.where((s) => s.isOriginGrant).length, count);
        expect(c.spells.any((s) => s.id == 'manual'), isTrue);
        expect(
          c.spells
              .where((s) => s.isOriginGrant)
              .every((s) => s.isClassGrant && c.isAlwaysPreparedSpell(s)),
          isTrue,
        );
        expect(
          withOriginGrants(Character.fromJson(c.toJson())).toJson(),
          c.toJson(),
        );
      }
      final c = withOriginGrants(
        baseline(
          makeOrigin(
            species: 'tiefling',
            choices: {
              'size': 'Small',
              'lineage': 'Infernal',
              'speciesAbility': 'charisma',
            },
          ),
        ).copyWith(level: 5),
      );
      expect(
        c.spells.map((s) => s.name),
        containsAll(['Thaumaturgy', 'Fire Bolt', 'Hellish Rebuke', 'Darkness']),
      );
      expect(
        c.spells.singleWhere((s) => s.name == 'Hellish Rebuke').castingTime,
        'Reaction',
      );
      expect(
        originSpellConcentrationTurns(
          c.spells.singleWhere((s) => s.name == 'Darkness'),
        ),
        100,
      );
    },
  );

  test('Forest Gnome free casts and Orc pools have correct recharge', () {
    final c = withOriginGrants(
      baseline(
        makeOrigin(
          species: 'gnome',
          choices: {'lineage': 'Forest Gnome', 'speciesAbility': 'wisdom'},
        ),
      ).copyWith(level: 5, proficiencyBonus: 3),
    );
    final free = c.resources.single;
    expect(free.id, startsWith('whetstone:free-cast:whetstone:origin:'));
    expect(free.maximum, 3);
    expect(free.rechargePeriod, RechargePeriod.longRest);
    final orc = withOriginGrants(baseline(makeOrigin(species: 'orc')));
    expect(
      orc.resources
          .singleWhere((r) => r.name == 'Adrenaline Rush')
          .rechargePeriod,
      RechargePeriod.shortRest,
    );
    expect(
      orc.resources
          .singleWhere((r) => r.name == 'Relentless Endurance')
          .rechargePeriod,
      RechargePeriod.longRest,
    );
  });

  test(
    'record-only legacy origins preserve existing numbers, inventory and training',
    () {
      final o = makeOrigin(recordedOnly: true, managed: false);
      final base = baseline(o).copyWith(
        maxHp: 33,
        currentHp: 17,
        initialInventory: [
          const InventoryItem(
            name: 'Old Sword',
            quantity: 1,
            weightPerItem: 3,
            category: ItemCategory.equipment,
          ),
        ],
        skillProficiencies: {'arcana': SkillProficiency.expertise},
      );
      final c = applyNewCharacterOrigin(base);
      expect(c.maxHp, 33);
      expect(c.currentHp, 17);
      expect(c.abilityScores, base.abilityScores);
      expect(c.initialInventory, base.initialInventory);
      expect(c.skillProficiencies, base.skillProficiencies);
      expect(c.resources, isEmpty);
      expect(c.spells, isEmpty);
    },
  );

  test(
    'species resistance joins existing damage resistance without doubling',
    () {
      final c = baseline(
        makeOrigin(species: 'dragonborn', choices: {'lineage': 'Red'}),
      );
      final s = CharacterState.fromCharacter(c);
      expect(s.classResistancesFor(c), contains(IncomingDamageType.fire));
      expect(
        s.damageAfterResistance(
          11,
          IncomingDamageType.fire,
          additionalResistances: s.classResistancesFor(c),
        ),
        5,
      );
      expect(
        s.damageAfterResistance(
          11,
          IncomingDamageType.cold,
          additionalResistances: s.classResistancesFor(c),
        ),
        11,
      );
    },
  );

  test('Halfling Luck rerolls test dice once and leaves damage dice alone', () {
    var enabled = true;
    final dice = OriginDiceRoller(
      SequenceDiceRoller([1, 1, 1, 18, 1, 1]),
      () => enabled,
    );
    expect(dice.rollD20(), 1);
    expect(dice.rollD20(), 18);
    expect(dice.rollDie(20), 1);
    enabled = false;
    expect(dice.rollD20(), 1);
  });

  test(
    'spell metadata preserves reaction, long casting and concentration facts',
    () {
      expect(originSpellMetadata.length, greaterThan(170));
      expect(
        originSpell('feat:human', 'Shield', Ability.wisdom).castingTime,
        'Reaction',
      );
      final familiar = originSpell(
        'feat:human',
        'Find Familiar',
        Ability.intelligence,
      );
      expect(familiar.castingTime, contains('hour'));
      expect(familiar.ritual, isTrue);
      expect(familiar.hasCostlyOrConsumedMaterial, isTrue);
      expect(
        originSpellConcentrationTurns(
          originSpell('feat:human', 'Bless', Ability.wisdom),
        ),
        10,
      );
      expect(
        originSpellConcentrationTurns(
          originSpell('feat:human', 'Guidance', Ability.wisdom),
        ),
        10,
      );
    },
  );

  testWidgets(
    'origin editor saves preselected choices at phone width and larger text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      CharacterOrigin? result;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<CharacterOrigin>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CharacterOriginEditor(
                        characterClass: 'Fighter',
                        initial: makeOrigin(),
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('save-origin')));
      await tester.pumpAndSettle();
      expect(result?.toJson(), makeOrigin().toJson());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'editing an origin character preserves bonuses, inventory and Alert',
    (tester) async {
      final c = applyNewCharacterOrigin(
        baseline(
          makeOrigin(
            species: 'human',
            background: 'criminal',
            choices: {
              'size': 'Medium',
              'speciesSkill': 'perception',
              'humanFeat': 'tough',
            },
          ),
        ),
      );
      Character? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<Character>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CharacterEditor(character: c),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      for (var n = 0; n < 8; n++) {
        final button = find.byKey(ValueKey('creator-continue-$n'));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(const ValueKey('creator-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('creator-save')));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.origin!.toJson(), c.origin!.toJson());
      expect(result!.abilityScores, c.abilityScores);
      expect(result!.maxHp, c.maxHp);
      expect(result!.initiativeModifier, c.initiativeModifier);
      expect(
        result!.initialInventory.map((i) => (i.name, i.quantity)),
        c.initialInventory.map((i) => (i.name, i.quantity)),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
