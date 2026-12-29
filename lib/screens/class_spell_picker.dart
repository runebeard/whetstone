import 'package:flutter/material.dart';
import '../content/warlock_spells.dart';
import '../models/spell.dart';

Future<String?> pickArcanum(
  BuildContext context,
  int tier,
) => showDialog<String>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text('Mystic Arcanum · Level $tier'),
    children: [
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Choose a Warlock spell. Cast it once per Long Rest using Mystic Arcanum.',
        ),
      ),
      for (final name in mysticArcanumOptions(tier))
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, name),
          child: Text(name),
        ),
      SimpleDialogOption(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
    ],
  ),
);

Future<Spell?> pickMasteredSpell(
  BuildContext context,
  int tier,
  List<Spell> options,
) => showDialog<Spell>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text('Spell Mastery · Level $tier'),
    children: [
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Confirm a Wizard spell from your spellbook with a casting time of one Action. You can cast it at its lowest level without a spell slot.',
        ),
      ),
      for (final spell in options)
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

Future<Spell?> pickSignatureSpell(
  BuildContext context,
  List<Spell> choices,
) => showDialog<Spell>(
  context: context,
  builder: (context) => SimpleDialog(
    title: const Text('Choose a Signature Spell'),
    children: [
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Choose a third-level Wizard spell from your spellbook. It stays prepared and has one free cast per Short or Long Rest.',
        ),
      ),
      for (final spell in choices)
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
