enum SpellLightKind {
  light('Light', true, 20),
  daylightPoint('Daylight · Point', false, 60),
  daylightObject('Daylight · Object', true, 60);

  const SpellLightKind(this.label, this.canCover, this.radius);

  final String label;
  final bool canCover;
  final int radius;
}

class SpellLight {
  final SpellLightKind kind;
  final String target;
  final String color;
  final bool covered;
  final int turns;

  const SpellLight({
    required this.kind,
    required this.target,
    required this.turns,
    this.color = '',
    this.covered = false,
  });

  String get key => '${kind.name}:${target.toLowerCase()}';
  String get label =>
      '${kind.label} · $target'
      '${color.isEmpty ? '' : ' · $color'}';
  String get illumination => covered
      ? 'Covered · Light blocked'
      : '${kind == SpellLightKind.light ? 'Bright Light' : 'Sunlight'} '
            '${kind.radius} ft. · Dim Light another ${kind.radius} ft.';

  SpellLight copyWith({bool? covered, int? turns}) => SpellLight(
    kind: kind,
    target: target,
    color: color,
    covered: covered ?? this.covered,
    turns: turns ?? this.turns,
  );

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'target': target,
    if (color.isNotEmpty) 'color': color,
    if (covered) 'covered': true,
    'turns': turns,
  };

  static SpellLight? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = SpellLightKind.values
        .where((k) => k.name == json['kind'])
        .firstOrNull;
    final target = json['target'];
    final color = json['color'] ?? '';
    final turns = json['turns'];
    if (kind == null ||
        target is! String ||
        target.trim().isEmpty ||
        target.length > 60 ||
        color is! String ||
        color.length > 30 ||
        turns is! int ||
        turns < 1 ||
        turns > 1200) {
      return null;
    }
    return SpellLight(
      kind: kind,
      target: target.trim(),
      color: kind == SpellLightKind.light ? color.trim() : '',
      turns: turns,
      covered: kind.canCover && json['covered'] == true,
    );
  }
}
