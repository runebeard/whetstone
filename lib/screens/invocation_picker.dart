import 'package:flutter/material.dart';
import '../content/origin_spell_metadata.dart';
import '../content/warlock_invocations.dart';
import '../models/ability.dart';
import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/feature.dart';
import '../models/spell.dart';

mixin InvocationPicker<T extends StatefulWidget> on State<T> {
  Character get character;

  Future<Feature?> chooseInvocationFeature(WarlockInvocation invocation) async {
    if (invocation.requiresOriginFeat) {
      final feat = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Lessons of the First Ones · Origin Feat'),
          children: [
            for (final id in availableWarlockLessonFeats(character))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, id),
                child: Text(originFeats[id]!),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted ||
          feat == null ||
          !availableWarlockLessonFeats(character).contains(feat)) {
        return null;
      }
      if (feat == 'magicInitiate') return chooseLessonMagicInitiate();
      if (!warlockLessonTrainingFeats.contains(feat)) {
        return warlockLessonFeature(feat);
      }
      final choices = <String>[];
      for (var i = 0; i < 3; i++) {
        final available = warlockLessonTrainingOptions(character, feat);
        final choice = await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(
              '${originFeats[feat]} · Choose proficiency ${i + 1} of 3',
            ),
            children: [
              for (final option in available.entries)
                if (!choices.contains(option.key))
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, option.key),
                    child: Text(option.value),
                  ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
        if (!mounted || choice == null) return null;
        choices.add(choice);
      }
      final feature = warlockLessonFeature(feat, choices: choices);
      return eligibleWarlockLessonFeature(character, feature) ? feature : null;
    }
    if (!invocation.requiresCantrip) return invocation.feature;
    final spell = await showDialog<Spell>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${invocation.label} · Choose Warlock cantrip'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm the selected cantrip is known as a Warlock spell. Choose a different eligible cantrip each time you gain this invocation.',
            ),
          ),
          for (final spell in invocationCantripOptions(character, invocation))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, spell),
              child: Text(spell.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        spell == null ||
        !invocationCantripOptions(
          character,
          invocation,
        ).any((candidate) => candidate.id == spell.id)) {
      return null;
    }
    return invocation.forCantrip(spell);
  }

  Future<Feature?> chooseLessonMagicInitiate() async {
    final choices = await chooseMagicInitiateOptions(
      context,
      availableLessonMagicClasses(character),
    );
    if (!mounted || choices == null) return null;
    final feature = warlockLessonFeature('magicInitiate', choices: choices);
    return eligibleWarlockLessonFeature(character, feature) ? feature : null;
  }

  Future<WarlockInvocation?> pickWarlockInvocation(
    String title,
    Iterable<WarlockInvocation> choices,
  ) => showDialog<WarlockInvocation>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final choice in choices)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, choice),
            child: Text(choice.label),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

Future<List<String>?> chooseMagicInitiateOptions(
  BuildContext context,
  Set<String> lists,
) async {
  Future<String?> pickLessonMagicOption(
    String title,
    Map<String, String> options,
  ) => showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final option in options.entries)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, option.key),
            child: Text(option.value),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  final list = await pickLessonMagicOption('Magic Initiate · Spell List', {
    for (final item in lists) item: item,
  });
  if (!context.mounted || list == null) return null;
  final ability = await pickLessonMagicOption(
    'Magic Initiate · Casting Ability',
    {
      for (final ability in [
        Ability.intelligence,
        Ability.wisdom,
        Ability.charisma,
      ])
        ability.name: ability.label,
    },
  );
  if (!context.mounted || ability == null) return null;
  final names = <String>[];
  for (var i = 0; i < 3; i++) {
    final spell = await pickLessonMagicOption(
      i == 2
          ? 'Magic Initiate · Level 1 Spell'
          : 'Magic Initiate · Cantrip ${i + 1}',
      {
        for (final entry in originSpellMetadata.entries)
          if (entry.value['level'] == (i == 2 ? 1 : 0) &&
              (entry.value['classes'] as List).contains(list) &&
              !names.contains(entry.key))
            entry.key: entry.key,
      },
    );
    if (!context.mounted || spell == null) return null;
    names.add(spell);
  }
  return [list, ability, ...names];
}
