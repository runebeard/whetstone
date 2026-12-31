import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_biography.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/currency_purse.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/portable_vault_document.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'package:whetstone/widgets/character_import_dialog.dart';

void main() {
  test(
    'original manual and average Hit Point methods survive an advancement-era export',
    () {
      for (final (file, method) in [
        ('rowan-original-beta5.character.json', HitPointMethod.manual),
        ('original-quick-druid8-tiger.character.json', HitPointMethod.average),
        ('original-quick-ranger5.character.json', HitPointMethod.average),
      ]) {
        final raw = File('recovery/beta5-reference/$file').readAsStringSync();
        final doc = PortableCharacterDocument.decode(raw);
        final converted = PortableCharacterDocument.decode(doc.encode());
        expect(doc.character.hitPointMethod, method, reason: file);
        expect(converted.character.hitPointMethod, method, reason: file);
        final package = jsonDecode(raw) as Map<String, Object?>;
        final definition = package['character'] as Map<String, Object?>;
        expect(converted.character.maxHp, definition['maxHp'], reason: file);
        expect(
          converted.session.characterState.currentHp,
          doc.session.characterState.currentHp,
          reason: file,
        );
      }
    },
  );

  testWidgets('imported Wild Shape can record its missing duration', (
    tester,
  ) async {
    final doc = PortableCharacterDocument.decode(
      File(
        'recovery/beta5-reference/original-quick-druid8-tiger.character.json',
      ).readAsStringSync(),
    );
    var session = doc.session;
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: doc.character,
          initialSession: session,
          onCharacterChanged: (_) {},
          onSessionChanged: (next) => session = next,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Druid features'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set remaining Wild Shape time'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '72');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(session.characterState.wildShapeTurnsRemaining, 72);
    expect(session.characterState.wildShapeForm, 'Tiger');
    expect(session.formHitPoints?.current, 30);
    expect(
      session.characterState.resourceValues['whetstone:class:wild-shape'],
      2,
    );
  });

  test('manual legacy class retains counters without inventing Hit Dice', () {
    final package =
        jsonDecode(
              File(
                'recovery/beta5-reference/rowan-original-beta5.character.json',
              ).readAsStringSync(),
            )
            as Map<String, Object?>;
    final character = package['character'] as Map<String, Object?>;
    final session = package['session'] as Map<String, Object?>;
    final state = session['characterState'] as Map<String, Object?>;
    character['characterClass'] = 'Manual Class';
    character['classLevels'] = [
      {
        'classId': 'manual-class',
        'className': 'Manual Class',
        'level': character['level'],
      },
    ];
    character['resources'] = [
      {
        'id': 'custom-pool',
        'name': 'Custom pool',
        'maximum': 2,
        'initialValue': 2,
        'rechargePeriod': 'shortRest',
        'useKind': 'counter',
      },
    ];
    state['resourceValues'] = {'custom-pool': 1};
    state['hitDiceRemaining'] = 0;
    state['hitDiceRemainingBySize'] = <String, int>{};
    final doc = PortableCharacterDocument.fromJson(package);
    final recovered = PortableCharacterDocument.decode(doc.encode());
    expect(recovered.character.characterClass, 'Manual Class');
    expect(recovered.character.tracksHitDice, isFalse);
    expect(recovered.session.characterState.resourceValues['custom-pool'], 1);
    expect(
      RestPlan.availableHitDiceBySize(
        recovered.character,
        recovered.session.characterState,
      ),
      isEmpty,
    );
    final rest = RestPlan.forCharacter(
      character: recovered.character,
      currentState: recovered.session.characterState,
      type: RestType.shortRest,
    );
    expect(rest.updatedState.resourceValues['custom-pool'], 2);
    expect(
      RestPlan.availableHitDiceBySize(recovered.character, rest.updatedState),
      isEmpty,
    );

    state['hitDiceRemaining'] = 1;
    expect(
      () => PortableCharacterDocument.fromJson(package),
      throwsFormatException,
    );
  });

  test('original Druid restores Wild Shape HP and preserves owner HP', () {
    final source = File(
      'recovery/beta5-reference/original-quick-druid8-tiger.character.json',
    ).readAsStringSync();
    final doc = PortableCharacterDocument.decode(source);
    final imported = PortableCharacterDocument.decode(doc.encode());
    expect(imported.character.origin?.speciesId, 'dwarf');
    expect(imported.character.origin?.backgroundId, 'acolyte');
    expect(imported.character.primalOrder?.name, 'warden');
    expect(imported.character.subclasses['Druid'], 'Circle of the Land');
    expect(imported.character.knownWildShapeForms, contains('Tiger'));
    expect(
      imported.character.spells.where((spell) => spell.isOriginGrant),
      hasLength(3),
    );
    expect(imported.session.characterState.wildShapeForm, 'Tiger');
    expect(imported.session.characterState.wildShapeTurnsRemaining, isNull);
    expect(imported.session.formHitPoints?.current, 30);
    expect(imported.session.formCardStats?.armourClass, 13);
    expect(imported.session.characterState.currentHp, 59);
    expect(imported.session.characterState.temporaryHp, 8);
    expect(
      imported
          .session
          .characterState
          .resourceValues['whetstone:class:wild-shape'],
      2,
    );
  });
  test('original Quick Create Hunter converts and retains its build', () {
    final source = File(
      'recovery/beta5-reference/original-quick-ranger5.character.json',
    ).readAsStringSync();
    final doc = PortableCharacterDocument.decode(source);
    final converted = PortableCharacterDocument.decode(doc.encode());
    final hunter = converted.character;
    expect(hunter.subclasses['Ranger'], 'Hunter');
    expect(hunter.origin?.speciesId, 'orc');
    expect(hunter.origin?.backgroundId, 'criminal');
    expect(hunter.hasRangerArchery, isTrue);
    expect(hunter.hunterPrey?.name, 'colossusSlayer');
    expect(hunter.maxHp, 44);
    expect(hunter.armourClass, 16);
    expect(hunter.initiativeModifier, 7);
    expect(hunter.spells, hasLength(7));
    final longbow = hunter.weapons.singleWhere(
      (weapon) => weapon.name == 'Longbow',
    );
    expect(hunter.attackModifierFor(longbow), 9);
    expect(longbow.damageFormula, '1d8+4');
    expect(longbow.mastery?.name, 'slow');
    expect(longbow.ammunitionName, 'Arrow');
    expect(converted.session.characterState.currentHp, 44);
    expect(converted.session.characterState.resourceValues[spellSlotId(2)], 2);
  });
  test(
    'Vault restore converts paired original manual records and retains live state',
    () {
      final fixture =
          jsonDecode(
                File(
                  'recovery/beta5-reference/rowan-original-beta5.character.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final backup = {
        'format': PortableVaultDocument.format,
        'schemaVersion': PortableVaultDocument.currentSchemaVersion,
        'createdAt': '2026-11-29T00:00:00Z',
        'characters': {'rowan': fixture['character']},
        'sessions': {'rowan': fixture['session']},
      };
      final converted = PortableVaultDocument.fromJson(backup);
      final reopened = PortableVaultDocument.decode(converted.encode());
      expect(reopened.characters.keys, ['rowan']);
      expect(reopened.characters['rowan']?.characterClass, 'Ranger');
      final session = reopened.sessions['rowan']!;
      expect(session.characterState.currentHp, 41);
      expect(session.characterState.resourceValues[spellSlotId(2)], 2);
    },
  );
  test(
    'Vault restore rejects the entire backup if a record cannot be converted',
    () {
      final rowan =
          jsonDecode(
                File(
                  'recovery/beta5-reference/rowan-original-beta5.character.json',
                ).readAsStringSync(),
              )
              as Map<String, Object?>;
      final ranger =
          jsonDecode(
                File(
                  'recovery/beta5-reference/original-quick-ranger5.character.json',
                ).readAsStringSync(),
              )
              as Map<String, Object?>;
      ((ranger['character'] as Map<String, Object?>)['identity']
              as Map<String, Object?>)['ancestry'] =
          'Unsupported ancestry';
      final rangerId =
          (ranger['character'] as Map<String, Object?>)['id'] as String;
      final rangerName =
          (ranger['character'] as Map<String, Object?>)['name'] as String;
      final backup = {
        'format': PortableVaultDocument.format,
        'schemaVersion': PortableVaultDocument.currentSchemaVersion,
        'createdAt': '2026-12-06T00:00:00Z',
        'characters': {
          'rowan': rowan['character'],
          rangerId: ranger['character'],
        },
        'sessions': {'rowan': rowan['session'], rangerId: ranger['session']},
      };
      final review = PortableVaultDocument.reviewBackup(jsonEncode(backup));
      expect(review.restorable.characters.keys, ['rowan']);
      expect(review.restorable.sessions['rowan']!.characterState.currentHp, 41);
      expect(review.unsupportedDetails.keys, [rangerId]);
      expect(review.unsupportedDetails[rangerId], contains(rangerName));
      expect(
        () => PortableVaultDocument.fromJson(backup),
        throwsA(
          isA<FormatException>().having(
            (failure) => failure.message,
            'message',
            allOf(
              contains('Cannot restore $rangerName'),
              contains('Beta 5 character needs conversion'),
            ),
          ),
        ),
      );
      expect(
        () => PortableVaultDocument.fromJson({
          ...backup,
          'sessions': {'rowan': rowan['session']},
        }),
        throwsA(
          isA<FormatException>().having(
            (failure) => failure.message,
            'message',
            contains('matching live session data'),
          ),
        ),
      );
    },
  );
  final source = File(
    'recovery/beta5-reference/rowan-original-beta5.character.json',
  ).readAsStringSync();
  testWidgets('Import Character reviews and confirms the converted original', (
    tester,
  ) async {
    PortableCharacterDocument? imported;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                imported = await showDialog<PortableCharacterDocument>(
                  context: context,
                  builder: (_) => const CharacterImportDialog(),
                );
              },
              child: const Text('Open import'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open import'));
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('import-package-text'));
    final review = find.byKey(const ValueKey('review-character-package'));
    final data = jsonDecode(source) as Map<String, Object?>;
    final session = data['session'] as Map<String, Object?>;
    session['isInCombat'] = true;
    await tester.enterText(input, jsonEncode(data));
    await tester.pump();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('needs conversion for active combat'),
      findsOneWidget,
    );
    expect(imported, isNull);

    await tester.enterText(input, source);
    await tester.pump();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Review Import'), findsOneWidget);
    expect(find.text('Rowan'), findsOneWidget);
    expect(find.text('41 / 44'), findsOneWidget);
    expect(imported, isNull);
    final confirm = find.byKey(const ValueKey('confirm-character-import'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(imported?.character.name, 'Rowan');
    expect(imported?.session.characterState.resourceValues[spellSlotId(1)], 4);
  });
  test(
    'the original manually created Rowan imports and round-trips with original state',
    () {
      final data = jsonDecode(source) as Map<String, dynamic>;
      expect(
        data['schemaVersion'],
        PortableCharacterDocument.currentSchemaVersion,
      );
      expect(data['character']['name'], 'Rowan');
      expect(data['character']['classLevels'], isA<List>());
      final converted = PortableCharacterDocument.decode(source);
      final reopened = PortableCharacterDocument.decode(converted.encode());
      final character = reopened.character;
      final state = reopened.session.characterState;
      expect(character.name, 'Rowan');
      expect(character.characterClass, 'Ranger');
      expect(character.level, 5);
      expect(character.weapons.first.attackModifier, 4);
      expect(
        character.spells.map((spell) => spell.id),
        contains('hunters_mark'),
      );
      expect(state.currentHp, 41);
      expect(state.maxHp, 44);
      expect(state.pinnedActionKeys, contains('spell:hunters_mark'));
      expect(state.resourceValues, {spellSlotId(1): 4, spellSlotId(2): 2});
      expect(RestPlan.availableHitDiceBySize(character, state), {10: 5});
      expect(character.toJson(), isNot(contains('classLevels')));
      expect(
        File(
          'recovery/beta5-reference/rowan-original-beta5.character.json',
        ).readAsStringSync(),
        source,
      );
    },
  );
  test('manual conversion preserves spent spell slots and Hit Dice', () {
    final data = jsonDecode(source) as Map<String, Object?>;
    final session = data['session'] as Map<String, Object?>;
    final state = session['characterState'] as Map<String, Object?>;
    state['resourceValues'] = {'level_1_slots': 2, 'level_2_slots': 0};
    state['hitDiceRemaining'] = 3;
    state['hitDiceRemainingBySize'] = {'10': 3};
    final converted = PortableCharacterDocument.fromJson(data);
    final live = converted.session.characterState;
    expect(live.resourceValues, {spellSlotId(1): 2, spellSlotId(2): 0});
    expect(RestPlan.availableHitDiceBySize(converted.character, live), {10: 3});
  });

  test('manual conversion preserves the recorded owner walking Speed', () {
    final data = jsonDecode(source) as Map<String, Object?>;
    final character = data['character'] as Map<String, Object?>;
    final identity = character['identity'] as Map<String, Object?>;
    identity['speed'] = 35;
    final converted = PortableCharacterDocument.fromJson(data);
    expect(converted.character.baseWalkingSpeed, 35);
    identity['speed'] = -1;
    expect(
      () => PortableCharacterDocument.fromJson(data),
      throwsFormatException,
    );
  });

  test('manual conversion preserves the original biography text', () {
    final data = jsonDecode(source) as Map<String, Object?>;
    final character = data['character'] as Map<String, Object?>;
    final identity = character['identity'] as Map<String, Object?>;
    identity['pronouns'] = 'they/them';
    identity['backstory'] = 'Grew up near the coast.\nLater joined the guild.';
    final converted = PortableCharacterDocument.fromJson(data);
    final reopened = PortableCharacterDocument.decode(converted.encode());
    expect(
      reopened.character.biography.valueOf(BiographyField.pronouns),
      'they/them',
    );
    expect(
      reopened.character.biography.valueOf(BiographyField.backstory),
      identity['backstory'],
    );
  });

  test('conversion preserves the original coin purse as tracked coins', () {
    final data = jsonDecode(source) as Map<String, Object?>;
    final session = data['session'] as Map<String, Object?>;
    session['purse'] = {'gold': 3, 'electrum': 2, 'copper': 2};
    final converted = PortableCharacterDocument.fromJson(data);
    final reopened = PortableCharacterDocument.decode(converted.encode());
    final purse = CurrencyPurse.fromInventory(reopened.session.inventory);
    expect(purse.goldValue, '4.02 GP');
    expect(purse.count(CoinDenomination.electrum), BigInt.two);
    expect(purse.weight, closeTo(.14, .001));
  });

  test(
    'original gear notes, prices, links and equip status survive import',
    () {
      const gear = InventoryItem(
        id: 'gear-original-longbow',
        name: 'Longbow',
        quantity: 1,
        weightPerItem: 2,
        category: ItemCategory.equipment,
        cost: '50 GP',
        description: 'A gift from the archery guild.',
        equipped: true,
        linkedWeaponId: 'longbow',
      );
      final data = jsonDecode(source) as Map<String, Object?>;
      final session = data['session'] as Map<String, Object?>;
      session['inventory'] = [gear.toJson()];
      final imported = PortableCharacterDocument.fromJson(data);
      final reopened = PortableCharacterDocument.decode(imported.encode());
      expect(reopened.session.inventory.single.toJson(), gear.toJson());
    },
  );

  test('conversion stops when an unsupported value would be lost', () {
    final data = jsonDecode(source) as Map<String, Object?>;
    final session = data['session'] as Map<String, Object?>;
    session['purse'] = {'unknownCoin': 3};
    expect(
      () => PortableCharacterDocument.fromJson(data),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('unknown coin denomination'),
        ),
      ),
    );
  });
  test(
    'direct definition loading also rejects the original class-level shape clearly',
    () {
      final data = jsonDecode(source) as Map<String, dynamic>;
      expect(
        () => Character.fromJson(data['character'] as Map<String, Object?>),
        throwsFormatException,
      );
    },
  );
  test('recovery exports with the current multiclass map still round-trip', () {
    final c = seedCharacters.first.copyWith(
      characterClass: 'Ranger',
      level: 3,
      additionalClassLevels: {'Fighter': 1},
      subclasses: {},
    );
    final package = PortableCharacterDocument(
      character: c,
      session: CharacterSession.fromCharacter(c),
    );
    final reopened = PortableCharacterDocument.decode(package.encode());
    expect(reopened.character.additionalClassLevels, {'Fighter': 1});
    expect(reopened.character.levelInClass('Ranger'), 2);
  });
}
