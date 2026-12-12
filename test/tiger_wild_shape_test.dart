import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/wild_shape_forms.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Character druid([int level = 8]) => seedCharacters.first.copyWith(
  characterClass: 'Druid',
  level: level,
  maxHp: 20,
  currentHp: 20,
  spells: [],
  features: [],
  resources: BuiltInClass.druid.classResources(level, charismaModifier: 0),
);
CharacterSession tigerSession(Character c) => CharacterSession(
  characterState: CharacterState.fromCharacter(c).copyWith(
    wildShapeForm: 'Tiger',
    wildShapeTurnsRemaining: 2400,
    currentHp: 12,
    temporaryHp: 8,
  ),
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
);

void main() {
  test(
    'Tiger physical stats and Rend match the original individual export',
    () {
      final original = jsonDecode(
        File(
          'recovery/beta5-reference/original-quick-druid8-tiger.character.json',
        ).readAsStringSync(),
      );
      final beast = (original['session']['controlledCreatures'] as List).single;
      final form = wildShapeFormNamed('Tiger')!;
      expect(beast['name'], form.name);
      expect(form.armourClass, beast['armourClass']);
      expect(form.strength, beast['abilityScores']['strength']);
      expect(form.dexterity, beast['abilityScores']['dexterity']);
      expect(form.constitution, beast['abilityScores']['constitution']);
      expect(form.senses, beast['senses']);
      expect(
        form.combatAttack!.attackModifier,
        beast['actions'][0]['attackModifier'],
      );
      expect(
        form.combatAttack!.damageFormula,
        beast['actions'][0]['damageFormula'],
      );
      expect(
        form.combatAttack!.damageType!.toLowerCase(),
        (beast['actions'][0]['damageType'] as String).toLowerCase(),
      );
      expect(form.nimbleEscape, isTrue);
      expect((beast['traits'] as List).single, contains('Nimble Escape'));
      expect(wildShapeFormAvailableAt(form, 7), isFalse);
      expect(wildShapeFormAvailableAt(form, 8), isTrue);
      expect((original['session']['knownWildShapeFormIds'] as List).length, 8);
      expect(original['session']['characterState']['temporaryHp'], 8);
      expect(
        jsonDecode(
          File(
            'recovery/beta5-reference/original-druid8-visible-forms.json',
          ).readAsStringSync(),
        ),
        hasLength(63),
      );
    },
  );

  test('original Druid export rejects an unmatched active form ID', () {
    final original =
        jsonDecode(
              File(
                'recovery/beta5-reference/original-quick-druid8-tiger.character.json',
              ).readAsStringSync(),
            )
            as Map<String, Object?>;
    (original['session'] as Map<String, Object?>)['activeWildShapeId'] =
        'unmatched-form';
    expect(
      () => PortableCharacterDocument.fromJson(original),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('unmatched active form'),
        ),
      ),
    );
  });

  testWidgets(
    'choosing Tiger spends one use and Bonus Action and retains HP and higher temporary HP',
    (t) async {
      final c = druid();
      var s = CharacterSession(
        characterState: CharacterState.fromCharacter(
          c,
        ).copyWith(currentHp: 12, temporaryHp: 10),
        inventory: [],
        archivedInventory: [],
        isInCombat: true,
      );
      final uses = s.characterState.resourceValues[wildShapeResourceId]!;
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(t, find.byTooltip('Wild Shape'));
      await helpers.tap(t, find.text('Tiger'));
      expect(s.characterState.wildShapeForm, 'Tiger');
      expect(s.characterState.currentHp, 12);
      expect(s.characterState.temporaryHp, 10);
      expect(s.characterState.resourceValues[wildShapeResourceId], uses - 1);
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
      expect(mode.formArmourClass, 13);
      expect(mode.character.scoreFor(Ability.strength), 17);
      expect(mode.character.scoreFor(Ability.dexterity), 16);
      expect(mode.character.weapons.single.name, 'Tiger Rend');
      final restored = CharacterSession.fromJson(s.toJson());
      expect(restored.characterState.wildShapeForm, 'Tiger');
      expect(c.currentHp, 20);
    },
  );

  testWidgets('typed Tiger cannot bypass the Druid eight requirement', (
    t,
  ) async {
    final c = druid(7);
    var s = lucky.sessionFor(c, combat: true);
    final before = s.characterState.resourceValues;
    await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
    await helpers.tap(t, find.byTooltip('Wild Shape'));
    expect(find.text('Tiger'), findsNothing);
    await t.ensureVisible(find.byType(TextField));
    await t.enterText(find.byType(TextField), 'tiger');
    await helpers.tap(t, find.text('Use another known form'));
    expect(s.characterState.wildShapeForm, isNull);
    expect(s.characterState.resourceValues, before);
    expect(s.usedCombatActions, isEmpty);
    expect(find.text('Tiger requires Druid level 8.'), findsOneWidget);
  });

  testWidgets(
    'an ineligible loaded Tiger grants neither attacks nor Nimble Escape',
    (t) async {
      final c = druid(7);
      await lucky.show(t, c, tigerSession(c), SequenceDiceRoller([]), (_) {});
      final mode = t.widget<CombatModeView>(find.byType(CombatModeView));
      expect(mode.formArmourClass, isNull);
      expect(
        mode.character.weapons.any((w) => w.id == 'wild-shape-tiger'),
        isFalse,
      );
      expect(find.text('Nimble Escape'), findsNothing);
    },
  );

  testWidgets(
    'Tiger Rend rolls its original attack and critical dice without replacing character HP',
    (t) async {
      final c = druid();
      var s = tigerSession(c);
      final dice = SequenceDiceRoller([20, 1, 2, 3, 4]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await helpers.tap(
        t,
        find.byKey(const ValueKey('attack-attacks-weapon:wild-shape-tiger')),
      );
      expect(
        s.timeline.any((event) => event.title == 'Tiger Rend Attack: 25'),
        isTrue,
      );
      await helpers.tap(
        t,
        find.byKey(const ValueKey('damage-attacks-weapon:wild-shape-tiger')),
      );
      expect(s.timeline.first.title, 'Tiger Rend Critical Damage: 13');
      expect(dice.index, 5);
      expect(s.characterState.currentHp, 12);
      expect(s.characterState.temporaryHp, 8);
    },
  );

  testWidgets(
    'Nimble Escape cancellation is free; Disengage spends only Bonus Action and offers no Dash',
    (t) async {
      final c = druid();
      var s = tigerSession(c);
      final uses = s.characterState.resourceValues;
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(
        t,
        find.widgetWithText(OutlinedButton, 'Nimble Escape'),
      );
      expect(find.text('Dash'), findsNothing);
      await helpers.tap(t, find.text('Cancel'));
      expect(s.usedCombatActions, isEmpty);
      await helpers.tap(
        t,
        find.widgetWithText(OutlinedButton, 'Nimble Escape'),
      );
      await helpers.tap(t, find.text('Disengage'));
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.characterState.activeConditions, contains(disengagingCondition));
      expect(s.characterState.resourceValues, uses);
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Nimble Escape'),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'Nimble Escape Hide uses Tiger Stealth and ordinary DC fifteen guidance',
    (t) async {
      final c = druid().copyWith(skillProficiencies: {});
      var s = tigerSession(c);
      await lucky.show(t, c, s, SequenceDiceRoller([12]), (v) => s = v);
      await helpers.tap(
        t,
        find.widgetWithText(OutlinedButton, 'Nimble Escape'),
      );
      await helpers.tap(t, find.text('Hide'));
      expect(s.timeline.first.title, 'Nimble Escape · Hide · Stealth: 19');
      expect(s.usedCombatActions, {CombatActionCost.bonusAction});
      expect(s.timeline.first.detail, contains('Confirm hiding conditions'));
    },
  );

  testWidgets('a Tiger with Rogue two retains Cunning Action including Dash', (
    t,
  ) async {
    final c = druid().copyWith(level: 10, additionalClassLevels: {'Rogue': 2});
    await lucky.show(t, c, tigerSession(c), SequenceDiceRoller([]), (_) {});
    await helpers.tap(t, find.widgetWithText(OutlinedButton, 'Cunning Action'));
    expect(find.text('Dash'), findsOneWidget);
    await helpers.tap(t, find.text('Cancel'));
  });

  testWidgets(
    'Tiger form details and Nimble Escape fit phone width with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = druid();
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: CharacterOverview(
            character: c,
            initialSession: tigerSession(c),
            onCharacterChanged: (_) {},
            onSessionChanged: (_) {},
            diceRoller: SequenceDiceRoller([]),
          ),
        ),
      );
      await helpers.tap(t, find.byTooltip('Druid features'));
      await helpers.tap(t, find.text('View Wild Shape form'));
      await helpers.tap(t, find.text('Close'));
      await helpers.tap(
        t,
        find.widgetWithText(OutlinedButton, 'Nimble Escape'),
      );
      await helpers.tap(t, find.text('Cancel'));
      expect(t.takeException(), isNull);
    },
  );
}
