import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/persistence/portable_vault_document.dart';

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
  test(
    'the original Beta 5 export is recognized before incompatible nested resource parsing',
    () {
      final data = jsonDecode(source) as Map<String, dynamic>;
      expect(
        data['schemaVersion'],
        PortableCharacterDocument.currentSchemaVersion,
      );
      expect(data['character']['name'], 'Rowan');
      expect(data['character']['classLevels'], isA<List>());
      expect(
        () => PortableCharacterDocument.decode(source),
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
