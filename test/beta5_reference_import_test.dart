import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/rest.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/portable_vault_document.dart';
import 'package:whetstone/widgets/character_import_dialog.dart';

void main() {
  test(
    'original Quick Create export with structured feats and choices still requires conversion',
    () {
      final text = File(
        'recovery/beta5-reference/original-quick-ranger5.character.json',
      ).readAsStringSync();
      expect(
        () => PortableCharacterDocument.decode(text),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Beta 5 character needs conversion'),
          ),
        ),
      );
    },
  );
  test(
    'Vault restore rejects Beta 5 character data before accepting live-state records',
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
      expect(
        () => PortableVaultDocument.fromJson(backup),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Beta 5 character needs conversion'),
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
    session['purse'] = {'gold': 1};
    await tester.enterText(input, jsonEncode(data));
    await tester.pump();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('needs conversion for a nonempty coin purse'),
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

  test('conversion stops when an unsupported value would be lost', () {
    final data = jsonDecode(source) as Map<String, Object?>;
    final session = data['session'] as Map<String, Object?>;
    session['purse'] = {'gold': 3};
    expect(
      () => PortableCharacterDocument.fromJson(data),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('coin purse'),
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
