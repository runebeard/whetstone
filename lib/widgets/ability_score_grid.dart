import 'package:flutter/material.dart';

import '../models/ability.dart';
import '../models/character.dart';
import 'ability_score_tile.dart';

class AbilityScoreGrid extends StatelessWidget {
  final Character character;
  final ValueChanged<Ability>? onAbilityLongPress;

  const AbilityScoreGrid({
    super.key,
    required this.character,
    this.onAbilityLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
      1.0,
      4.0,
    );
    final narrow = MediaQuery.sizeOf(context).width < 500;
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: narrow ? 2 : 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.95,
        mainAxisExtent: narrow || scale > 1 ? 110 * scale : null,
      ),
      children: [
        for (final ability in Ability.values)
          AbilityScoreTile(
            ability: ability,
            score: character.scoreFor(ability),
            modifier: character.abilityModifierFor(ability),
            onLongPress: onAbilityLongPress == null
                ? null
                : () => onAbilityLongPress!(ability),
          ),
      ],
    );
  }
}
