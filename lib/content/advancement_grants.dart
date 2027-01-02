import '../models/ability.dart';
import '../models/skill.dart';
import 'rogue_language.dart';
import 'ranger_training.dart';
import 'ranger_spells.dart';
import 'class_training.dart';
import '../models/character_state.dart';
import '../models/built_in_class.dart';
import '../models/character.dart';
import '../models/metamagic.dart';
import 'class_spells.dart';
import 'warlock_invocations.dart';

// Only active selections count. A class correction can leave the named
// feature in a legacy save while its prerequisites or slot are missing.
Iterable<String> _invocationChanges(Character from, Character to) sync* {
  final previous = selectedWarlockInvocations(
    from,
  ).map((pick) => pick.feature.id).toSet();
  for (final pick in selectedWarlockInvocations(to)) {
    if (!previous.contains(pick.feature.id)) {
      yield 'Invocation · ${pick.feature.name}';
    }
  }
}

/// Compare engine grants, not the level total. Manual features and spells are
/// not level awards, and an earlier incomplete save is not a new unlock.
List<String> newClassGrants(
  Character before,
  Character after, {
  bool includePreviousValues = false,
  DruidLand? previousTerrain,
  DruidLand? terrain,
}) {
  final previousSpells = withClassSpells(
    before,
    previousTerrain,
  ).map((s) => s.id).toSet();
  final previousPools = {
    for (final pool in before.resources) pool.id,
    for (final type in BuiltInClass.values)
      for (final pool in type.classResources(
        before.levelInClass(type.label),
        charismaModifier: 0,
        subclass: before.subclasses[type.label],
      ))
        pool.id,
  };
  final gained = <String>{};
  for (final type in BuiltInClass.values) {
    final name = type.label;
    final oldLevel = before.levelInClass(name);
    final level = after.levelInClass(name);
    if (level <= 0) continue;
    if (oldLevel == 0) gained.add(name);
    final subclass = after.subclasses[name];
    if (level >= 3 &&
        subclass != null &&
        (oldLevel < 3 || before.subclasses[name] != subclass)) {
      gained.add('$name · $subclass');
    }
    if (name == after.characterClass &&
        level > oldLevel &&
        type.hasWeaponMastery) {
      final limit = type.weaponMasteryLimit(level);
      if (oldLevel == 0 || limit > type.weaponMasteryLimit(oldLevel)) {
        gained.add('$name · Weapon Mastery ($limit)');
      }
    }
  }
  final newSaves = [
    for (final ability in Ability.values)
      if (after.savingThrowFor(ability).proficient &&
          !before.savingThrowFor(ability).proficient)
        ability.label,
  ];
  if (newSaves.isNotEmpty) {
    gained.add('Saving throw proficiency · ${newSaves.join(', ')}');
  }
  for (final skill in standardSkills) {
    final previous = before.proficiencyFor(skill);
    final current = after.proficiencyFor(skill);
    if (previous == current) continue;
    if (current == SkillProficiency.expertise) {
      gained.add('Expertise · ${skill.name}');
    } else if (previous == SkillProficiency.none &&
        current == SkillProficiency.proficient) {
      gained.add('Skill proficiency · ${skill.name}');
    }
  }
  for (final tool
      in after.toolProficiencies.difference(before.toolProficiencies).toList()
        ..sort()) {
    gained.add('Tool proficiency · $tool');
  }
  for (final option in Metamagic.values) {
    if (!before.knowsMetamagic(option) && after.knowsMetamagic(option)) {
      gained.add('Metamagic · ${option.label}');
    }
  }
  gained.addAll(_invocationChanges(before, after));
  final beforeNames = before.knownLanguages;
  for (final language in after.knownLanguages.difference(beforeNames)) {
    gained.add(language);
  }
  final earlier = progressionBenefits(before);
  for (final entry in progressionBenefits(after).entries) {
    final was = earlier[entry.key];
    if (was == entry.value) continue;
    if (includePreviousValues &&
        was != null &&
        was.isNotEmpty &&
        entry.value.isNotEmpty) {
      gained.add('${entry.key} · $was → ${entry.value}');
    } else {
      gained.add(
        entry.value.isEmpty ? entry.key : '${entry.key} · ${entry.value}',
      );
    }
  }
  for (final pool in after.resources) {
    if (progressingClassResourceIds.contains(pool.id) &&
        !previousPools.contains(pool.id)) {
      gained.add(pool.name);
    }
  }
  final previousMastery = before.spells
      .where(before.isWizardMasteredSpell)
      .map((s) => s.id)
      .toSet();
  final previousSignatures = before.wizardSignatureSpells
      .map((s) => s.id)
      .toSet();
  for (final spell in after.spells.where(after.isWizardMasteredSpell)) {
    if (!previousMastery.contains(spell.id)) {
      gained.add('Mastered spell · ${spell.name}');
    }
  }
  for (final spell in after.wizardSignatureSpells) {
    if (!previousSignatures.contains(spell.id)) {
      gained.add('Signature spell · ${spell.name}');
    }
  }
  final spells = <String>{
    for (final spell in withClassSpells(after, terrain))
      if (spell.isClassGrant && !previousSpells.contains(spell.id)) spell.name,
  };
  if (spells.isNotEmpty) {
    gained.add('Granted spells · ${(spells.toList()..sort()).join(', ')}');
  }
  return gained.toList();
}

/// Compare only tracked benefits so personal notes and manually added
/// features are never reported as lost when a class level is reassigned.
List<String> removedClassBenefits(
  Character before,
  Character after, {
  DruidLand? previousTerrain,
  DruidLand? terrain,
}) {
  final next = progressionBenefits(after);
  final previousTools =
      before.toolProficiencies.difference(after.toolProficiencies).toList()
        ..sort();
  final keptSpells = withClassSpells(
    after,
    terrain,
  ).map((spell) => spell.id).toSet();
  final removedSpells = {
    for (final spell in withClassSpells(before, previousTerrain))
      if (spell.isClassGrant && !keptSpells.contains(spell.id)) spell.name,
  };
  final activeMastery = after.spells
      .where(after.isWizardMasteredSpell)
      .map((s) => s.id)
      .toSet();
  final activeSignatures = after.wizardSignatureSpells.map((s) => s.id).toSet();
  return [
    for (final spell in before.spells.where(before.isWizardMasteredSpell))
      if (!activeMastery.contains(spell.id)) 'Mastered spell · ${spell.name}',
    for (final spell in before.wizardSignatureSpells)
      if (!activeSignatures.contains(spell.id))
        'Signature spell · ${spell.name}',
    for (final entry in before.subclasses.entries)
      if (before.levelInClass(entry.key) >= 3 &&
          (after.levelInClass(entry.key) < 3 ||
              after.subclasses[entry.key] != entry.value))
        '${entry.key} · ${entry.value}',
    for (final option in Metamagic.values)
      if (before.knowsMetamagic(option) &&
          !after.knowsMetamagic(option) &&
          !after.metamagicOptions.contains(option))
        'Metamagic · ${option.label}',
    ..._invocationChanges(after, before),
    for (final tool in previousTools) 'Tool proficiency · $tool',
    for (final skill in standardSkills)
      if (before.proficiencyFor(skill) == SkillProficiency.expertise &&
          after.proficiencyFor(skill) != SkillProficiency.expertise)
        'Expertise · ${skill.name}'
      else if (before.proficiencyFor(skill) == SkillProficiency.proficient &&
          after.proficiencyFor(skill) == SkillProficiency.none)
        'Skill proficiency · ${skill.name}',
    for (final benefit in progressionBenefits(before).keys)
      if (!next.containsKey(benefit)) benefit,
    if (removedSpells.isNotEmpty)
      'Granted spells · ${(removedSpells.toList()..sort()).join(', ')}',
  ];
}

Map<String, String> progressionBenefits(Character hero) {
  final fighter = hero.levelInClass('Fighter');
  final barbarian = hero.levelInClass('Barbarian');
  final monk = hero.levelInClass('Monk');
  final rogue = hero.levelInClass('Rogue');
  final wizard = hero.levelInClass('Wizard');
  final cleric = hero.levelInClass('Cleric');
  final druid = hero.levelInClass('Druid');
  final paladin = hero.levelInClass('Paladin');
  final bard = hero.levelInClass('Bard');
  final sorcerer = hero.levelInClass('Sorcerer');
  final warlock = hero.levelInClass('Warlock');
  final invocations = warlockInvocationLimit(warlock);
  final metamagic = Metamagic.capacity(sorcerer);
  return {
    if (hero.attacksPerAction > 1)
      'Extra Attack': '${hero.attacksPerAction} attacks',
    if (fighter >= 2) 'Tactical Mind': '',
    if (fighter >= 5) 'Tactical Shift': '',
    if (fighter >= 9) 'Tactical Master': '',
    if (fighter >= 13) 'Studied Attacks': '',
    if (hero.championLevel >= 3) 'Improved Critical': '',
    if (hero.championLevel >= 15) 'Superior Critical': '',
    if (hero.weaponCriticalThreshold < 20)
      'Champion critical range': '${hero.weaponCriticalThreshold}–20',
    if (barbarian >= 2) 'Danger Sense': '',
    if (barbarian >= 2) 'Reckless Attack': '',
    if (barbarian >= 3) 'Primal Knowledge': '',
    if (hero.hasFastMovement) 'Fast Movement': '+10 ft',
    if (barbarian >= 7) 'Feral Instinct': '',
    if (barbarian >= 7) 'Instinctive Pounce': '',
    if (barbarian >= 9)
      'Brutal Strike': barbarian >= 17 ? '2d10 · 2 effects' : '1d10 · 1 effect',
    if (barbarian >= 11) 'Relentless Rage': '',
    if (barbarian >= 13) 'Improved Brutal Strike': '',
    if (barbarian >= 15) 'Persistent Rage': '',
    if (barbarian >= 18) 'Indomitable Might': '',
    if (barbarian >= 20) 'Primal Champion': '',
    if (barbarian > 0) 'Rage damage': '+${hero.rageDamageBonus}',
    if (bard >= 2) 'Jack of All Trades': '',
    if (bard >= 5) 'Font of Inspiration': '',
    if (bard >= 7) 'Countercharm': '',
    if (bard >= 10) 'Magical Secrets': '',
    if (bard >= 18) 'Superior Inspiration': '',
    if (bard >= 20) 'Words of Creation': '',
    if (hero.subclassLevel(BuiltInClass.bard) >= 3) 'Bonus Proficiencies': '',
    if (hero.subclassLevel(BuiltInClass.bard) >= 6) 'Magical Discoveries': '',
    if (sorcerer >= 2) 'Font of Magic': '',
    if (sorcerer >= 7) 'Sorcery Incarnate': '',
    if (sorcerer >= 20) 'Arcane Apotheosis': '',
    if (warlock >= 20) 'Eldritch Master': '',
    if (warlockArcanumTiers(warlock).isNotEmpty)
      'Mystic Arcanum': warlockArcanumTiers(
        warlock,
      ).map((tier) => 'Level $tier').join(', '),
    if (hero.bardicInspirationDieSides > 0)
      'Bardic Inspiration': '1d${hero.bardicInspirationDieSides}',
    if (hero.hasFightingStyleFeature) 'Fighting Style': '',
    if (hero.subclassLevel(BuiltInClass.bard) >= 3) 'Cutting Words': '',
    if (hero.subclassLevel(BuiltInClass.bard) >= 14) 'Peerless Skill': '',
    if (cleric > 0 && hero.divineOrder != null)
      'Divine Order': hero.divineOrder!.label,
    if (cleric >= 2) 'Divine Spark': '',
    if (cleric >= 2) 'Turn Undead': '',
    if (cleric >= 5) 'Sear Undead': '',
    if (cleric >= 7 && hero.blessedStrikes != null)
      'Blessed Strikes': hero.blessedStrikes!.label,
    if (cleric >= 10) 'Divine Intervention': '',
    if (cleric >= 14 && hero.blessedStrikes != null)
      'Improved Blessed Strikes':
          hero.blessedStrikes == BlessedStrikes.divineStrike
          ? '2d8'
          : 'Temporary HP',
    if (cleric >= 20) 'Greater Divine Intervention': '',
    if (druid > 0 && hero.primalOrder != null)
      'Primal Order': hero.primalOrder!.label,
    if (druid >= 2) 'Wild Companion': '',
    if (druid >= 5) 'Wild Resurgence': '',
    if (druid >= 7 && hero.elementalFury != null)
      'Elemental Fury': hero.elementalFury!.label,
    if (druid >= 15 && hero.elementalFury != null)
      'Improved Elemental Fury':
          hero.elementalFury == ElementalFury.primalStrike ? '2d8' : '300 ft',
    if (druid >= 18) 'Beast Spells': '',
    if (druid >= 20) 'Archdruid': '',
    if (paladin >= 3) 'Divine Sense': '',
    if (paladin >= 5) 'Faithful Steed': '',
    if (paladin >= 6) 'Aura of Protection': paladin >= 18 ? '30 ft' : '10 ft',
    if (paladin >= 9) 'Abjure Foes': '',
    if (paladin >= 10) 'Aura of Courage': '',
    if (paladin >= 11) 'Radiant Strikes': '1d8',
    if (paladin >= 14) 'Restoring Touch': '',
    if (paladin >= 18) 'Aura Expansion': '',
    if (hero.subclassLevel(BuiltInClass.cleric) >= 3) 'Disciple of Life': '',
    if (hero.subclassLevel(BuiltInClass.cleric) >= 3) 'Preserve Life': '',
    if (hero.subclassLevel(BuiltInClass.cleric) >= 6) 'Blessed Healer': '',
    if (hero.subclassLevel(BuiltInClass.cleric) >= 17) 'Supreme Healing': '',
    if (hero.subclassLevel(BuiltInClass.monk) >= 3) 'Open Hand Technique': '',
    if (hero.subclassLevel(BuiltInClass.monk) >= 11) 'Fleet Step': '',
    if (hero.subclassLevel(BuiltInClass.paladin) >= 3) 'Sacred Weapon': '',
    if (hero.subclassLevel(BuiltInClass.paladin) >= 7) 'Aura of Devotion': '',
    if (hero.subclassLevel(BuiltInClass.paladin) >= 15)
      'Smite of Protection': '',
    if (hero.subclassLevel(BuiltInClass.paladin) >= 20) 'Holy Nimbus': '',
    if (hero.subclassLevel(BuiltInClass.warlock) >= 3)
      'Dark One’s Blessing': '',
    if (hero.subclassLevel(BuiltInClass.ranger) >= 11)
      'Superior Hunter’s Prey': '',
    if (hero.subclassLevel(BuiltInClass.ranger) >= 15)
      'Superior Hunter’s Defense': '',
    if (hero.subclassLevel(BuiltInClass.druid) >= 6) 'Natural Recovery': '',
    if (hero.subclassLevel(BuiltInClass.druid) >= 14) 'Nature’s Sanctuary': '',
    if (hero.hasRemarkableAthlete) 'Remarkable Athlete': '',
    if (hero.hasHeroicWarrior) 'Heroic Warrior': '',
    if (hero.hasSurvivor) 'Survivor': '',
    if (wizard >= 1) 'Ritual Adept': '',
    if (wizard >= 2) 'Scholar': '',
    if (wizard >= 5) 'Memorize Spell': '',
    if (wizard >= 18) 'Spell Mastery': '',
    if (wizard >= 20) 'Signature Spells': '',
    if (hero.hasPotentCantrip) 'Potent Cantrip': '',
    if (hero.hasSculptSpells) 'Sculpt Spells': '',
    if (monk >= 2) 'Flurry of Blows': monk >= 10 ? '3 strikes' : '2 strikes',
    if (monk >= 2) 'Patient Defense': '',
    if (monk >= 2) 'Step of the Wind': '',
    if (monk >= 3) 'Deflect Attacks': '',
    if (monk >= 4) 'Slow Fall': 'Reduce damage by ${monk * 5}',
    if (monk >= 5) 'Stunning Strike': '',
    if (monk >= 6) 'Empowered Strikes': '',
    if (monk >= 9) 'Acrobatic Movement': '',
    if (monk >= 10) 'Heightened Focus': '',
    if (monk >= 10) 'Self-Restoration': '',
    if (monk >= 13) 'Deflect Energy': '',
    if (monk >= 14) 'Disciplined Survivor': '',
    if (monk >= 15) 'Perfect Focus': '',
    if (monk >= 18) 'Superior Defense': '',
    if (monk >= 20) 'Body and Mind': '',
    if (hero.hasQuiveringPalm) 'Quivering Palm': '',
    if (hero.hasOverchannel) 'Overchannel': '',
    if (hero.hasEmpoweredEvocation) 'Empowered Evocation': '',
    if (hero.hasFrenzy) 'Frenzy': '${hero.rageDamageBonus}d6',
    if (hero.hasMindlessRage) 'Mindless Rage': '',
    if (hero.hasRetaliation) 'Retaliation': '',
    if (hero.championLevel >= 10) 'Champion · Additional Fighting Style': '',
    if (hero.sneakAttackDice > 0) 'Sneak Attack': '${hero.sneakAttackDice}d6',
    if (rogue >= 2) 'Cunning Action': '',
    if (rogue >= 3) 'Steady Aim': '',
    if (hero.hasFastHands) 'Fast Hands': '',
    if (rogue >= 5) 'Uncanny Dodge': '',
    if (rogue >= 5) 'Cunning Strike': '',
    if (rogue >= 7 || monk >= 7) 'Evasion': '',
    if (hero.hasReliableTalent) 'Reliable Talent': '',
    if (rogue >= 11) 'Improved Cunning Strike': '',
    if (hero.hasUseMagicDevice) 'Use Magic Device': '',
    if (rogue >= 14) 'Devious Strikes': '',
    if (hero.hasSlipperyMind) 'Slippery Mind': '',
    if (hero.hasElusive) 'Elusive': '',
    if (hero.hasSecondStoryWork) 'Second-Story Work': '',
    if (hero.hasSupremeSneak) 'Supreme Sneak': '',
    if (hero.hasThiefReflexes) 'Thief’s Reflexes': '',
    if (hero.levelInClass('Ranger') > 0)
      for (final grant in withRangerSpellGrants(hero).features)
        if (grant.id.startsWith(rangerFeaturePrefix))
          grant.name.split(' · ').first: '',
    if (hero.monkUnarmoredMovement > 0)
      'Unarmored Movement': '+${hero.monkUnarmoredMovement} ft',
    if (hero.martialArtsDieSides > 0)
      'Martial Arts': '1d${hero.martialArtsDieSides}',
    if (hero.hasFiendishResilience) 'Fiendish Resilience': '',
    if (hero.hasDraconicResilience) 'Draconic Resilience': '',
    if (hero.hasElementalAffinity) 'Elemental Affinity': '',
    if (hero.hasDragonWings) 'Dragon Wings': '',
    if (hero.hasDragonCompanion) 'Dragon Companion': '',
    if (invocations > 0)
      'Eldritch Invocations':
          '$invocations ${invocations == 1 ? 'option' : 'options'}',
    if (metamagic > 0) 'Metamagic': '$metamagic options',
  };
}

/// Choices that can be deferred without fabricating a saved selection.
List<String> outstandingClassChoices(
  Character draft, {
  DruidLand? terrain,
  Set<String> selectedWarriors = const {},
}) {
  final picks = <String>[];
  for (final type in BuiltInClass.values) {
    if (draft.levelInClass(type.label) >= 3 &&
        (draft.subclasses[type.label]?.trim().isEmpty ?? true)) {
      picks.add('${type.label} subclass');
    }
  }
  for (final grant in ClassTraining.values) {
    if (grant.pending(draft)) picks.add(grant.title);
  }
  for (final grant in draft.unspentStyleGrants) {
    if (!selectedWarriors.contains(grant)) picks.add('$grant · Fighting Style');
  }
  if (draft.levelInClass('Cleric') > 0 && draft.divineOrder == null) {
    picks.add('Divine Order');
  }
  if (draft.levelInClass('Druid') > 0 && draft.primalOrder == null) {
    picks.add('Primal Order');
  }
  if (draft.levelInClass('Cleric') >= 7 && draft.blessedStrikes == null) {
    picks.add('Blessed Strikes');
  }
  if (draft.levelInClass('Druid') >= 7 && draft.elementalFury == null) {
    picks.add('Elemental Fury');
  }
  if (pendingRogueLanguage(draft)) {
    picks.add('Thieves’ Cant · additional language');
  }
  if (pendingRangerTraining(draft) case final level?) {
    picks.add(
      level == 2 ? 'Deft Explorer · training' : 'Ranger Expertise · Level 9',
    );
  }
  if (draft.hasHunterSubclass && draft.hunterPrey == null) {
    picks.add('Hunter’s Prey');
  }
  if (draft.hasDefensiveTactics && draft.hunterDefense == null) {
    picks.add('Defensive Tactics');
  }
  if (draft.levelInClass('Druid') >= 3 &&
      draft.subclasses['Druid'] == BuiltInClass.druid.basicRulesSubclass &&
      terrain == null) {
    picks.add('Circle of the Land terrain');
  }
  if (draft.hasElementalAffinity && draft.elementalAffinity == null) {
    picks.add('Elemental Affinity');
  }
  final capacity = Metamagic.capacity(draft.levelInClass('Sorcerer'));
  if (capacity < draft.metamagicOptions.length) {
    picks.add(
      capacity == 0
          ? 'Metamagic · Remove ${draft.metamagicOptions.length} before saving below Sorcerer 2'
          : 'Metamagic · Remove ${draft.metamagicOptions.length - capacity} to keep the remaining options active',
    );
  } else if (capacity > draft.metamagicOptions.length) {
    picks.add('Metamagic · ${capacity - draft.metamagicOptions.length} open');
  }
  final remaining =
      warlockInvocationLimit(draft.levelInClass('Warlock')) -
      selectedWarlockInvocations(draft).length;
  if (remaining > 0) picks.add('Eldritch Invocations · $remaining open');
  for (final tier in warlockArcanumTiers(draft.levelInClass('Warlock'))) {
    if (!draft.spells.any((s) => s.isMysticArcanum && s.level == tier)) {
      picks.add('Mystic Arcanum · Level $tier');
    }
  }
  final wizard = draft.levelInClass('Wizard');
  if (wizard >= 18) {
    for (final tier in const [1, 2]) {
      final eligible = draft.spells.where(
        (spell) => spell.level == tier && spell.isWizardMasteryCandidate,
      );
      if (!eligible.any(draft.isWizardMasteredSpell)) {
        picks.add(
          eligible.isEmpty
              ? 'Spell Mastery · Add an eligible level $tier spell to the spellbook'
              : 'Spell Mastery · Level $tier',
        );
      }
    }
  }
  if (wizard >= 20) {
    final open = 2 - draft.wizardSignatureSpells.length;
    if (open > 0) {
      picks.add('Signature Spells · $open open');
    }
  }
  return picks;
}
