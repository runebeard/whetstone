import 'dart:convert';
import 'dart:io';

// Run from the repository root. The input is data exported by the original
// APK in our isolated test emulator, not decompiled Flutter source.
void main() {
  final document =
      jsonDecode(
            File(
              'recovery/beta5-reference/original-installed-srd-packs.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final pack =
      document['packs']['whetstone-dnd-2024-srd'] as Map<String, dynamic>;
  final classes = {
    for (final c in pack['rulesets'][0]['classes'] as List)
      c['id'] as String: c['name'] as String,
  };
  final entries = <String, Map<String, Object?>>{};
  for (final s in pack['spells'] as List) {
    final name = s['name'] as String;
    if (entries.containsKey(name) || s['ritualOnly'] == true) {
      throw StateError('Duplicate or unsupported ritual-only entry: $name');
    }
    final level = s['level'] as int;
    if (level < 0 || level > 9) throw StateError('Invalid level: $name');
    final components = (s['components'] as List).cast<String>().join(', ');
    final material = s['material'] as String?;
    entries[name] = {
      'level': level,
      'classes': [
        for (final id in s['classIds'] as List)
          classes[id] ?? (throw StateError('Unknown class $id for $name')),
      ],
      'castingTime': s['castingTime'] as String,
      'range': s['range'] as String,
      'components': material == null || material.isEmpty
          ? components
          : '$components ($material)',
      'duration': s['duration'] as String,
      'concentration': s['concentration'] as bool,
      'ritual': s['ritual'] as bool,
      'school': s['school'] as String,
      'description': s['description'] as String,
      'higherLevelDescription': s['higherLevelDescription'] as String?,
      'cantripUpgradeDescription': s['cantripUpgradeDescription'] as String?,
    };
  }
  if (entries.length != 339) throw StateError('Unexpected source spell count');
  final sorted = {for (final n in entries.keys.toList()..sort()) n: entries[n]};
  File('lib/content/beta5_spell_reference_data.dart').writeAsStringSync(
    '// Generated from the original Beta 5 bundled SRD.\n'
    '// See recovery/BETA5-SPELL-REFERENCE.md for provenance and attribution.\n'
    '// Regenerate with dart scripts/generate_beta5_spell_reference.dart.\n'
    'const Map<String, Map<String, Object?>> beta5SpellReferenceData = '
    '${const JsonEncoder.withIndent('  ').convert(sorted)};\n',
  );
  final formatting = Process.runSync(Platform.resolvedExecutable, [
    'format',
    'lib/content/beta5_spell_reference_data.dart',
  ]);
  if (formatting.exitCode != 0) throw StateError('${formatting.stderr}');
  stdout.writeln('Generated ${entries.length} original spell references.');
}
