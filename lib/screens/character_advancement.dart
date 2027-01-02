import '../models/rest.dart';
import 'package:flutter/foundation.dart' show listEquals;
import '../widgets/advancement_hit_points.dart';
import '../models/character_state.dart';
import '../content/advancement_grants.dart';
import '../widgets/metamagic_dialog.dart';
import '../models/metamagic.dart';
import '../widgets/class_training_dialog.dart';
import '../content/rogue_language.dart';
import '../content/ranger_training.dart';
import '../widgets/ranger_training_dialog.dart';
import '../content/class_training.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../content/bard_spells.dart';
import '../content/origin_grants.dart';
import '../content/origin_equipment.dart';
import '../content/origin_spell_metadata.dart';
import '../content/paladin_spells.dart';
import '../content/druidic_warrior.dart';
import '../widgets/warrior_cantrips_dialog.dart';
import '../content/quick_create.dart'
    show
        fullPreparationClasses,
        preparedCatalogOptions,
        preparedCatalogSpell,
        preparedCatalogSpellLevel,
        preparedCatalogSpellPrefix,
        quickCantripCount,
        quickWizardPreparedSpellCount,
        quickWizardSavantCount,
        quickWizardSavantOptions,
        quickSpellCount,
        quickSpellOptions;
import '../content/ranger_spells.dart';
import '../content/starting_capstones.dart';
import '../content/warlock_spells.dart';
import '../content/warlock_invocations.dart';

import '../models/built_in_class.dart';
import '../content/class_equipment_training.dart';
import '../models/ability.dart';
import '../models/epic_boon.dart';
import '../content/epic_boon_grants.dart';
import '../content/fighting_style_choice.dart';
import 'epic_boon_picker.dart';
import 'quick_spell_choices.dart';
import 'invocation_picker.dart';
import '../models/character.dart';
import '../models/character_action.dart';
import '../models/character_origin.dart';
import '../models/character_resource.dart';
import '../models/content_pack.dart';
import '../models/feature.dart';
import '../models/inventory_item.dart';
import '../models/library_content_copy.dart';
import '../models/skill.dart';
import '../models/spell.dart';
import '../models/spell_slots.dart';
import '../models/weapon.dart';
import '../widgets/character_resource_editor_dialog.dart';
import '../widgets/feature_editor_dialog.dart';
import '../widgets/spell_editor_dialog.dart';
import '../widgets/inventory_item_editor_dialog.dart';
import '../widgets/weapon_editor_dialog.dart';
import '../widgets/content_add_buttons.dart';
import '../widgets/library_content_picker.dart';

class CharacterAdvancement extends StatefulWidget {
  final Character character;
  final DruidLand? druidLand;
  final ValueChanged<DruidLand>? onInitialTerrain;
  final List<ContentPack> contentPacks;
  final CharacterState? restState;
  final Map<String, int> remainingResources;

  const CharacterAdvancement({
    super.key,
    required this.character,
    this.druidLand,
    this.onInitialTerrain,
    this.restState,
    this.remainingResources = const {},
    this.contentPacks = const [],
  });

  @override
  State<CharacterAdvancement> createState() => _CharacterAdvancementState();
}

class _CharacterAdvancementState extends State<CharacterAdvancement>
    with InvocationPicker<CharacterAdvancement> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController levelController;
  late final TextEditingController maxHpController;
  late final TextEditingController proficiencyController;
  late final Map<BuiltInClass, TextEditingController> additionalClasses;
  late final List<Spell> spells;
  late final List<Weapon> weapons;
  late final List<CharacterResource> resources;
  int? restoreSlotsAtLevel;

  bool isClassSlot(CharacterResource pool) {
    final tier = spellSlotLevel(pool);
    return tier != null &&
        (pool.id == spellSlotId(tier) || pool.id == pactSlotId(tier));
  }

  late final List<InventoryItem> inventory;
  // Class corrections can remove the Thief's fourth attunement. Keep the
  // proposed releases in the draft so backing out never changes live gear.
  final stagedReleases = <int>{};
  List<InventoryItem> get attunedItems =>
      inventory.where((item) => item.isLiveAttunement).toList();

  int requiredReleases(Character projected) =>
      projected.attunementCapacity < widget.character.attunementCapacity
      ? (attunedItems.length - projected.attunementCapacity).clamp(
          0,
          inventory.length,
        )
      : 0;

  List<InventoryItem> inventoryAfterAdvancement(Character projected) {
    if (requiredReleases(projected) == 0) return [...inventory];
    return [
      for (final (index, item) in inventory.indexed)
        if (stagedReleases.contains(index) && item.isLiveAttunement)
          item.copyWith(
            magicItemDetails: item.magicItemDetails!.copyWith(attuned: false),
          )
        else
          item,
    ];
  }

  Iterable<Widget> attunementReview(Character projected) sync* {
    final required = requiredReleases(projected);
    if (required == 0) return;
    final selected = stagedReleases.length;
    yield Text(
      'Use Magic Device · Attunement limit ${widget.character.attunementCapacity} → ${projected.attunementCapacity}',
      style: Theme.of(context).textTheme.titleMedium,
    );
    yield Text(
      'Choose $required attunement${required == 1 ? '' : 's'} to end when saving. Items and remaining charges stay in your inventory.',
    );
    for (final (index, item) in inventory.indexed) {
      if (!item.isLiveAttunement) continue;
      final chosen = stagedReleases.contains(index);
      yield CheckboxListTile(
        key: ValueKey('advancement-end-attunement-$index'),
        title: Text('End attunement · ${item.name}'),
        subtitle: Text('Inventory entry ${index + 1}'),
        value: chosen,
        onChanged: !chosen && selected >= required
            ? null
            : (v) => setState(() {
                if (v == true) {
                  stagedReleases.add(index);
                } else {
                  stagedReleases.remove(index);
                }
              }),
      );
    }
  }

  late final List<Feature> features;
  late final Set<String> pinnedActionKeys;
  // A missing second point identifies the Grappler alternative.
  final improvements = <(Ability, Ability?)>[];

  Ability? get grapplerIncrease {
    for (final choice in improvements) {
      if (choice.$2 == null) return choice.$1;
    }
    return null;
  }

  Map<Ability, int> get abilityIncreases {
    final totals = <Ability, int>{};
    for (final (first, second) in improvements) {
      for (final ability in [first, ?second]) {
        totals[ability] = (totals[ability] ?? 0) + 1;
      }
    }
    return totals;
  }

  final multiclassSkillChoices = <BuiltInClass, String>{};
  String? bardInstrument;
  final originSpellReplacements = <String, String>{};
  final rangerSpellSelections = <String>{};
  final paladinSpellSelections = <String>{};
  static const exchangeCasters = [BuiltInClass.sorcerer, BuiltInClass.warlock];
  static const advancementCasters = [
    ...fullPreparationClasses,
    ...exchangeCasters,
    BuiltInClass.wizard,
  ];
  final classSpellReplacements = <BuiltInClass, (Spell, Spell)>{};
  final savantChoices = <int, String>{};
  late final reviewedWizardIds = {...widget.character.wizardBookIds};
  Set<String>? wizardPreparations;
  final preparationSelections = {
    for (final type in advancementCasters) type: <String>{},
  };
  static const cantripCasters = [...advancementCasters, BuiltInClass.bard];
  final cantripSelections = {
    for (final type in cantripCasters) type: <String>{},
  };
  final cantripReplacements = <BuiltInClass, (Spell, Spell)>{};
  final bardSpellSelections = <String>{};
  final bardDiscoveries = <String>{};
  (Spell, Spell)? arcanumReplacement;
  (Spell, Spell)? discoveryReplacement;
  (Spell, Spell)? bardSpellReplacement;
  late final Map<String, String> subclasses;
  PrimalOrder? primalOrder;
  DivineOrder? divineOrder;
  ElementalFury? elementalFury;
  BlessedStrikes? blessedStrikes;
  bool applyDraconicHpAdjustment = true;

  int? get nextDraconicHpBonus {
    final level = int.tryParse(levelController.text) ?? widget.character.level;
    final candidate = widget.character.copyWith(
      level: level,
      additionalClassLevels: classAllocation,
      subclasses: subclasses,
    );
    final target = candidate.hasDraconicResilience
        ? candidate.levelInClass('Sorcerer')
        : 0;
    if (widget.character.draconicHpBonus != null ||
        (!widget.character.hasDraconicResilience && target > 0)) {
      return target;
    }
    return null;
  }

  int get draconicHpAdjustment => nextDraconicHpBonus == null
      ? 0
      : nextDraconicHpBonus! - (widget.character.draconicHpBonus ?? 0);

  @override
  void initState() {
    super.initState();
    levelController = TextEditingController(text: '${widget.character.level}');
    maxHpController = TextEditingController(text: '${widget.character.maxHp}');
    proficiencyController = TextEditingController(
      text: '${widget.character.proficiencyBonus}',
    );
    final primary = BuiltInClass.named(widget.character.characterClass);
    additionalClasses = {
      if (primary != null)
        for (final entry in BuiltInClass.values)
          if (entry != primary)
            entry: TextEditingController(
              text:
                  '${widget.character.additionalClassLevels[entry.label] ?? 0}',
            ),
    };
    spells = [...widget.character.spells];
    subclasses = {...widget.character.subclasses};
    primalOrder = widget.character.primalOrder;
    divineOrder = widget.character.divineOrder;
    elementalFury = widget.character.elementalFury;
    blessedStrikes = widget.character.blessedStrikes;
    weapons = [...widget.character.weapons];
    resources = [...widget.character.resources];
    inventory = [...widget.character.initialInventory];
    features = [
      ...widget.character.features.where(
        (f) => !f.id.startsWith(originGrantPrefix),
      ),
    ];
    pinnedActionKeys = {...widget.character.initiallyPinnedActionKeys};
  }

  @override
  void dispose() {
    levelController.dispose();
    maxHpController.dispose();
    proficiencyController.dispose();
    for (final controller in additionalClasses.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? numberBetween(String? value, int minimum, int maximum) {
    final number = int.tryParse(value ?? '');
    return number == null || number < minimum || number > maximum
        ? '$minimum–$maximum'
        : null;
  }

  Map<String, int> get classAllocation => {
    for (final entry in additionalClasses.entries)
      if ((int.tryParse(entry.value.text) ?? 0) > 0)
        entry.key.label: int.parse(entry.value.text),
  };

  String multiclassSkillId(BuiltInClass type) =>
      'whetstone:multiclass-skill:${type.name}';

  Set<BuiltInClass> newMulticlassSkillClasses(
    int level,
    Map<String, int> allocation,
  ) {
    final character = widget.character;
    if (level <= character.level || level > 20) return {};
    return {
      for (final type in const [
        BuiltInClass.bard,
        BuiltInClass.ranger,
        BuiltInClass.rogue,
      ])
        if (allocation.containsKey(type.label) &&
            character.levelInClass(type.label) == 0 &&
            !character.features.any(
              (feature) => feature.id == multiclassSkillId(type),
            ))
          type,
    };
  }

  List<Skill> multiclassSkillOptions(
    BuiltInClass type,
    Set<BuiltInClass> classes,
  ) {
    final otherChoices = {
      for (final other in classes)
        if (other != type) ?multiclassSkillChoices[other],
    };
    return [
      for (final skill in standardSkills)
        if (type.allowsSkill(skill.id) &&
            widget.character.proficiencyFor(skill) == SkillProficiency.none &&
            !featTraining.values.any(
              (set) => set.contains('skill:${skill.id}'),
            ) &&
            !otherChoices.contains(skill.id))
          skill,
    ];
  }

  List<String> get untrainedInstruments => [
    for (final instrument in musicalInstruments)
      if (!widget.character.toolProficiencies.contains(instrument) &&
          !featTraining.values.any((set) => set.contains('tool:$instrument')))
        instrument,
  ];

  int druidLevelAt(int level, Map<String, int> allocation) =>
      BuiltInClass.named(widget.character.characterClass) == BuiltInClass.druid
      ? level - allocation.values.fold<int>(0, (sum, count) => sum + count)
      : allocation['Druid'] ?? 0;

  int clericLevelAt(int level, Map<String, int> allocation) =>
      BuiltInClass.named(widget.character.characterClass) == BuiltInClass.cleric
      ? level - allocation.values.fold<int>(0, (sum, count) => sum + count)
      : allocation['Cleric'] ?? 0;

  int rangerLevelAt(int level, Map<String, int> allocation) =>
      BuiltInClass.named(widget.character.characterClass) == BuiltInClass.ranger
      ? level - allocation.values.fold<int>(0, (sum, count) => sum + count)
      : allocation['Ranger'] ?? 0;

  int rangerSpellGain(int level, Map<String, int> allocation) {
    if (level <= widget.character.level || level > 20) return 0;
    final before = widget.character.levelInClass('Ranger');
    final after = rangerLevelAt(level, allocation);
    return (rangerPreparedSpellCount(after) - rangerPreparedSpellCount(before))
        .clamp(0, 15);
  }

  int paladinSpellGain(Character projected) {
    if (projected.level <= widget.character.level || projected.level > 20) {
      return 0;
    }
    return (paladinPreparedSpellCount(projected.levelInClass('Paladin')) -
            paladinPreparedSpellCount(widget.character.levelInClass('Paladin')))
        .clamp(0, 15);
  }

  int preparedSpellGain(BuiltInClass type, Character projected) {
    if (projected.level <= widget.character.level || projected.level > 20) {
      return 0;
    }
    final before = widget.character.levelInClass(type.label);
    final after = projected.levelInClass(type.label);
    if (type == BuiltInClass.wizard && before == 0) {
      return after < 1 ? 0 : quickSpellCount(type, startingLevel: after);
    }
    return (quickSpellCount(type, startingLevel: after) -
            quickSpellCount(type, startingLevel: before))
        .clamp(0, 22);
  }

  Iterable<int> savantIndices(Character projected) sync* {
    if (!gainsClassLevel(BuiltInClass.wizard, projected) ||
        projected.subclasses['Wizard'] != 'Evoker') {
      return;
    }
    final before = quickWizardSavantCount(
      BuiltInClass.wizard,
      widget.character.levelInClass('Wizard'),
    );
    final after = quickWizardSavantCount(
      BuiltInClass.wizard,
      projected.levelInClass('Wizard'),
    );
    for (var index = before; index < after; index++) {
      yield index;
    }
  }

  List<String> savantOptions(Character projected, int index) {
    if (!savantIndices(projected).contains(index)) return [];
    final eligible = preparedSpellOptions(
      BuiltInClass.wizard,
      projected,
    ).toSet()..removeAll(preparationSelections[BuiltInClass.wizard]!);
    return quickWizardSavantOptions(
      projected.origin,
      projected.levelInClass('Wizard'),
      selectionIndex: index,
    ).where(eligible.contains).toList();
  }

  List<Spell> wizardChoices() => [
    for (final name in [
      ...preparationSelections[BuiltInClass.wizard]!,
      ...savantChoices.values,
    ])
      preparedCatalogSpell(BuiltInClass.wizard, name),
  ];

  bool eligibleBookSpell(Spell spell, Character projected) {
    final level = projected.levelInClass('Wizard');
    return level > 0 &&
        spell.level >= 1 &&
        spell.level <= ((level + 1) ~/ 2).clamp(1, 9) &&
        !spell.isClassGrant &&
        !spell.isInventoryScrollReference &&
        !spell.isMagicItemReference &&
        !projected.isAlwaysPreparedSpell(spell) &&
        (spell.castingAbility == null ||
            spell.castingAbility == Ability.intelligence) &&
        !widget.character.sorcererSpellIds.contains(spell.id);
  }

  bool catalogWizardSpell(Spell spell) =>
      spell.id.startsWith(preparedCatalogSpellPrefix(BuiltInClass.wizard));

  bool foreignCatalogSpell(Spell spell) => BuiltInClass.values.any(
    (type) =>
        type != BuiltInClass.wizard &&
        spell.id.startsWith(preparedCatalogSpellPrefix(type)),
  );

  List<Spell> wizardPreparationOptions(Character projected) => [
    ...wizardChoices(),
    for (final spell in spells)
      if (!spell.prepared &&
          eligibleBookSpell(spell, projected) &&
          (catalogWizardSpell(spell) ||
              (reviewedWizardIds.contains(spell.id) &&
                  !foreignCatalogSpell(spell))))
        spell,
  ];

  Set<String> preparedWizardIds(Character projected) {
    final gain = wizardPreparationGain(projected);
    final eligible = wizardPreparationOptions(
      projected,
    ).map((spell) => spell.id).toSet();
    return (wizardPreparations == null
            ? wizardChoices().map((spell) => spell.id)
            : wizardPreparations!.where(eligible.contains))
        .take(gain)
        .toSet();
  }

  int wizardPreparationGain(Character projected) {
    final before = widget.character.levelInClass('Wizard');
    final after = projected.levelInClass('Wizard');
    if (after <= before || after > 20) return 0;
    return quickWizardPreparedSpellCount(after) -
        quickWizardPreparedSpellCount(before);
  }

  // Each newly unlocked tier can use only the book choices earned since
  // that tier opened, even when several levels are taken at once.
  bool fitsWizardBook(Character projected, Iterable<String> names) {
    final level = projected.levelInClass('Wizard');
    final tiers = names.map(preparedCatalogSpellLevel).toList();
    for (var tier = 2; tier <= 9; tier++) {
      if (tiers.where((value) => value >= tier).length >
          2 * (level - 2 * tier + 2).clamp(0, 20)) {
        return false;
      }
    }
    return true;
  }

  List<String> preparedSpellOptions(BuiltInClass type, Character projected) {
    final excluded = {
      ...spells.map((spell) => spell.name),
      ...originSpellReplacements.values,
      if (type != BuiltInClass.wizard) ...savantChoices.values,
      for (final entry in classSpellReplacements.entries)
        if (entry.key != type) entry.value.$2.name,
      ...rangerSpellSelections,
      ...paladinSpellSelections,
      for (final entry in preparationSelections.entries)
        if (entry.key != type) ...entry.value,
      ...bardSpellSelections,
      ...bardDiscoveries,
      if (discoveryReplacement case (_, final next)) next.name,
      if (bardSpellReplacement case (_, final next)) next.name,
      if (arcanumReplacement case (_, final next)) next.name,
    }.map(Spell.normalizedName).toSet();
    return preparedCatalogOptions(
      type,
      projected,
    ).where((name) => !excluded.contains(Spell.normalizedName(name))).toList();
  }

  bool gainsClassLevel(BuiltInClass type, Character projected) =>
      projected.level > widget.character.level &&
      projected.level <= 20 &&
      projected.levelInClass(type.label) >
          widget.character.levelInClass(type.label);

  int cantripGain(BuiltInClass type, Character projected) {
    if (!gainsClassLevel(type, projected)) return 0;
    int count(Character build) => build.levelInClass(type.label) < 1
        ? 0
        : quickCantripCount(
            type,
            startingLevel: build.levelInClass(type.label),
            divineOrder: build.divineOrder,
            primalOrder: build.primalOrder,
          );
    return (count(projected) - count(widget.character)).clamp(0, 6);
  }

  List<String> cantripOptions(BuiltInClass type, Character projected) {
    final excluded = {
      ...spells.map((spell) => spell.name),
      ...originSpellReplacements.values,
      ...bardDiscoveries,
      if (discoveryReplacement case (_, final next)) next.name,
      for (final entry in cantripSelections.entries)
        if (entry.key != type) ...entry.value,
      for (final entry in cantripReplacements.entries)
        if (entry.key != type) entry.value.$2.name,
    }.map(Spell.normalizedName).toSet();
    return preparedCatalogOptions(
      type,
      projected,
      cantrips: true,
    ).where((name) => !excluded.contains(Spell.normalizedName(name))).toList();
  }

  List<Spell> replaceableClassCantrips(BuiltInClass type, Character projected) {
    if (!gainsClassLevel(type, projected)) return [];
    final current = widget.character;
    final owned = switch (type) {
      BuiltInClass.sorcerer => current.sorcererSpellIds,
      BuiltInClass.warlock ||
      BuiltInClass.wizard ||
      BuiltInClass.bard => const <String>{},
      BuiltInClass.druid => current.druidCantripIds,
      _ => current.clericCantripIds,
    };
    final prefix = preparedCatalogSpellPrefix(type);
    return spells
        .where(
          (spell) =>
              spell.isCantrip &&
              !spell.isClassGrant &&
              (owned.contains(spell.id) || spell.id.startsWith(prefix)),
        )
        .toList();
  }

  List<Spell> replaceableClassSpells(BuiltInClass type, Character projected) {
    if (!gainsClassLevel(type, projected)) return [];
    final prefix = preparedCatalogSpellPrefix(type);
    return spells
        .where(
          (spell) =>
              !spell.isCantrip &&
              !spell.isClassGrant &&
              (type == BuiltInClass.sorcerer
                  ? widget.character.sorcererSpellIds.contains(spell.id)
                  : spell.id.startsWith(prefix)),
        )
        .toList();
  }

  bool gainsBardLevel(Character projected) =>
      projected.level > widget.character.level &&
      projected.level <= 20 &&
      projected.levelInClass('Bard') > widget.character.levelInClass('Bard');

  int bardSpellGain(Character projected, {bool secretsOnly = false}) {
    if (!gainsBardLevel(projected)) return 0;
    final before = widget.character.levelInClass('Bard');
    final after = projected.levelInClass('Bard');
    if (secretsOnly && after < 10) return 0;
    return quickSpellCount(BuiltInClass.bard, startingLevel: after) -
        quickSpellCount(
          BuiltInClass.bard,
          startingLevel: secretsOnly && before < 9 ? 9 : before,
        );
  }

  List<String> bardSpellOptions(Character projected) {
    final excluded = {
      ...spells.map((spell) => spell.name),
      ...originSpellReplacements.values,
      for (final swap in classSpellReplacements.values) swap.$2.name,
      ...rangerSpellSelections,
      ...paladinSpellSelections,
      for (final selected in preparationSelections.values) ...selected,
      ...bardDiscoveries,
      if (discoveryReplacement case (_, final next)) next.name,
      if (arcanumReplacement case (_, final next)) next.name,
    }.map(Spell.normalizedName).toSet();
    return quickSpellOptions(
      BuiltInClass.bard,
      projected.origin,
      1,
      startingLevel: projected.levelInClass('Bard'),
    ).where((name) => !excluded.contains(Spell.normalizedName(name))).toList();
  }

  List<Spell> replaceableBardSpells(Character projected) {
    if (!gainsBardLevel(projected)) return [];
    final current = widget.character;
    final legacyNames =
        current.characterClass == 'Bard' &&
            current.additionalClassLevels.isEmpty
        ? quickSpellOptions(
            BuiltInClass.bard,
            current.origin,
            1,
            startingLevel: current.levelInClass('Bard'),
          ).map(Spell.normalizedName).toSet()
        : const <String>{};
    return spells
        .where(
          (spell) =>
              spell.prepared &&
              spell.level > 0 &&
              !spell.isClassGrant &&
              (spell.id.startsWith(bardPreparedSpellPrefix) ||
                  legacyNames.contains(Spell.normalizedName(spell.name))),
        )
        .toList();
  }

  int bardDiscoveryGain(Character projected) {
    if (projected.level <= widget.character.level ||
        projected.level > 20 ||
        projected.levelInClass('Bard') < 6 ||
        projected.subclasses['Bard'] != 'College of Lore') {
      return 0;
    }
    return (loreBardDiscoveryCount -
            spells.where((spell) => spell.isBardDiscovery).length)
        .clamp(0, loreBardDiscoveryCount);
  }

  List<String> bardDiscoveryOptions(Character projected) =>
      magicalDiscoveryOptions(projected.levelInClass('Bard'), [
        ...spells.map((s) => s.name),
        ...rangerSpellSelections,
        ...paladinSpellSelections,
        for (final selected in preparationSelections.values) ...selected,
        for (final selected in cantripSelections.values) ...selected,
        for (final (_, next) in cantripReplacements.values) next.name,
        ...bardSpellSelections,
        if (bardSpellReplacement case (_, final next)) next.name,
        ...originSpellGrants(projected).map((grant) => grant.$2),
      ]);

  List<Spell> replaceableDiscoveries(Character projected) {
    final bardLevel = projected.levelInClass('Bard');
    if (projected.level <= widget.character.level ||
        projected.level > 20 ||
        bardLevel <= widget.character.levelInClass('Bard') ||
        bardLevel < 6 ||
        projected.subclasses['Bard'] != 'College of Lore') {
      return [];
    }
    return spells.where((spell) => spell.isBardDiscovery).toList();
  }

  List<Spell> replaceableArcana(Character projected) {
    final level = projected.levelInClass('Warlock');
    if (projected.level <= widget.character.level ||
        projected.level > 20 ||
        level <= widget.character.levelInClass('Warlock')) {
      return [];
    }
    final tiers = warlockArcanumTiers(level);
    return spells
        .where(
          (spell) =>
              spell.isMysticArcanum &&
              tiers.contains(spell.level) &&
              arcanumReplacements(spell).isNotEmpty,
        )
        .toList();
  }

  List<String> arcanumReplacements(Spell spell) {
    final previous = spells
        .where((entry) => entry.isMysticArcanum)
        .map((entry) => Spell.normalizedName(entry.name))
        .toSet();
    return mysticArcanumOptions(
      spell.level,
    ).where((name) => !previous.contains(Spell.normalizedName(name))).toList();
  }

  Iterable<BuiltInClass> eligibleSubclassClasses(
    int level,
    Map<String, int> allocation,
  ) sync* {
    final primary = BuiltInClass.named(widget.character.characterClass);
    final primaryLevel =
        level - allocation.values.fold<int>(0, (sum, count) => sum + count);
    if (primary != null && primaryLevel >= 3) yield primary;
    for (final entry in allocation.entries) {
      if (entry.value >= 3) yield BuiltInClass.named(entry.key)!;
    }
  }

  List<String> earnedImprovements(int level, Map<String, int> allocation) {
    final current = widget.character;
    final primary = BuiltInClass.named(current.characterClass);
    if (primary == null || level < current.level || level > 20) return [];
    final primaryLevel =
        level - allocation.values.fold<int>(0, (sum, n) => sum + n);
    if (primaryLevel < 1) return [];
    final carried = <String>[];
    final gained = <String>[];
    final alternatives = <String>[];
    final afterEntry = <String>[];
    for (final entry in {primary.label: primaryLevel, ...allocation}.entries) {
      final before = current.levelInClass(entry.key);
      final type = BuiltInClass.named(entry.key);
      if (type == null) continue;
      // Spend standard improvements first, keeping the level 19 choice open
      // for an Epic Boon until the last ordinary feat is assigned.
      if (entry.value >= 19 &&
          pendingBoon == null &&
          current.epicBoon == null &&
          !current.choseAlternativeFeat &&
          (before < 19 ||
              current.pendingImprovements.contains('${type.label} 19'))) {
        alternatives.add('${type.label} 19');
      }
      for (final tier in type.abilityImprovementLevels) {
        if (tier > entry.value) continue;
        final key = '${type.label} $tier';
        if (current.claimedImprovements.contains(key)) continue;
        if (current.pendingImprovements.contains(key)) {
          carried.add(key);
        } else if (tier > before && level > current.level) {
          (before > 0 ? gained : afterEntry).add(key);
        }
      }
    }
    return [...carried, ...gained, ...afterEntry, ...alternatives];
  }

  Iterable<String> multiclassRequirements(
    Map<String, int> allocation,
    List<String> earned,
  ) sync* {
    final current = widget.character;
    final entering = allocation.keys.where(
      (name) => current.levelInClass(name) == 0,
    );
    if (entering.isEmpty) return;
    for (final name in {
      current.characterClass,
      ...current.additionalClassLevels.keys,
      ...entering,
    }) {
      final missing = BuiltInClass.named(
        name,
      )?.unmetMulticlassRequirement((ability) => entryScore(ability, earned));
      if (missing != null) yield 'Multiclassing requires $missing for $name.';
    }
  }

  // A jump can earn an improvement before multiclass entry. A new class
  // cannot supply its own prerequisite with a later milestone.
  int entryScore(Ability ability, List<String> earned) {
    var score = widget.character.scoreFor(ability);
    for (final (index, milestone) in earned.indexed) {
      if (index >= improvements.length) break;
      final source = milestone.substring(0, milestone.lastIndexOf(' '));
      if (widget.character.levelInClass(source) < 1) continue;
      final (first, second) = improvements[index];
      if (first == ability) score++;
      if (second == ability) score++;
    }
    return score;
  }

  int abilityImprovementCount(int level, Map<String, int> allocation) =>
      earnedImprovements(level, allocation).length;

  final pendingStyles = <String, FightingStyleChoice>{};
  final warriorPicks = <String, Set<String>>{};
  final styleFeats = <FightingStyleChoice>{};

  Iterable<FightingStyleChoice> qualifyingStyleFeats(
    Character projected,
  ) sync* {
    if (!projected.hasFightingStyleFeature) return;
    final hero = applyPendingStyles(projected);
    for (final style in FightingStyleChoice.values) {
      if (style != FightingStyleChoice.later &&
          style.availableOn(hero) &&
          !features.any(
            (f) => f.id == Character.advancementFeatId(style.featSource),
          )) {
        yield style;
      }
    }
  }

  Future<void> chooseWarriorCantrips(String source, String style) async {
    final ranger = source == 'Ranger';
    final names = await showDialog<Set<String>>(
      context: context,
      builder: (context) => WarriorCantripsDialog(
        style: style,
        characterClass: source,
        sourceClass: ranger ? 'Druid' : 'Cleric',
        castingAbility: ranger ? 'Wisdom' : 'Charisma',
        options: ranger ? druidicWarriorOptions : blessedWarriorOptions,
        current: warriorPicks[source] ?? const {},
        existing: false,
      ),
    );
    if (!mounted || names == null) return;
    setState(() {
      pendingStyles.remove(source);
      warriorPicks[source] = names;
    });
  }

  Character grantWarriorCantrips(Character advanced) {
    var result = advanced;
    for (final entry in warriorPicks.entries) {
      if (!result.unspentStyleGrants.contains(entry.key)) continue;
      final ranger = entry.key == 'Ranger';
      result = ranger
          ? withRangerSpellGrants(
              chooseDruidicWarrior(
                result,
                entry.value,
                confirmedStyle: true,
                replacementAvailable: false,
              ),
            )
          : chooseBlessedWarrior(result, entry.value);
      final prefix = ranger
          ? druidicWarriorSpellPrefix
          : blessedWarriorSpellPrefix;
      result = result.copyWith(
        initiallyPinnedActionKeys: {
          ...result.initiallyPinnedActionKeys,
          for (final spell in result.spells)
            if (spell.id.startsWith(prefix)) spell.actionKey,
        },
      );
    }
    return result;
  }

  Character applyFeatStyles(Character draft) {
    var result = draft;
    for (final feat in styleFeats) {
      if (result.hasFightingStyleFeature && feat.availableOn(result)) {
        result = feat.grant(result, feat.featSource);
      }
    }
    return result;
  }

  Character applyPendingStyles(Character draft) {
    var result = applyFeatStyles(draft);
    for (final source in const ['Fighter', 'Champion', 'Paladin', 'Ranger']) {
      final choice = pendingStyles[source];
      if (choice != null &&
          result.unspentStyleGrants.contains(source) &&
          choice.availableOn(result)) {
        result = choice.grant(result, source);
      }
    }
    return result;
  }

  Iterable<Widget> advancementStyleControls(Character projected) sync* {
    var draft = applyFeatStyles(projected);
    for (final source in const ['Fighter', 'Champion', 'Paladin', 'Ranger']) {
      if (!draft.unspentStyleGrants.contains(source)) continue;
      final options = FightingStyleChoice.values
          .where((style) => style.availableOn(draft))
          .toList();
      if (source == 'Ranger' || source == 'Paladin') {
        final style = source == 'Ranger'
            ? 'Druidic Warrior'
            : 'Blessed Warrior';
        final picks = warriorPicks[source];
        if (picks != null) {
          yield InputChip(
            label: Text('$style · ${picks.join(", ")}'),
            onPressed: () => chooseWarriorCantrips(source, style),
            onDeleted: () => setState(() => warriorPicks.remove(source)),
          );
          continue;
        }
        yield TextButton(
          key: ValueKey('advancement-warrior-$source'),
          onPressed: () => chooseWarriorCantrips(source, style),
          child: Text('Choose $style cantrips'),
        );
      }
      if (options.length <= 1) continue;
      final selected = options.contains(pendingStyles[source])
          ? pendingStyles[source]!
          : FightingStyleChoice.later;
      yield InputDecorator(
        decoration: InputDecoration(labelText: '$source Fighting Style'),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<FightingStyleChoice>(
            key: ValueKey('advancement-style-$source'),
            value: selected,
            isExpanded: true,
            items: [
              for (final style in options)
                DropdownMenuItem(value: style, child: Text(style.label)),
            ],
            onChanged: (value) => setState(() {
              if (value == null || value == FightingStyleChoice.later) {
                pendingStyles.remove(source);
              } else {
                pendingStyles[source] = value;
              }
              if (source == 'Fighter' && value == FightingStyleChoice.later) {
                pendingStyles.remove('Champion');
              }
              if (value != null && value != FightingStyleChoice.later) {
                pendingStyles.removeWhere(
                  (key, style) => key != source && style == value,
                );
              }
            }),
          ),
        ),
      );
      draft = selected.grant(draft, source);
    }
  }

  final earnedSpellChoices = QuickSpellChoices();
  final pendingFeats = <String>{};
  final initiateFeats = <String, Feature>{};

  Set<String> get remainingInitiateLists {
    final lists = availableLessonMagicClasses(widget.character);
    final lesson = selectedLessonMagicFeature(widget.character);
    if (lesson != null) lists.remove(parseWarlockLesson(lesson)?.choices.first);
    for (final id in initiateFeats.keys) {
      lists.remove(id.split(':').last);
    }
    return lists;
  }

  static const advancementFeats = [
    'alert',
    'crafter',
    'healer',
    'lucky',
    'magicInitiate',
    'musician',
    'skilled',
    'savageAttacker',
    'tavernBrawler',
    'tough',
  ];

  final featTraining = <String, Set<String>>{};

  String featType(String key) => key.split(':').first;

  String nextTrainingKey(String id) {
    var key = id;
    var index = 1;
    while (pendingFeats.contains(key) ||
        features.any(
          (feature) => feature.id == Character.advancementFeatId(key),
        )) {
      key = '$id:${++index}';
    }
    return key;
  }

  Map<String, String> trainingOptions(String id) {
    final taken = {
      for (final entry in featTraining.entries)
        if (entry.key != id) ...entry.value,
      for (final skill in standardSkills)
        if (widget.character.proficiencyFor(skill) != SkillProficiency.none)
          'skill:${skill.id}',
      for (final tool in widget.character.toolProficiencies) 'tool:$tool',
      for (final skill in multiclassSkillChoices.values) 'skill:$skill',
      if (bardInstrument != null) 'tool:$bardInstrument',
      if (classAllocation.containsKey('Rogue')) 'tool:Thieves’ Tools',
    };
    return warlockLessonTrainingCatalog(featType(id))
      ..removeWhere((key, _) => taken.contains(key));
  }

  bool canSelectLevelFeat(String id) {
    if (id == 'magicInitiate') return remainingInitiateLists.isNotEmpty;
    if (id != 'skilled' &&
        (widget.character.hasOriginFeat(id) || pendingFeats.contains(id))) {
      return false;
    }
    return !warlockLessonTrainingFeats.contains(id) ||
        trainingOptions(nextTrainingKey(id)).length >= 3;
  }

  Future<Set<String>?> chooseTraining(String id) {
    final options = trainingOptions(id);
    final chosen = <String>{};
    return showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text('${originFeats[featType(id)]} · ${chosen.length}/3'),
          content: SizedBox(
            width: 360,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final entry in options.entries)
                  CheckboxListTile(
                    title: Text(entry.value),
                    value: chosen.contains(entry.key),
                    onChanged: chosen.length == 3 && !chosen.contains(entry.key)
                        ? null
                        : (value) => refresh(() {
                            if (value == true) {
                              chosen.add(entry.key);
                            } else {
                              chosen.remove(entry.key);
                            }
                          }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: chosen.length == 3
                  ? () => Navigator.pop(context, chosen)
                  : null,
              child: const Text('Apply training'),
            ),
          ],
        ),
      ),
    );
  }

  int get improvementCount =>
      improvements.length + pendingFeats.length + styleFeats.length;
  int get assignedAbilityPoints => improvementCount * 2;

  Future<void> chooseLevelFeat() async {
    final level = int.tryParse(levelController.text) ?? 0;
    if (improvementCount >= abilityImprovementCount(level, classAllocation)) {
      showProgressionMessage(
        'Enter a class level that grants another improvement.',
      );
      return;
    }
    final projected = widget.character.copyWith(
      level: level,
      additionalClassLevels: classAllocation,
      subclasses: subclasses,
    );
    final styleOptions = qualifyingStyleFeats(projected).toList();
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose a feat'),
        children: [
          for (final style in styleOptions)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, style.featSource),
              child: Text('Fighting Style · ${style.label}'),
            ),
          for (final id in advancementFeats)
            if (canSelectLevelFeat(id))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      originFeats[id]!,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(originFeatGuidance[id]!),
                  ],
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    final style = styleOptions
        .where((value) => value.featSource == selected)
        .firstOrNull;
    if (style != null) {
      setState(() => styleFeats.add(style));
      return;
    }
    if (selected == 'magicInitiate') {
      final choices = await chooseMagicInitiateOptions(
        context,
        remainingInitiateLists,
      );
      if (!mounted || choices == null) return;
      final id = 'magicInitiate:${choices.first}';
      setState(() {
        initiateFeats[id] = advancementMagicFeature(choices);
        pendingFeats.add(id);
      });
      return;
    }
    if (warlockLessonTrainingFeats.contains(selected)) {
      final key = nextTrainingKey(selected);
      final choices = await chooseTraining(key);
      if (!mounted || choices == null) return;
      setState(() {
        featTraining[key] = choices;
        pendingFeats.add(key);
      });
      return;
    }
    setState(() => pendingFeats.add(selected));
  }

  bool get hasGrapplerGrant => widget.character.features.any(
    (feature) => feature.id == Character.grapplerFeatureId,
  );

  Future<void> chooseGrappler() async {
    final level = int.tryParse(levelController.text) ?? 0;
    if (hasGrapplerGrant || grapplerIncrease != null) return;
    if (level < 4 ||
        assignedAbilityPoints >=
            2 * abilityImprovementCount(level, classAllocation)) {
      showProgressionMessage(
        'Grappler requires an available improvement at level 4 or higher.',
      );
      return;
    }
    const scores = [Ability.strength, Ability.dexterity];
    if (!scores.any((ability) => improvedScore(ability) >= 13)) {
      showProgressionMessage(
        'Grappler requires Strength or Dexterity 13 before taking the feat.',
      );
      return;
    }
    if (scores.every((ability) => improvedScore(ability) >= 20)) {
      showProgressionMessage(
        'Strength and Dexterity have both reached the limit of 20.',
      );
      return;
    }
    final choice = await showDialog<Ability>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Grappler'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Use one improvement to gain Punch and Grab, Attack Advantage and Fast Wrestler. Choose one increase, up to 20.',
            ),
          ),
          for (final ability in scores)
            if (improvedScore(ability) < 20)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, ability),
                child: Text(
                  '${ability.label} +1 · ${improvedScore(ability)} → ${improvedScore(ability) + 1}',
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (mounted && choice != null) {
      setState(() {
        improvements.add((choice, null));
      });
    }
  }

  bool supportsPendingGrappler((Ability, Ability?) choice) {
    if (choice.$2 == null || grapplerIncrease == null) return false;
    // The feat's own point cannot satisfy its prerequisite.
    return [Ability.strength, Ability.dexterity].every((ability) {
      final removed = [
        choice.$1,
        choice.$2,
        grapplerIncrease,
      ].where((a) => a == ability).length;
      return improvedScore(ability) - removed < 13;
    });
  }

  int improvedScore(Ability ability) =>
      widget.character.scoreFor(ability) + (abilityIncreases[ability] ?? 0);

  bool get grantsBodyAndMind => reachesCapstone('Monk', bodyAndMindFeature.id);

  bool get grantsPrimalChampion =>
      reachesCapstone('Barbarian', primalChampionFeature.id);

  bool reachesCapstone(String className, String marker) {
    if (widget.character.features.any((feature) => feature.id == marker)) {
      return false;
    }
    final target = int.tryParse(levelController.text) ?? 0;
    if (target > 20 || widget.character.levelInClass(className) >= 20) {
      return false;
    }
    final classLevel = widget.character.characterClass == className
        ? target -
              classAllocation.values.fold<int>(0, (sum, value) => sum + value)
        : classAllocation[className] ?? 0;
    return classLevel >= 20;
  }

  ({EpicBoon boon, Ability ability})? pendingBoon;

  Character boonCandidate(int level, Map<String, int> allocation) =>
      widget.character.copyWith(
        level: level,
        additionalClassLevels: allocation,
        abilityScores: {
          for (final ability in Ability.values) ability: improvedScore(ability),
        },
      );

  Future<void> chooseLevelBoon() async {
    final candidate = boonCandidate(
      int.tryParse(levelController.text) ?? 0,
      classAllocation,
    );
    final choice = await pickEpicBoon(context, candidate);
    if (!mounted || choice == null) return;
    setState(() => pendingBoon = choice);
  }

  int finalScore(Ability ability) {
    final score =
        improvedScore(ability) + (pendingBoon?.ability == ability ? 1 : 0);
    final granted =
        (grantsBodyAndMind && bodyAndMindAbilities.contains(ability)) ||
        (grantsPrimalChampion && primalChampionAbilities.contains(ability));
    return granted ? capstoneAbilityScore(score) : score;
  }

  int modifierChange(Ability ability) =>
      ((finalScore(ability) - 10) / 2).floor() -
      widget.character.abilityModifierFor(ability);

  Future<void> chooseAbilityImprovement() async {
    final level = int.tryParse(levelController.text) ?? 0;
    if (assignedAbilityPoints >=
        2 * abilityImprovementCount(level, classAllocation)) {
      showProgressionMessage(
        'Enter a level that grants another Ability Score Improvement.',
      );
      return;
    }
    Ability? first;
    Ability? second;
    final picks = await showDialog<(Ability, Ability)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ability Score Improvement'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final isFirst in [true, false])
                DropdownButtonFormField<Ability>(
                  key: ValueKey(isFirst ? 'asi-first' : 'asi-second'),
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: isFirst ? 'First +1' : 'Second +1',
                  ),
                  items: [
                    for (final ability in Ability.values)
                      if (improvedScore(ability) < 20)
                        DropdownMenuItem(
                          value: ability,
                          child: Text(
                            '${ability.label} (${improvedScore(ability)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                  ],
                  onChanged: (ability) => setDialogState(() {
                    if (isFirst) {
                      first = ability;
                    } else {
                      second = ability;
                    }
                  }),
                ),
              if (first != null &&
                  first == second &&
                  improvedScore(first!) > 18)
                const Text('An ability score cannot exceed 20.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  first != null &&
                      second != null &&
                      (first != second || improvedScore(first!) <= 18)
                  ? () => Navigator.pop(context, (first!, second!))
                  : null,
              child: const Text('Apply Ability Increase'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || picks == null) return;
    setState(() => improvements.add(picks));
  }

  void showProgressionMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  late bool useRolledHp =
      widget.character.hitPointMethod == HitPointMethod.manual;
  List<HitPointGain>? confirmedRolls;

  List<HitPointGain> gainedDice(BuiltInClass primary, int level) {
    final allocation = classAllocation;
    final primaryLevel =
        level - allocation.values.fold<int>(0, (a, n) => a + n);
    final next = {primary.label: primaryLevel, ...allocation};
    return [
      for (final entry in next.entries)
        if (BuiltInClass.named(entry.key) case final type?)
          for (
            var n = widget.character.levelInClass(entry.key) + 1;
            n <= entry.value;
            n++
          )
            (type: type, tier: n),
    ];
  }

  Future<void> applyLevelUpDefaults(BuiltInClass primary) async {
    final current = widget.character;
    final level = int.tryParse(levelController.text);
    if (level == null || level <= current.level || level > 20) {
      showProgressionMessage('Enter a higher level, up to level 20.');
      return;
    }
    final allocation = classAllocation;
    final primaryLevel =
        level - allocation.values.fold<int>(0, (sum, count) => sum + count);
    final nextLevels = {primary.label: primaryLevel, ...allocation};
    final previousLevels = {
      primary.label: current.levelInClass(primary.label),
      ...current.additionalClassLevels,
    };
    if (primaryLevel < 1 ||
        previousLevels.entries.any(
          (entry) => (nextLevels[entry.key] ?? 0) < entry.value,
        )) {
      showProgressionMessage(
        'Keep existing class levels to calculate level-up HP.',
      );
      return;
    }
    final constitution = current.abilityModifierFor(Ability.constitution);
    final dice = gainedDice(primary, level);
    if (dice.length != level - current.level) {
      showProgressionMessage(
        'Review the proposed class levels before calculating HP.',
      );
      return;
    }
    if (useRolledHp) {
      final maximum = await enterAdvancementRolls(
        context,
        dice,
        constitution,
        current.maxHp,
      );
      if (!mounted || maximum == null) return;
      confirmedRolls = dice;
      maxHpController.text = '$maximum';
    } else {
      confirmedRolls = null;
      var maximumHp = current.maxHp;
      for (final gain in dice) {
        maximumHp += advancementHitPoints(
          constitution,
          gain.type.hitDie ~/ 2 + 1,
        );
      }
      maxHpController.text = '$maximumHp';
    }
    proficiencyController.text = '${2 + (level - 1) ~/ 4}';
  }

  List<CharacterResource> updatedSpellSlotResources(
    int level,
    Map<String, int> allocation,
  ) {
    final wasMulticlass = widget.character.additionalClassLevels.isNotEmpty;
    if (allocation.isEmpty &&
        !wasMulticlass &&
        !(restoreSlotsAtLevel == level &&
            level >= widget.character.level &&
            !resources.any(isClassSlot)) &&
        (level == widget.character.level || !resources.any(isClassSlot))) {
      return [...resources];
    }
    final slots = spellSlotsForClassLevels(
      widget.character.characterClass,
      level,
      allocation,
    );
    if (slots.isEmpty && !wasMulticlass) return [...resources];
    return [
      for (final resource in resources)
        if (!isClassSlot(resource)) resource,
      ...slots,
    ];
  }

  List<CharacterResource> updatedResources(
    int level,
    Map<String, int> allocation,
  ) {
    final primary = BuiltInClass.named(widget.character.characterClass);
    final slotsAndResources = updatedSpellSlotResources(level, allocation);
    if (primary == null) return slotsAndResources;
    final primaryLevel =
        level - allocation.values.fold<int>(0, (sum, value) => sum + value);
    final charisma = ((finalScore(Ability.charisma) - 10) / 2).floor();
    final wisdom = ((finalScore(Ability.wisdom) - 10) / 2).floor();
    final generated = [
      ...primary.classResources(
        primaryLevel,
        charismaModifier: charisma,
        wisdomModifier: wisdom,
        subclass: subclasses[primary.label],
      ),
      for (final entry in allocation.entries)
        ...BuiltInClass.named(entry.key)!.classResources(
          entry.value,
          charismaModifier: charisma,
          wisdomModifier: wisdom,
          subclass: subclasses[entry.key],
        ),
    ].where((resource) => progressingClassResourceIds.contains(resource.id));
    return [
      for (final resource in slotsAndResources)
        if (!progressingClassResourceIds.contains(resource.id)) resource,
      ...generated,
    ];
  }

  int? acceptedArmour;

  int? suggestedArmour(Character projected) {
    final current = widget.character;
    if (current.origin == null ||
        current.origin!.choices['equipArmour'] == 'no' ||
        projected.level < 1 ||
        projected.level > 20 ||
        projected.levelInClass(current.characterClass) < 1) {
      return null;
    }
    final equipped = projected.copyWith(
      abilityScores: {
        ...current.abilityScores,
        for (final ability in Ability.values) ability: finalScore(ability),
      },
    );
    final armour = startingArmourClass(equipped);
    if (armour < 1 ||
        armour > 99 ||
        armour == current.armourClass ||
        armour == startingArmourClass(current)) {
      return null;
    }
    return armour;
  }

  Widget armourReview(int armour) => CheckboxListTile(
    key: const ValueKey('advancement-apply-armour'),
    title: Text('Armour Class · ${widget.character.armourClass} → $armour'),
    subtitle: const Text(
      'Use the starting equipment calculation. Leave unchecked to keep your current AC if your equipment or defences have changed.',
    ),
    value: acceptedArmour == armour,
    onChanged: (selected) =>
        setState(() => acceptedArmour = selected == true ? armour : null),
  );

  int projectedMaxHp(int enteredHp, int level) =>
      enteredHp +
      widget.character.originHpPerLevel * (level - widget.character.level) +
      (pendingFeats.contains('tough') ? 2 * level : 0) +
      modifierChange(Ability.constitution) * level +
      (applyDraconicHpAdjustment ? draconicHpAdjustment : 0);

  int projectedInitiative(int proficiency) {
    final current = widget.character;
    return current.initiativeModifier +
        modifierChange(Ability.dexterity) +
        (pendingFeats.contains('alert') ? proficiency : 0) +
        (current.hasOriginFeat('alert')
            ? proficiency - current.proficiencyBonus
            : 0);
  }

  Widget levelPreview() => ListenableBuilder(
    listenable: Listenable.merge([
      levelController,
      maxHpController,
      proficiencyController,
      ...additionalClasses.values,
    ]),
    builder: (context, _) {
      final draft = int.tryParse(levelController.text) ?? 0;
      final hp = int.tryParse(maxHpController.text) ?? 0;
      final proficiency = int.tryParse(proficiencyController.text);
      if (draft < 1 ||
          draft > 20 ||
          hp < 1 ||
          proficiency == null ||
          proficiency < 0 ||
          proficiency > 10) {
        return const SizedBox.shrink();
      }
      final maximum = projectedMaxHp(hp, draft);
      final initiative = projectedInitiative(proficiency);
      final live = widget.character.currentHp.clamp(0, maximum.clamp(0, 999));
      return Text(
        'After saving · HP $live/$maximum · Initiative ${initiative >= 0 ? "+" : ""}$initiative',
        key: const ValueKey('advancement-calculated-max-hp'),
      );
    },
  );

  Future<void> previewProgression() async {
    final draft = int.tryParse(levelController.text) ?? 0;
    final current = widget.character;
    final allocation = classAllocation;
    final primary = draft - allocation.values.fold<int>(0, (n, v) => n + v);
    if (draft < 1 ||
        draft > 20 ||
        primary < 1 ||
        additionalClasses.values.any(
          (c) => numberBetween(c.text, 0, 19) != null,
        )) {
      showProgressionMessage(
        'Review level and class allocation before previewing.',
      );
      return;
    }
    final classes = {current.characterClass: primary, ...allocation};
    final projected = updatedResources(draft, allocation);
    final candidate = current.copyWith(
      level: draft,
      additionalClassLevels: allocation,
      subclasses: {
        for (final entry in eligibleSubclassClasses(draft, allocation))
          entry.label: ?subclasses[entry.label],
      },
      resources: projected,
    );
    final styled = applyPendingStyles(
      candidate.copyWith(
        divineOrder: divineOrder,
        primalOrder: primalOrder,
        elementalFury: elementalFury,
        clearElementalFury: candidate.levelInClass("Druid") < 7,
        clearPrimalOrder: candidate.levelInClass("Druid") == 0,
        clearDivineOrder: candidate.levelInClass("Cleric") == 0,
        clearBlessedStrikes: candidate.levelInClass("Cleric") < 7,
        blessedStrikes: blessedStrikes,
      ),
    );
    final trained = trainingDraft(
      styled.copyWith(
        metamagicOptions: draftMetamagic,
        elementalAffinity: candidate.hasElementalAffinity
            ? draftAffinity
            : null,
        hunterPrey: draftPrey,
        hunterDefense: draftDefense,
      ),
    );
    final withGrants = trained == null
        ? null
        : earnedSpellChoices.addEarnedChoices(
            trained.copyWith(spells: [...spells, ...wizardChoices()]),
          );
    final reviewed = withGrants == null
        ? null
        : withDraftInvocations(withGrants);
    final outstanding = reviewed == null
        ? [
            'Review conflicting training, spell or invocation choices before saving.',
          ]
        : outstandingClassChoices(
            reviewed,
            selectedWarriors: warriorPicks.keys.toSet(),
            terrain: widget.druidLand ?? initialTerrain,
          );
    final suggestedAc = suggestedArmour(candidate);
    final oldCapacity = primaryMasteryCapacity(
      current.levelInClass(current.characterClass),
    );
    final nextCapacity = primaryMasteries(draft);
    final selectedTypes = masteryTypes(weapons);
    final releasedTypes = masteryTypes(
      current.weapons,
    ).difference(selectedTypes);
    final lostBenefits = removedClassBenefits(
      current,
      reviewed ?? candidate,
      previousTerrain: widget.druidLand,
      terrain: widget.druidLand ?? initialTerrain,
    );
    final gains = newClassGrants(
      current,
      reviewed ?? candidate,
      includePreviousValues: true,
      previousTerrain: widget.druidLand,
      terrain: widget.druidLand ?? initialTerrain,
    );
    final diceTotals = RestPlan.totalHitDiceBySize(candidate);
    final diceLeft = widget.restState == null
        ? const <int, int>{}
        : RestPlan.availableHitDiceBySize(candidate, widget.restState!);
    final old = {for (final pool in current.resources) pool.id: pool};
    final pools = projected.where(
      (pool) =>
          progressingClassResourceIds.contains(pool.id) &&
          (old[pool.id]?.maximum != pool.maximum ||
              old[pool.id]?.rechargePeriod != pool.rechargePeriod),
    );
    String resourceReview(CharacterResource pool) {
      final previous = old[pool.id];
      final remaining = widget.remainingResources[pool.id];
      final next = pool.afterAdvancement(previous, remaining);
      final result = '$next/${pool.maximum} · ${pool.classRecoveryLabel}';
      if (previous == null) return '${pool.name} · New · $result';
      final before = remaining ?? previous.initialValue;
      return '${pool.name} · $before/${previous.maximum} · ${previous.classRecoveryLabel} → $result';
    }

    final kept = projected.map((r) => r.id).toSet();
    final removedPools = current.resources.where(
      (pool) =>
          progressingClassResourceIds.contains(pool.id) &&
          !kept.contains(pool.id),
    );
    final slots = projected.where((r) => spellSlotLevel(r) != null);
    final priorSlots = current.resources.where(isClassSlot);
    final previousPact = priorSlots
        .where((r) => r.rechargePeriod == RechargePeriod.shortRest)
        .firstOrNull;
    final nextPact = slots
        .where((r) => r.rechargePeriod == RechargePeriod.shortRest)
        .firstOrNull;
    final lostSlots = priorSlots.where(
      (r) => r.rechargePeriod == RechargePeriod.shortRest
          ? nextPact == null
          : !slots.any(
              (next) =>
                  next.id == r.id && next.rechargePeriod == r.rechargePeriod,
            ),
    );
    final milestones = earnedImprovements(draft, allocation);
    final activeClass = BuiltInClass.named(current.characterClass);
    final entering = allocation.keys
        .where((name) => current.levelInClass(name) == 0)
        .toList();
    final requirements = multiclassRequirements(
      allocation,
      milestones,
    ).toList();
    final suggested = 2 + (draft - 1) ~/ 4;
    final proficiency = int.tryParse(proficiencyController.text);
    final entered = int.tryParse(maxHpController.text);
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final restoreClassSlots = restoreSlotsAtLevel == draft;
    final canRestore =
        allocation.isEmpty &&
        current.additionalClassLevels.isEmpty &&
        draft >= current.level &&
        !resources.any(isClassSlot) &&
        spellSlotsForClassLevels(
          current.characterClass,
          draft,
          allocation,
        ).isNotEmpty;
    final toggle = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Level-up preview'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Class levels',
              key: const ValueKey('advancement-class-split-preview'),
              style: titleStyle,
            ),
            for (final entry in classes.entries)
              Text(
                '${entry.key} · ${current.levelInClass(entry.key)} → ${entry.value}',
              ),
            if (allocation.isNotEmpty ||
                current.additionalClassLevels.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Multiclass review',
                key: const ValueKey('multiclass-level-up-guidance'),
                style: titleStyle,
              ),
              if (requirements.isNotEmpty)
                for (final warning in requirements)
                  Text(
                    warning,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  )
              else if (entering.isNotEmpty)
                Text('Entry requirements met · ${entering.join(', ')}'),
              for (final type in BuiltInClass.values)
                if (candidate.levelInClass(type.label) > 0)
                  Text(
                    '${type.label} · ${candidate.levelInClass(type.label)}d${type.hitDie}',
                  ),
              for (final label in entering)
                if (BuiltInClass.named(label)?.multiclassEquipmentTraining
                    case final training?)
                  Text('$label · $training'),
            ],
            if (diceTotals.isNotEmpty && widget.restState != null)
              Text(
                'Hit Dice after saving · ${[for (final entry in diceTotals.entries) 'd${entry.key} ${diceLeft[entry.key]}/${entry.value}'].join(' · ')}',
                key: const ValueKey('advancement-live-hit-dice'),
              ),
            if (confirmedRolls case final dice?
                when activeClass != null &&
                    !listEquals(dice, gainedDice(activeClass, draft)))
              Text(
                'Review Hit Dice after changing the class levels.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 12),
            Text(
              'Proficiency +$suggested by level',
              key: const ValueKey('advancement-derived-proficiency'),
              style: titleStyle,
            ),
            if (proficiency != null && proficiency >= 0 && proficiency <= 10)
              Text(
                'Chosen proficiency +$proficiency · Initiative ${projectedInitiative(proficiency) >= 0 ? "+" : ""}${projectedInitiative(proficiency)}',
                key: const ValueKey('advancement-derived-initiative'),
              ),
            if (entered != null && entered >= 1 && entered <= 999)
              Text('Maximum HP on save · ${projectedMaxHp(entered, draft)}'),
            if (suggestedAc != null)
              Text(
                'Starting equipment AC · $suggestedAc · Saving ${acceptedArmour == suggestedAc ? suggestedAc : current.armourClass}',
              ),
            if (milestones.isNotEmpty)
              Text(
                'Improvements · $improvementCount of ${milestones.length} assigned',
              ),
            if (gains.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Class feature changes',
                key: const ValueKey('advancement-new-features'),
                style: titleStyle,
              ),
              Text(
                gains.join('\n'),
                key: const ValueKey('advancement-dnd-level-grants'),
              ),
            ],
            if (nextCapacity < oldCapacity || releasedTypes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Weapon Mastery after saving', style: titleStyle),
              Text(
                'Limit $oldCapacity → $nextCapacity · ${selectedTypes.length} selected',
                key: const ValueKey('advancement-mastery-change'),
              ),
              if (selectedTypes.length > nextCapacity)
                const Text(
                  'Previous choices stay recorded. Review excess mastery under Weapons before using it.',
                ),
              for (final type in releasedTypes)
                Text(
                  'Remove mastery · ${current.weapons.firstWhere((weapon) => weapon.mastery != null && WeaponMastery.weaponType(weapon.name) == type).name}',
                ),
            ],
            if (requiredReleases(candidate) > 0) ...[
              const SizedBox(height: 12),
              Text('Attunement after saving', style: titleStyle),
              Text(
                'Limit ${candidate.attunementCapacity} · ${stagedReleases.length} of ${requiredReleases(candidate)} selected to end',
              ),
              for (final (i, item) in inventory.indexed)
                if (stagedReleases.contains(i))
                  Text(
                    'End attunement · ${item.name}',
                    key: ValueKey('advancement-attunement-loss-$i'),
                  ),
            ],
            if (lostBenefits.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Features removed after saving', style: titleStyle),
              Text(
                lostBenefits.join('\n'),
                key: const ValueKey('advancement-removed-benefits'),
              ),
            ],
            if (outstanding.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Choices to review', style: titleStyle),
              Text(
                outstanding.join('\n'),
                key: const ValueKey('advancement-outstanding-choices'),
              ),
            ],
            if (slots.isNotEmpty || lostSlots.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Spell slots after saving',
                key: const ValueKey('advancement-spell-slot-preview'),
                style: titleStyle,
              ),
              if (previousPact != null &&
                  nextPact != null &&
                  spellSlotLevel(previousPact) != spellSlotLevel(nextPact))
                Text(
                  'Pact Magic · Level ${spellSlotLevel(previousPact)} → ${spellSlotLevel(nextPact)} · Spent uses carry over',
                  key: const ValueKey('advancement-pact-transition'),
                ),
              for (final slot in lostSlots)
                Text(
                  '${slot.name} · ${widget.remainingResources[slot.id] ?? slot.initialValue}/${slot.maximum} · Removed for this class split',
                  key: ValueKey('advancement-removed-slot-${slot.id}'),
                ),
              for (final slot in slots)
                Text(
                  '${slot.name} · ${remainingSpellSlots(slot, current.resources, widget.remainingResources)}/${slot.maximum}',
                ),
            ],
            if (canRestore && !restoreClassSlots)
              const Text(
                'Class spell slots are missing. Adding them starts each pool at full capacity.',
              ),
            if (pools.isNotEmpty || removedPools.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Class resources after saving', style: titleStyle),
              for (final pool in pools)
                Text(
                  resourceReview(pool),
                  key: ValueKey('advancement-class-pool-${pool.id}'),
                ),
              for (final pool in removedPools)
                Text(
                  '${pool.name} · ${widget.remainingResources[pool.id] ?? pool.initialValue}/${pool.maximum} · Removed for this class split',
                  key: ValueKey('advancement-removed-pool-${pool.id}'),
                ),
            ],
          ],
        ),
        actions: [
          if (canRestore)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                restoreClassSlots ? 'Undo class slots' : 'Add class slots',
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to choices'),
          ),
        ],
      ),
    );
    if (toggle == true && mounted) {
      setState(() => restoreSlotsAtLevel = restoreClassSlots ? null : draft);
      await previewProgression();
    }
  }

  final trainingPicks = <ClassTraining, Set<String>>{};

  String? rogueLanguage;
  final rangerPicks = <int, (Set<String>, Set<String>)>{};

  Character? applyTraining(Character draft) {
    for (final entry in trainingPicks.entries) {
      if (!entry.key.accepts(draft, entry.value)) return null;
      draft = entry.key.apply(draft, entry.value);
    }
    for (final entry in rangerPicks.entries) {
      try {
        draft = applyRangerTraining(
          draft,
          entry.key,
          entry.value.$1,
          entry.value.$2,
        );
      } on ArgumentError {
        return null;
      }
    }
    if (rogueLanguage case final language?) {
      try {
        draft = applyRogueLanguage(draft, language);
      } on ArgumentError {
        return null;
      }
    }
    return draft;
  }

  Feature bardInstrumentGrant(String name) => Feature(
    id: Character.multiclassInstrumentId(name),
    name: 'Bard instrument · $name',
    summary: 'Musical Instrument proficiency from multiclass training.',
  );
  Feature advancementToolGrant(String name) => Feature(
    id: Character.advancementToolPrefix + name,
    name: name,
    summary: 'Tool proficiency from advancement.',
  );

  Character? trainingDraft(Character projected) => applyTraining(
    projected.copyWith(
      features: [
        ...features,
        if (bardInstrument != null &&
            projected.levelInClass('Bard') > 0 &&
            widget.character.levelInClass('Bard') == 0)
          bardInstrumentGrant(bardInstrument!),
        for (final picks in featTraining.values)
          for (final key in picks)
            if (key.startsWith('tool:')) advancementToolGrant(key.substring(5)),
      ],
      skillProficiencies: {
        ...projected.skillProficiencies,
        for (final choices in featTraining.values)
          for (final choice in choices)
            if (choice.startsWith('skill:'))
              choice.substring(6): SkillProficiency.proficient,
        for (final type in newMulticlassSkillClasses(
          projected.level,
          classAllocation,
        ))
          ?multiclassSkillChoices[type]: SkillProficiency.proficient,
      },
    ),
  );
  Iterable<Widget> trainingControls(Character projected) sync* {
    final draft = trainingDraft(projected);
    for (final entry in trainingPicks.entries) {
      yield ListTile(
        title: Text(entry.key.title),
        subtitle: Text(ClassTraining.names(entry.value)),
        trailing: IconButton(
          tooltip: 'Undo ${entry.key.title}',
          icon: const Icon(Icons.undo),
          onPressed: () => setState(() => trainingPicks.remove(entry.key)),
        ),
      );
    }
    for (final entry in rangerPicks.entries) {
      yield ListTile(
        title: Text('Ranger · Level ${entry.key}'),
        subtitle: Text(
          [ClassTraining.names(entry.value.$1), ...entry.value.$2].join(', '),
        ),
        trailing: IconButton(
          tooltip: 'Undo Ranger training level ${entry.key}',
          icon: const Icon(Icons.undo),
          onPressed: () => setState(() => rangerPicks.remove(entry.key)),
        ),
      );
    }
    if (rogueLanguage != null) {
      yield ListTile(
        title: Text('Thieves’ Cant · $rogueLanguage'),
        trailing: IconButton(
          tooltip: 'Undo Rogue language',
          icon: const Icon(Icons.undo),
          onPressed: () => setState(() => rogueLanguage = null),
        ),
      );
    }
    if (draft == null) {
      yield const Text('Undo conflicting skill choices before saving.');
      return;
    }
    if (pendingRogueLanguage(draft)) {
      yield OutlinedButton(
        key: const ValueKey('advancement-rogue-language'),
        onPressed: () async {
          final language = await chooseExtraRogueLanguage(context, draft);
          if (mounted && language != null) {
            setState(() => rogueLanguage = language);
          }
        },
        child: const Text('Thieves’ Cant · Choose a language'),
      );
    }
    final tier = pendingRangerTraining(draft);
    if (tier != null) {
      yield OutlinedButton(
        key: ValueKey('advancement-ranger-training-$tier'),
        onPressed: () async {
          final selection = await showDialog<(Set<String>, Set<String>)>(
            context: context,
            builder: (_) =>
                RangerTrainingDialog(character: draft, milestone: tier),
          );
          if (mounted && selection != null) {
            setState(() => rangerPicks[tier] = selection);
          }
        },
        child: Text(
          tier == 2
              ? 'Deft Explorer · Ranger training'
              : 'Ranger Expertise · Level 9',
        ),
      );
    }
    for (final option in ClassTraining.values) {
      if (!option.pending(draft) ||
          (!option.loreBonus &&
              ClassTraining.next(draft, option.className) != option)) {
        continue;
      }
      yield OutlinedButton(
        key: ValueKey('advancement-training-${option.name}'),
        onPressed: () async {
          final skills = await option.choose(context, draft);
          if (mounted && skills != null) {
            setState(() => trainingPicks[option] = skills);
          }
        },
        child: Text(option.title),
      );
    }
  }

  DruidLand? initialTerrain;

  Widget terrainChoice() {
    final current = widget.druidLand;
    if (current != null) {
      return Text(
        'Circle of the Land · ${current.label} · Change after a Long Rest.',
      );
    }
    return DropdownButtonFormField<DruidLand?>(
      key: const ValueKey('advancement-druid-land'),
      decoration: const InputDecoration(
        labelText: 'Circle of the Land terrain',
      ),
      initialValue: initialTerrain,
      items: [
        const DropdownMenuItem(value: null, child: Text('Choose later')),
        for (final terrain in DruidLand.values)
          DropdownMenuItem(value: terrain, child: Text(terrain.label)),
      ],
      onChanged: (terrain) => setState(() => initialTerrain = terrain),
    );
  }

  void finishAdvancement(Character result) {
    if (result.levelInClass('Druid') >= 3 &&
        result.subclasses['Druid'] == BuiltInClass.druid.basicRulesSubclass &&
        widget.druidLand == null &&
        initialTerrain != null) {
      widget.onInitialTerrain?.call(initialTerrain!);
    }
    Navigator.pop(context, result);
  }

  DraconicAffinity? draftAffinity;

  Widget affinityControl() {
    final locked = widget.character.elementalAffinity;
    if (locked != null) return Text('Elemental Affinity · ${locked.label}');
    return DropdownButtonFormField<DraconicAffinity?>(
      key: const ValueKey('advancement-elemental-affinity'),
      decoration: const InputDecoration(labelText: 'Elemental Affinity'),
      isExpanded: true,
      itemHeight: null,
      initialValue: draftAffinity,
      items: [
        const DropdownMenuItem(value: null, child: Text('Choose later')),
        for (final option in DraconicAffinity.values)
          DropdownMenuItem(value: option, child: Text(option.label)),
      ],
      onChanged: (v) => setState(() => draftAffinity = v),
    );
  }

  HunterPrey? draftPrey;
  HunterDefense? draftDefense;

  Iterable<Widget> hunterControls(Character projected) sync* {
    if (!projected.hasHunterSubclass) return;
    final hero = widget.character;
    yield const Text('Hunter’s Prey');
    if (hero.hunterPrey case final locked?) {
      yield Text(
        '${locked.label} · Change after a Short or Long Rest in Profile.',
      );
    } else {
      yield Wrap(
        spacing: 8,
        children: [
          for (final choice in HunterPrey.values)
            ChoiceChip(
              key: ValueKey('advancement-prey-${choice.name}'),
              label: Text(choice.label),
              selected: draftPrey == choice,
              onSelected: (selected) =>
                  setState(() => draftPrey = selected ? choice : null),
            ),
        ],
      );
    }
    if (!projected.hasDefensiveTactics) return;
    yield const Text('Defensive Tactics');
    if (hero.hunterDefense case final locked?) {
      yield Text(
        '${locked.label} · Change after a Short or Long Rest in Profile.',
      );
    } else {
      yield Wrap(
        spacing: 8,
        children: [
          for (final choice in HunterDefense.values)
            ChoiceChip(
              key: ValueKey('advancement-defense-${choice.name}'),
              label: Text(choice.label),
              selected: draftDefense == choice,
              onSelected: (selected) =>
                  setState(() => draftDefense = selected ? choice : null),
            ),
        ],
      );
    }
  }

  final invocationSwaps = <(SelectedWarlockInvocation, Feature)>[];

  Character? applyInvocationSwaps(Character base) {
    final previous = widget.character;
    final tier = base.levelInClass('Warlock');
    if (tier < 1) return invocationSwaps.isEmpty ? base : null;
    final prior = previous.levelInClass('Warlock');
    final earnedThrough =
        previous.warlockInvocationThroughLevel ??
        (prior > 0 && knownWarlockInvocations(previous).isNotEmpty
            ? prior
            : tier);
    var draft = base.copyWith(warlockInvocationThroughLevel: earnedThrough);
    for (final (old, next) in invocationSwaps) {
      try {
        draft = replaceSelectedWarlockInvocation(draft, old, next);
      } on ArgumentError {
        return null;
      }
    }
    return draft;
  }

  Future<void> swapInvocation(Character hero) async {
    final prior = await showDialog<SelectedWarlockInvocation>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Replace an Eldritch Invocation'),
        children: [
          for (final selection in replaceableWarlockInvocationSelections(hero))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, selection),
              child: Text(selection.feature.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || prior == null) return;
    pickerHero = hero;
    try {
      final option = await pickWarlockInvocation(
        'Replace ${prior.feature.name}',
        warlockInvocationAlternatives(hero, replacing: prior.choice),
      );
      if (!mounted || option == null) return;
      final next = await chooseInvocationFeature(option);
      if (mounted && next != null) {
        setState(() => invocationSwaps.add((prior, next)));
      }
    } finally {
      pickerHero = null;
    }
  }

  final invocationPicks = <Feature>[];
  Character? pickerHero;

  @override
  Character get character => pickerHero ?? widget.character;

  Character? withDraftInvocations(Character base) {
    final swapped = applyInvocationSwaps(base);
    if (swapped == null) return null;
    var draft = swapped;
    for (final feature in invocationPicks) {
      final choice = invocationForFeature(feature);
      if (choice == null ||
          !availableWarlockInvocations(draft).contains(choice)) {
        return null;
      }
      if (choice.requiresOriginFeat &&
          !eligibleWarlockLessonFeature(draft, feature)) {
        return null;
      }
      if (choice.requiresCantrip &&
          !invocationCantripOptions(
            draft,
            choice,
          ).any((spell) => choice.forCantrip(spell).id == feature.id)) {
        return null;
      }
      draft = draft.copyWith(features: [...draft.features, feature]);
    }
    return draft;
  }

  Future<void> learnInvocation(Character draft) async {
    pickerHero = draft;
    try {
      final choice = await pickWarlockInvocation(
        'Choose an Eldritch Invocation',
        availableWarlockInvocations(draft),
      );
      if (!mounted || choice == null) return;
      final feature = await chooseInvocationFeature(choice);
      if (mounted && feature != null) {
        setState(() => invocationPicks.add(feature));
      }
    } finally {
      pickerHero = null;
    }
  }

  Iterable<Widget> invocationControls(Character projected) sync* {
    final tier = projected.levelInClass('Warlock');
    if (tier < 1 && invocationPicks.isEmpty && invocationSwaps.isEmpty) return;
    final base = projected.copyWith(features: features, spells: spells);
    final swapped = applyInvocationSwaps(base);
    if (invocationSwaps.isNotEmpty) {
      yield ListTile(
        title: Text(
          invocationSwaps
              .map((pair) => '${pair.$1.feature.name} → ${pair.$2.name}')
              .join('\n'),
        ),
        trailing: IconButton(
          tooltip: 'Undo last invocation replacement',
          onPressed: () => setState(() => invocationSwaps.removeLast()),
          icon: const Icon(Icons.undo),
        ),
      );
    }
    if (swapped != null &&
        tier > 0 &&
        warlockInvocationReplacements(swapped) > 0 &&
        replaceableWarlockInvocationSelections(swapped).isNotEmpty) {
      yield OutlinedButton(
        key: const ValueKey('advancement-swap-invocation'),
        onPressed: () => swapInvocation(swapped),
        child: Text(
          'Replace an Eldritch Invocation · ${warlockInvocationReplacements(swapped)} available',
        ),
      );
    }
    final draft = withDraftInvocations(base);
    for (final feature in invocationPicks) {
      yield ListTile(
        title: Text(feature.name),
        trailing: IconButton(
          tooltip: 'Undo ${feature.name}',
          onPressed: () => setState(() => invocationPicks.remove(feature)),
          icon: const Icon(Icons.undo),
        ),
      );
    }
    if (draft == null) {
      yield const Text(
        'Undo invocations that no longer meet their prerequisites.',
      );
      return;
    }
    final selections = selectedWarlockInvocations(draft);
    final retained = [
      for (final selection in selections)
        if (!invocationPicks.any((pick) => pick.id == selection.feature.id) &&
            !invocationSwaps.any((pair) => pair.$2.id == selection.feature.id))
          selection.feature.name,
    ];
    if (retained.isNotEmpty) {
      yield Text(
        'Known invocations · ${retained.join(', ')}',
        key: const ValueKey('advancement-known-invocations'),
      );
    }
    final known = selections.length;
    final limit = warlockInvocationLimit(tier);
    if (known < limit) {
      yield OutlinedButton(
        key: const ValueKey('advancement-invocation'),
        onPressed: availableWarlockInvocations(draft).isEmpty
            ? null
            : () => learnInvocation(draft),
        child: Text('Eldritch Invocations · $known/$limit'),
      );
    }
  }

  Set<Metamagic>? draftMetamagic;

  bool validMetamagic(int tier) {
    final picks = draftMetamagic;
    final before = widget.character.levelInClass('Sorcerer');
    if (picks == null) {
      // Do not disable every option when a class correction reduces capacity.
      final limit = Metamagic.capacity(tier);
      return limit >= Metamagic.capacity(before) ||
          widget.character.metamagicOptions.length <= limit;
    }
    return validMetamagicChange(
      widget.character.metamagicOptions,
      picks,
      Metamagic.capacity(tier),
      tier - before,
    );
  }

  Iterable<Widget> metamagicControls(Character projected) sync* {
    final tier = projected.levelInClass('Sorcerer');
    final capacity = Metamagic.capacity(tier);
    final known = draftMetamagic ?? widget.character.metamagicOptions;
    if (capacity == 0 && known.isEmpty && draftMetamagic == null) return;
    final valid = validMetamagic(tier);
    yield ListTile(
      title: Text('Metamagic · ${known.length}/$capacity'),
      subtitle: Text(
        !valid
            ? 'Review the selected options for this Sorcerer level.'
            : known.isEmpty
            ? 'No options selected'
            : known.map((m) => m.label).join(', '),
      ),
      trailing: draftMetamagic == null
          ? null
          : IconButton(
              tooltip: 'Undo Metamagic choices',
              icon: const Icon(Icons.undo),
              onPressed: () => setState(() => draftMetamagic = null),
            ),
    );
    yield OutlinedButton(
      key: const ValueKey('advancement-metamagic'),
      onPressed: () async {
        final options = await chooseKnownMetamagic(
          context,
          capacity,
          known,
          original: widget.character.metamagicOptions,
          levelsGained: tier - widget.character.levelInClass('Sorcerer'),
        );
        if (mounted && options != null) {
          setState(() => draftMetamagic = options);
        }
      },
      child: const Text('Choose Metamagic'),
    );
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final level = int.tryParse(levelController.text);
    final enteredHp = int.tryParse(maxHpController.text);
    final proficiency = int.tryParse(proficiencyController.text);
    if (level == null ||
        level < 1 ||
        level > 20 ||
        enteredHp == null ||
        enteredHp < 1 ||
        enteredHp > 999 ||
        proficiency == null ||
        proficiency < 0 ||
        proficiency > 10) {
      showProgressionMessage(
        'Enter a level from 1 to 20, maximum HP from 1 to 999, and proficiency from 0 to 10.',
      );
      return;
    }
    if (confirmedRolls case final dice?) {
      final primary = BuiltInClass.named(widget.character.characterClass);
      if (primary == null || !listEquals(dice, gainedDice(primary, level))) {
        showProgressionMessage(
          'Review Hit Dice after changing the class levels. Reapply HP or enter a manual maximum.',
        );
        return;
      }
    }
    final mastered = masteryTypes(weapons);
    if (mastered.length > primaryMasteries(level) &&
        mastered
            .difference(masteryTypes(widget.character.weapons))
            .isNotEmpty) {
      showProgressionMessage(
        'Undo excess Weapon Mastery choices for this class level.',
      );
      return;
    }
    if (pendingBoon case final choice?) {
      final candidate = boonCandidate(level, classAllocation);
      if (!availableEpicBoons(candidate).contains(choice.boon) ||
          !eligibleEpicBoonAbilities(
            candidate,
            choice.boon,
          ).contains(choice.ability)) {
        showProgressionMessage(
          'Review or remove the Epic Boon for the selected class levels.',
        );
        return;
      }
    }
    final maximumHp = projectedMaxHp(enteredHp, level);
    if (maximumHp < 1 || maximumHp > 999) {
      showProgressionMessage(
        'Final maximum HP must be 1–999 after class bonuses.',
      );
      return;
    }
    if (additionalClasses.values.any(
      (controller) => numberBetween(controller.text, 0, 19) != null,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter 0–19 for each additional class.')),
      );
      return;
    }
    final allocation = classAllocation;
    if (assignedAbilityPoints >
        2 * abilityImprovementCount(level, allocation)) {
      showProgressionMessage(
        'Remove excess improvements or feats, or enter levels that grant them.',
      );
      return;
    }
    if (allocation.values.fold(0, (total, value) => total + value) >= level) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keep at least one level in your primary class.'),
        ),
      );
      return;
    }
    final current = widget.character;
    final earned = earnedImprovements(level, allocation);
    final newClasses = allocation.keys.where(
      (name) => current.levelInClass(name) == 0,
    );
    final missing = multiclassRequirements(allocation, earned).firstOrNull;
    if (missing != null) {
      showProgressionMessage(missing);
      return;
    }
    final trainingClasses = newMulticlassSkillClasses(level, allocation);
    final multiclassTraining = <BuiltInClass, Skill>{};
    for (final type in trainingClasses) {
      final options = multiclassSkillOptions(type, trainingClasses);
      if (options.isEmpty) continue;
      final choice = options
          .where((skill) => skill.id == multiclassSkillChoices[type])
          .firstOrNull;
      if (choice == null) {
        showProgressionMessage(
          'Choose a new proficiency for multiclassing into ${type.label}.',
        );
        return;
      }
      multiclassTraining[type] = choice;
    }
    final needsInstrument =
        trainingClasses.contains(BuiltInClass.bard) &&
        untrainedInstruments.isNotEmpty;
    if (needsInstrument && !untrainedInstruments.contains(bardInstrument)) {
      showProgressionMessage('Choose a new musical instrument for Bard.');
      return;
    }
    for (final entry in featTraining.entries) {
      if (entry.value.length != 3 ||
          !entry.value.every(trainingOptions(entry.key).containsKey)) {
        showProgressionMessage(
          'Remove and reselect the feat to avoid overlapping training.',
        );
        return;
      }
    }
    final equipmentGrants = [
      if (level > current.level)
        for (final name in newClasses)
          if (BuiltInClass.named(name) case final type?)
            if (type.multiclassEquipmentTraining case final training?)
              if (!features.any(
                (entry) => entry.id == 'whetstone:multiclass-gear:${type.name}',
              ))
                Feature(
                  id: 'whetstone:multiclass-gear:${type.name}',
                  name: '${type.label} multiclass training',
                  summary:
                      'Training gained: $training. Confirm worn equipment and weapon modifiers at the table.',
                ),
    ];
    var updatedOrigin = current.origin;
    final previousLessonFeature = selectedLessonMagicFeature(current);
    var nextLessonFeature = previousLessonFeature;
    final revisedFeats = <String, Feature>{};
    for (final choices in advancementMagicChoices(current).values) {
      final slot = 'advance${choices.first}';
      final next = [
        ...choices.take(2),
        for (var i = 1; i <= 3; i++)
          originSpellReplacements['$slot.spell$i'] ?? choices[i + 1],
      ];
      final changed = [
        for (var i = 2; i < 5; i++)
          if (choices[i] != next[i]) i,
      ].length;
      if (changed == 0) continue;
      if (changed > level - current.level ||
          !validLessonChoices('magicInitiate', next)) {
        showProgressionMessage(
          'Review the Magic Initiate spell changes for the levels gained.',
        );
        return;
      }
      revisedFeats[advancementMagicFeature(choices).id] =
          advancementMagicFeature(next);
    }
    if (level > current.level && originSpellReplacements.isNotEmpty) {
      try {
        updatedOrigin = replaceMagicInitiateSpells(current, {
          for (final entry in originSpellReplacements.entries)
            if (!entry.key.startsWith('lesson.') &&
                !entry.key.startsWith('advance'))
              entry.key: entry.value,
        }, level - current.level).origin;
        if (previousLessonFeature != null) {
          nextLessonFeature = replaceLessonMagicSpells(previousLessonFeature, {
            for (final entry in originSpellReplacements.entries)
              if (entry.key.startsWith('lesson.')) entry.key: entry.value,
          }, level - current.level);
        }
      } on ArgumentError catch (error) {
        showProgressionMessage('${error.message}');
        return;
      }
    }
    final eligibleRangerSpells = rangerSpellSelections.isEmpty
        ? const <String>[]
        : rangerAdvancementSpellOptions(
            current.copyWith(level: level, origin: updatedOrigin),
            rangerLevelAt(level, allocation),
            spells,
          );
    if (rangerSpellSelections.length > rangerSpellGain(level, allocation) ||
        !rangerSpellSelections.every(eligibleRangerSpells.contains)) {
      showProgressionMessage(
        'Review the Ranger spells selected for the new class level.',
      );
      return;
    }
    final projected = current.copyWith(
      level: level,
      additionalClassLevels: allocation,
      origin: updatedOrigin,
      features: [
        ...initiateFeats.values,
        for (final feature in current.features)
          if (feature.id == previousLessonFeature?.id)
            nextLessonFeature!
          else
            revisedFeats[feature.id] ?? feature,
      ],
      subclasses: subclasses,
      divineOrder: divineOrder,
      primalOrder: primalOrder,
    );
    if (paladinSpellSelections.isNotEmpty &&
        (paladinSpellSelections.length > paladinSpellGain(projected) ||
            paladinSpellSelections
                .intersection(rangerSpellSelections)
                .isNotEmpty ||
            !paladinSpellSelections.every(
              paladinAdvancementSpellOptions(projected, spells).contains,
            ))) {
      showProgressionMessage(
        'Review the Paladin spells selected for the new class level.',
      );
      return;
    }
    if (savantChoices.values.map(Spell.normalizedName).toSet().length !=
            savantChoices.length ||
        savantChoices.entries.any(
          (e) => !savantOptions(projected, e.key).contains(e.value),
        )) {
      showProgressionMessage(
        'Review Evocation Savant choices for the selected Wizard levels.',
      );
      return;
    }
    final eligibleBardSpells = bardSpellOptions(projected);
    for (final entry in preparationSelections.entries) {
      if ((entry.key == BuiltInClass.wizard &&
              !fitsWizardBook(projected, entry.value)) ||
          entry.value.length > preparedSpellGain(entry.key, projected) ||
          !entry.value.every(
            preparedSpellOptions(entry.key, projected).contains,
          )) {
        showProgressionMessage(
          'Review the ${entry.key.label} spells selected for the new class level.',
        );
        return;
      }
    }
    for (final type in cantripCasters) {
      final selected = cantripSelections[type]!;
      final swap = cantripReplacements[type];
      final options = cantripOptions(type, projected);
      if (selected.length > cantripGain(type, projected) ||
          !selected.every(options.contains) ||
          (swap != null &&
              (!replaceableClassCantrips(
                    type,
                    projected,
                  ).any((spell) => spell.id == swap.$1.id) ||
                  !options.contains(swap.$2.name) ||
                  selected.contains(swap.$2.name)))) {
        showProgressionMessage(
          'Review the ${type.label} cantrips selected for the new class level.',
        );
        return;
      }
    }
    for (final entry in classSpellReplacements.entries) {
      final type = entry.key;
      final (previous, next) = entry.value;
      if (!replaceableClassSpells(
            type,
            projected,
          ).any((spell) => spell.id == previous.id) ||
          !preparedSpellOptions(type, projected).contains(next.name) ||
          preparationSelections[type]!.contains(next.name)) {
        showProgressionMessage(
          'Review the ${type.label} spell replacement for the new class level.',
        );
        return;
      }
    }
    final bardSwap = bardSpellReplacement;
    if (bardSpellSelections.length > bardSpellGain(projected) ||
        bardSpellSelections.where((name) => !isBardSpell(name)).length >
            bardSpellGain(projected, secretsOnly: true) ||
        !bardSpellSelections.every(eligibleBardSpells.contains) ||
        (bardSwap != null &&
            (!replaceableBardSpells(
                  projected,
                ).any((spell) => spell.id == bardSwap.$1.id) ||
                !eligibleBardSpells.contains(bardSwap.$2.name) ||
                bardSpellSelections.contains(bardSwap.$2.name)))) {
      showProgressionMessage(
        'Review the Bard spells selected for the new class level.',
      );
      return;
    }
    if (bardDiscoveries.isNotEmpty &&
        (bardDiscoveries.length != bardDiscoveryGain(projected) ||
            !bardDiscoveries.every(bardDiscoveryOptions(projected).contains))) {
      showProgressionMessage(
        'Review the spells selected for Magical Discoveries.',
      );
      return;
    }
    final swap = arcanumReplacement;
    if (swap != null &&
        (!replaceableArcana(projected).any((spell) => spell.id == swap.$1.id) ||
            !arcanumReplacements(swap.$1).contains(swap.$2.name))) {
      showProgressionMessage(
        'Review the Mystic Arcanum replacement for the new Warlock level.',
      );
      return;
    }
    final discovery = discoveryReplacement;
    if (discovery != null &&
        (!replaceableDiscoveries(
              projected,
            ).any((spell) => spell.id == discovery.$1.id) ||
            bardDiscoveries.contains(discovery.$2.name) ||
            !bardDiscoveryOptions(projected).contains(discovery.$2.name))) {
      showProgressionMessage(
        'Review the Magical Discoveries replacement for the new Bard level.',
      );
      return;
    }
    final pins = {...pinnedActionKeys};
    if (previousLessonFeature != null &&
        nextLessonFeature != null &&
        pins.remove(previousLessonFeature.actionKey)) {
      pins.add(nextLessonFeature.actionKey);
    }
    for (final entry in revisedFeats.entries) {
      final old = current.features.firstWhere((f) => f.id == entry.key);
      if (pins.remove(old.actionKey)) pins.add(entry.value.actionKey);
    }
    final alternateBoon = earned
        .take(improvementCount)
        .where((key) => key.endsWith(' 19'))
        .firstOrNull;
    if (styleFeats.isNotEmpty &&
        (!projected.hasFightingStyleFeature ||
            styleFeats.any((style) => !style.availableOn(current)))) {
      showProgressionMessage(
        'Review Fighting Style feats for the selected class levels.',
      );
      return;
    }
    final requiredEnds = requiredReleases(projected);
    if (requiredEnds > 0 && stagedReleases.length != requiredEnds) {
      showProgressionMessage(
        'Use Magic Device ends below Thief 13. Choose which attunement to end under Additional class levels.',
      );
      return;
    }
    final styled = applyPendingStyles(projected);
    final preparedWizards = preparedWizardIds(projected);
    final allSwaps = [
      ...[swap, discovery, bardSwap].nonNulls,
      ...classSpellReplacements.values,
      ...cantripReplacements.values,
    ];
    final addedCantrips = {
      for (final entry in cantripSelections.entries)
        entry.key: [
          for (final name in entry.value) preparedCatalogSpell(entry.key, name),
        ],
    };
    final replacements = {
      for (final (previous, next) in allSwaps) previous.id: next,
    };
    for (final (previous, next) in allSwaps) {
      if (pins.remove(previous.actionKey)) pins.add(next.actionKey);
    }
    final sorcererTier = current
        .copyWith(level: level, additionalClassLevels: allocation)
        .levelInClass('Sorcerer');
    if (!validMetamagic(sorcererTier)) {
      showProgressionMessage(
        'Review Metamagic choices for the selected Sorcerer level.',
      );
      return;
    }
    final leveled = refreshStartingWeaponModifiers(
      current,
      withOriginGrants(
        widget.character.copyWith(
          origin: updatedOrigin,
          armourClass:
              acceptedArmour != null &&
                  acceptedArmour == suggestedArmour(projected)
              ? acceptedArmour
              : current.armourClass,
          metamagicOptions: draftMetamagic,
          elementalAffinity: projected.hasElementalAffinity
              ? draftAffinity
              : null,
          hunterPrey: draftPrey,
          hunterDefense: draftDefense,
          clearHunterPrey: !projected.hasHunterSubclass,
          clearHunterDefense: !projected.hasDefensiveTactics,
          level: level,
          additionalClassLevels: allocation,
          skillProficiencies: {
            ...current.skillProficiencies,
            for (final picks in featTraining.values)
              for (final key in picks)
                if (key.startsWith('skill:'))
                  key.substring(6): SkillProficiency.proficient,
            for (final skill in multiclassTraining.values)
              skill.id: SkillProficiency.proficient,
          },
          primalOrder: primalOrder,
          divineOrder: divineOrder,
          elementalFury: elementalFury,
          blessedStrikes: blessedStrikes,
          clearDivineOrder: clericLevelAt(level, allocation) == 0,
          clearBlessedStrikes: clericLevelAt(level, allocation) < 7,
          clericCantripIds: {
            for (final spell in spells)
              if (spell.isCantrip &&
                  current.clericCantripIds.contains(spell.id))
                replacements[spell.id]?.id ?? spell.id,
            ?cantripReplacements[BuiltInClass.cleric]?.$2.id,
            ...addedCantrips[BuiltInClass.cleric]!.map((spell) => spell.id),
          },
          wizardBookIds: {
            for (final spell in spells)
              if (reviewedWizardIds.contains(spell.id) &&
                  !replacements.containsKey(spell.id))
                spell.id,
          },
          sorcererSpellIds: {
            for (final spell in spells)
              if (current.sorcererSpellIds.contains(spell.id))
                replacements[spell.id]?.id ?? spell.id,
            ...addedCantrips[BuiltInClass.sorcerer]!.map((spell) => spell.id),
            for (final name in preparationSelections[BuiltInClass.sorcerer]!)
              preparedCatalogSpell(BuiltInClass.sorcerer, name).id,
          },
          clearElementalFury: druidLevelAt(level, allocation) < 7,
          druidCantripIds: {
            for (final spell in spells)
              if (spell.isCantrip && current.druidCantripIds.contains(spell.id))
                replacements[spell.id]?.id ?? spell.id,
            ?cantripReplacements[BuiltInClass.druid]?.$2.id,
            ...addedCantrips[BuiltInClass.druid]!.map((spell) => spell.id),
          },
          clearPrimalOrder:
              BuiltInClass.named(current.characterClass) !=
                  BuiltInClass.druid &&
              !allocation.containsKey('Druid'),
          subclasses: {
            for (final entry in eligibleSubclassClasses(level, allocation))
              entry.label: ?subclasses[entry.label],
          },
          currentHp: widget.character.currentHp.clamp(0, maximumHp),
          maxHp: maximumHp,
          hitPointMethod: level > current.level
              ? (useRolledHp ? HitPointMethod.manual : HitPointMethod.average)
              : current.hitPointMethod,
          draconicHpBonus: nextDraconicHpBonus,
          abilityScores: {
            ...current.abilityScores,
            for (final ability in Ability.values) ability: finalScore(ability),
          },
          initiativeModifier: projectedInitiative(proficiency),
          proficiencyBonus: proficiency,
          spells: [
            for (final spell in spells)
              if (preparedWizards.contains(spell.id))
                spell.withPrepared(true)
              else
                replacements[spell.id] ?? spell,
            ...rangerSpellSelections.map(rangerAdvancementSpell),
            ...paladinSpellSelections.map(paladinAdvancementSpell),
            for (final entry in preparationSelections.entries)
              if (entry.key != BuiltInClass.wizard)
                for (final name in entry.value)
                  preparedCatalogSpell(entry.key, name),
            for (final spell in wizardChoices())
              spell.withPrepared(preparedWizards.contains(spell.id)),
            ...bardSpellSelections.map(bardAdvancementSpell),
            ...bardDiscoveries.map(magicalDiscoverySpell),
            for (final selected in addedCantrips.values) ...selected,
          ],
          weapons: [...weapons],
          // Keep deferred levels that no longer fit the draft allocation
          // dormant. A later correction must not grant the same tier twice.
          pendingImprovements: {
            ...current.pendingImprovements.where(
              (key) =>
                  !earned.contains(key) &&
                  !(pendingBoon != null && key.endsWith(' 19')) &&
                  !current.claimedImprovements.contains(key),
            ),
            ...earned.skip(improvementCount),
          },
          claimedImprovements: {
            ...current.claimedImprovements,
            ...earned.take(improvementCount),
            // Legacy characters already passed these tiers. Record them
            // when their levels are reduced, without guessing their picks.
            for (final type in BuiltInClass.values)
              for (final tier in type.abilityImprovementLevels)
                if (current.levelInClass(type.label) >= tier &&
                    projected.levelInClass(type.label) < tier &&
                    !current.pendingImprovements.contains(
                      '${type.label} $tier',
                    ))
                  '${type.label} $tier',
          },
          epicBoon: pendingBoon?.boon,
          epicBoonAbility: pendingBoon?.ability,
          resources: [
            ...updatedResources(level, allocation),
            if (pendingBoon?.boon == EpicBoon.fate &&
                !resources.any((r) => r.id == boonOfFateResource.id))
              boonOfFateResource,
          ],
          initialInventory: inventoryAfterAdvancement(projected),
          features: [
            for (final feature in features)
              if (feature.id == previousLessonFeature?.id)
                nextLessonFeature!
              else
                revisedFeats[feature.id] ?? feature,
            if (alternateBoon != null)
              Feature(
                id: Character.alternateBoonId,
                name: '$alternateBoon · Feat choice',
                summary:
                    'An eligible feat or ability increase was chosen in place of the Epic Boon.',
              ),
            if (grantsBodyAndMind) bodyAndMindFeature,
            if (grantsPrimalChampion) primalChampionFeature,
            if (grapplerIncrease case final score?)
              Character.grapplerFeature(score),
            for (final style in styleFeats)
              Feature(
                id: Character.advancementFeatId(style.featSource),
                name: 'Fighting Style · ${style.label}',
                summary:
                    'A level-up improvement grants this style independently of your class choices.',
              ),
            ...initiateFeats.values,
            for (final id in pendingFeats.where(
              (id) => !initiateFeats.containsKey(id),
            ))
              Feature(
                id: Character.advancementFeatId(id),
                name: originFeats[featType(id)]!,
                summary: [
                  originFeatGuidance[featType(id)]!,
                  if (featTraining[id] case final training?)
                    training
                        .map(
                          (key) =>
                              warlockLessonTrainingCatalog(featType(id))[key]!,
                        )
                        .join(', '),
                ].join('\n'),
              ),
            for (final picks in featTraining.values)
              for (final key in picks)
                if (key.startsWith('tool:'))
                  advancementToolGrant(key.substring(5)),
            ...equipmentGrants,
            if (needsInstrument) bardInstrumentGrant(bardInstrument!),
            for (final entry in multiclassTraining.entries)
              Feature(
                id: multiclassSkillId(entry.key),
                name: '${entry.key.label} multiclass proficiency',
                summary: 'Proficiency in ${entry.value.name}.',
              ),
          ],
          archeryClass: styled.archeryClass,
          rangerArchery: styled.rangerArchery,
          twoWeaponFightingClass: styled.twoWeaponFightingClass,
          defenseStyleClass: styled.defenseStyleClass,
          greatWeaponStyleClass: styled.greatWeaponStyleClass,
          initiallyPinnedActionKeys: pins,
        ),
      ),
    );
    final updated = earnedSpellChoices.addEarnedChoices(leveled);
    if (updated == null) {
      showProgressionMessage(
        'Review the new class spell choices after editing levels or spells.',
      );
      return;
    }
    final trained = applyTraining(updated);
    if (trained == null) {
      showProgressionMessage('Undo conflicting skill choices before saving.');
      return;
    }
    final caster = grantWarriorCantrips(trained);
    if (invocationPicks.isEmpty && invocationSwaps.isEmpty) {
      finishAdvancement(caster);
      return;
    }
    final invoked = withDraftInvocations(caster);
    if (invoked == null) {
      showProgressionMessage(
        'Review Eldritch Invocations for the selected class levels, skills and spells.',
      );
      return;
    }
    finishAdvancement(
      withWarlockInvocationResources(
        applyWarlockLessonChanges(caster, invoked),
      ),
    );
  }

  Iterable<Widget> magicInitiateReplacementControls() sync* {
    final origin = widget.character.origin;
    final gained =
        (int.tryParse(levelController.text) ?? widget.character.level) -
        widget.character.level;
    if (gained < 1) return;
    final lessonFeature = selectedLessonMagicFeature(widget.character);
    final lesson = lessonFeature == null
        ? null
        : parseWarlockLesson(lessonFeature);
    final slots = [
      if (origin != null && origin.managedGrants && origin.validate() == null)
        for (final slot in origin.featSlots.entries)
          if (slot.value == 'magicInitiate')
            (
              key: slot.key,
              list: origin.magicClassFor(slot.key)!,
              label: slot.key == 'background' ? 'Background' : 'Human feat',
              spells: [
                for (var n = 1; n <= 3; n++)
                  origin.choices['${slot.key}.spell$n']!,
              ],
            ),
      for (final choices in advancementMagicChoices(widget.character).values)
        (
          key: 'advance${choices.first}',
          list: choices.first,
          label: 'Level-up feat',
          spells: choices.skip(2).toList(),
        ),
      if (lesson != null)
        (
          key: 'lesson',
          list: lesson.choices[0],
          label: 'Lessons of the First Ones',
          spells: lesson.choices.skip(2).toList(),
        ),
    ];
    for (final slot in slots) {
      final count = originSpellReplacements.keys
          .where((key) => key.startsWith('${slot.key}.'))
          .length;
      yield Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Magic Initiate · ${slot.list} · ${slot.label}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'Optional: replace one chosen spell per level gained with a spell of the same level and class list. $count/${gained.clamp(1, 3)} selected. Keep current choices to leave them unchanged. Free casts already spent stay spent.',
              ),
              for (var n = 1; n <= 3; n++)
                Builder(
                  builder: (context) {
                    final key = '${slot.key}.spell$n';
                    final current =
                        originSpellReplacements[key] ?? slot.spells[n - 1];
                    final other = {
                      for (var index = 1; index <= 3; index++)
                        if (index != n)
                          originSpellReplacements['${slot.key}.spell$index'] ??
                              slot.spells[index - 1],
                    };
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('origin-replacement-${slot.key}-spell$n'),
                        initialValue: current,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText:
                              '${n == 3 ? 'Level-1 spell' : 'Cantrip $n'} · originally ${slot.spells[n - 1]}',
                        ),
                        items: [
                          for (final entry in originSpellMetadata.entries)
                            if (entry.value['level'] == (n == 3 ? 1 : 0) &&
                                (entry.value['classes'] as List).contains(
                                  slot.list,
                                ) &&
                                !other.contains(entry.key))
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(
                                  entry.key,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                        ],
                        onChanged:
                            count < gained ||
                                originSpellReplacements.containsKey(key)
                            ? (value) => setState(() {
                                if (value == null ||
                                    value == slot.spells[n - 1]) {
                                  originSpellReplacements.remove(key);
                                } else {
                                  originSpellReplacements[key] = value;
                                }
                              })
                            : null,
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = BuiltInClass.named(widget.character.characterClass);
    final draftLevel = int.tryParse(levelController.text) ?? 0;
    final spellGain = rangerSpellGain(draftLevel, classAllocation);
    final projected = widget.character.copyWith(
      level: draftLevel,
      additionalClassLevels: classAllocation,
      subclasses: subclasses,
      divineOrder: divineOrder,
      primalOrder: primalOrder,
    );
    final paladinGain = paladinSpellGain(projected);
    final preparationGains = {
      for (final type in advancementCasters)
        type: preparedSpellGain(type, projected),
    };
    final bardGain = bardSpellGain(projected);
    final discoveryGain = bardDiscoveryGain(projected);
    final eligibleSubclasses = eligibleSubclassClasses(
      int.tryParse(levelController.text) ?? 0,
      classAllocation,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advance Character'),
        actions: [
          IconButton(
            key: const ValueKey('advancement-automation-preview'),
            onPressed: previewProgression,
            tooltip: 'Preview level-up',
            icon: const Icon(Icons.preview_outlined),
          ),
          TextButton(
            key: const ValueKey('save-advancement'),
            onPressed: save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Update only what changed. Current HP and spent resources are '
              'preserved wherever possible.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Progression',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: numberField(
                            key: 'advancement-level',
                            controller: levelController,
                            label: 'Level',
                            minimum: 1,
                            maximum: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: numberField(
                            key: 'advancement-proficiency',
                            controller: proficiencyController,
                            label: 'Proficiency',
                            minimum: 0,
                            maximum: 10,
                            prefix: '+',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    numberField(
                      key: 'advancement-max-hp',
                      controller: maxHpController,
                      label: 'Maximum HP',
                      minimum: 1,
                      maximum: 999,
                    ),
                    const Text(
                      'Enter HP before new origin and Constitution bonuses. These are added when you save.',
                    ),
                    levelPreview(),
                    if (draconicHpAdjustment != 0)
                      CheckboxListTile(
                        key: const ValueKey('advancement-draconic-hp'),
                        title: Text(
                          'Draconic Resilience · ${draconicHpAdjustment >= 0 ? '+' : ''}$draconicHpAdjustment maximum HP',
                        ),
                        subtitle: const Text(
                          'Add this adjustment when saving. Uncheck if your entered maximum HP already includes it.',
                        ),
                        value: applyDraconicHpAdjustment,
                        onChanged: (value) => setState(
                          () => applyDraconicHpAdjustment = value ?? true,
                        ),
                      ),
                    if (widget.character.hasDraconicResilience &&
                        widget.character.draconicHpBonus == null)
                      const Text(
                        'Review Draconic Resilience HP from Explore to enable automatic class HP progression.',
                      ),
                    if (suggestedArmour(projected) case final ac?)
                      armourReview(ac),
                    if (additionalClasses.isNotEmpty)
                      ExpansionTile(
                        title: const Text('Additional class levels'),
                        subtitle: const Text(
                          'Used to calculate Hit Dice and spell slots',
                        ),
                        initiallyExpanded:
                            widget.character.additionalClassLevels.isNotEmpty,
                        maintainState: true,
                        children: [
                          for (final entry in additionalClasses.entries)
                            numberField(
                              key: 'advancement-class-${entry.key.name}',
                              controller: entry.value,
                              label: entry.key.label,
                              minimum: 0,
                              maximum: 19,
                            ),
                        ],
                      ),
                    ...attunementReview(projected),
                    ...multiclassSkillControls(),
                    ...advancementStyleControls(projected),
                    if (primary != null &&
                        draftLevel > widget.character.level &&
                        draftLevel <= 20)
                      DropdownButtonFormField<bool>(
                        key: const ValueKey('advancement-hit-point-method'),
                        decoration: const InputDecoration(
                          labelText: 'Hit point method',
                        ),
                        initialValue: useRolledHp,
                        isExpanded: true,
                        itemHeight: null,
                        items: const [
                          DropdownMenuItem(
                            value: false,
                            child: Text('Average'),
                          ),
                          DropdownMenuItem(
                            value: true,
                            child: Text('Manual / Rolled'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => useRolledHp = v ?? false),
                      ),
                    if (primary != null)
                      TextButton(
                        onPressed: () => applyLevelUpDefaults(primary),
                        child: Text(
                          useRolledHp
                              ? 'Enter rolls and apply proficiency'
                              : 'Apply level-up HP and proficiency',
                        ),
                      ),
                    for (final entry in eligibleSubclasses)
                      InputDecorator(
                        decoration: InputDecoration(
                          labelText: '${entry.label} subclass',
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            key: ValueKey('advancement-subclass-${entry.name}'),
                            isExpanded: true,
                            value: subclasses[entry.label] ?? '',
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('Choose later'),
                              ),
                              DropdownMenuItem(
                                value: entry.basicRulesSubclass,
                                child: Text(entry.basicRulesSubclass),
                              ),
                              if (widget.character.subclasses[entry.label]
                                  case final original?
                                  when original.isNotEmpty &&
                                      original != entry.basicRulesSubclass)
                                DropdownMenuItem(
                                  value: original,
                                  child: Text(
                                    '$original · Saved',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              if (value == null || value.isEmpty) {
                                subclasses.remove(entry.label);
                              } else {
                                subclasses[entry.label] = value;
                              }
                            }),
                          ),
                        ),
                      ),
                    if (widget.onInitialTerrain != null &&
                        projected.levelInClass('Druid') >= 3 &&
                        subclasses['Druid'] ==
                            BuiltInClass.druid.basicRulesSubclass)
                      terrainChoice(),
                    if (projected.hasElementalAffinity) affinityControl(),
                    ...hunterControls(projected),
                    ...trainingControls(projected),
                    ...metamagicControls(projected),
                    ...invocationControls(projected),
                    if (primary == BuiltInClass.cleric ||
                        classAllocation.containsKey('Cleric')) ...[
                      DropdownButtonFormField<DivineOrder>(
                        decoration: const InputDecoration(
                          labelText: 'Divine Order',
                        ),
                        initialValue: divineOrder,
                        items: [
                          for (final order in DivineOrder.values)
                            DropdownMenuItem(
                              value: order,
                              child: Text(order.label),
                            ),
                        ],
                        onChanged: (order) =>
                            setState(() => divineOrder = order),
                      ),
                      if (divineOrder != null) Text(divineOrder!.guidance),
                    ],
                    if (primary == BuiltInClass.druid ||
                        classAllocation.containsKey('Druid'))
                      DropdownButtonFormField<PrimalOrder>(
                        decoration: const InputDecoration(
                          labelText: 'Primal Order',
                          helperText:
                              'Magician adds a cantrip. Warden grants martial weapons and medium armor.',
                        ),
                        initialValue: primalOrder,
                        items: [
                          for (final order in PrimalOrder.values)
                            DropdownMenuItem(
                              value: order,
                              child: Text(order.label),
                            ),
                        ],
                        onChanged: (order) =>
                            setState(() => primalOrder = order),
                      ),
                    if (earnedImprovements(
                      draftLevel,
                      classAllocation,
                    ).any((key) => key.endsWith(' 19')))
                      const Text(
                        'Class level 19 grants one Epic Boon or another eligible feat, including Ability Score Improvement. The last improvement uses this choice.',
                      ),
                    if (pendingBoon case final choice?)
                      InputChip(
                        label: Text(
                          '${choice.boon.label} · ${choice.ability.label} +1',
                        ),
                        onDeleted: () => setState(() => pendingBoon = null),
                      ),
                    if (draftLevel >= 19 &&
                        draftLevel <= 20 &&
                        projected.canChooseEpicBoon &&
                        (pendingBoon != null ||
                            improvementCount <
                                abilityImprovementCount(
                                  draftLevel,
                                  classAllocation,
                                ) ||
                            widget.character.canChooseEpicBoon &&
                                !widget.character.pendingImprovements.any(
                                  (key) => key.endsWith(' 19'),
                                )))
                      OutlinedButton(
                        onPressed: chooseLevelBoon,
                        child: Text(
                          pendingBoon == null
                              ? 'Choose Epic Boon'
                              : 'Change Epic Boon',
                        ),
                      ),
                    if (primary != null)
                      TextButton(
                        onPressed: chooseAbilityImprovement,
                        child: const Text('Choose Ability Score Improvement'),
                      ),
                    if (primary != null &&
                        (advancementFeats.any(canSelectLevelFeat) ||
                            qualifyingStyleFeats(projected).isNotEmpty))
                      TextButton(
                        onPressed: chooseLevelFeat,
                        child: const Text('Choose a feat instead'),
                      ),
                    for (final style in styleFeats)
                      InputChip(
                        label: Text(style.featSource),
                        onDeleted: () =>
                            setState(() => styleFeats.remove(style)),
                      ),
                    for (final id in pendingFeats)
                      InputChip(
                        label: Text(
                          'Feat · ${initiateFeats[id]?.name ?? originFeats[featType(id)]}',
                        ),
                        onDeleted: () => setState(() {
                          pendingFeats.remove(id);
                          featTraining.remove(id);
                          initiateFeats.remove(id);
                        }),
                      ),
                    if (pendingFeats.contains('tough'))
                      const Text(
                        'Tough adds 2 maximum HP per character level, including previous levels.',
                      ),
                    if (primary != null &&
                        !hasGrapplerGrant &&
                        grapplerIncrease == null)
                      TextButton(
                        key: const ValueKey('advancement-grappler'),
                        onPressed: chooseGrappler,
                        child: const Text('Choose Grappler instead'),
                      ),
                    if (druidLevelAt(
                          int.tryParse(levelController.text) ?? 0,
                          classAllocation,
                        ) >=
                        7)
                      DropdownButtonFormField<ElementalFury>(
                        decoration: const InputDecoration(
                          labelText: 'Elemental Fury',
                        ),
                        initialValue: elementalFury,
                        items: [
                          for (final choice in ElementalFury.values)
                            DropdownMenuItem(
                              value: choice,
                              child: Text(choice.label),
                            ),
                        ],
                        onChanged: (choice) =>
                            setState(() => elementalFury = choice),
                      ),
                    if (clericLevelAt(
                          int.tryParse(levelController.text) ?? 0,
                          classAllocation,
                        ) >=
                        7) ...[
                      DropdownButtonFormField<BlessedStrikes>(
                        decoration: const InputDecoration(
                          labelText: 'Blessed Strikes',
                        ),
                        initialValue: blessedStrikes,
                        items: [
                          for (final choice in BlessedStrikes.values)
                            DropdownMenuItem(
                              value: choice,
                              child: Text(choice.label),
                            ),
                        ],
                        validator: (choice) =>
                            choice == null &&
                                widget.character.levelInClass('Cleric') < 7
                            ? 'Choose Blessed Strikes'
                            : null,
                        onChanged: (choice) =>
                            setState(() => blessedStrikes = choice),
                      ),
                      if (blessedStrikes != null)
                        Text(blessedStrikes!.guidance),
                    ],
                    if (grantsBodyAndMind)
                      const Text(
                        'Body and Mind · +4 Dexterity and Wisdom, to a maximum of 25. Applied once when reaching Monk level 20. Review AC against your current equipment.',
                      ),
                    if (grantsPrimalChampion)
                      const Text(
                        'Primal Champion · +4 Strength and Constitution, to a maximum of 25. Applied once when reaching Barbarian level 20. Constitution adjusts maximum HP across all levels; current HP is preserved. Review AC against your current equipment.',
                      ),
                    if (primary != null)
                      ListenableBuilder(
                        listenable: Listenable.merge([
                          levelController,
                          ...additionalClasses.values,
                        ]),
                        builder: (context, _) {
                          final earned = earnedImprovements(
                            int.tryParse(levelController.text) ?? 0,
                            classAllocation,
                          );
                          final available = earned.length;
                          if (available == 0 && improvementCount == 0) {
                            return const SizedBox.shrink();
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Improvements used · $improvementCount of $available',
                              ),
                              for (final (index, milestone) in earned.indexed)
                                Text(
                                  index < improvementCount
                                      ? '$milestone · Assigned'
                                      : '$milestone · Available',
                                  key: ValueKey(
                                    'advancement-feat-milestone-$milestone',
                                  ),
                                ),
                              if (improvementCount < available)
                                const Text(
                                  'Unused choices stay available in Advance Character after saving.',
                                ),
                            ],
                          );
                        },
                      ),
                    if (improvements.isNotEmpty) ...[
                      if (improvements.length > 1)
                        for (final (index, choice) in improvements.indexed)
                          TextButton(
                            key: ValueKey('undo-improvement-$index'),
                            onPressed: supportsPendingGrappler(choice)
                                ? null
                                : () => setState(
                                    () => improvements.removeAt(index),
                                  ),
                            child: Text(
                              'Undo ${index + 1} · ${choice.$2 == null ? "Grappler · " : ""}${choice.$1.label} +1${choice.$2 == null ? "" : ", ${choice.$2!.label} +1"}',
                            ),
                          ),
                      if (improvements.any(supportsPendingGrappler))
                        const Text(
                          'Undo Grappler first to keep its Strength or Dexterity prerequisite.',
                        ),
                      if (grapplerIncrease != null)
                        const Text('Grappler · One improvement used'),
                      Text(
                        abilityIncreases.entries
                            .map(
                              (entry) => '${entry.key.label} +${entry.value}',
                            )
                            .join(', '),
                      ),
                      if (modifierChange(Ability.constitution) > 0)
                        const Text(
                          'Constitution adds 1 maximum HP per level for each modifier increase.',
                        ),
                      TextButton(
                        onPressed: () => setState(() {
                          improvements.clear();
                        }),
                        child: const Text('Clear ability increases'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...magicInitiateReplacementControls(),
            advancementSection(
              title: 'Spells',
              addKey: 'advancement-add-spell',
              libraryKey: 'advancement-library-spell',
              onAdd: addSpell,
              onAddFromLibrary: addSpellFromLibrary,
              emptyMessage: 'No spells added.',
              children: [
                for (var index = 0; index < spells.length; index++)
                  editableTile(
                    icon: isPinned(spells[index])
                        ? Icons.push_pin
                        : Icons.auto_awesome_outlined,
                    title: spells[index].name,
                    subtitle:
                        '${spells[index].levelLabel} • ${spells[index].summary}',
                    editTooltip: 'Edit ${spells[index].name}',
                    removeTooltip: 'Remove ${spells[index].name}',
                    onEdit: () => editSpell(index),
                    onRemove: () => removeSpell(index),
                  ),
              ],
            ),
            if (spellGain > 0 || rangerSpellSelections.isNotEmpty)
              classSpellControls(
                'Ranger',
                rangerSpellSelections,
                spellGain,
                () => chooseRangerSpell(draftLevel),
              ),
            if (paladinGain > 0 || paladinSpellSelections.isNotEmpty)
              classSpellControls(
                'Paladin',
                paladinSpellSelections,
                paladinGain,
                () => chooseClassSpell(
                  'Paladin',
                  paladinSpellSelections,
                  paladinAdvancementSpellOptions(
                    projected,
                    spells,
                  ).where((name) => !rangerSpellSelections.contains(name)),
                  paladinSpellLevel,
                ),
              ),
            for (final entry in preparationGains.entries)
              if (entry.value > 0 ||
                  preparationSelections[entry.key]!.isNotEmpty) ...[
                if (entry.key == BuiltInClass.wizard)
                  Text(
                    'Add spells to your spellbook. New preparation slots: ${wizardPreparationGain(projected)}. The first choices fill these slots by default. Review preparations below to change them. Selecting a spell when full replaces the last prepared choice.',
                  ),
                classSpellControls(
                  entry.key.label,
                  preparationSelections[entry.key]!,
                  entry.value,
                  () => chooseClassSpell(
                    entry.key.label,
                    preparationSelections[entry.key]!,
                    preparedSpellOptions(entry.key, projected).where(
                      (name) =>
                          (entry.key != BuiltInClass.wizard ||
                              (!savantChoices.containsValue(name) &&
                                  fitsWizardBook(projected, [
                                    ...preparationSelections[entry.key]!,
                                    name,
                                  ]))) &&
                          !classSpellReplacements.values.any(
                            (swap) => swap.$2.name == name,
                          ),
                    ),
                    preparedCatalogSpellLevel,
                  ),
                ),
              ],
            ...wizardLevelChoices(projected),
            if (projected.levelInClass('Wizard') >= 18 ||
                projected.levelInClass('Warlock') >= 11 ||
                !earnedSpellChoices.isEmpty)
              QuickSpellPicker(
                advancing: true,
                hero: projected.copyWith(
                  spells: [...spells, ...wizardChoices()],
                  wizardSignatureSpellIds: {
                    ...widget.character.wizardSignatureSpellIds,
                    ...earnedSpellChoices.signatures,
                  },
                ),
                choices: earnedSpellChoices,
                changed: () => setState(() {}),
              ),
            for (final type in exchangeCasters) ...[
              if (classSpellReplacements[type] case (
                final previous,
                final next,
              ))
                InputChip(
                  label: Text('${previous.name} → ${next.name}'),
                  onDeleted: () =>
                      setState(() => classSpellReplacements.remove(type)),
                ),
              if (replaceableClassSpells(type, projected).isNotEmpty)
                OutlinedButton(
                  onPressed: () async {
                    final replacement = await chooseSpellReplacement(
                      '${type.label} spell',
                      replaceableClassSpells(type, projected),
                      (_) => preparedSpellOptions(type, projected).where(
                        (name) => !preparationSelections[type]!.contains(name),
                      ),
                      (name) => preparedCatalogSpell(type, name),
                    );
                    if (!mounted || replacement == null) return;
                    setState(() => classSpellReplacements[type] = replacement);
                  },
                  child: Text('Replace one ${type.label} spell'),
                ),
            ],
            for (final type in cantripCasters)
              classCantripControls(type, projected),
            if (bardGain > 0 || bardSpellSelections.isNotEmpty)
              classSpellControls('Bard', bardSpellSelections, bardGain, () {
                final canAddSecret =
                    bardSpellSelections
                        .where((name) => !isBardSpell(name))
                        .length <
                    bardSpellGain(projected, secretsOnly: true);
                chooseClassSpell(
                  'Bard',
                  bardSpellSelections,
                  bardSpellOptions(projected).where(
                    (name) =>
                        name != bardSpellReplacement?.$2.name &&
                        (canAddSecret || isBardSpell(name)),
                  ),
                  magicalDiscoverySpellLevel,
                );
              }),
            if (bardSpellReplacement case (final previous, final next))
              InputChip(
                label: Text('${previous.name} → ${next.name}'),
                onDeleted: () => setState(() => bardSpellReplacement = null),
              ),
            if (replaceableBardSpells(projected).isNotEmpty)
              OutlinedButton(
                onPressed: () async {
                  final replacement = await chooseSpellReplacement(
                    'Bard spell',
                    replaceableBardSpells(projected),
                    (_) => bardSpellOptions(
                      projected,
                    ).where((name) => !bardSpellSelections.contains(name)),
                    bardAdvancementSpell,
                  );
                  if (!mounted || replacement == null) return;
                  setState(() => bardSpellReplacement = replacement);
                },
                child: const Text('Replace one Bard spell'),
              ),
            if (discoveryGain > 0 || bardDiscoveries.isNotEmpty)
              classSpellControls(
                'Magical Discoveries',
                bardDiscoveries,
                discoveryGain,
                () => chooseClassSpell(
                  'Magical Discoveries',
                  bardDiscoveries,
                  bardDiscoveryOptions(
                    projected,
                  ).where((name) => name != discoveryReplacement?.$2.name),
                  magicalDiscoverySpellLevel,
                ),
              ),
            if (discoveryReplacement case (final previous, final next))
              InputChip(
                label: Text('${previous.name} → ${next.name}'),
                onDeleted: () => setState(() => discoveryReplacement = null),
              ),
            if (replaceableDiscoveries(projected).isNotEmpty)
              OutlinedButton(
                onPressed: () async {
                  final replacement = await chooseSpellReplacement(
                    'Magical Discoveries',
                    replaceableDiscoveries(projected),
                    (_) => bardDiscoveryOptions(
                      projected,
                    ).where((name) => !bardDiscoveries.contains(name)),
                    magicalDiscoverySpell,
                  );
                  if (!mounted || replacement == null) return;
                  setState(() => discoveryReplacement = replacement);
                },
                child: const Text('Replace one Magical Discovery'),
              ),
            if (arcanumReplacement case (final previous, final next))
              InputChip(
                label: Text('${previous.name} → ${next.name}'),
                onDeleted: () => setState(() => arcanumReplacement = null),
              ),
            if (replaceableArcana(projected).isNotEmpty)
              OutlinedButton(
                onPressed: () async {
                  final replacement = await chooseSpellReplacement(
                    'Mystic Arcanum',
                    replaceableArcana(projected),
                    arcanumReplacements,
                    mysticArcanumSpell,
                  );
                  if (!mounted || replacement == null) return;
                  setState(() => arcanumReplacement = replacement);
                },
                child: const Text('Replace one Mystic Arcanum'),
              ),
            const SizedBox(height: 16),
            advancementSection(
              title: 'Weapons',
              addKey: 'advancement-add-weapon',
              libraryKey: 'advancement-library-weapon',
              onAdd: addWeapon,
              onAddFromLibrary: addWeaponFromLibrary,
              emptyMessage: 'No weapons added.',
              children: [
                ...advancementMasteryChoices(draftLevel),
                for (var index = 0; index < weapons.length; index++)
                  editableTile(
                    icon: Icons.gavel_outlined,
                    title: weapons[index].name,
                    subtitle: weapons[index].summary,
                    editTooltip: 'Edit ${weapons[index].name}',
                    removeTooltip: 'Remove ${weapons[index].name}',
                    onEdit: () => editWeapon(index),
                    onRemove: () => removeWeapon(index),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            advancementSection(
              title: 'Resources',
              addKey: 'advancement-add-resource',
              libraryKey: 'advancement-library-resource',
              onAdd: addResource,
              onAddFromLibrary: addResourceFromLibrary,
              emptyMessage: 'No resources added.',
              children: [
                for (var index = 0; index < resources.length; index++)
                  editableTile(
                    icon: Icons.battery_charging_full_outlined,
                    title: resources[index].name,
                    subtitle:
                        '${resources[index].maximum} uses • ${resources[index].rechargePeriod.label}',
                    editTooltip: 'Edit ${resources[index].name}',
                    removeTooltip: 'Remove ${resources[index].name}',
                    onEdit: () => editResource(index),
                    onRemove: () => removeResource(index),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            advancementSection(
              title: 'Inventory',
              addKey: 'advancement-add-item',
              libraryKey: 'advancement-library-item',
              onAdd: addItem,
              onAddFromLibrary: addItemFromLibrary,
              emptyMessage: 'No inventory items added.',
              children: [
                for (var index = 0; index < inventory.length; index++)
                  editableTile(
                    icon: Icons.backpack_outlined,
                    title: inventory[index].name,
                    subtitle:
                        '${inventory[index].quantity} carried • '
                        '${inventory[index].weightPerItem} lb each',
                    editTooltip: 'Edit ${inventory[index].name}',
                    removeTooltip: 'Remove ${inventory[index].name}',
                    onEdit: () => editItem(index),
                    onRemove: () => removeItem(index),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            advancementSection(
              title: 'Features & Traits',
              addKey: 'advancement-add-feature',
              libraryKey: 'advancement-library-feature',
              onAdd: addFeature,
              onAddFromLibrary: addFeatureFromLibrary,
              emptyMessage: 'No features added.',
              children: [
                for (var index = 0; index < features.length; index++)
                  editableTile(
                    icon: isPinned(features[index])
                        ? Icons.push_pin
                        : Icons.bolt_outlined,
                    title: features[index].name,
                    subtitle: features[index].summary,
                    editTooltip: 'Edit ${features[index].name}',
                    removeTooltip: 'Remove ${features[index].name}',
                    onEdit: () => editFeature(index),
                    onRemove: () => removeFeature(index),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.trending_up),
              label: const Text('Save Advancement'),
            ),
          ],
        ),
      ),
    );
  }

  Iterable<Widget> multiclassSkillControls() sync* {
    final classes = newMulticlassSkillClasses(
      int.tryParse(levelController.text) ?? 0,
      classAllocation,
    );
    if (classes.contains(BuiltInClass.bard) &&
        untrainedInstruments.isNotEmpty) {
      yield InputDecorator(
        decoration: const InputDecoration(labelText: 'Bard musical instrument'),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: const ValueKey('advancement-multiclass-instrument-bard'),
            isExpanded: true,
            value: bardInstrument,
            hint: const Text('Choose an instrument'),
            items: [
              for (final instrument in untrainedInstruments)
                DropdownMenuItem(value: instrument, child: Text(instrument)),
            ],
            onChanged: (value) => setState(() => bardInstrument = value),
          ),
        ),
      );
    }
    for (final type in classes) {
      final options = multiclassSkillOptions(type, classes);
      if (options.isEmpty) continue;
      final selected = multiclassSkillChoices[type];
      yield InputDecorator(
        decoration: InputDecoration(
          labelText: '${type.label} multiclass proficiency',
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: ValueKey('advancement-multiclass-skill-${type.name}'),
            isExpanded: true,
            value: options.any((skill) => skill.id == selected)
                ? selected
                : null,
            hint: const Text('Choose a skill'),
            items: [
              for (final skill in options)
                DropdownMenuItem(value: skill.id, child: Text(skill.name)),
            ],
            onChanged: (skillId) {
              if (skillId != null) {
                setState(() => multiclassSkillChoices[type] = skillId);
              }
            },
          ),
        ),
      );
    }
  }

  Widget numberField({
    required String key,
    required TextEditingController controller,
    required String label,
    required int minimum,
    required int maximum,
    String? prefix,
  }) {
    return TextFormField(
      key: ValueKey(key),
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, prefixText: prefix),
      validator: (value) => numberBetween(value, minimum, maximum),
      onChanged: key == 'advancement-max-hp'
          ? (_) => confirmedRolls = null
          : key == 'advancement-level' || key.startsWith('advancement-class-')
          ? (_) => setState(() {})
          : null,
    );
  }

  Widget advancementSection({
    required String title,
    required String addKey,
    required String libraryKey,
    required VoidCallback onAdd,
    required VoidCallback onAddFromLibrary,
    required String emptyMessage,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            if (children.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(emptyMessage),
              )
            else
              ...children,
            const SizedBox(height: 8),
            ContentAddButtons(
              libraryKey: libraryKey,
              customKey: addKey,
              onAddFromLibrary: onAddFromLibrary,
              onCreateCustom: onAdd,
            ),
          ],
        ),
      ),
    );
  }

  Widget editableTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String editTooltip,
    required String removeTooltip,
    required VoidCallback onEdit,
    required VoidCallback onRemove,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: editTooltip,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: removeTooltip,
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  bool isPinned(CharacterAction action) {
    return pinnedActionKeys.contains(action.actionKey);
  }

  Future<LibraryContentSelection?> chooseFromLibrary(LibraryContentType type) {
    return Navigator.push<LibraryContentSelection>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            LibraryContentPicker(type: type, packs: widget.contentPacks),
      ),
    );
  }

  Set<String> masteryTypes(Iterable<Weapon> items) => {
    for (final weapon in items)
      if (weapon.mastery != null) WeaponMastery.weaponType(weapon.name),
  };

  int primaryMasteryCapacity(int rank) {
    final type = BuiltInClass.named(widget.character.characterClass);
    return type == null || rank < 1 ? 0 : type.weaponMasteryLimit(rank);
  }

  int primaryMasteries(int level) => primaryMasteryCapacity(
    level - classAllocation.values.fold<int>(0, (sum, n) => sum + n),
  );

  Iterable<Widget> advancementMasteryChoices(int level) sync* {
    final limit = primaryMasteries(level);
    final known = masteryTypes(weapons);
    final original = masteryTypes(widget.character.weapons);
    final picked = known.difference(original);
    final excess =
        known.length > limit &&
        limit <
            primaryMasteryCapacity(
              widget.character.levelInClass(widget.character.characterClass),
            );
    if (limit == 0 && picked.isEmpty && !excess) return;
    final available = {
      for (final weapon in weapons)
        if (!known.contains(WeaponMastery.weaponType(weapon.name)) &&
            canSelectMastery(weapon.name))
          WeaponMastery.weaponType(weapon.name): weapon.name,
    };
    if (picked.isEmpty && available.isEmpty && !excess) return;
    yield Text('Weapon Mastery · ${known.length}/$limit');
    if (excess) {
      yield const Text(
        'Your primary class grants fewer masteries. Choose which types to unlearn, or keep previous choices for manual review. This affects every copy of the selected weapon.',
      );
      for (final type in known.intersection(original)) {
        final first = weapons.firstWhere(
          (w) => w.mastery != null && WeaponMastery.weaponType(w.name) == type,
        );
        yield OutlinedButton(
          key: ValueKey('advancement-release-mastery-$type'),
          onPressed: () => setDraftMastery(type, null),
          child: Text('Unlearn mastery · ${first.name}'),
        );
      }
    }
    for (final entry in available.entries) {
      final property = WeaponMastery.forWeapon(entry.value)!;
      yield OutlinedButton(
        key: ValueKey('advancement-mastery-${entry.key}'),
        onPressed: () => setDraftMastery(entry.key, property),
        child: Text('${entry.value} · ${property.label}'),
      );
    }
    for (final type in picked) {
      final weapon = weapons.firstWhere(
        (w) => WeaponMastery.weaponType(w.name) == type && w.mastery != null,
      );
      yield InputChip(
        label: Text('${weapon.name} · ${weapon.mastery!.label}'),
        deleteButtonTooltipMessage: 'Undo mastery for ${weapon.name}',
        onDeleted: () => setDraftMastery(type, null),
      );
    }
  }

  void setDraftMastery(String type, WeaponMastery? property) {
    setState(() {
      for (final (index, weapon) in weapons.indexed) {
        if (WeaponMastery.weaponType(weapon.name) == type) {
          weapons[index] = weapon.withMastery(property);
        }
      }
    });
  }

  bool canSelectMastery(String name, {Weapon? editing}) {
    final level = int.tryParse(levelController.text) ?? widget.character.level;
    final primary = BuiltInClass.named(widget.character.characterClass);
    if (primary == null || !primary.allowsMastery(name)) return false;
    return WeaponMastery.hasRoom(
      limit: primaryMasteries(level),
      name: name,
      weapons: weapons,
      editing: editing,
    );
  }

  ({int attack, int damage, bool usesStrength})? advancementReferenceModifiers(
    Weapon weapon,
  ) {
    final primary = BuiltInClass.named(widget.character.characterClass);
    final proficiency = int.tryParse(proficiencyController.text);
    if (primary == null || proficiency == null) return null;
    final training = ClassEquipmentTraining.forBuild(
      first: primary,
      additional: classAllocation,
      divineOrder: divineOrder ?? widget.character.divineOrder,
      primalOrder: primalOrder ?? widget.character.primalOrder,
    );
    return training.referenceModifiers(
      weapon,
      proficiency: proficiency,
      modifier: (a) => ((finalScore(a) - 10) / 2).floor(),
    );
  }

  Future<void> addWeapon() async {
    final weapon = await showDialog<Weapon>(
      context: context,
      builder: (context) => WeaponEditorDialog(
        canSelectMastery:
            BuiltInClass.named(
              widget.character.characterClass,
            )?.hasWeaponMastery ??
            false,
        allowsMasteryFor: canSelectMastery,
        referenceModifiers: advancementReferenceModifiers,
      ),
    );
    if (!mounted || weapon == null) return;
    setState(() => weapons.add(weapon));
  }

  Future<void> addWeaponFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.weapon);
    if (!mounted || selection == null) return;
    final weapon = LibraryContentCopy.weapon(
      selection.content as Weapon,
      weapons,
    );
    setState(() => weapons.add(weapon));
  }

  Future<void> editWeapon(int index) async {
    final weapon = await showDialog<Weapon>(
      context: context,
      builder: (context) => WeaponEditorDialog(
        weapon: weapons[index],
        canSelectMastery:
            BuiltInClass.named(
              widget.character.characterClass,
            )?.hasWeaponMastery ??
            false,
        allowsMasteryFor: (name) =>
            canSelectMastery(name, editing: weapons[index]),
      ),
    );
    if (!mounted || weapon == null) return;
    setState(() => weapons[index] = weapon);
  }

  Future<void> removeWeapon(int index) async {
    final weapon = weapons[index];
    if (!await confirmRemoval('Weapon', weapon.name)) return;
    setState(() => weapons.removeAt(index));
  }

  Iterable<Widget> wizardLevelChoices(Character projected) sync* {
    for (final index in {...savantIndices(projected), ...savantChoices.keys}) {
      final level = index < 2 ? 3 : 1 + 2 * index;
      if (savantChoices[index] case final name?) {
        yield InputChip(
          label: Text('Evocation Savant · $name'),
          onDeleted: () => setState(() => savantChoices.remove(index)),
        );
      } else {
        yield OutlinedButton(
          onPressed: () async {
            final selected = <String>{};
            await chooseClassSpell(
              'Evocation Savant',
              selected,
              savantOptions(
                projected,
                index,
              ).where((name) => !savantChoices.containsValue(name)),
              preparedCatalogSpellLevel,
            );
            if (!mounted || selected.isEmpty) return;
            setState(() => savantChoices[index] = selected.single);
          },
          child: Text(
            'Choose Evocation Savant spell · Wizard $level · ${index + 1}',
          ),
        );
      }
    }
    final gain = wizardPreparationGain(projected);
    if (gain == 0) return;
    final prepared = preparedWizardIds(projected);
    final unclassified = spells
        .where(
          (s) =>
              !s.prepared &&
              !catalogWizardSpell(s) &&
              eligibleBookSpell(s, projected) &&
              !foreignCatalogSpell(s),
        )
        .toList();
    if (unclassified.isNotEmpty) {
      yield ExpansionTile(
        key: const ValueKey('wizard-review-book'),
        title: const Text('Review imported spellbook entries'),
        subtitle: const Text(
          'Confirm which spells belong to your Wizard. This keeps their IDs and casting details.',
        ),
        children: [
          for (final spell in unclassified)
            CheckboxListTile(
              key: ValueKey('wizard-book-${spell.id}'),
              title: Text(spell.name),
              subtitle: Text(
                'Level ${spell.level} · ${spell.castingAbility?.label ?? "Casting ability unspecified"}',
              ),
              value: reviewedWizardIds.contains(spell.id),
              onChanged: (yes) => setState(() {
                if (yes == true) {
                  reviewedWizardIds.add(spell.id);
                } else {
                  reviewedWizardIds.remove(spell.id);
                  wizardPreparations?.remove(spell.id);
                }
              }),
            ),
        ],
      );
    }
    yield ExpansionTile(
      title: Text('Wizard preparations · ${prepared.length}/$gain'),
      children: [
        for (final spell in wizardPreparationOptions(projected))
          CheckboxListTile(
            title: Text(spell.name),
            subtitle: Text('Level ${spell.level}'),
            value: prepared.contains(spell.id),
            onChanged: (checked) => setState(() {
              wizardPreparations = {...prepared};
              if (checked == true) {
                if (wizardPreparations!.length == gain) {
                  wizardPreparations!.remove(wizardPreparations!.last);
                }
                wizardPreparations!.add(spell.id);
              } else {
                wizardPreparations!.remove(spell.id);
              }
            }),
          ),
      ],
    );
  }

  Widget classCantripControls(BuiltInClass type, Character projected) {
    final selected = cantripSelections[type]!;
    final gain = cantripGain(type, projected);
    final replaceable = replaceableClassCantrips(type, projected);
    final swap = cantripReplacements[type];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (gain > 0 || selected.isNotEmpty)
          classSpellControls(
            type.label,
            selected,
            gain,
            () => chooseClassSpell(
              type.label,
              selected,
              cantripOptions(
                type,
                projected,
              ).where((name) => name != swap?.$2.name),
              preparedCatalogSpellLevel,
              kind: 'cantrip',
            ),
            kind: 'cantrip',
          ),
        if (swap case (final previous, final next))
          InputChip(
            label: Text('${previous.name} → ${next.name}'),
            onDeleted: () => setState(() => cantripReplacements.remove(type)),
          ),
        if (replaceable.isNotEmpty)
          OutlinedButton(
            onPressed: () async {
              final replacement = await chooseSpellReplacement(
                '${type.label} cantrip',
                replaceable,
                (_) => cantripOptions(
                  type,
                  projected,
                ).where((name) => !selected.contains(name)),
                (name) => preparedCatalogSpell(type, name),
              );
              if (!mounted || replacement == null) return;
              setState(() => cantripReplacements[type] = replacement);
            },
            child: Text('Replace one ${type.label} cantrip'),
          ),
      ],
    );
  }

  Widget classSpellControls(
    String className,
    Set<String> selections,
    int gain,
    VoidCallback choose, {
    String kind = 'spell',
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$className $kind choices · ${selections.length}/$gain'),
      Wrap(
        spacing: 8,
        children: [
          for (final name in selections)
            InputChip(
              label: Text(name),
              onDeleted: () => setState(() => selections.remove(name)),
            ),
        ],
      ),
      if (selections.length < gain)
        OutlinedButton(
          onPressed: choose,
          child: Text('Choose $className $kind'),
        ),
    ],
  );

  Future<void> chooseRangerSpell(int draftLevel) {
    final options = rangerAdvancementSpellOptions(
      widget.character.copyWith(level: draftLevel),
      rangerLevelAt(draftLevel, classAllocation),
      spells,
    ).where((name) => !paladinSpellSelections.contains(name));
    return chooseClassSpell(
      'Ranger',
      rangerSpellSelections,
      options,
      rangerSpellLevel,
    );
  }

  Future<void> chooseClassSpell(
    String className,
    Set<String> selections,
    Iterable<String> eligible,
    int Function(String) spellLevel, {
    String kind = 'spell',
  }) async {
    final options = eligible
        .where((name) => !selections.contains(name))
        .toList();
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Choose a $className $kind'),
        children: [
          for (final name in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, name),
              child: Text('$name · Level ${spellLevel(name)}'),
            ),
          if (options.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('There are no eligible spells in the built-in list.'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    setState(() => selections.add(selected));
  }

  Future<(Spell, Spell)?> chooseSpellReplacement(
    String feature,
    List<Spell> replaceable,
    Iterable<String> Function(Spell) replacements,
    Spell Function(String) buildSpell,
  ) async {
    final previous = await showDialog<Spell>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('$feature · Replace'),
        children: [
          for (final spell in replaceable)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, spell),
              child: Text('${spell.name} · Level ${spell.level}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || previous == null) return null;
    final next = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('$feature · Choose replacement'),
        children: [
          for (final name in replacements(previous))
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
    return next == null ? null : (previous, buildSpell(next));
  }

  Future<void> addSpell() async {
    final result = await showDialog<SpellEditorResult>(
      context: context,
      builder: (context) => const SpellEditorDialog(),
    );
    if (!mounted || result == null) return;
    setState(() {
      spells.add(result.spell);
      if (result.pinned) pinnedActionKeys.add(result.spell.actionKey);
    });
  }

  Future<void> addSpellFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.spell);
    if (!mounted || selection == null) return;
    final spell = LibraryContentCopy.spell(selection.content as Spell, spells);
    setState(() => spells.add(spell));
  }

  Future<void> editSpell(int index) async {
    final previous = spells[index];
    final result = await showDialog<SpellEditorResult>(
      context: context,
      builder: (context) => SpellEditorDialog(
        spell: previous,
        initiallyPinned: isPinned(previous),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      pinnedActionKeys.remove(previous.actionKey);
      spells[index] = result.spell;
      if (result.pinned) pinnedActionKeys.add(result.spell.actionKey);
    });
  }

  Future<void> removeSpell(int index) async {
    final spell = spells[index];
    if (!await confirmRemoval('Spell', spell.name)) return;
    setState(() {
      pinnedActionKeys.remove(spell.actionKey);
      spells.removeAt(index);
    });
  }

  Future<void> addResource() async {
    final resource = await showDialog<CharacterResource>(
      context: context,
      builder: (context) => const CharacterResourceEditorDialog(),
    );
    if (!mounted || resource == null) return;
    setState(() => resources.add(resource));
  }

  Future<void> addResourceFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.resource);
    if (!mounted || selection == null) return;
    final resource = LibraryContentCopy.resource(
      selection.content as CharacterResource,
      resources,
    );
    setState(() => resources.add(resource));
  }

  Future<void> editResource(int index) async {
    final resource = await showDialog<CharacterResource>(
      context: context,
      builder: (context) =>
          CharacterResourceEditorDialog(resource: resources[index]),
    );
    if (!mounted || resource == null) return;
    setState(() => resources[index] = resource);
  }

  Future<void> removeResource(int index) async {
    final resource = resources[index];
    if (!await confirmRemoval('Resource', resource.name)) return;
    setState(() => resources.removeAt(index));
  }

  Future<void> addItem() async {
    final item = await showDialog<InventoryItem>(
      context: context,
      builder: (context) => const InventoryItemEditorDialog(),
    );
    if (!mounted || item == null) return;
    setState(() => inventory.add(item));
  }

  Future<void> addItemFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.item);
    if (!mounted || selection == null) return;
    final item = LibraryContentCopy.item(selection.content as InventoryItem);
    setState(() => inventory.add(item));
  }

  Future<void> editItem(int index) async {
    final item = await showDialog<InventoryItem>(
      context: context,
      builder: (context) => InventoryItemEditorDialog(item: inventory[index]),
    );
    if (!mounted || item == null) return;
    setState(() {
      stagedReleases.remove(index);
      inventory[index] = item;
    });
  }

  Future<void> removeItem(int index) async {
    final item = inventory[index];
    if (!await confirmRemoval('Item', item.name)) return;
    setState(() {
      stagedReleases.clear();
      inventory.removeAt(index);
    });
  }

  Future<void> addFeature() async {
    final result = await showDialog<FeatureEditorResult>(
      context: context,
      builder: (context) => const FeatureEditorDialog(),
    );
    if (!mounted || result == null) return;
    setState(() {
      features.add(result.feature);
      if (result.pinned) pinnedActionKeys.add(result.feature.actionKey);
    });
  }

  Future<void> addFeatureFromLibrary() async {
    final selection = await chooseFromLibrary(LibraryContentType.feature);
    if (!mounted || selection == null) return;
    final feature = LibraryContentCopy.feature(
      selection.content as Feature,
      features,
    );
    setState(() => features.add(feature));
  }

  Future<void> editFeature(int index) async {
    final previous = features[index];
    final result = await showDialog<FeatureEditorResult>(
      context: context,
      builder: (context) => FeatureEditorDialog(
        feature: previous,
        initiallyPinned: isPinned(previous),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      pinnedActionKeys.remove(previous.actionKey);
      features[index] = result.feature;
      if (result.pinned) pinnedActionKeys.add(result.feature.actionKey);
    });
  }

  Future<void> removeFeature(int index) async {
    final feature = features[index];
    if (!await confirmRemoval('Feature', feature.name)) return;
    setState(() {
      pinnedActionKeys.remove(feature.actionKey);
      features.removeAt(index);
    });
  }

  Future<bool> confirmRemoval(String type, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove $type?'),
        content: Text('Remove $name from this character?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    return mounted && confirmed == true;
  }
}
