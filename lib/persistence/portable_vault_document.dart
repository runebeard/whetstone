import 'dart:convert';

import '../models/character.dart';
import '../models/character_session.dart';
import 'beta5_manual_character.dart';
import 'portable_character_document.dart';

class UnsupportedPortableVaultVersion implements Exception {
  final int version;

  const UnsupportedPortableVaultVersion(this.version);

  @override
  String toString() => 'Unsupported Soulsmith Vault version: $version';
}

class PortableVaultDocument {
  static const format = 'whetstone-vault';
  static const currentSchemaVersion = 1;

  final DateTime createdAt;
  final Map<String, Character> characters;
  final Map<String, CharacterSession> sessions;

  const PortableVaultDocument({
    required this.createdAt,
    required this.characters,
    required this.sessions,
  });

  Map<String, Object> toJson() {
    return {
      'format': format,
      'schemaVersion': currentSchemaVersion,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'characters': characters.map(
        (id, character) => MapEntry(id, character.toJson()),
      ),
      'sessions': sessions.map((id, session) => MapEntry(id, session.toJson())),
    };
  }

  String encode({bool pretty = false}) {
    return pretty
        ? const JsonEncoder.withIndent('  ').convert(toJson())
        : jsonEncode(toJson());
  }

  factory PortableVaultDocument.decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('The backup must contain a JSON object.');
    }
    return PortableVaultDocument.fromJson(decoded);
  }

  factory PortableVaultDocument.fromJson(Map<String, Object?> json) {
    if (json['format'] != format) {
      throw const FormatException('This is not a Soulsmith Vault backup.');
    }
    final version = json['schemaVersion'];
    if (version != currentSchemaVersion) {
      throw UnsupportedPortableVaultVersion(version is int ? version : -1);
    }
    final createdAtSource = json['createdAt'];
    final charactersJson = json['characters'];
    final sessionsJson = json['sessions'];
    if (createdAtSource is! String ||
        charactersJson is! Map<String, Object?> ||
        sessionsJson is! Map<String, Object?>) {
      throw const FormatException('The Vault backup is incomplete.');
    }

    _validateMatchingIds(charactersJson, sessionsJson);
    final characters = <String, Character>{};
    final sessions = <String, CharacterSession>{};
    for (final entry in charactersJson.entries) {
      try {
        final (character, session) = PortableCharacterDocument.decodeRecords(
          entry.value,
          sessionsJson[entry.key],
        );
        characters[entry.key] = character;
        sessions[entry.key] = session;
      } on UnsupportedBeta5CharacterData catch (failure) {
        final record = entry.value as Map<String, Object?>;
        final name = switch (record['name']) {
          final String value when value.trim().isNotEmpty => value,
          _ => entry.key,
        };
        throw UnsupportedBeta5CharacterData(
          'Cannot restore $name from this Vault backup. ${failure.message}',
        );
      }
    }
    validate(characters, sessions);
    return PortableVaultDocument(
      createdAt: DateTime.parse(createdAtSource),
      characters: characters,
      sessions: sessions,
    );
  }

  static void validate(
    Map<String, Character> characters,
    Map<String, CharacterSession> sessions,
  ) {
    _validateMatchingIds(characters, sessions);
    for (final entry in characters.entries) {
      if (entry.key != entry.value.id) {
        throw const FormatException('A character backup identity is invalid.');
      }
      PortableCharacterDocument.validate(entry.value, sessions[entry.key]!);
    }
  }

  static void _validateMatchingIds(
    Map<String, Object?> characters,
    Map<String, Object?> sessions,
  ) {
    if (characters.length != sessions.length ||
        !characters.keys.every(sessions.containsKey)) {
      throw const FormatException(
        'Every backed-up character must have matching live session data.',
      );
    }
  }
}
