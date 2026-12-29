import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../content/bard_spells.dart';
import '../content/quick_create.dart';
import '../models/ability.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/character_origin.dart';
import '../models/content_pack.dart';
import '../models/skill.dart';
import '../widgets/origin_summary.dart';
import 'character_editor.dart';
import 'invocation_picker.dart';
import 'epic_boon_picker.dart';
import 'quick_spell_choices.dart';
import '../models/epic_boon.dart';
import '../content/epic_boon_grants.dart';
import '../content/class_spells.dart';
import '../content/warlock_invocations.dart';
import '../models/feature.dart';
import 'character_origin_editor.dart';

class QuickCharacterCreator extends StatefulWidget {
  final List<ContentPack> contentPacks;
  const QuickCharacterCreator({super.key, this.contentPacks = const []});
  @override
  State<QuickCharacterCreator> createState() => _QuickCharacterCreatorState();
}

class _QuickCharacterCreatorState extends State<QuickCharacterCreator> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final scores = {for (final a in Ability.values) a: TextEditingController()};
  final id = 'character-${DateTime.now().microsecondsSinceEpoch}';
  BuiltInClass selected = BuiltInClass.fighter;
  int startingLevel = 1;
  String? subclass;
  int? grapplerLevel;
  List<Ability> get chosenIncreases => [
    for (final (i, score) in increases.indexed)
      if (score != null &&
          (i.isEven || improvementLevels[i ~/ 2] != grapplerLevel))
        score,
  ];
  List<Ability?> increases = [];
  List<int> get improvementLevels => selected.abilityImprovementLevels
      .where((level) => level <= startingLevel)
      .toList();
  late CharacterOrigin origin;
  List<String> skills = [], cantrips = [], spells = [];
  List<String?> savantSpells = [];
  List<String?> discoveredSpells = [];
  DivineOrder divineOrder = DivineOrder.protector;
  PrimalOrder primalOrder = PrimalOrder.warden;
  int revision = 0;
  int suggestionRevision = 0;

  bool get nameAtSave => suggestionRevision > 0 && name.text.trim().isEmpty;

  void useSuggestion() {
    final suggested = quickSuggestions[selected]!;
    origin = suggested.originFor(selected);
    if (startingLevel >= 3) subclass = selected.basicRulesSubclass;
    for (final entry in suggested.baseScores.entries) {
      scores[entry.key]!.text = entry.value.toString();
    }
    skills = [...suggested.skills];
    grapplerLevel = null;
    increases = [
      ...suggested.suggestedIncreases(selected, startingLevel, origin),
    ];
    suggestionRevision++;
    resetSpells();
    final suggestions = suggested.suggestedSavantSpells(
      selected,
      startingLevel,
      origin,
      spells,
    );
    savantSpells.setAll(0, suggestions);
    discoveredSpells.setAll(
      0,
      suggested.suggestedDiscoveries(
        selected,
        startingLevel,
        origin,
        cantrips,
        spells,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    origin = quickOrigin(selected);
    resetScores();
    resetTraining();
  }

  void resetScores() {
    for (final e in quickScores(
      selected,
      startingLevel: startingLevel,
    ).entries) {
      scores[e.key]!.text = '${e.value}';
    }
  }

  void resetTraining() {
    skills = quickClassSkills(selected, origin, startingLevel: startingLevel);
    resetSpells();
  }

  void resetCantrips({bool keepChoices = false}) {
    final count = quickCantripCount(
      selected,
      startingLevel: startingLevel,
      divineOrder: divineOrder,
      primalOrder: primalOrder,
    );
    cantrips = {
      if (keepChoices) ...cantrips,
      ...quickDefaultSpells(
        selected,
        origin,
        0,
        count,
        startingLevel: startingLevel,
      ),
    }.take(count).toList();
    revision++;
  }

  void resetSpells({bool keepCantrips = false}) {
    resetCantrips(keepChoices: keepCantrips);
    savantSpells = List.filled(
      quickWizardSavantCount(selected, startingLevel),
      null,
    );
    discoveredSpells = List.filled(
      selected == BuiltInClass.bard && startingLevel >= 6
          ? loreBardDiscoveryCount
          : 0,
      null,
    );
    spells = quickDefaultSpells(
      selected,
      origin,
      1,
      quickSpellCount(selected, startingLevel: startingLevel),
      startingLevel: startingLevel,
    );
  }

  void clearDiscoveryDuplicate(String name) {
    final index = discoveredSpells.indexOf(name);
    if (index < 0) return;
    discoveredSpells[index] = null;
    revision++;
  }

  @override
  void dispose() {
    name.dispose();
    for (final c in scores.values) {
      c.dispose();
    }
    super.dispose();
  }

  Character buildDraft(bool finalize) => buildQuickCharacter(
    selected: selected,
    startingLevel: startingLevel,
    subclass: subclass,
    abilityIncreases: chosenIncreases,
    grapplerLevel: grapplerLevel,
    origin: origin,
    scores: {
      for (final e in scores.entries) e.key: int.tryParse(e.value.text) ?? 0,
    },
    skills: skills,
    cantrips: cantrips,
    spells: spells,
    savantSpells: savantSpells.nonNulls.toList(),
    discoveredSpells: discoveredSpells.nonNulls.toList(),
    name: nameAtSave ? selected.label : name.text,
    id: id,
    divineOrder: divineOrder,
    primalOrder: primalOrder,
    finalize: finalize,
  );

  Future<void> startGuided() async {
    final saved = await Navigator.push<Character>(
      context,
      MaterialPageRoute(
        builder: (_) => _QuickGuide(
          startingLevel: startingLevel,
          id: id,
          name: name.text.trim(),
          contentPacks: widget.contentPacks,
        ),
      ),
    );
    if (mounted && saved != null) Navigator.pop(context, saved);
  }

  Future<void> review() async {
    if (!form.currentState!.validate()) return;
    try {
      final draft = buildDraft(false);
      final preview = buildDraft(true);
      final saved = await Navigator.push<Character>(
        context,
        MaterialPageRoute(
          builder: (_) => _QuickReview(
            nameAtSave: nameAtSave,
            draft: draft,
            abilityIncreases: chosenIncreases,
            grapplerLevel: grapplerLevel,
            preview: preview,
            contentPacks: widget.contentPacks,
          ),
        ),
      );
      if (!mounted || saved == null) return;
      Navigator.pop(context, saved);
    } on ArgumentError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${error.message}')));
      }
    }
  }

  Future<void> editOrigin() async {
    final value = await Navigator.push<CharacterOrigin>(
      context,
      MaterialPageRoute(
        builder: (_) => CharacterOriginEditor(
          characterClass: selected.label,
          initial: origin,
        ),
      ),
    );
    if (!mounted || value == null) return;
    setState(() {
      origin = value;
      resetTraining();
    });
  }

  Widget heading(String value) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(value, style: Theme.of(context).textTheme.titleLarge),
  );
  Widget stringChoice(
    String key,
    String label,
    String? value,
    List<String> options,
    ValueChanged<String> changed,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      key: ValueKey('$key-$revision'),
      initialValue: value,
      validator: (value) => value == null ? 'Choose an option.' : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final n in options)
          DropdownMenuItem(
            value: n,
            child: Text(
              originSpecies[n] ??
                  originBackgrounds[n]?.name ??
                  standardSkills.where((s) => s.id == n).firstOrNull?.name ??
                  n,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (v) {
        if (v != null) setState(() => changed(v));
      },
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Quick Create · Level $startingLevel')),
    body: SafeArea(
      child: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('quick-guide'),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Guide me through Quick Create'),
                onPressed: startGuided,
              ),
            ),
            TextFormField(
              key: const ValueKey('quick-name'),
              controller: name,
              decoration: const InputDecoration(labelText: 'Character name'),
              validator: (v) => !nameAtSave && (v == null || v.trim().isEmpty)
                  ? 'Enter a name.'
                  : null,
            ),
            DropdownButtonFormField<BuiltInClass>(
              key: const ValueKey('quick-class'),
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Class'),
              items: [
                for (final c in BuiltInClass.values)
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (c) {
                if (c != null) {
                  setState(() {
                    selected = c;
                    suggestionRevision = 0;
                    subclass = null;
                    if (!quickStartingLevels(c).contains(startingLevel)) {
                      startingLevel = 1;
                    }
                    grapplerLevel = null;
                    increases = List.filled(2 * improvementLevels.length, null);
                    origin = quickOrigin(c, species: origin.speciesId);
                    resetScores();
                    resetTraining();
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey('quick-level-${selected.name}'),
              initialValue: startingLevel,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Starting level'),
              items: [
                for (final level in quickStartingLevels(selected))
                  DropdownMenuItem(value: level, child: Text('Level $level')),
              ],
              onChanged: (level) {
                if (level != null && level != startingLevel) {
                  setState(() {
                    final previousDefaults = quickDefaultSpells(
                      selected,
                      origin,
                      1,
                      quickSpellCount(selected, startingLevel: startingLevel),
                      startingLevel: startingLevel,
                    );
                    final keepChoices = !listEquals(spells, previousDefaults);
                    final previousSpells = keepChoices
                        ? [...spells]
                        : <String>[];
                    final previousSkills = quickClassSkills(
                      selected,
                      origin,
                      startingLevel: startingLevel,
                    );
                    if (listEquals(skills, previousSkills)) {
                      skills = quickClassSkills(
                        selected,
                        origin,
                        startingLevel: level,
                      );
                    }
                    final oldScores = quickScores(
                      selected,
                      startingLevel: startingLevel,
                    );
                    final hasDefaultScores = oldScores.entries.every(
                      (e) => scores[e.key]!.text == '${e.value}',
                    );
                    startingLevel = level;
                    if (hasDefaultScores) resetScores();
                    if (!improvementLevels.contains(grapplerLevel)) {
                      grapplerLevel = null;
                    }
                    final oldIncreases = increases;
                    increases = List.generate(
                      2 * improvementLevels.length,
                      (index) => index < oldIncreases.length
                          ? oldIncreases[index]
                          : null,
                    );
                    if (level < 3) subclass = null;
                    final previousSavant = savantSpells;
                    final previousDiscoveries = discoveredSpells;
                    resetSpells(keepCantrips: true);
                    final eligible = quickSpellOptions(
                      selected,
                      origin,
                      1,
                      startingLevel: level,
                    );
                    spells =
                        {...previousSpells.where(eligible.contains), ...spells}
                            .take(
                              quickSpellCount(selected, startingLevel: level),
                            )
                            .toList();
                    for (
                      var i = 0;
                      i < savantSpells.length && i < previousSavant.length;
                      i++
                    ) {
                      final oldSpell = previousSavant[i];
                      if (oldSpell != null &&
                          !spells.contains(oldSpell) &&
                          quickWizardSavantOptions(
                            origin,
                            level,
                            selectionIndex: i,
                          ).contains(oldSpell)) {
                        savantSpells[i] = oldSpell;
                      }
                    }
                    if (discoveredSpells.isNotEmpty) {
                      final options = quickDiscoveryOptions(origin, level, [
                        ...cantrips,
                        ...spells,
                      ]);
                      for (final (i, spell) in previousDiscoveries.indexed) {
                        if (spell != null && options.contains(spell)) {
                          discoveredSpells[i] = spell;
                        }
                      }
                    }
                  });
                }
              },
            ),
            if (startingLevel >= 3) ...[
              const SizedBox(height: 12),
              KeyedSubtree(
                key: ValueKey(suggestionRevision),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('quick-subclass-${selected.name}'),
                  initialValue: subclass,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Subclass'),
                  items: [
                    DropdownMenuItem(
                      value: selected.basicRulesSubclass,
                      child: Text(
                        selected.basicRulesSubclass,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  validator: (value) =>
                      value == null ? 'Choose a subclass.' : null,
                  onChanged: (value) => setState(() => subclass = value),
                ),
              ),
            ],
            OutlinedButton(
              key: ValueKey('quick-${selected.name}-suggestion'),
              onPressed: () => setState(useSuggestion),
              child: Text(
                'Use suggested ${originSpecies[quickSuggestions[selected]!.species]} ${originBackgrounds[quickSuggestions[selected]!.background]!.name} · Reset scores, origin, equipment, skills, spells and improvements',
              ),
            ),
            if (suggestionRevision > 0)
              FilledButton.tonal(
                key: const ValueKey('quick-suggested-review'),
                onPressed: review,
                child: const Text('Review suggested character'),
              ),
            heading('Origin and equipment'),
            stringChoice(
              'quick-species',
              'Species',
              origin.speciesId,
              originSpecies.keys.toList(),
              (v) {
                origin = quickOrigin(
                  selected,
                  species: v,
                  background: origin.backgroundId,
                );
                resetTraining();
              },
            ),
            stringChoice(
              'quick-background',
              'Background',
              origin.backgroundId,
              originBackgrounds.keys.toList(),
              (v) {
                origin = quickOrigin(
                  selected,
                  species: origin.speciesId,
                  background: v,
                );
                resetTraining();
              },
            ),
            OriginSummary(origin: origin),
            OutlinedButton(
              key: const ValueKey('quick-edit-origin'),
              onPressed: editOrigin,
              child: const Text('Edit origin choices and starting equipment'),
            ),
            heading('Ability scores'),
            const Text(
              'Suggested Standard Array, before background increases. Editing a score makes it a manual choice.',
            ),
            for (final a in Ability.values)
              TextFormField(
                key: ValueKey('quick-score-${a.name}'),
                controller: scores[a],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: a.label),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null ||
                          n < 1 ||
                          n + (origin.abilityBonuses[a] ?? 0) > 20
                      ? 'Enter a score whose background-adjusted value is 1–20.'
                      : null;
                },
              ),
            for (final (index, level) in improvementLevels.indexed) ...[
              heading(
                grapplerLevel == level
                    ? 'Level $level · Grappler'
                    : 'Level $level · Ability Score Improvement',
              ),
              if (grapplerLevel == null || grapplerLevel == level)
                CheckboxListTile(
                  key: ValueKey('quick-grappler-$level'),
                  title: const Text('Choose Grappler instead of two increases'),
                  subtitle: const Text(
                    'Requires Strength or Dexterity 13. Add 1 to Strength or Dexterity.',
                  ),
                  value: grapplerLevel == level,
                  onChanged: (value) => setState(() {
                    grapplerLevel = value == true ? level : null;
                    if (grapplerLevel != null &&
                        ![
                          Ability.strength,
                          Ability.dexterity,
                        ].contains(increases[index * 2])) {
                      increases[index * 2] = null;
                    }
                  }),
                ),
              for (final i in [
                index * 2,
                if (grapplerLevel != level) index * 2 + 1,
              ])
                KeyedSubtree(
                  key: ValueKey('suggestion-$suggestionRevision-$i'),
                  child: DropdownButtonFormField<Ability>(
                    key: ValueKey(
                      grapplerLevel == level
                          ? 'quick-grappler-score-$level'
                          : 'quick-increase-$i',
                    ),
                    initialValue: increases[i],
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: level == 4
                          ? 'Ability increase ${i % 2 + 1} (+1)'
                          : 'Level $level ability increase ${i % 2 + 1} (+1)',
                    ),
                    items: [
                      for (final ability
                          in grapplerLevel == level
                              ? [Ability.strength, Ability.dexterity]
                              : Ability.values)
                        DropdownMenuItem(
                          value: ability,
                          child: Text(ability.label),
                        ),
                    ],
                    validator: (value) =>
                        value == null ? 'Choose an ability.' : null,
                    onChanged: (value) => setState(() => increases[i] = value),
                  ),
                ),
            ],
            heading('Class skills'),
            for (var i = 0; i < skills.length; i++)
              stringChoice(
                'quick-skill-$i',
                'Class skill ${i + 1}',
                skills[i],
                standardSkills
                    .where(
                      (s) =>
                          selected.allowsSkill(s.id) &&
                          !origin.skillIds.contains(s.id),
                    )
                    .map((s) => s.id)
                    .toList(),
                (v) => skills[i] = v,
              ),
            if (selected == BuiltInClass.cleric)
              DropdownButtonFormField<DivineOrder>(
                initialValue: divineOrder,
                decoration: const InputDecoration(labelText: 'Divine Order'),
                items: [
                  for (final o in DivineOrder.values)
                    DropdownMenuItem(value: o, child: Text(o.label)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      divineOrder = v;
                      resetCantrips(keepChoices: true);
                    });
                  }
                },
              ),
            if (selected == BuiltInClass.druid)
              DropdownButtonFormField<PrimalOrder>(
                initialValue: primalOrder,
                decoration: const InputDecoration(labelText: 'Primal Order'),
                items: [
                  for (final o in PrimalOrder.values)
                    DropdownMenuItem(value: o, child: Text(o.label)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      primalOrder = v;
                      resetCantrips(keepChoices: true);
                    });
                  }
                },
              ),
            if (cantrips.isNotEmpty || spells.isNotEmpty)
              heading('Class spells'),
            if (selected == BuiltInClass.wizard)
              Text(
                'Choose ${spells.length} spellbook spells. The first ${quickWizardPreparedSpellCount(startingLevel)} are prepared.',
              ),
            if (selected == BuiltInClass.bard && startingLevel >= 10)
              Text(
                'Magical Secrets allows up to ${quickBardMagicalSecretLimit(startingLevel)} preparations from the Cleric, Druid and Wizard lists.',
              ),
            for (var i = 0; i < cantrips.length; i++)
              stringChoice(
                'quick-cantrip-$i',
                'Cantrip ${i + 1}',
                cantrips[i],
                quickSpellOptions(selected, origin, 0),
                (v) {
                  cantrips[i] = v;
                  clearDiscoveryDuplicate(v);
                },
              ),
            for (var i = 0; i < spells.length; i++)
              stringChoice(
                'quick-spell-$i',
                selected == BuiltInClass.wizard
                    ? 'Spellbook ${i + 1}${i < quickWizardPreparedSpellCount(startingLevel) ? ' · Prepared' : ''}'
                    : 'Prepared spell ${i + 1}',
                spells[i],
                quickSpellOptions(
                  selected,
                  origin,
                  1,
                  startingLevel: startingLevel,
                ),
                (v) {
                  spells[i] = v;
                  clearDiscoveryDuplicate(v);
                  if (savantSpells.contains(v)) {
                    savantSpells[savantSpells.indexOf(v)] = null;
                    revision++;
                  }
                },
              ),
            if (savantSpells.isNotEmpty) ...[
              heading('Evocation Savant'),
              Text(
                'Add ${savantSpells.length} different Evocation spells to your spellbook.',
              ),
              for (var i = 0; i < savantSpells.length; i++)
                stringChoice(
                  'quick-savant-$i',
                  'Evocation spell ${i + 1}',
                  savantSpells[i],
                  quickWizardSavantOptions(
                    origin,
                    startingLevel,
                    selectionIndex: i,
                  ).where((name) => !spells.contains(name)).toList(),
                  (value) => savantSpells[i] = value,
                ),
            ],
            if (discoveredSpells.isNotEmpty) ...[
              heading('Magical Discoveries'),
              const Text(
                'Choose two always-prepared spells from the Cleric, Druid or Wizard lists.',
              ),
              for (var i = 0; i < discoveredSpells.length; i++)
                stringChoice(
                  'quick-discovery-$i',
                  'Discovered spell ${i + 1}',
                  discoveredSpells[i],
                  quickDiscoveryOptions(origin, startingLevel, [
                        ...cantrips,
                        ...spells,
                      ])
                      .where(
                        (spell) =>
                            spell == discoveredSpells[i] ||
                            !discoveredSpells.contains(spell),
                      )
                      .toList(),
                  (spell) {
                    discoveredSpells[i] = spell;
                    revision++;
                  },
                ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const ValueKey('quick-review'),
              onPressed: review,
              child: const Text('Review character'),
            ),
          ],
        ),
      ),
    ),
  );
}

enum _GuideStep { level, classChoice, subclass }

/// Level-first route observed on the original Android build. Keep the form
/// behind it intact so backing out never replaces a manual build.
class _QuickGuide extends StatefulWidget {
  final int startingLevel;
  final String id, name;
  final List<ContentPack> contentPacks;
  const _QuickGuide({
    required this.startingLevel,
    required this.id,
    required this.name,
    required this.contentPacks,
  });
  @override
  State<_QuickGuide> createState() => _QuickGuideState();
}

class _QuickGuideState extends State<_QuickGuide> {
  late int level = widget.startingLevel;
  BuiltInClass? selected;
  var step = _GuideStep.level;
  bool confirmed = false;
  bool reviewing = false;

  void back() {
    if (step == _GuideStep.level) {
      Navigator.pop(context);
      return;
    }
    setState(
      () => step = step == _GuideStep.subclass
          ? _GuideStep.classChoice
          : _GuideStep.level,
    );
  }

  Future<void> next() async {
    if (step == _GuideStep.level) {
      setState(() => step = _GuideStep.classChoice);
      return;
    }
    final current = selected;
    if (current == null || reviewing) return;
    if (level >= 3 && step == _GuideStep.classChoice) {
      setState(() => step = _GuideStep.subclass);
      return;
    }
    if (level >= 3 && !confirmed) return;
    final suggestion = quickSuggestions[current]!;
    Character buildHero(bool finalize) => suggestion.build(
      selected: current,
      level: level,
      id: widget.id,
      name: widget.name.isEmpty ? current.label : widget.name,
      finalize: finalize,
    );
    setState(() => reviewing = true);
    try {
      final draft = buildHero(false);
      final preview = buildHero(true);
      final result = await Navigator.push<Character>(
        context,
        MaterialPageRoute(
          builder: (_) => _QuickReview(
            draft: draft,
            preview: preview,
            nameAtSave: widget.name.isEmpty,
            grapplerLevel: null,
            abilityIncreases: suggestion.suggestedIncreases(
              current,
              level,
              preview.origin!,
            ),
            contentPacks: widget.contentPacks,
          ),
        ),
      );
      if (mounted && result != null) Navigator.pop(context, result);
    } on ArgumentError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message.toString())));
      }
    } finally {
      if (mounted) setState(() => reviewing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = switch (step) {
      _GuideStep.level => true,
      _GuideStep.classChoice => selected != null,
      _GuideStep.subclass => confirmed,
    };
    return PopScope<Character>(
      canPop: step == _GuideStep.level || reviewing,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quick Create'),
          leading: BackButton(onPressed: back),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  key: ValueKey(step),
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(switch (step) {
                      _GuideStep.level => 'Choose your starting level',
                      _GuideStep.classChoice => 'Choose your class',
                      _GuideStep.subclass => 'Choose your subclass',
                    }, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    if (step == _GuideStep.level) ...[
                      const Text(
                        'Level 1 is a good place to start. Your DM may suggest a higher level.',
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Lower starting level',
                            onPressed: level > 1
                                ? () => setState(() => level--)
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Flexible(
                            child: Text(
                              'Level $level',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Raise starting level',
                            onPressed: level < 20
                                ? () => setState(() => level++)
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Review a suggested build, then name your character or customise it in the detailed creator.',
                      ),
                    ],
                    if (step == _GuideStep.classChoice) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final choice in BuiltInClass.values)
                            if (quickStartingLevels(choice).contains(level))
                              ChoiceChip(
                                label: Text(choice.label),
                                selected: selected == choice,
                                onSelected: (_) => setState(() {
                                  if (selected != choice) confirmed = false;
                                  selected = choice;
                                }),
                              ),
                        ],
                      ),
                      if (selected case final choice?) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Level $level ${choice.label}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Hit Die: d${choice.hitDie} · Primary ability: ${quickSuggestions[choice]!.primary.label}',
                        ),
                      ],
                    ],
                    if (step == _GuideStep.subclass)
                      RadioGroup<String>(
                        groupValue: confirmed
                            ? selected!.basicRulesSubclass
                            : null,
                        onChanged: (value) =>
                            setState(() => confirmed = value != null),
                        child: RadioListTile<String>(
                          value: selected!.basicRulesSubclass,
                          title: Text(selected!.basicRulesSubclass),
                          subtitle: Text('Level $level ${selected!.label}'),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: OverflowBar(
                  spacing: 12,
                  alignment: MainAxisAlignment.end,
                  children: [
                    if (step != _GuideStep.level)
                      OutlinedButton(
                        onPressed: back,
                        child: const Text('Back'),
                      ),
                    FilledButton(
                      key: const ValueKey('quick-guide-next'),
                      onPressed: enabled && !reviewing ? next : null,
                      child: const Text('Next'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _StartingStyle {
  later('Choose later'),
  archery('Archery'),
  defense('Defense'),
  greatWeapon('Great Weapon Fighting'),
  twoWeapon('Two-Weapon Fighting');

  final String label;
  const _StartingStyle(this.label);

  Character grant(Character hero, String source) => switch (this) {
    later => hero,
    archery =>
      source == 'Ranger'
          ? hero.copyWith(rangerArchery: true)
          : hero.copyWith(archeryClass: source),
    defense => hero.copyWith(defenseStyleClass: source),
    greatWeapon => hero.copyWith(greatWeaponStyleClass: source),
    twoWeapon => hero.copyWith(twoWeaponFightingClass: source),
  };
}

class _QuickReview extends StatefulWidget {
  final Character draft, preview;
  final bool nameAtSave;
  final int? grapplerLevel;
  final List<Ability> abilityIncreases;
  final List<ContentPack> contentPacks;
  const _QuickReview({
    required this.nameAtSave,
    required this.draft,
    required this.grapplerLevel,
    required this.abilityIncreases,
    required this.preview,
    required this.contentPacks,
  });
  @override
  State<_QuickReview> createState() => _QuickReviewState();
}

class _QuickReviewState extends State<_QuickReview>
    with InvocationPicker<_QuickReview> {
  final choices = <Feature>[];
  final spellChoices = QuickSpellChoices();
  ({EpicBoon boon, Ability ability})? boonChoice;

  String finalName = '';
  bool missingName = false;

  void saveReview(Character preview) {
    if (!widget.nameAtSave) {
      Navigator.pop(context, preview);
      return;
    }
    if (finalName.trim().isEmpty) {
      setState(() => missingName = true);
      return;
    }
    Navigator.pop(context, preview.copyWith(name: finalName.trim()));
  }

  Future<void> chooseBoon() async {
    final choice = await pickEpicBoon(context, character);
    if (mounted && choice != null) setState(() => boonChoice = choice);
  }

  Character applyChosenBoon(Character hero) {
    final choice = boonChoice;
    if (choice == null) return hero;
    return applyEpicBoon(hero, choice.boon, choice.ability);
  }

  Character withChoices(Character base) {
    if (choices.isEmpty) return base;
    final updated = base.copyWith(
      features: [...base.features, ...choices],
      warlockInvocationThroughLevel: base.levelInClass('Warlock'),
    );
    return withBuiltInSpellGrants(
      withWarlockInvocationResources(applyWarlockLessonChanges(base, updated)),
    );
  }

  @override
  Character get character => withChoices(widget.preview);

  Future<void> addInvocation() async {
    final choice = await pickWarlockInvocation(
      'Choose an Eldritch Invocation',
      availableWarlockInvocations(character),
    );
    if (!mounted || choice == null) return;
    final feature = await chooseInvocationFeature(choice);
    if (!mounted || feature == null) return;
    setState(() => choices.add(feature));
  }

  void finish(Character result) {
    var hero = result;
    for (final feature in choices) {
      final invocation = invocationForFeature(feature);
      if (invocation == null ||
          !availableWarlockInvocations(hero).contains(invocation) ||
          (invocation.requiresOriginFeat &&
              !eligibleWarlockLessonFeature(hero, feature)) ||
          (invocation.requiresCantrip &&
              !invocationCantripOptions(hero, invocation).any(
                (spell) => invocation.forCantrip(spell).id == feature.id,
              ))) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Review ${feature.name} after changing your character.',
            ),
          ),
        );
        return;
      }
      hero = hero.copyWith(features: [...hero.features, feature]);
    }
    if (boonChoice case final choice?) {
      if (!availableEpicBoons(hero).contains(choice.boon) ||
          !eligibleEpicBoonAbilities(
            hero,
            choice.boon,
          ).contains(choice.ability)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Review your Epic Boon after changing your class or scores.',
            ),
          ),
        );
        return;
      }
    }
    final checked = spellChoices.applyTo(withChoices(result));
    if (checked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Review class spell choices after changing your character.',
          ),
        ),
      );
      return;
    }
    Navigator.pop(context, applyChosenBoon(checked));
  }

  var first = _StartingStyle.later;
  var second = _StartingStyle.later;

  Widget stylePicker(String source, _StartingStyle selected) =>
      DropdownButtonFormField<_StartingStyle>(
        key: ValueKey('quick-style-$source'),
        initialValue: selected,
        isExpanded: true,
        decoration: InputDecoration(labelText: '$source Fighting Style'),
        items: [
          for (final style in _StartingStyle.values)
            if (source != 'Champion' || style != first)
              DropdownMenuItem(value: style, child: Text(style.label)),
        ],
        onChanged: (choice) => setState(() {
          if (source == 'Champion') {
            second = choice!;
          } else {
            first = choice!;
            if (first == second || first == _StartingStyle.later) {
              second = _StartingStyle.later;
            }
          }
        }),
      );

  @override
  Widget build(BuildContext context) {
    final grants = widget.preview.unspentStyleGrants;
    final source = grants.firstOrNull;
    Character applyStyles(Character hero) {
      if (source == null) return hero;
      final styled = first.grant(hero, source);
      return second.grant(styled, 'Champion');
    }

    final styled = applyStyles(character);
    final preview = applyChosenBoon(spellChoices.applyTo(styled) ?? styled);
    final grapplerLevel = widget.grapplerLevel;
    return Scaffold(
      appBar: AppBar(title: const Text('Quick Create · Review')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              [
                if (!widget.nameAtSave) preview.name,
                'Level ${preview.level} ${preview.characterClass}',
              ].join(' · '),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              'HP ${preview.maxHp} · AC ${preview.armourClass} · Initiative ${preview.initiativeModifier} · Proficiency +${preview.proficiencyBonus}',
            ),
            for (final choice in preview.subclasses.values)
              Text('Subclass: $choice'),
            if (preview.hasGrappler)
              Text(
                'Level $grapplerLevel · Grappler · ${preview.features.firstWhere((feature) => feature.id == Character.grapplerFeatureId).summary}',
              ),
            if (character.canChooseEpicBoon) ...[
              if (boonChoice case final choice?) ...[
                Text('${choice.boon.label} · ${choice.ability.label} +1'),
                TextButton(
                  onPressed: () => setState(() => boonChoice = null),
                  child: const Text('Remove Epic Boon'),
                ),
              ],
              OutlinedButton(
                key: const ValueKey('quick-boon'),
                onPressed: chooseBoon,
                child: Text(
                  boonChoice == null ? 'Choose Epic Boon' : 'Change Epic Boon',
                ),
              ),
            ],
            if (source != null) ...[
              stylePicker(source, first),
              if (first != _StartingStyle.later &&
                  preview.unspentStyleGrants.contains('Champion'))
                KeyedSubtree(
                  key: ValueKey(first),
                  child: stylePicker('Champion', second),
                ),
              const Text(
                'Starting equipment uses base modifiers. Choose later to review styles on your sheet.',
              ),
            ],
            if (preview.levelInClass('Warlock') > 0) ...[
              Text(
                'Eldritch Invocations · ${choices.length} of ${warlockInvocationLimit(preview.levelInClass('Warlock'))}',
              ),
              for (final feat in choices) Text(feat.name),
              if (availableWarlockInvocations(preview).isNotEmpty)
                OutlinedButton(
                  key: const ValueKey('quick-invocation'),
                  onPressed: addInvocation,
                  child: const Text('Choose an Eldritch Invocation'),
                ),
              if (choices.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => choices.removeLast()),
                  child: const Text('Undo last invocation'),
                ),
              const Text('You can finish choosing invocations in Profile.'),
            ],
            QuickSpellPicker(
              hero: preview,
              choices: spellChoices,
              changed: () => setState(() {}),
            ),
            OriginSummary(origin: preview.origin!),
            for (final a in Ability.values)
              Text('${a.label}: ${preview.scoreFor(a)}'),
            Text(
              'Skills: ${preview.skillProficiencies.keys.map((id) => standardSkills.where((skill) => skill.id == id).firstOrNull?.name ?? id).join(', ')}',
            ),
            if (preview.divineOrder != null)
              Text('Divine Order: ${preview.divineOrder!.label}'),
            if (preview.primalOrder != null)
              Text('Primal Order: ${preview.primalOrder!.label}'),
            const SizedBox(height: 16),
            const Text('Spells'),
            for (final s in preview.spells)
              Text(
                '${s.name} · Level ${s.level}${s.prepared ? ' · Prepared' : ' · Spellbook'}',
              ),
            const SizedBox(height: 16),
            const Text('Resources'),
            for (final r in preview.resources)
              Text('${r.name}: ${r.maximum} · ${r.rechargePeriod.label}'),
            const SizedBox(height: 16),
            const Text('Starting inventory'),
            for (final i in preview.initialInventory)
              Text('${i.name} × ${i.quantity}'),
            const SizedBox(height: 16),
            if (widget.nameAtSave) ...[
              TextFormField(
                key: const ValueKey('quick-final-name'),
                initialValue: finalName,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Character name',
                  helperText: 'Give your character a name.',
                  errorText: missingName
                      ? 'Enter a name to start playing.'
                      : null,
                ),
                onChanged: (value) {
                  finalName = value;
                  if (missingName && value.trim().isNotEmpty) {
                    setState(() => missingName = false);
                  }
                },
                onFieldSubmitted: (_) => saveReview(preview),
              ),
              const SizedBox(height: 16),
            ],
            OutlinedButton(
              key: const ValueKey('quick-customize'),
              onPressed: () async {
                final result = await Navigator.push<Character>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CharacterEditor(
                      initialDraft: applyStyles(
                        widget.nameAtSave
                            ? widget.draft.copyWith(name: finalName.trim())
                            : widget.draft,
                      ),
                      draftAbilityIncreases: widget.abilityIncreases,
                      draftGrapplerLevel: grapplerLevel,
                      contentPacks: widget.contentPacks,
                    ),
                  ),
                );
                if (context.mounted && result != null) {
                  finish(result);
                }
              },
              child: const Text('Customize in detailed creator'),
            ),
            FilledButton(
              key: const ValueKey('quick-create'),
              onPressed: () => saveReview(preview),
              child: Text(
                widget.nameAtSave ? 'Start Playing' : 'Create character',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
