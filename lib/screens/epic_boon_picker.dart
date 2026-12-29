import 'package:flutter/material.dart';
import '../content/epic_boon_grants.dart';
import '../models/ability.dart';
import '../models/character.dart';
import '../models/epic_boon.dart';

Future<({EpicBoon boon, Ability ability})?> pickEpicBoon(
  BuildContext context,
  Character character,
) async {
  final choices = availableEpicBoons(character);
  if (choices.isEmpty) return null;
  final boon = await showDialog<EpicBoon>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Choose Epic Boon'),
      children: [
        for (final boon in choices)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, boon),
            child: Text(boon.label),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
  if (!context.mounted ||
      boon == null ||
      !availableEpicBoons(character).contains(boon)) {
    return null;
  }
  final ability = await showDialog<Ability>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(boon.label),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${boon.guidance}\n\nIncrease one eligible ability score by 1.',
          ),
        ),
        for (final ability in eligibleEpicBoonAbilities(character, boon))
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ability),
            child: Text(
              '${ability.label} · ${character.scoreFor(ability)} → ${character.scoreFor(ability) + 1}',
            ),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
  if (!context.mounted ||
      ability == null ||
      !availableEpicBoons(character).contains(boon) ||
      !eligibleEpicBoonAbilities(character, boon).contains(ability)) {
    return null;
  }
  return (boon: boon, ability: ability);
}
