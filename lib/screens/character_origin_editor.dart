import 'package:flutter/material.dart';
import '../models/ability.dart';
import '../models/character_origin.dart';
import '../models/skill.dart';
import '../content/origin_equipment.dart';
import '../content/origin_spell_metadata.dart';

class CharacterOriginEditor extends StatefulWidget {
  final String characterClass;
  final CharacterOrigin? initial;
  final bool existingCharacter;
  final Set<String> classSkills;
  const CharacterOriginEditor({
    super.key,
    required this.characterClass,
    this.initial,
    this.existingCharacter = false,
    this.classSkills = const {},
  });
  @override
  State<CharacterOriginEditor> createState() => _CharacterOriginEditorState();
}

class _CharacterOriginEditorState extends State<CharacterOriginEditor> {
  final form = GlobalKey<FormState>();
  String species = '',
      background = '',
      equipment = '',
      backgroundEquipment = '';
  final bonuses = <Ability, int>{};
  final choices = <String, String>{};
  final languages = <String>['', ''];
  bool managed = true;
  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    managed = initial?.managedGrants ?? !widget.existingCharacter;
    if (initial != null) {
      species = initial.speciesId;
      background = initial.backgroundId;
      equipment = initial.classEquipment;
      backgroundEquipment = initial.backgroundEquipment;
      bonuses.addAll(initial.abilityBonuses);
      choices.addAll(initial.choices);
      for (var i = 0; i < initial.languages.length && i < 2; i++) {
        languages[i] = initial.languages[i];
      }
    }
  }

  CharacterOrigin get selection => CharacterOrigin(
    speciesId: species,
    backgroundId: background,
    abilityBonuses: {...bonuses},
    choices: {...choices},
    languages: [...languages],
    equipmentClass: widget.characterClass,
    classEquipment: equipment,
    backgroundEquipment: backgroundEquipment,
    managedGrants: managed,
    recordedOnly: widget.existingCharacter,
  );
  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
  Widget choose(
    String id,
    String label,
    Map<String, String> options, {
    void Function(String)? changed,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      key: ValueKey(
        'origin-$id:$species:$background:${choices['humanFeat']}:${choices['human.magicClass']}',
      ),
      isExpanded: true,
      initialValue: options.containsKey(choices[id]) ? choices[id] : null,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in options.entries)
          DropdownMenuItem(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) => v == null ? 'Choose $label' : null,
      onChanged: (v) {
        if (v != null) {
          setState(() {
            choices[id] = v;
            changed?.call(v);
          });
        }
      },
    ),
  );
  Widget choiceList(String id, String label, List<String> values) =>
      choose(id, label, {for (final v in values) v: v});
  Widget castingAbility(String prefix, String label) => choose(
    '$prefix.ability',
    label,
    {
      for (final a in [Ability.intelligence, Ability.wisdom, Ability.charisma])
        a.name: a.label,
    },
  );
  void save() {
    if (!form.currentState!.validate()) return;
    final error = selection.validate();
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(context, selection);
  }

  @override
  Widget build(BuildContext context) {
    final bg = originBackgrounds[background];
    final snapshot = selection;
    final originSkills = <String>{...?bg?.skills, ...widget.classSkills};
    final allTools = [
      ...artisanTools,
      ...musicalInstruments,
      ...gamingSets,
      'Disguise Kit',
      'Forgery Kit',
      'Herbalism Kit',
      'Navigator’s Tools',
      'Poisoner’s Kit',
      'Thieves’ Tools',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Species & origin')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            key: const ValueKey('save-origin'),
            onPressed: save,
            child: Text(
              widget.existingCharacter
                  ? 'Record origin'
                  : 'Use these origin choices',
            ),
          ),
        ),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.existingCharacter
                  ? 'Record your origin without adding ability bonuses, HP, skills or starting items again. Existing character values remain as entered.'
                  : 'Choose your origin and starting gear. Background bonuses are added to the ability scores in the character creator. Starting items are granted once, when this character is first saved.',
            ),
            heading('Species'),
            DropdownButtonFormField<String>(
              key: const ValueKey('origin-species'),
              isExpanded: true,
              initialValue: species.isEmpty ? null : species,
              decoration: const InputDecoration(labelText: 'Species'),
              items: [
                for (final s in originSpecies.entries)
                  DropdownMenuItem(value: s.key, child: Text(s.value)),
              ],
              validator: (v) => v == null ? 'Choose a species' : null,
              onChanged: (v) => setState(() {
                species = v ?? '';
                choices.removeWhere(
                  (k, _) =>
                      k == 'lineage' ||
                      k == 'size' ||
                      k == 'speciesAbility' ||
                      k == 'speciesSkill' ||
                      k == 'humanFeat' ||
                      k.startsWith('human.'),
                );
              }),
            ),
            const SizedBox(height: 12),
            if (speciesLineages[species] case final list?)
              choiceList('lineage', 'Lineage or ancestry', list),
            if (['human', 'tiefling'].contains(species))
              choiceList('size', 'Size', ['Small', 'Medium']),
            if (['elf', 'gnome', 'tiefling'].contains(species))
              choose('speciesAbility', 'Species spellcasting ability', {
                for (final a in [
                  Ability.intelligence,
                  Ability.wisdom,
                  Ability.charisma,
                ])
                  a.name: a.label,
              }),
            if (['human', 'elf'].contains(species))
              choose(
                'speciesSkill',
                species == 'elf' ? 'Keen Senses skill' : 'Human skill',
                {
                  for (final s in standardSkills)
                    if (!originSkills.contains(s.id) &&
                        (species != 'elf' ||
                            [
                              'insight',
                              'perception',
                              'survival',
                            ].contains(s.id)))
                      s.id: s.name,
                },
              ),
            if (species == 'human')
              choose(
                'humanFeat',
                'Additional Human Origin feat',
                {
                  for (final f in originFeats.entries)
                    if (f.key != bg?.feat || f.key == 'magicInitiate')
                      f.key: f.value,
                },
                changed: (_) =>
                    choices.removeWhere((k, _) => k.startsWith('human.')),
              ),
            if (species.isNotEmpty)
              Text(
                '${snapshot.size} · Speed ${snapshot.speed} feet · Darkvision ${snapshot.darkvision} feet${snapshot.resistances.isEmpty ? '' : '\nResistance: ${snapshot.resistances.join(', ')}'}',
              ),
            heading('Background'),
            DropdownButtonFormField<String>(
              key: const ValueKey('origin-background'),
              isExpanded: true,
              initialValue: background.isEmpty ? null : background,
              decoration: const InputDecoration(labelText: 'Background'),
              items: [
                for (final b in originBackgrounds.entries)
                  DropdownMenuItem(value: b.key, child: Text(b.value.name)),
              ],
              validator: (v) => v == null ? 'Choose a background' : null,
              onChanged: (v) => setState(() {
                background = v ?? '';
                bonuses.clear();
                for (final a
                    in originBackgrounds[background]?.abilities ??
                        <Ability>[]) {
                  bonuses[a] = 1;
                }
                choices.removeWhere(
                  (k, _) =>
                      k.startsWith('background.') || k == 'backgroundTool',
                );
              }),
            ),
            if (bg != null) ...[
              Text(
                'Skills: ${bg.skills.map((id) => standardSkills.firstWhere((s) => s.id == id).name).join(', ')}\nOrigin feat: ${originFeats[bg.feat]}${bg.magicClass == null ? '' : ' (${bg.magicClass})'}',
              ),
              const SizedBox(height: 12),
              const Text(
                'Background increases: +2 and +1, or +1 to each listed ability. Final scores cannot exceed 20 at creation.',
              ),
              for (final a in bg.abilities)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('origin-bonus-${a.name}:$background'),
                    initialValue: bonuses[a] ?? 0,
                    decoration: InputDecoration(labelText: '${a.label} bonus'),
                    items: [
                      for (var n = 0; n <= 2; n++)
                        DropdownMenuItem(value: n, child: Text('+$n')),
                    ],
                    onChanged: (v) => setState(() => bonuses[a] = v ?? 0),
                  ),
                ),
              if (bg.tool == 'Gaming Set')
                choiceList(
                  'backgroundTool',
                  'Gaming set proficiency',
                  gamingSets,
                )
              else
                Text('Tool proficiency: ${bg.tool}'),
              if (snapshot.needsBackgroundToolReplacement)
                choiceList(
                  'backgroundToolReplacement',
                  'Replacement background tool (Rogue already grants Thieves’ Tools)',
                  originToolChoices
                      .where((t) => t != 'Thieves’ Tools')
                      .toList(),
                ),
            ],
            heading('Origin feat choices'),
            for (final slot in snapshot.featSlots.entries) ...[
              Text(
                '${slot.key == 'background' ? 'Background' : 'Human'}: ${originFeats[slot.value]}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(originFeatGuidance[slot.value] ?? ''),
              const SizedBox(height: 12),
              if (slot.value == 'magicInitiate') ...[
                if (slot.key == 'human')
                  choose(
                    '${slot.key}.magicClass',
                    'Magic Initiate class',
                    {
                      for (final c in ['Cleric', 'Druid', 'Wizard'])
                        if (c != bg?.magicClass) c: c,
                    },
                    changed: (_) {
                      for (var n = 1; n <= 3; n++) {
                        choices.remove('${slot.key}.spell$n');
                      }
                    },
                  ),
                castingAbility(
                  slot.key,
                  '${slot.key == 'background' ? 'Background' : 'Human'} Magic Initiate ability',
                ),
                for (var n = 1; n <= 3; n++)
                  choose(
                    '${slot.key}.spell$n',
                    '${slot.key == 'background' ? 'Background' : 'Human'} ${n == 3 ? 'level-1 spell' : 'cantrip $n'}',
                    {
                      for (final s in originSpellMetadata.entries)
                        if (s.value['level'] == (n == 3 ? 1 : 0) &&
                            (s.value['classes'] as List).contains(
                              snapshot.magicClassFor(slot.key),
                            ))
                          s.key: s.key,
                    },
                  ),
              ],
              if (['skilled', 'crafter', 'musician'].contains(slot.value))
                for (var n = 1; n <= 3; n++)
                  choose(
                    '${slot.key}.training$n',
                    '${originFeats[slot.value]} proficiency $n',
                    {
                      if (slot.value == 'skilled') ...{
                        for (final s in standardSkills)
                          if (!originSkills.contains(s.id) &&
                              s.id != choices['speciesSkill'])
                            'skill:${s.id}': s.name,
                        for (final t in allTools) 'tool:$t': t,
                      } else
                        for (final t
                            in slot.value == 'crafter'
                                ? artisanTools
                                : musicalInstruments)
                          t: t,
                    },
                  ),
            ],
            heading('Languages'),
            const Text('Common, plus two different standard languages.'),
            for (var n = 0; n < 2; n++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('origin-language-$n'),
                  isExpanded: true,
                  initialValue: languages[n].isEmpty ? null : languages[n],
                  decoration: InputDecoration(
                    labelText: 'Additional language ${n + 1}',
                  ),
                  items: [
                    for (final l in standardOriginLanguages)
                      DropdownMenuItem(value: l, child: Text(l)),
                  ],
                  validator: (v) => v == null ? 'Choose a language' : null,
                  onChanged: (v) => setState(() => languages[n] = v ?? ''),
                ),
              ),
            if (widget.characterClass == 'Bard' ||
                widget.characterClass == 'Monk') ...[
              heading('Class tool training'),
              for (
                var n = 1;
                n <= (widget.characterClass == 'Bard' ? 3 : 1);
                n++
              )
                choiceList(
                  'classTool$n',
                  'Class tool proficiency $n',
                  widget.characterClass == 'Bard'
                      ? musicalInstruments
                      : [...artisanTools, ...musicalInstruments],
                ),
            ],
            if (!widget.existingCharacter) ...[
              heading('Starting equipment'),
              DropdownButtonFormField<String>(
                key: const ValueKey('origin-class-equipment'),
                isExpanded: true,
                initialValue: equipment.isEmpty ? null : equipment,
                decoration: const InputDecoration(labelText: 'Class equipment'),
                items: [
                  for (final e
                      in startingClassGear[widget.characterClass]!.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(
                        '${e.key}: ${e.value.label}${e.value.items.isEmpty ? '' : ' + ${e.value.gold} GP'}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                validator: (v) => v == null ? 'Choose class equipment' : null,
                onChanged: (v) => setState(() => equipment = v ?? ''),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const ValueKey('origin-background-equipment'),
                isExpanded: true,
                initialValue: backgroundEquipment.isEmpty
                    ? null
                    : backgroundEquipment,
                decoration: const InputDecoration(
                  labelText: 'Background equipment',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'A',
                    child: Text('A: Background equipment and listed gold'),
                  ),
                  DropdownMenuItem(value: 'B', child: Text('B: 50 GP')),
                ],
                validator: (v) =>
                    v == null ? 'Choose background equipment' : null,
                onChanged: (v) => setState(() => backgroundEquipment = v ?? ''),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Equip starting armor and shield when calculating AC',
                ),
                value: choices['equipArmour'] != 'no',
                onChanged: (v) => setState(
                  () => choices['equipArmour'] = v == true ? 'yes' : 'no',
                ),
              ),
              if (equipment.isNotEmpty && backgroundEquipment.isNotEmpty)
                Text(
                  originStartingItems(
                    snapshot,
                  ).entries.map((e) => '${e.value} × ${e.key}').join('\n'),
                ),
            ] else
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Create managed origin spell and trait trackers',
                ),
                subtitle: const Text(
                  'Leave off if these spells and resources already exist. Scores, HP, skill training and inventory will remain unchanged.',
                ),
                value: managed,
                onChanged: (v) => setState(() => managed = v ?? false),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
