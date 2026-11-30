import 'dart:convert';
import 'dart:io';

// Run from the repository root against the retained original APK export.
void main() {
  final source = jsonDecode(
    File(
      'recovery/beta5-reference/original-installed-srd-packs.json',
    ).readAsStringSync(),
  );
  final entries = <String, Map<String, dynamic>>{};
  for (final weapon
      in source['packs']['whetstone-dnd-2024-srd']['weapons'] as List) {
    final data = Map<String, dynamic>.from(weapon as Map);
    final name = data['name'] as String;
    if (entries.containsKey(name)) throw StateError('Duplicate weapon: $name');
    entries[name] = data;
  }
  if (entries.length != 39) throw StateError('Unexpected source weapon count');
  final sorted = {
    for (final name in entries.keys.toList()..sort()) name: entries[name],
  };
  const output = 'lib/content/beta5_weapon_reference_data.dart';
  File(output).writeAsStringSync(
    '// Generated from the original Beta 5 bundled SRD.\n'
    '// See recovery/BETA5-WEAPON-REFERENCE.md for provenance and attribution.\n'
    '// Regenerate with dart scripts/generate_beta5_weapon_reference.dart.\n'
    'const Map<String, Map<String, Object?>> beta5WeaponReferenceData = '
    '${const JsonEncoder.withIndent('  ').convert(sorted)};\n',
  );
  final result = Process.runSync(Platform.resolvedExecutable, [
    'format',
    output,
  ]);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
  stdout.writeln('Generated ${entries.length} original weapon references.');
}
