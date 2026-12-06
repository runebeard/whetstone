import 'dart:convert';

import '../models/character.dart';
import '../models/built_in_class.dart';
import '../models/character_session.dart';
import '../models/turn_movement.dart';
import 'beta5_manual_character.dart';

class UnsupportedPortableCharacterVersion implements Exception {
  final int version;

  const UnsupportedPortableCharacterVersion(this.version);

  @override
  String toString() => 'Unsupported Soulsmith character version: $version';
}

class PortableCharacterDocument {
  static const format = 'whetstone-character';
  static const currentSchemaVersion = 1;

  final Character character;
  final CharacterSession session;

  const PortableCharacterDocument({
    required this.character,
    required this.session,
  });

  Map<String, Object> toJson() {
    return {
      'format': format,
      'schemaVersion': currentSchemaVersion,
      'character': character.toJson(),
      'session': session.toJson(),
    };
  }

  String encode({bool pretty = false}) {
    return pretty
        ? const JsonEncoder.withIndent('  ').convert(toJson())
        : jsonEncode(toJson());
  }

  factory PortableCharacterDocument.decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('The package must contain a JSON object.');
    }
    return PortableCharacterDocument.fromJson(decoded);
  }

  factory PortableCharacterDocument.fromJson(Map<String, Object?> json) {
    if (json['format'] != format) {
      throw const FormatException('This is not a Soulsmith character package.');
    }
    final version = json['schemaVersion'];
    if (version != currentSchemaVersion) {
      throw UnsupportedPortableCharacterVersion(version is int ? version : -1);
    }
    final (character, session) = decodeRecords(
      json['character'],
      json['session'],
    );
    validate(character, session);
    return PortableCharacterDocument(character: character, session: session);
  }

  static (Character, CharacterSession) decodeRecords(
    Object? characterJson,
    Object? sessionJson,
  ) {
    if (characterJson is! Map<String, Object?> ||
        sessionJson is! Map<String, Object?>) {
      throw const FormatException('Character or session data is missing.');
    }

    return characterJson.containsKey('classLevels')
        ? decodeBeta5ManualCharacter(characterJson, sessionJson)
        : (
            Character.fromJson(characterJson),
            CharacterSession.fromJson(sessionJson),
          );
  }

  static void validate(Character character, CharacterSession session) {
    if (character.id.trim().isEmpty ||
        character.name.trim().isEmpty ||
        character.characterClass.trim().isEmpty ||
        character.level < 1) {
      throw const FormatException('The character identity is incomplete.');
    }
    final state = session.characterState;
    final speed = character.walkingSpeedOverride;
    if (speed != null && (speed < 0 || speed > TurnMovement.limit)) {
      throw const FormatException('The base walking Speed is invalid.');
    }
    final classes = character.additionalClassLevels;
    final primary = BuiltInClass.named(character.characterClass);
    if (character.subclasses.entries.any(
      (entry) =>
          BuiltInClass.named(entry.key)?.basicRulesSubclass != entry.value ||
          character.levelInClass(entry.key) < 3,
    )) {
      throw const FormatException('The subclass selection is invalid.');
    }
    if (classes.isNotEmpty &&
        (primary == null ||
            classes.values.fold(0, (total, levels) => total + levels) >=
                character.level ||
            classes.entries.any(
              (entry) =>
                  entry.value < 1 ||
                  BuiltInClass.named(entry.key)?.label != entry.key ||
                  entry.key == primary.label,
            ))) {
      throw const FormatException('The class level allocation is invalid.');
    }
    final concentrationSlotLevel = state.concentrationSlotLevel;
    final concentrationTurns = state.concentrationTurnsRemaining;
    if (state.maxHp < 1 ||
        state.currentHp < 0 ||
        state.currentHp > state.maxHp ||
        state.temporaryHp < 0 ||
        (state.wildShapeTurnsRemaining != null &&
            (state.wildShapeForm == null ||
                state.wildShapeTurnsRemaining! < 1)) ||
        state.legacyHitDiceSpent < 0 ||
        state.hitDiceSpentBySize.entries.any(
          (entry) =>
              !const {6, 8, 10, 12}.contains(entry.key) || entry.value < 0,
        ) ||
        state.relentlessRageAttempts < 0 ||
        (concentrationTurns != null &&
            (concentrationTurns < 1 || state.concentrationSpellId == null)) ||
        (concentrationSlotLevel != null &&
            (state.concentrationSpellId == null ||
                concentrationSlotLevel < 1 ||
                concentrationSlotLevel > 9)) ||
        state.deathSaveSuccesses < 0 ||
        state.deathSaveSuccesses > 3 ||
        state.deathSaveFailures < 0 ||
        state.deathSaveFailures > 3 ||
        state.resourceValues.values.any((value) => value < 0)) {
      throw const FormatException('The live character state is invalid.');
    }
    final inventory = [...session.inventory, ...session.archivedInventory];
    if (inventory.any(
      (item) =>
          item.name.trim().isEmpty ||
          item.quantity < 0 ||
          item.weightPerItem < 0,
    )) {
      throw const FormatException('The inventory contains invalid items.');
    }
  }
}
