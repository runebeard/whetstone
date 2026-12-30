part of 'character_overview.dart';

const _magicResistanceTypes = [
  IncomingDamageType.acid,
  IncomingDamageType.cold,
  IncomingDamageType.fire,
  IncomingDamageType.force,
  IncomingDamageType.lightning,
  IncomingDamageType.necrotic,
  IncomingDamageType.poison,
  IncomingDamageType.psychic,
  IncomingDamageType.radiant,
  IncomingDamageType.thunder,
];

const _thunderStaffHitProperties = [
  'Lightning',
  'Thunder',
  'Thunder and Lightning',
];
const _thunderStaffAreaProperties = ['Lightning Strike', 'Thunderclap'];

extension _MagicItemActions on _CharacterOverviewState {
  bool itemEffectWorn(InventoryItem item) =>
      item.quantity == 1 &&
      item.equipped &&
      item.magicItemDetails != null &&
      (!item.magicItemDetails!.requiresAttunement ||
          item.magicItemDetails!.attuned);

  CharacterState clearInvalidMovementItemEffects(CharacterState state) {
    final canWear =
        state.wildShapeForm == null &&
        !state.windWalkCloud &&
        !state.hasSelfGaseousFormFor(character);
    final effects = {
      ringInvisibilityCondition: 'ring of invisibility',
      bootsSpeedCondition: 'boots of speed',
      gemSeeingCondition: 'gem of seeing',
      wingedBootsCondition: 'winged boots',
      broomLightLoadCondition: 'broom of flying',
      broomHeavyLoadCondition: 'broom of flying',
      batCloakFlightCondition: 'cloak of the bat',
    };
    final invalid = {
      for (final entry in effects.entries)
        if (state.activeConditions.contains(entry.key) &&
            (!canWear ||
                !inventory.any(
                  (item) =>
                      item.normalizedEquipmentName == entry.value &&
                      item.magicItemDetails?.broomDestination == null &&
                      itemEffectWorn(item),
                )))
          entry.key,
    };
    if (invalid.isEmpty) return state;
    return state.copyWith(
      activeConditions: state.activeConditions.difference(invalid),
      conditionTurns: {...state.conditionTurns}
        ..removeWhere((key, _) => invalid.contains(key)),
      bootsSpeedTurnsAvailable: invalid.contains(bootsSpeedCondition)
          ? state.bootsSpeedRemaining
          : null,
    );
  }

  bool get ringInvisible =>
      !characterState.antimagicFieldActive &&
      characterState.activeConditions.contains(ringInvisibilityCondition);
  bool get speedBootsActive =>
      characterState.hasEffectiveTimedSpellCondition(bootsSpeedCondition);
  int get broomFlightSpeed {
    if (characterState.antimagicFieldActive) return 0;
    if (characterState.activeConditions.contains(broomHeavyLoadCondition)) {
      return 30;
    }
    return characterState.activeConditions.contains(broomLightLoadCondition)
        ? 50
        : 0;
  }

  CharacterState clearInvalidEnemyDetection(CharacterState state) {
    if (!state.hasTimedCondition(enemyDetectionWandCondition)) return state;
    if (state.wildShapeForm == null &&
        !state.windWalkCloud &&
        !state.hasSelfGaseousFormFor(character) &&
        inventory.any(
          (item) =>
              item.normalizedEquipmentName == 'wand of enemy detection' &&
              item.quantity == 1 &&
              item.equipped &&
              item.magicItemDetails?.attuned == true,
        )) {
      return state;
    }
    return state.copyWith(
      activeConditions: {...state.activeConditions}
        ..remove(enemyDetectionWandCondition),
      conditionTurns: {...state.conditionTurns}
        ..remove(enemyDetectionWandCondition),
    );
  }

  CharacterState clearInvalidMetalShell(CharacterState state) {
    if (!state.hasTimedCondition(metalShellCondition)) return state;
    if (state.wildShapeForm == null &&
        !state.windWalkCloud &&
        !state.hasSelfGaseousFormFor(character) &&
        inventory.any(
          (item) =>
              item.hasMetalShell &&
              !item.isDepleted &&
              item.equipped &&
              item.magicItemDetails!.attuned,
        )) {
      return state;
    }
    return state.copyWith(
      activeConditions: {...state.activeConditions}
        ..remove(metalShellCondition),
      conditionTurns: {...state.conditionTurns}..remove(metalShellCondition),
    );
  }

  Iterable<InventoryItem> get activeMagicItems sync* {
    if (characterState.antimagicFieldActive ||
        activeWildShape != null ||
        cloudMovementOnly) {
      return;
    }
    final seen = <String>{};
    for (final item in inventory) {
      final details = item.magicItemDetails;
      if (item.quantity != 1 ||
          !item.equipped ||
          details == null ||
          details.staffTreeForm ||
          !details.applyPassiveBonuses ||
          (details.requiresAttunement && !details.attuned) ||
          !seen.add(
            '${item.normalizedEquipmentName}:${item.choosesMagicResistance ? details.resistanceType : ''}',
          )) {
        continue;
      }
      yield item;
    }
  }

  Iterable<MagicItemDetails> get activeMagicItemPassives =>
      activeMagicItems.map((item) => item.magicItemDetails!);

  bool hasActiveMagicItem(String name) =>
      activeMagicItems.any((item) => item.normalizedEquipmentName == name);

  int reduceRingWarmthDamage(int damage, IncomingDamageType type) {
    if (damage <= 0 ||
        type != IncomingDamageType.cold ||
        !hasActiveMagicItem('ring of warmth')) {
      return damage;
    }
    final roll = const DiceExpression(
      diceCount: 2,
      dieSides: 8,
    ).roll('Ring of Warmth', diceRoller);
    final reduced = math.max(0, damage - roll.total);
    recordSessionEvent(
      SessionEventType.combat,
      'Ring of Warmth · Cold reduction',
      detail:
          '2d8 (${roll.dice.join(' + ')}) = ${roll.total}. $damage → $reduced Cold damage before Resistance.',
    );
    return reduced;
  }

  CharacterState clearPeriaptPoisoned(CharacterState state) {
    if (!state.antimagicFieldActive &&
        state.activeConditions.contains('Poisoned') &&
        hasActiveMagicItem('periapt of proof against poison')) {
      return state.copyWith(
        activeConditions: {...state.activeConditions}..remove('Poisoned'),
        conditionTurns: {...state.conditionTurns}..remove('Poisoned'),
      );
    }
    return state;
  }

  int get magicItemSwimSpeed => hasActiveMagicItem('cloak of the manta ray')
      ? 60
      : hasActiveMagicItem('ring of swimming')
      ? 40
      : 0;
  bool get magicItemFreeAction => hasActiveMagicItem('ring of free action');
  bool get magicItemWinterStrider =>
      hasActiveMagicItem('boots of the winterlands');
  bool get batCloakFlightActive =>
      !characterState.antimagicFieldActive &&
      characterState.activeConditions.contains(batCloakFlightCondition);
  bool get magicItemStridingBoots =>
      hasActiveMagicItem('boots of striding and springing');

  bool get magicItemInitiativeAdvantage =>
      activeMagicItems.any((item) => item.hasReadinessEffect);

  bool get magicItemPerceptionAdvantage => activeMagicItems.any(
    (item) => item.normalizedEquipmentName == 'sentinel shield',
  );
  bool get magicItemClimbMatchesWalking =>
      hasActiveMagicItem('slippers of spider climbing') ||
      hasActiveMagicItem('cloak of arachnida');
  bool get magicItemStealthAdvantage => activeMagicItems.any(
    (item) => const {
      'boots of elvenkind',
      'cloak of elvenkind',
      'cloak of the bat',
    }.contains(item.normalizedEquipmentName),
  );
  int get magicItemSleightOfHandBonus =>
      hasActiveMagicItem('gloves of thievery') ? 5 : 0;

  int get magicItemAbilityCheckBonus =>
      activeMagicItems.any(
        (item) =>
            item.normalizedEquipmentName == 'stone of good luck (luckstone)',
      )
      ? 1
      : 0;

  Set<String> get magicItemResistanceNames => {
    for (final item in activeMagicItems) ...{
      if (item.choosesMagicResistance &&
          _magicResistanceTypes.any(
            (type) => type.name == item.magicItemDetails!.resistanceType,
          ))
        item.magicItemDetails!.resistanceType!,
      if (item.normalizedEquipmentName != 'belt of dwarvenkind' ||
          !const {'dwarf', 'duergar'}.contains(character.origin?.speciesId))
        ...item.fixedMagicResistanceNames,
    },
  };

  Map<Ability, int> get effectiveItemAbilityScores {
    final scores = {...character.abilityScores};
    void minimum(Ability ability, int value) {
      scores[ability] = math.max(scores[ability] ?? 10, value);
    }

    for (final item in activeMagicItems) {
      switch (item.normalizedEquipmentName) {
        case 'gauntlets of ogre power':
          minimum(Ability.strength, 19);
        case 'belt of giant strength':
          final value = item.magicItemDetails!.giantStrengthScore;
          if (value != null) minimum(Ability.strength, value);
        case 'headband of intellect':
          minimum(Ability.intelligence, 19);
      }
    }
    final potionScore = characterState.giantStrengthPotionScore;
    if (characterState.hasEffectiveTimedSpellCondition(
          potionGiantStrengthCondition,
        ) &&
        potionScore != null) {
      minimum(Ability.strength, potionScore);
    }
    return scores;
  }

  Future<int?> chooseGiantStrengthScore() => showDialog<int>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Giant Strength · Type'),
      children: [
        for (final (name, score) in [
          ('Hill', 21),
          ('Frost or stone', 23),
          ('Fire', 25),
          ('Cloud', 27),
          ('Storm', 29),
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, score),
            child: Text('$name · Strength $score'),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  Weapon applyItemAbilityModifier(Weapon weapon, Character effective) {
    final ability = weapon.attackAbility;
    final delta =
        effective.abilityModifierFor(ability) -
        character.abilityModifierFor(ability);
    if (delta == 0) return weapon;
    String? adjusted(String? formula) {
      if (formula == null) return null;
      final expression = DiceExpression.tryParse(formula);
      if (expression != null) {
        return expression.withModifierBonus(delta).notation;
      }
      final fixed = int.tryParse(formula);
      return fixed == null ? formula : '${fixed + delta}';
    }

    return weapon.withAttackProfile(
      ability: ability,
      attackModifier: weapon.attackModifier + delta,
      damageFormula: adjusted(weapon.damageFormula),
      versatileDamageFormula: adjusted(weapon.versatileDamageFormula),
      damageType: weapon.damageType,
    );
  }

  Future<String?> chooseMagicResistanceType() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Damage resistance'),
        children: [
          for (final type in _magicResistanceTypes)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, type.name),
              child: Text(type.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'random'),
            child: const Text('Roll d10'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return null;
    return choice == 'random'
        ? _magicResistanceTypes[diceRoller.rollDie(10) - 1].name
        : choice;
  }

  Future<void> chooseMagicArmourType(InventoryItem item) async {
    final catalog = await loadBeta5EquipmentReference();
    if (!mounted || !inventory.contains(item)) return;
    final description = (item.description ?? '')
        .split('\n')
        .first
        .toLowerCase();
    final categories = ArmourCategory.values
        .where(
          (category) =>
              category != ArmourCategory.shield &&
              description.contains(category.name),
        )
        .toSet();
    final options = catalog.where(
      (entry) =>
          entry.armourDetails != null &&
          !entry.armourDetails!.isShield &&
          (categories.isEmpty ||
              categories.contains(entry.armourDetails!.category)),
    );
    final selected = await showDialog<InventoryItem>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Base armor · ${item.name}'),
        children: [
          for (final entry in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, entry),
              child: Text(entry.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || selected == null || !inventory.contains(item)) return;
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        armourDetails: selected.armourDetails,
      ),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · Base armor',
      detail: selected.name,
    );
  }

  int get magicItemArmourClassBonus => activeMagicItemPassives.fold(
    0,
    (sum, details) => sum + details.armourClassBonus,
  );

  bool isAnotherAttunedCopy(InventoryItem item) => inventory.any(
    (other) =>
        !identical(item, other) &&
        !other.isDepleted &&
        other.normalizedEquipmentName == item.normalizedEquipmentName &&
        other.magicItemDetails?.attuned == true,
  );

  bool hasLinkedMagicWeapon(String weaponId, {InventoryItem? except}) =>
      inventory.any(
        (item) =>
            !identical(item, except) &&
            !item.isDepleted &&
            item.canLinkMagicWeapon &&
            item.linkedWeaponId == weaponId,
      );

  Weapon applyMagicItemWeapon(Weapon weapon) {
    if (characterState.antimagicFieldActive ||
        activeWildShape != null ||
        cloudMovementOnly) {
      return weapon;
    }
    final item = inventory
        .where(
          (item) =>
              item.canLinkMagicWeapon &&
              item.equipped &&
              item.linkedWeaponId == weapon.id &&
              item.magicItemDetails!.applyPassiveBonuses &&
              (!item.magicItemDetails!.requiresAttunement ||
                  item.magicItemDetails!.attuned),
        )
        .firstOrNull;
    if (item == null) return weapon;
    final details = item.magicItemDetails!;
    String? increased(String? formula) {
      if (formula == null) return null;
      final dice = DiceExpression.tryParse(formula);
      if (dice != null) {
        return dice.withModifierBonus(details.damageBonus).notation;
      }
      final fixed = int.tryParse(formula);
      return fixed == null ? formula : '${fixed + details.damageBonus}';
    }

    return weapon.withAttackProfile(
      ability: weapon.attackAbility,
      attackModifier: weapon.attackModifier + details.attackBonus,
      damageFormula: increased(weapon.damageFormula),
      versatileDamageFormula: increased(weapon.versatileDamageFormula),
      damageType: weapon.damageType,
    );
  }

  Future<void> linkMagicWeapon(InventoryItem item) async {
    final options = character.weapons
        .where((weapon) => !hasLinkedMagicWeapon(weapon.id, except: item))
        .toList();
    if (options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a compatible weapon to the character first.'),
        ),
      );
      return;
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Link ${item.name}'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm this weapon is the compatible magic item and its listed bonuses apply now. The weapon profile and other manually entered statistics must exclude these bonuses.',
            ),
          ),
          for (final weapon in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon.id),
              child: Text(weapon.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted ||
        selected == null ||
        !inventory.contains(item) ||
        !character.weapons.any((weapon) => weapon.id == selected) ||
        hasLinkedMagicWeapon(selected, except: item)) {
      return;
    }
    final details = item.magicItemDetails!;
    final enabled = !details.requiresAttunement || details.attuned;
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        linkedWeaponId: selected,
        equipped: enabled,
        magicItemDetails: details.copyWith(applyPassiveBonuses: enabled),
      ),
    );
    if (characterState.magicWeapon?.weaponId == selected) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..remove(magicWeaponCondition),
          conditionTurns: {...characterState.conditionTurns}
            ..remove(magicWeaponCondition),
        ),
      );
    }
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · Weapon linked',
      detail: character.weapons
          .singleWhere((weapon) => weapon.id == selected)
          .name,
    );
  }

  bool get hasUseMagicDevice => hasThiefUseMagicDevice(character);

  int get attunementLimit => hasUseMagicDevice ? 4 : 3;

  int get attunedItemCount => inventory
      .where(
        (item) => !item.isDepleted && item.magicItemDetails?.attuned == true,
      )
      .length;

  Future<void> addBeta5Equipment() async {
    final reference = await Navigator.push<InventoryItem>(
      context,
      MaterialPageRoute(builder: (_) => const Beta5EquipmentPicker()),
    );
    if (!mounted || reference == null) return;
    final item = LibraryContentCopy.item(reference);
    updateInventory(() => inventory.add(item));
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} added',
      detail: 'Recovered SRD equipment reference.',
    );
  }

  Future<void> manageMagicItems() async {
    final selected = await showDialog<InventoryItem>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Magic items · $attunedItemCount/$attunementLimit attuned'),
        children: [
          for (final item in inventory)
            if (!item.isDepleted && item.magicItemDetails != null)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name),
                    if (item.magicItemDetails case final details?
                        when item.quantity > 1 ||
                            details.maximumCharges > 0 ||
                            details.requiresAttunement)
                      Text(
                        [
                          if (item.quantity > 1) '${item.quantity} carried',
                          if (details.maximumCharges > 0)
                            '${details.currentCharges}/${details.maximumCharges} charges',
                          if (details.requiresAttunement)
                            details.attuned ? 'Attuned' : 'Requires attunement',
                        ].join(' · '),
                      ),
                  ],
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    final index = inventory.indexOf(selected);
    if (index >= 0) {
      if (selected.category == ItemCategory.consumable &&
          isInventoryScrollName(selected.name)) {
        await useInventoryConsumable(index);
      } else {
        await manageMagicItem(index);
      }
    }
  }

  Future<void> manageMagicItem(int index) async {
    if (index < 0 || index >= inventory.length) return;
    final item = inventory[index];
    final details = item.magicItemDetails;
    if (details == null || item.isDepleted) return;
    if (isInventoryScrollName(item.name)) {
      await useInventoryConsumable(index);
      return;
    }
    if (item.category == ItemCategory.consumable &&
        (details.healingFormula != null ||
            const {
              'potion of heroism',
              'potion of resistance',
              'potion of poison',
              'potion of animal friendship',
              'potion of longevity',
            }.contains(item.normalizedEquipmentName) ||
            utilityPotionConditions.any(
              (effect) => effect.toLowerCase() == item.normalizedEquipmentName,
            ))) {
      await usePotion(item);
      return;
    }
    final singleItem = item.quantity == 1 || !item.requiresSeparateMagicItem;
    final bag = item.isTrickBag;
    final horn = item.isValhallaHorn;
    final metal = item.hornMetal;
    final draws = item.trickBagDraws;
    final charming = item.normalizedEquipmentName == 'staff of charming';
    final periaptHealth = item.normalizedEquipmentName == 'periapt of health';
    final dailySpell =
        dawnSpellProperties[item.normalizedEquipmentName]?.single;
    final hasDawnSpell = dailySpell != null;
    final batCloak = item.normalizedEquipmentName == 'cloak of the bat';
    final batFlying =
        batCloak &&
        item.equipped &&
        characterState.activeConditions.contains(batCloakFlightCondition);
    final evasionRing = item.normalizedEquipmentName == 'ring of evasion';
    final ramRing = item.normalizedEquipmentName == 'ring of the ram';
    final starRing = item.normalizedEquipmentName == 'ring of shooting stars';
    final spellTurningRing =
        item.normalizedEquipmentName == 'ring of spell turning';
    final broom = item.normalizedEquipmentName == 'broom of flying';
    final ridingBroom =
        broom &&
        item.equipped &&
        (characterState.activeConditions.contains(broomLightLoadCondition) ||
            characterState.activeConditions.contains(broomHeavyLoadCondition));
    final staffOfPower = item.normalizedEquipmentName == 'staff of power';
    final staffOfMagi = item.normalizedEquipmentName == 'staff of the magi';
    final insectStaff =
        item.normalizedEquipmentName == 'staff of swarming insects';
    final woodlandStaff =
        item.normalizedEquipmentName == 'staff of the woodlands';
    final thunderStaff =
        item.normalizedEquipmentName == 'staff of thunder and lightning';
    final ringOfInvisibility =
        item.normalizedEquipmentName == 'ring of invisibility';
    final bootsOfSpeed = item.normalizedEquipmentName == 'boots of speed';
    final toggledCondition = ringOfInvisibility
        ? ringInvisibilityCondition
        : bootsOfSpeed
        ? bootsSpeedCondition
        : null;
    final toggledActive =
        toggledCondition != null &&
        characterState.activeConditions.contains(toggledCondition);
    bool canUseCharmingProperty() =>
        charming &&
        singleItem &&
        details.attuned &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    final castsSpell =
        MagicItemDamageWand.forName(item.name) != null ||
        magicItemSpellOptions.containsKey(item.normalizedEquipmentName);
    bool canActivate() =>
        singleItem &&
        (!bag || draws.length < trickBagLimit) &&
        !details.staffTreeForm &&
        characterState.canConcentrate &&
        (!castsSpell || !characterState.isRaging) &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        (!details.requiresAttunement || details.attuned) &&
        (!(periaptHealth || hasDawnSpell) || !details.dailyPropertyUsed) &&
        (!item.hasMetalShell ||
            (item.equipped &&
                !details.dailyPropertyUsed &&
                activeWildShape == null)) &&
        (magicItemSpellOptions[item.normalizedEquipmentName]?.any(
                  (option) => option.charges == 0,
                ) ==
                true ||
            (details.maximumCharges == 0
                ? horn ||
                      bag ||
                      details.useReminder != null ||
                      details.useActionCost != null
                : details.currentCharges > 0));
    bool stillCarried() => mounted && inventory.contains(item);
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.name),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attunement $attunedItemCount/$attunementLimit'),
            if (details.requiresAttunement)
              Text(details.attuned ? 'Attuned' : 'Requires attunement'),
            if (details.hasPassiveBonuses) ...[
              Text(
                [
                  if (details.armourClassBonus != 0)
                    'AC ${details.armourClassBonus}',
                  if (details.savingThrowBonus != 0)
                    'Saves ${details.savingThrowBonus}',
                  if (details.spellAttackBonus != 0)
                    'Spell attacks ${details.spellAttackBonus}',
                  if (details.spellSaveDcBonus != 0)
                    'Spell save DC ${details.spellSaveDcBonus}',
                ].join(' · '),
              ),
              Text(
                details.applyPassiveBonuses &&
                        item.equipped &&
                        (!details.requiresAttunement || details.attuned)
                    ? 'Bonuses enabled'
                    : 'Bonuses disabled',
              ),
            ],
            if (item.hasReadinessEffect)
              Text(
                item.normalizedEquipmentName == 'sentinel shield'
                    ? 'Advantage on Initiative and Wisdom (Perception) when held.'
                    : 'Advantage on Initiative for you and eligible nearby allies.',
              ),
            if (item.hasMagicResistance)
              Text(
                'Resistance · ${item.choosesMagicResistance ? details.resistanceType ?? 'Choose type' : item.fixedMagicResistanceNames.join(', ')}',
              ),
            if (item.hasMagicMovementEffect)
              Text(switch (item.normalizedEquipmentName) {
                'ring of swimming' => 'Swim Speed 40 ft.',
                'cloak of the manta ray' =>
                  'Swim Speed 60 ft. and underwater breathing.',
                'ring of feather falling' =>
                  'Safe descent 60 ft. per round without falling damage.',
                'ring of free action' =>
                  'Ignore extra Difficult Terrain movement costs. Confirm whether magical speed restrictions and conditions apply at the table.',
                'slippers of spider climbing' =>
                  'Climb Speed equal to your Speed, including ceilings. Confirm slippery surfaces at the table.',
                'cloak of arachnida' =>
                  'Climb Speed equal to your Speed, including ceilings. Confirm web immunity and Difficult Terrain from webs at the table.',
                _ =>
                  'Walking Speed at least 30 ft.; ignore Heavy Armor Speed penalty; jump up to 30 ft. for 10 ft. of movement once per turn.',
              }),
            if (item.hasMagicSkillEffect)
              Text(switch (item.normalizedEquipmentName) {
                'gloves of thievery' => 'Dexterity (Sleight of Hand) +5.',
                'eyes of the eagle' =>
                  'Advantage on confirmed sight-based Perception checks.',
                'eyes of minute seeing' =>
                  'Advantage on Investigation checks within 1 ft.; Darkvision within 1 ft.',
                'cloak of elvenkind' =>
                  'Advantage on Dexterity (Stealth); creatures have Disadvantage on Perception checks to perceive you.',
                _ => 'Advantage on Dexterity (Stealth).',
              }),
            if (batCloak)
              Text(
                batFlying
                    ? 'Cloak flight active · Confirm dim light or darkness and grip.'
                    : 'Fly 40 ft. while holding cloak edges in dim light or darkness.',
              ),
            if (item.hasMagicDefenseEffect)
              Text(switch (item.normalizedEquipmentName) {
                'ring of warmth' => 'Reduces incoming Cold damage by 2d8.',
                'ring of evasion' =>
                  'On a confirmed failed Dexterity save, spend a Reaction and 1 charge to succeed instead.',
                'periapt of proof against poison' =>
                  'Immunity to Poison damage and Poisoned.',
                'periapt of health' =>
                  'Advantage on saves to avoid or end Poisoned. Healing property once per dawn.',
                'periapt of wound closure' =>
                  'Failed Death Saving Throws can become successes; double healing from spent Hit Dice.',
                _ => 'Advantage on saves against eligible magical effects.',
              }),
            if (item.hasAbilityScoreEffect)
              Text(switch (item.normalizedEquipmentName) {
                'belt of giant strength' =>
                  'Strength · ${details.giantStrengthScore ?? 'Choose giant type'}',
                'gauntlets of ogre power' => 'Strength at least 19',
                _ => 'Intelligence at least 19',
              }),
            if ((item.isKnownArmour && !item.equipped) ||
                item.needsMagicArmourType)
              const Text(
                'Confirm this item in Armor and shield before enabling its worn bonuses.',
              ),
            if (item.hasMetalShell)
              Text(
                details.dailyPropertyUsed
                    ? 'Metal Shell · Used until dawn'
                    : 'Metal Shell · Ready once per dawn',
              ),
            if (periaptHealth)
              Text(
                details.dailyPropertyUsed
                    ? 'Healing · Used until dawn'
                    : 'Healing · Ready once per dawn',
              ),
            if (hasDawnSpell)
              Text(
                details.dailyPropertyUsed
                    ? '${dailySpell.name} · Used until dawn'
                    : '${dailySpell.name} · Ready once per dawn',
              ),
            if (broom)
              Text(
                details.broomDestination != null
                    ? 'Away · ${details.broomDestination}'
                    : ridingBroom
                    ? 'Riding · $broomFlightSpeed-ft. flight'
                    : 'Ready to ride',
              ),
            if (charming)
              Text(
                details.dailyPropertyUsed
                    ? 'Resist Enchantment · Used until dawn'
                    : 'Resist Enchantment · Ready once per dawn',
              ),
            if (item.normalizedEquipmentName ==
                'stone of good luck (luckstone)')
              const Text('Ability checks +1, including Initiative.'),
            if (item.canLinkMagicWeapon)
              Text(
                'Weapon bonuses · Attack ${details.attackBonus}, damage ${details.damageBonus} · ${character.weapons.where((weapon) => weapon.id == item.linkedWeaponId).firstOrNull?.name ?? 'No weapon linked'}',
              ),
            if (item.hasOnHitMagicStaff)
              Text(
                thunderStaff
                    ? 'Link the Quarterstaff to use its daily hit properties.'
                    : 'Link the staff to its Quarterstaff attack. The charge property is offered on a confirmed hit.',
              ),
            if (thunderStaff)
              for (final property in [
                ..._thunderStaffHitProperties,
                ..._thunderStaffAreaProperties,
              ])
                Text(
                  '$property · ${details.usedDailyProperties.contains(property) ? 'Used until dawn' : 'Ready'}',
                ),
            if (woodlandStaff)
              Text(
                details.staffTreeForm
                    ? 'Tree form · Return while touching the tree'
                    : 'Staff form',
              ),
            if (insectStaff &&
                characterState.hasTimedCondition(insectStaffCloudCondition))
              const Text('Insect Cloud active · Disperse with strong wind'),
            if (bootsOfSpeed)
              Text(
                'Speed duration available: ${characterState.bootsSpeedRemaining} turns · ${toggledActive ? 'Active' : 'Inactive'}',
              ),
            if (ringOfInvisibility)
              Text(
                toggledActive
                    ? 'Invisible while wearing the ring.'
                    : 'Visible.',
              ),
            if (details.maximumCharges > 0)
              Text(
                '${details.currentCharges}/${details.maximumCharges} charges',
              ),
            if (!singleItem)
              const Text(
                'Track charge and attunement state on individual items.',
              ),
            if (horn) ...[
              Text('Horn type: ${metal?.label ?? "Unidentified"}'),
              Text(
                details.hornSpent
                    ? 'Spent · Confirm seven days have passed to recharge'
                    : 'Ready · Once per seven days',
              ),
              if (metal != null)
                Text('${metal.spirits} Berserkers · ${metal.requirement}'),
            ],
            if (bag) ...[
              Text(
                '${item.trickBagColour ?? 'Bag of Tricks'} · ${trickBagLimit - draws.length} of $trickBagLimit draws left',
              ),
              for (final draw in draws)
                if (item.activeTricks.contains(draw))
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, 'creature:$draw'),
                    child: Text('Manage $draw'),
                  )
                else
                  Text('$draw · Vanished'),
              const Text('Each creature vanishes at 0 HP or at the next dawn.'),
            ],
            if (details.useReminder != null) Text(details.useReminder!),
            if (item.description != null) ...[
              const SizedBox(height: 12),
              Text(item.description!),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (details.requiresAttunement)
            TextButton(
              onPressed:
                  details.attuned ||
                      (singleItem &&
                          currentMode != CharacterMode.combat &&
                          !isAnotherAttunedCopy(item) &&
                          attunedItemCount < attunementLimit)
                  ? () => Navigator.pop(context, 'attune')
                  : null,
              child: Text(details.attuned ? 'End attunement' : 'Attune'),
            ),
          if (item.canLinkMagicWeapon)
            TextButton(
              onPressed: () => Navigator.pop(context, 'link'),
              child: const Text('Link weapon'),
            ),
          if (item.needsMagicArmourType)
            TextButton(
              onPressed: () => Navigator.pop(context, 'armor-type'),
              child: const Text('Choose armor type'),
            ),
          if (item.choosesMagicResistance &&
              currentMode != CharacterMode.combat)
            TextButton(
              onPressed: () => Navigator.pop(context, 'resistance-type'),
              child: Text(
                details.resistanceType == null
                    ? 'Choose resistance type'
                    : 'Correct resistance type',
              ),
            ),
          if (item.choosesGiantStrength && currentMode != CharacterMode.combat)
            TextButton(
              onPressed: () => Navigator.pop(context, 'giant-type'),
              child: Text(
                details.giantStrengthScore == null
                    ? 'Choose giant type'
                    : 'Correct giant type',
              ),
            ),
          if (item.canLinkMagicWeapon && item.linkedWeaponId != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'unlink'),
              child: const Text('Unlink weapon'),
            ),
          if (!details.staffTreeForm &&
              (details.hasPassiveBonuses ||
                  item.hasMagicResistance ||
                  item.hasAbilityScoreEffect ||
                  item.hasMagicMovementEffect ||
                  item.hasMagicSkillEffect ||
                  item.hasMagicDefenseEffect ||
                  item.hasReadinessEffect ||
                  (item.canLinkMagicWeapon && item.linkedWeaponId != null)))
            TextButton(
              onPressed:
                  details.applyPassiveBonuses ||
                      (singleItem &&
                          !item.needsMagicArmourType &&
                          (!item.isKnownArmour || item.equipped) &&
                          (!details.requiresAttunement || details.attuned))
                  ? () => Navigator.pop(context, 'passives')
                  : null,
              child: Text(
                details.applyPassiveBonuses
                    ? 'Disable passive bonuses'
                    : 'Enable passive bonuses',
              ),
            ),
          if (singleItem && horn)
            FilledButton(
              onPressed: details.hornSpent || canActivate()
                  ? () => Navigator.pop(context, 'horn')
                  : null,
              child: Text(
                details.hornSpent ? 'Record seven days' : 'Blow horn',
              ),
            ),
          if (singleItem && draws.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, 'bag-dawn'),
              child: const Text('Record dawn recharge'),
            ),
          if (singleItem && details.maximumCharges > 0) ...[
            if (details.rechargeTrigger == 'dawn' &&
                (details.currentCharges < details.maximumCharges ||
                    (charming && details.dailyPropertyUsed)))
              TextButton(
                onPressed: () => Navigator.pop(context, 'dawn'),
                child: const Text('Record dawn recharge'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'edit'),
              child: const Text('Adjust charges'),
            ),
          ],
          if (singleItem &&
              (item.hasMetalShell || periaptHealth || hasDawnSpell) &&
              details.dailyPropertyUsed)
            TextButton(
              onPressed: () => Navigator.pop(context, 'metal-dawn'),
              child: const Text('Record dawn recharge'),
            ),
          if (charming) ...[
            TextButton(
              onPressed: canUseCharmingProperty() && !details.dailyPropertyUsed
                  ? () => Navigator.pop(context, 'resist-enchantment')
                  : null,
              child: const Text('Resist Enchantment'),
            ),
            TextButton(
              onPressed:
                  canUseCharmingProperty() &&
                      details.currentCharges > 0 &&
                      (currentMode != CharacterMode.combat ||
                          !usedCombatActions.contains(
                            CombatActionCost.reaction,
                          ))
                  ? () => Navigator.pop(context, 'reflect-enchantment')
                  : null,
              child: const Text('Reflect Enchantment'),
            ),
          ],
          if (staffOfMagi)
            TextButton(
              onPressed:
                  singleItem &&
                      details.attuned &&
                      characterState.canConcentrate &&
                      !cloudMovementOnly &&
                      !characterState.antimagicFieldActive &&
                      activeWildShape == null &&
                      (currentMode != CharacterMode.combat ||
                          !usedCombatActions.contains(
                            CombatActionCost.reaction,
                          ))
                  ? () => Navigator.pop(context, 'spell-absorption')
                  : null,
              child: const Text('Spell Absorption'),
            ),
          if (staffOfPower || staffOfMagi)
            TextButton(
              onPressed:
                  singleItem &&
                      details.attuned &&
                      characterState.canConcentrate &&
                      !cloudMovementOnly &&
                      !characterState.antimagicFieldActive &&
                      activeWildShape == null
                  ? () => Navigator.pop(context, 'retributive-strike')
                  : null,
              child: const Text('Retributive Strike'),
            ),
          if (thunderStaff && singleItem) ...[
            for (final property in _thunderStaffAreaProperties)
              FilledButton(
                onPressed:
                    details.attuned &&
                        characterState.canConcentrate &&
                        !cloudMovementOnly &&
                        !characterState.antimagicFieldActive &&
                        activeWildShape == null &&
                        !details.usedDailyProperties.contains(property)
                    ? () => Navigator.pop(context, property)
                    : null,
                child: Text(property),
              ),
            if (details.usedDailyProperties.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.pop(context, 'thunder-staff-dawn'),
                child: const Text('Record dawn recharge'),
              ),
          ],
          if (woodlandStaff && singleItem)
            FilledButton(
              onPressed:
                  details.attuned &&
                      characterState.canConcentrate &&
                      !cloudMovementOnly &&
                      !characterState.antimagicFieldActive &&
                      activeWildShape == null &&
                      (details.staffTreeForm || details.currentCharges > 0)
                  ? () => Navigator.pop(context, 'woodland-tree')
                  : null,
              child: Text(
                details.staffTreeForm
                    ? 'Return staff to normal'
                    : 'Transform into tree',
              ),
            ),
          if (insectStaff && singleItem)
            FilledButton(
              onPressed:
                  details.attuned &&
                      details.currentCharges > 0 &&
                      characterState.canConcentrate &&
                      !cloudMovementOnly &&
                      !characterState.antimagicFieldActive &&
                      activeWildShape == null
                  ? () => Navigator.pop(context, 'insect-cloud')
                  : null,
              child: const Text('Insect Cloud'),
            ),
          if (toggledCondition != null)
            FilledButton(
              onPressed:
                  canActivate() &&
                      (!bootsOfSpeed ||
                          toggledActive ||
                          characterState.bootsSpeedRemaining > 0)
                  ? () => Navigator.pop(context, 'toggle-worn-effect')
                  : null,
              child: Text(
                ringOfInvisibility
                    ? toggledActive
                          ? 'Become visible'
                          : 'Become Invisible'
                    : toggledActive
                    ? 'End Boots of Speed'
                    : 'Activate Boots of Speed',
              ),
            ),
          if (toggledActive ||
              (item.normalizedEquipmentName == 'gem of seeing' &&
                  item.equipped &&
                  characterState.hasTimedCondition(gemSeeingCondition)) ||
              (item.normalizedEquipmentName == 'winged boots' &&
                  item.equipped &&
                  characterState.hasTimedCondition(wingedBootsCondition)))
            TextButton(
              onPressed: () => Navigator.pop(context, 'remove-worn-effect'),
              child: const Text('Remove item'),
            ),
          if (item.normalizedEquipmentName == 'wand of enemy detection' &&
              item.equipped &&
              characterState.hasTimedCondition(enemyDetectionWandCondition))
            TextButton(
              onPressed: () => Navigator.pop(context, 'stop-holding-wand'),
              child: const Text('Stop holding wand'),
            ),
          if (spellTurningRing)
            FilledButton(
              onPressed:
                  singleItem &&
                      details.attuned &&
                      !characterState.antimagicFieldActive &&
                      !cloudMovementOnly &&
                      activeWildShape == null
                  ? () => Navigator.pop(context, 'spell-turning')
                  : null,
              child: const Text('Spell Turning'),
            ),
          if (starRing && singleItem) ...[
            FilledButton(
              onPressed: canActivate() && details.currentCharges >= 2
                  ? () => Navigator.pop(context, 'lightning-spheres')
                  : null,
              child: const Text('Lightning Spheres'),
            ),
            FilledButton(
              onPressed:
                  details.attuned &&
                      characterState.canConcentrate &&
                      !cloudMovementOnly &&
                      !characterState.antimagicFieldActive &&
                      activeWildShape == null &&
                      details.currentCharges > 0
                  ? () => Navigator.pop(context, 'shooting-stars')
                  : null,
              child: const Text('Shooting Stars'),
            ),
          ],
          if (broom && singleItem) ...[
            if (ridingBroom)
              TextButton(
                onPressed: () => Navigator.pop(context, 'broom-land'),
                child: const Text('Land or dismount'),
              ),
            if (details.broomDestination == null) ...[
              FilledButton(
                onPressed: canActivate()
                    ? () => Navigator.pop(context, 'broom-ride')
                    : null,
                child: Text(
                  ridingBroom ? 'Adjust carried load' : 'Mount and hover',
                ),
              ),
              TextButton(
                onPressed: canActivate()
                    ? () => Navigator.pop(context, 'broom-send')
                    : null,
                child: const Text('Send broom'),
              ),
            ] else
              FilledButton(
                onPressed: canActivate()
                    ? () => Navigator.pop(context, 'broom-recall')
                    : null,
                child: const Text('Recall broom'),
              ),
          ],
          if (batCloak && singleItem)
            FilledButton(
              onPressed:
                  batFlying ||
                      (details.attuned &&
                          characterState.canConcentrate &&
                          !characterState.antimagicFieldActive &&
                          !cloudMovementOnly &&
                          activeWildShape == null)
                  ? () => Navigator.pop(context, 'bat-cloak-flight')
                  : null,
              child: Text(
                batFlying ? 'End cloak flight' : 'Start cloak flight',
              ),
            ),
          if (!horn &&
              !details.staffTreeForm &&
              !broom &&
              !spellTurningRing &&
              !item.hasOnHitMagicStaff &&
              toggledCondition == null &&
              (details.maximumCharges > 0 ||
                  castsSpell ||
                  bag ||
                  details.useReminder != null ||
                  details.useActionCost != null))
            FilledButton(
              onPressed: canActivate()
                  ? () => Navigator.pop(context, 'use')
                  : null,
              child: Text(
                bag
                    ? 'Draw from bag'
                    : item.hasMetalShell
                    ? 'Activate Metal Shell'
                    : starRing
                    ? 'Cast spell'
                    : details.maximumCharges > 0
                    ? 'Use charges'
                    : 'Use property',
              ),
            ),
        ],
      ),
    );
    if (!mounted || !stillCarried() || choice == null) return;
    if (choice == 'horn' && horn && singleItem) {
      await useValhallaHorn(item);
    } else if (choice == 'attune') {
      final ending = details.attuned;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(ending ? 'End attunement' : 'Attune to ${item.name}'),
          content: Text(
            ending
                ? 'Confirm the attunement has ended at the table.'
                : 'Confirm the required Short Rest, any prerequisites and that no other creature is attuned to this item.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (!stillCarried() ||
          confirmed != true ||
          (!ending &&
              (currentMode == CharacterMode.combat ||
                  isAnotherAttunedCopy(item) ||
                  attunedItemCount >= attunementLimit))) {
        return;
      }
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(
            attuned: !ending,
            applyPassiveBonuses: ending ? false : details.applyPassiveBonuses,
          ),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · ${ending ? 'Attunement ended' : 'Attuned'}',
      );
    } else if (choice == 'link') {
      await linkMagicWeapon(item);
    } else if (choice == 'armor-type') {
      await chooseMagicArmourType(item);
    } else if (choice == 'giant-type') {
      final score = await chooseGiantStrengthScore();
      if (!stillCarried() ||
          score == null ||
          currentMode == CharacterMode.combat) {
        return;
      }
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(giantStrengthScore: score),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Strength $score',
      );
    } else if (choice == 'resistance-type') {
      final type = await chooseMagicResistanceType();
      if (!stillCarried() ||
          type == null ||
          currentMode == CharacterMode.combat) {
        return;
      }
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(resistanceType: type),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Resistance',
        detail: type,
      );
    } else if (choice == 'unlink') {
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          clearLinkedWeaponId: true,
          magicItemDetails: details.copyWith(
            applyPassiveBonuses:
                details.hasPassiveBonuses && details.applyPassiveBonuses,
          ),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Weapon unlinked',
      );
    } else if (choice == 'passives') {
      final enable = !details.applyPassiveBonuses;
      var resistance = details.resistanceType;
      var giantScore = details.giantStrengthScore;
      if (enable && item.choosesGiantStrength && giantScore == null) {
        giantScore = await chooseGiantStrengthScore();
        if (!mounted || !stillCarried() || giantScore == null) return;
      }
      if (enable &&
          item.choosesMagicResistance &&
          !_magicResistanceTypes.any((type) => type.name == resistance)) {
        resistance = await chooseMagicResistanceType();
        if (!mounted || !stillCarried() || resistance == null) return;
      }
      final confirmed =
          !enable ||
          await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Enable passive bonuses'),
                  content: const Text(
                    'Confirm you are wearing or holding the item, meet its requirements and its listed bonuses apply now. Your manually entered base AC, saves and spell modifiers must exclude these bonuses. Resolve situational or weapon-specific bonuses at the table.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Confirm bonuses'),
                    ),
                  ],
                ),
              ) ==
              true;
      if (!stillCarried() || !confirmed) return;
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          equipped: enable ? true : item.equipped,
          magicItemDetails: details.copyWith(
            applyPassiveBonuses: enable,
            resistanceType: resistance,
            giantStrengthScore: giantScore,
          ),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Passive bonuses ${enable ? 'enabled' : 'disabled'}',
      );
    } else if (choice == 'edit') {
      final amount = await showDialog<int>(
        context: context,
        builder: (_) => StatEditDialog(
          title: 'Current charges',
          initialValue: details.currentCharges,
          allowZero: true,
        ),
      );
      if (!stillCarried() ||
          amount == null ||
          amount < 0 ||
          amount > details.maximumCharges) {
        return;
      }
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(currentCharges: amount),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Charges adjusted',
        detail: '${details.currentCharges} → $amount',
      );
    } else if (choice == 'metal-dawn') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Dawn recharge'),
          content: const Text(
            'Confirm that a new dawn has occurred and this daily property is ready again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record dawn'),
            ),
          ],
        ),
      );
      if (!stillCarried() || confirmed != true) return;
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(dailyPropertyUsed: false),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · ${periaptHealth
            ? 'Healing'
            : hasDawnSpell
            ? dailySpell.name
            : 'Metal Shell'} recharged',
      );
    } else if (choice == 'remove-worn-effect') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Remove ${item.name}'),
          content: const Text(
            'Confirm you removed the worn item. Its active magic ends.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove item'),
            ),
          ],
        ),
      );
      if (!stillCarried() || confirmed != true) return;
      updateInventory(
        () =>
            inventory[inventory.indexOf(item)] = item.copyWith(equipped: false),
      );
      recordSessionEvent(SessionEventType.inventory, '${item.name} removed');
    } else if (choice == 'toggle-worn-effect' && canActivate()) {
      await toggleWornMovementEffect(item, toggledCondition!);
    } else if (choice == 'stop-holding-wand') {
      updateInventory(
        () =>
            inventory[inventory.indexOf(item)] = item.copyWith(equipped: false),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        'Wand of Enemy Detection · Effect ended',
      );
    } else if (choice == 'retributive-strike') {
      await useStaffRetributiveStrike(item);
    } else if (choice == 'spell-absorption') {
      await absorbStaffSpell(item);
    } else if (choice == 'woodland-tree' || choice == 'insect-cloud') {
      await useStaffFormProperty(item, tree: choice == 'woodland-tree');
    } else if (choice == 'lightning-spheres' || choice == 'shooting-stars') {
      await useShootingStarsRing(item, spheres: choice == 'lightning-spheres');
    } else if (thunderStaff && _thunderStaffAreaProperties.contains(choice)) {
      await useThunderStaffProperty(item, choice);
    } else if (bag && choice.startsWith('creature:')) {
      await manageTrickCreature(item, choice.substring('creature:'.length));
    } else if (choice == 'bag-dawn' && bag && draws.isNotEmpty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Dawn recharge'),
          content: const Text(
            'Confirm a new dawn. Creatures from this bag vanish and all three draws return.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record dawn'),
            ),
          ],
        ),
      );
      if (confirm != true || !stillCarried()) return;
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.restoreTricksAtDawn(),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Three draws restored at dawn',
      );
    } else if (choice == 'thunder-staff-dawn') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Dawn recharge'),
          content: const Text(
            'Confirm a new dawn occurred. All five daily properties become ready.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record dawn'),
            ),
          ],
        ),
      );
      if (!stillCarried() || confirmed != true) return;
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(usedDailyProperties: {}),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Daily properties recharged',
      );
    } else if (choice == 'resist-enchantment' ||
        choice == 'reflect-enchantment') {
      if (canUseCharmingProperty()) {
        await useStaffEnchantmentDefense(
          item,
          reflect: choice == 'reflect-enchantment',
        );
      }
    } else if (choice == 'dawn') {
      final formula = DiceExpression.tryParse(details.rechargeFormula ?? '');
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Dawn recharge'),
          content: Text(
            'Confirm that a new dawn has occurred and this item has not already recharged.'
            '\n${details.rechargeFormula ?? details.rechargeAmount ?? 'Confirm recovery at the table.'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record dawn'),
            ),
          ],
        ),
      );
      if (!mounted || !stillCarried() || confirmed != true) return;
      final recovered = details.currentCharges == details.maximumCharges
          ? 0
          : formula?.roll(item.name, diceRoller).total ??
                details.rechargeAmount;
      if (recovered == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Resolve the item’s recharge at the table, then adjust charges.',
            ),
          ),
        );
        return;
      }
      final amount = (details.currentCharges + recovered).clamp(
        0,
        details.maximumCharges,
      );
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(
            currentCharges: amount,
            dailyPropertyUsed: charming ? false : null,
          ),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Dawn recharge',
        detail:
            '${details.currentCharges} → $amount ($recovered rolled or granted)',
      );
    } else if (choice == 'spell-turning') {
      await useRingSpellTurning(item);
    } else if (choice == 'bat-cloak-flight') {
      await toggleBatCloakFlight(item, ending: batFlying);
    } else if (broom && choice.startsWith('broom-')) {
      await manageFlyingBroom(item, choice, riding: ridingBroom);
    } else if (choice == 'use' && canActivate()) {
      if (evasionRing) {
        await useRingEvasion(item);
      } else if (ramRing) {
        await useRingOfTheRam(item);
      } else {
        await activateMagicItem(item);
      }
    }
  }

  Future<void> useValhallaHorn(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool carried() => mounted && inventory.contains(item) && item.quantity == 1;
    if (!carried()) return;
    if (details.hornSpent) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Seven days elapsed?'),
          content: const Text(
            'Confirm seven full days have passed since this horn was last blown. A rest or a single dawn does not restore it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore horn'),
            ),
          ],
        ),
      );
      if (confirmed != true || !carried()) return;
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(hornSpent: false),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Recharged after seven days',
      );
      return;
    }
    bool ready() =>
        carried() &&
        mode == currentMode &&
        (mode != CharacterMode.combat || combatRound == round) &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        (!details.requiresAttunement || details.attuned);
    if (!ready()) return;
    final known = item.hornMetal;
    var metal = known ?? HornMetal.silver;
    var trained = metal.trainedBy(character);
    int? typeRoll;
    final decision = await showDialog<(CombatActionCost, HornMetal, bool)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Blow the Horn of Valhalla'),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (known == null) ...[
                const Text(
                  'Choose the metal or roll once to identify it. The type stays with this horn after use.',
                ),
                TextButton(
                  onPressed: typeRoll != null
                      ? null
                      : () => refresh(() {
                          typeRoll = diceRoller.rollDie(100);
                          metal = HornMetal.forRoll(typeRoll!);
                          trained = metal.trainedBy(character);
                        }),
                  child: Text(
                    typeRoll == null
                        ? 'Identify type · d100'
                        : 'd100 · $typeRoll · ${HornMetal.forRoll(typeRoll!).label}',
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final type in HornMetal.values)
                      ChoiceChip(
                        label: Text(type.label),
                        selected: metal == type,
                        onSelected: (_) => refresh(() {
                          metal = type;
                          trained = metal.trainedBy(character);
                        }),
                      ),
                  ],
                ),
              ] else
                Text(known.label),
              Text(
                '${metal.spirits} Berserker spirits · 60 feet · 1 hour or 0 HP',
              ),
              if (metal != HornMetal.silver)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: trained,
                  onChanged: (value) => refresh(() => trained = value == true),
                  title: Text(metal.requirement),
                  subtitle: const Text(
                    'Check class training and any additional grants.',
                  ),
                ),
              Text(
                trained
                    ? 'Friendly · Follow your commands'
                    : 'Hostile · The spirits attack you',
              ),
              const Text(
                'Spend a Magic action. This horn then needs seven days to recover.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            for (final cost in [
              CombatActionCost.action,
              if (hasFastHands) CombatActionCost.bonusAction,
            ])
              FilledButton(
                onPressed:
                    mode == CharacterMode.combat &&
                        usedCombatActions.contains(cost)
                    ? null
                    : () => Navigator.pop(context, (cost, metal, trained)),
                child: Text(
                  cost == CombatActionCost.bonusAction
                      ? 'Fast Hands · Bonus Action'
                      : 'Blow horn · Action',
                ),
              ),
          ],
        ),
      ),
    );
    if (!ready() || decision == null) return;
    final (cost, kind, allied) = decision;
    if ((cost == CombatActionCost.bonusAction && !hasFastHands) ||
        (mode == CharacterMode.combat && usedCombatActions.contains(cost))) {
      return;
    }
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(cost, true);
      if (cost == CombatActionCost.action) armBoonBlinkSteps();
    } else {
      clearNightSpiritInvisibility();
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        magicItemDetails: details.copyWith(
          hornMetal: kind.name,
          hornSpent: true,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      '${kind.label} Horn of Valhalla · ${kind.spirits} Berserkers',
      detail:
          '${cost.label} · ${allied ? "Friendly · Follow commands" : "Hostile · Attack the wielder"}. Place within 60 feet. Immune to Charmed and Frightened. Resolve turns at the table. Return at 0 HP or after one hour. Horn spent for seven days.',
    );
  }

  Future<void> manageTrickCreature(InventoryItem item, String draw) async {
    final mode = currentMode;
    final round = combatRound;
    bool present() =>
        mounted && inventory.contains(item) && item.activeTricks.contains(draw);
    bool canCommand() =>
        present() &&
        mode == currentMode &&
        characterState.canConcentrate &&
        (mode != CharacterMode.combat ||
            (round == combatRound &&
                !usedCombatActions.contains(CombatActionCost.bonusAction)));
    if (!present()) return;
    var order = '';
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, rebuild) => AlertDialog(
          scrollable: true,
          title: Text(draw),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'This Friendly creature acts immediately after you. Give it movement and action instructions for its next turn.',
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Creature command',
                ),
                onChanged: (value) => rebuild(() => order = value.trim()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'defeated'),
              child: const Text('Confirm 0 HP'),
            ),
            FilledButton(
              onPressed: canCommand() && order.isNotEmpty
                  ? () => Navigator.pop(context, 'order')
                  : null,
              child: const Text('Command · Bonus Action'),
            ),
          ],
        ),
      ),
    );
    if (!present() || choice == null) return;
    if (choice == 'defeated') {
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.endTrick(draw),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · $draw vanished',
        detail: 'Confirmed 0 HP. The daily draw remains spent.',
      );
      return;
    }
    if (!canCommand() || order.isEmpty) return;
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    }
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · Command $draw',
      detail: 'Bonus Action · $order',
    );
  }

  Future<void> activateMagicItem(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final wand = MagicItemDamageWand.forName(item.name);
    final spellOptions = magicItemSpellOptions[item.normalizedEquipmentName];
    final paralysis = item.normalizedEquipmentName == 'wand of paralysis';
    final wonder = item.normalizedEquipmentName == 'wand of wonder';
    final metalShell = item.hasMetalShell;
    final periaptHealth = item.normalizedEquipmentName == 'periapt of health';
    final dailySpell =
        dawnSpellProperties[item.normalizedEquipmentName]?.single;
    final hasDawnSpell = dailySpell != null;
    final enemyDetection =
        item.normalizedEquipmentName == 'wand of enemy detection';
    final secrets = item.normalizedEquipmentName == 'wand of secrets';
    final tricks = item.isTrickBag;
    final seeingGem = item.normalizedEquipmentName == 'gem of seeing';
    final wingedBoots = item.normalizedEquipmentName == 'winged boots';
    final castsSpell = wand != null || spellOptions != null;
    final mode = currentMode;
    final round = combatRound;
    bool canUse() =>
        mounted &&
        inventory.contains(item) &&
        !details.staffTreeForm &&
        (!tricks ||
            (item.quantity == 1 &&
                item.trickBagDraws.length < trickBagLimit)) &&
        currentMode == mode &&
        (mode != CharacterMode.combat || combatRound == round) &&
        characterState.canConcentrate &&
        (!castsSpell || !characterState.isRaging) &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        (!(periaptHealth || hasDawnSpell) ||
            (!details.dailyPropertyUsed && activeWildShape == null)) &&
        (!metalShell ||
            (item.equipped &&
                details.attuned &&
                !details.dailyPropertyUsed &&
                activeWildShape == null));
    if (!canUse()) return;
    var colour = item.trickBagColour;
    if (tricks && colour == null) {
      colour = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Choose bag color'),
          children: [
            for (final option in trickBagTables.keys)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, option),
                child: Text(option),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || !canUse() || colour == null) return;
    }
    String? wonderPoint;
    if (wonder) {
      var point = '';
      wonderPoint = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
            title: const Text('Wand of Wonder · Point of origin'),
            content: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Confirmed point within 120 ft.',
              ),
              maxLength: 80,
              onChanged: (value) => refresh(() => point = value.trim()),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: point.isEmpty
                    ? null
                    : () => Navigator.pop(context, point),
                child: const Text('Confirm point'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || wonderPoint == null || !canUse()) return;
    }
    if (!mounted) return;
    MagicItemSpellOption? spellOption;
    if (spellOptions != null) {
      spellOption = await showDialog<MagicItemSpellOption>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('Cast from ${item.name}'),
          children: [
            for (final option in spellOptions)
              SimpleDialogOption(
                onPressed: option.charges <= details.currentCharges
                    ? () => Navigator.pop(context, option)
                    : null,
                child: Text(
                  '${option.name}${option.castLevel == null ? '' : ' · Level ${option.castLevel}'} · ${hasDawnSpell
                      ? 'Once per dawn'
                      : option.charges == 0
                      ? 'At will'
                      : '${option.charges} ${option.charges == 1 ? 'charge' : 'charges'}'}${option.usesOwnerSaveDc
                      ? ' · Your spell save DC'
                      : option.saveDc > 0
                      ? ' · DC ${option.saveDc}'
                      : ''}',
                ),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || spellOption == null || !canUse()) return;
      if (spellOption.usesOwnerSaveDc) {
        final dc = await chooseItemSpellSaveDc();
        if (!mounted || dc == null || !canUse()) return;
        spellOption = MagicItemSpellOption(
          spellOption.name,
          spellOption.charges,
          dc,
          guidance: spellOption.guidance,
          castLevel: spellOption.castLevel,
        );
      } else if (item.normalizedEquipmentName == 'ring of shooting stars' &&
          spellOption.name == 'Faerie Fire') {
        final dc = await showDialog<int>(
          context: context,
          builder: (_) => const StatEditDialog(
            title: 'Confirm Faerie Fire save DC',
            initialValue: 15,
          ),
        );
        if (!mounted || dc == null || dc < 1 || dc > 30 || !canUse()) return;
        spellOption = MagicItemSpellOption(
          spellOption.name,
          spellOption.charges,
          dc,
          guidance: spellOption.guidance,
        );
      }
    }
    var unanchoredWeb = false;
    String? spellTarget;
    if (item.normalizedEquipmentName == 'trident of fish command' &&
        spellOption?.name == 'Dominate Beast') {
      var beast = '';
      spellTarget = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
            title: const Text('Dominate Beast · Swim Speed'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Confirm the Beast has a Swim Speed and you can see it within 60 feet. Resolve its DC 15 Wisdom save at the table.',
                ),
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Eligible Beast',
                  ),
                  maxLength: 80,
                  onChanged: (value) => refresh(() => beast = value.trim()),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: beast.isEmpty
                    ? null
                    : () => Navigator.pop(context, 'Beast · $beast'),
                child: const Text('Confirm Swim Speed'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || spellTarget == null || !canUse()) return;
    }
    if (spellOption?.name == 'Dancing Lights') {
      spellTarget = await chooseDancingLights();
      if (!mounted || spellTarget == null || !canUse()) return;
    }
    if (spellOption?.name == 'Levitate') {
      spellTarget = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Levitate · Target within range'),
          children: [
            for (final target in [
              'Self',
              'Willing creature',
              'Unwilling creature',
              'Loose object up to 500 lb.',
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, target),
                child: Text(target),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || spellTarget == null || !canUse()) return;
    }
    if (spellOption?.name == 'Enlarge/Reduce') {
      spellTarget = await chooseSizeTarget(
        spellOption!.spell,
        fromScroll: false,
      );
      if (!mounted || spellTarget == null || !canUse()) return;
    } else if (spellOption?.name == 'Invisibility' ||
        spellOption?.name == 'Protection from Evil and Good' ||
        spellOption?.name == 'Barkskin') {
      final self = await chooseSpellSelfTarget(
        '${spellOption!.name} · Target',
        'Confirm a willing creature you touch.',
      );
      if (!mounted || self == null || !canUse()) return;
      spellTarget = self ? 'Self' : 'Other creature';
    }
    IncomingDamageType? itemDamageType;
    if (spellOption?.name == 'Conjure Elemental') {
      itemDamageType = await chooseConjuredElement();
      if (!mounted || itemDamageType == null || !canUse()) return;
    }
    SpellLight? itemLight;
    if (spellOption?.name == 'Light') {
      itemLight = await chooseSpellLight(spellOption!.spell);
      if (!mounted || itemLight == null || !canUse()) return;
    }
    List<int>? itemDispelLevels;
    if (spellOption?.name == 'Dispel Magic') {
      itemDispelLevels = await chooseDispelLevels();
      if (!mounted || itemDispelLevels == null || !canUse()) return;
    }
    final lengthyCast = spellOption?.name == 'Awaken';
    if (lengthyCast) {
      if (mode == CharacterMode.combat) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Awaken · 8-hour casting'),
          content: const Text(
            'Confirm the full casting time has elapsed, the staff was held, and the touched Beast or plant meets the spell requirements. Resolve its transformation and relationship at the table.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm casting'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || !canUse()) return;
    }
    (bool, int)? healingTargets;
    (bool, String)? restorationTarget;
    Ability? healingAbility;
    if (spellOption?.name == 'Cure Wounds' ||
        spellOption?.name == 'Mass Cure Wounds') {
      healingTargets = await chooseHealingTargets(spellOption!.spell);
      if (!mounted || healingTargets == null || !canUse()) return;
      final abilities = itemSpellcastingAbilities;
      healingAbility = abilities.length <= 1
          ? abilities.firstOrNull
          : await chooseItemCastingAbility(abilities);
      if (!mounted ||
          !canUse() ||
          (abilities.length > 1 && healingAbility == null)) {
        return;
      }
    } else if (spellOption?.name == 'Lesser Restoration') {
      restorationTarget = await chooseRestorationTarget(
        spellOption!.spell,
        greater: false,
        fromScroll: false,
      );
      if (!mounted || restorationTarget == null || !canUse()) return;
    }
    if (spellOption?.name == 'Web') {
      final supported = await chooseWebSupport();
      if (!mounted || supported == null || !canUse()) return;
      unanchoredWeb = !supported;
    }
    String? command;
    if (spellOption?.name == 'Command') {
      final fear = item.normalizedEquipmentName == 'wand of fear';
      command = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('${item.name} · Command'),
          children: [
            for (final word in [
              if (!fear) ...['Approach', 'Drop'],
              'Flee',
              'Grovel',
              if (!fear) 'Halt',
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, word),
                child: Text(word),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || command == null || !canUse()) return;
    }
    if (!mounted || !canUse()) return;
    final activation = switch (item.normalizedEquipmentName) {
      'pipes of haunting' => (
        'Play pipes',
        'Choose creatures within 30 feet. Each makes a DC 15 Wisdom save. On failure, the creature is Frightened for up to 1 minute and repeats the save at the end of each turn. A success ends the effect and grants immunity to these pipes for 24 hours.',
      ),
      'mace of terror' => (
        'Release terror',
        'Hold the mace and choose creatures within 30 feet. Each makes a DC 15 Wisdom save. On failure, the creature is Frightened for up to 1 minute. It must flee if possible, cannot make Opportunity Attacks and can only Dash or try to end an effect preventing movement. It can Dodge if there is nowhere to move. Repeat the save at the end of each turn until successful.',
      ),
      'robe of scintillating colors' => (
        'Display colors',
        'Wear the robe. Until the end of your next turn, shed Bright Light for 30 feet and Dim Light for another 30 feet. Creatures that see you have Disadvantage on attacks against you. Those in the Bright Light who see you on activation make a DC 15 Wisdom save or become Stunned until the effect ends.',
      ),
      _ => null,
    };
    if (activation != null) {
      if (details.currentCharges < 1) return;
      final play = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${item.name} · 1 charge'),
          scrollable: true,
          content: Text('${activation.$2} Track each save at the table.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(activation.$1),
            ),
          ],
        ),
      );
      if (!mounted || play != true || !canUse()) return;
    }
    int? cost;
    if (spellOption != null) {
      cost = spellOption.charges;
    } else if (activation != null ||
        paralysis ||
        wonder ||
        enemyDetection ||
        secrets ||
        seeingGem ||
        wingedBoots) {
      cost = 1;
    } else if (wand != null) {
      if (!mounted) return;
      cost = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('Cast ${wand.spellName}'),
          children: [
            for (
              var charges = 1;
              charges <= 3 && charges <= details.currentCharges;
              charges++
            )
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, charges),
                child: Text(
                  'Level ${wand.levelForCharges(charges)} · $charges ${charges == 1 ? 'charge' : 'charges'}',
                ),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    } else if (details.maximumCharges > 0) {
      if (!mounted) return;
      cost = await showDialog<int>(
        context: context,
        builder: (_) => const StatEditDialog(
          initialValue: 1,
          title: 'Charges for this property',
        ),
      );
    } else {
      cost = 0;
    }
    if (!mounted ||
        !canUse() ||
        cost == null ||
        cost < 0 ||
        cost > details.currentCharges) {
      return;
    }
    final printedAction = lengthyCast
        ? null
        : spellOption?.spell.castingTime?.toLowerCase().contains(
                'bonus action',
              ) ==
              true
        ? CombatActionCost.bonusAction
        : castsSpell ||
              paralysis ||
              wonder ||
              metalShell ||
              enemyDetection ||
              tricks ||
              seeingGem ||
              activation != null ||
              secrets
        ? CombatActionCost.action
        : CombatActionCost.values
              .where((action) => action.name == details.useActionCost)
              .firstOrNull;
    final availableActions = lengthyCast
        ? const <CombatActionCost>[]
        : printedAction == null
        ? CombatActionCost.values
        : [
            printedAction,
            if (hasFastHands && printedAction == CombatActionCost.action)
              CombatActionCost.bonusAction,
          ];
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Activate ${item.name}'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              metalShell
                  ? 'Gain immunity to Bludgeoning, Piercing and Slashing damage for 10 minutes while wearing the armor. Use once per dawn.'
                  : periaptHealth
                  ? 'Confirm you are wearing the periapt. Restore 2d4 + 2 Hit Points once per dawn.'
                  : item.normalizedEquipmentName == 'ring of animal influence'
                  ? 'Confirm you are wearing the ring. ${spellOption?.guidance ?? 'Cast the selected spell.'}'
                  : tricks
                  ? 'Throw the object up to 20 feet. Roll 1d8 on the $colour table. The Friendly creature acts after you.'
                  : spellOption?.guidance ??
                        'Confirm the property, charge cost and target or reaction trigger at the table.',
            ),
          ),
          for (final option in availableActions)
            SimpleDialogOption(
              onPressed:
                  mode == CharacterMode.combat &&
                      usedCombatActions.contains(option)
                  ? null
                  : () => Navigator.pop(context, option.name),
              child: Text(
                option == CombatActionCost.bonusAction &&
                        printedAction == CombatActionCost.action
                    ? 'Fast Hands · Bonus Action'
                    : option.label,
              ),
            ),
          if (printedAction == null)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'none'),
              child: const Text('No action required'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!canUse() || action == null) return;
    final trackedCost = CombatActionCost.values
        .where((value) => value.name == action)
        .firstOrNull;
    if (mode == CharacterMode.combat &&
        usedCombatActions.contains(trackedCost)) {
      return;
    }
    if (tricks) {
      if (!mounted || trackedCost == null || colour == null) return;
      final roll = diceRoller.rollDie(8);
      final drawn = item.drawTrick(colour, roll);
      final creature = trickBagTables[colour]![roll - 1];
      if (mode == CharacterMode.combat) {
        setCombatActionUsed(trackedCost, true);
        if (trackedCost == CombatActionCost.action) armBoonBlinkSteps();
      } else {
        clearNightSpiritInvisibility();
      }
      updateInventory(() => inventory[inventory.indexOf(item)] = drawn);
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · $creature',
        detail:
            '$colour · d8: $roll · ${trackedCost.label} · ${trickBagLimit - drawn.trickBagDraws.length} draws remaining. Throw up to 20 feet. The Friendly creature acts immediately after you. Command it with a Bonus Action. It vanishes at 0 HP or dawn.',
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$colour · d8 $roll · $creature')));
      return;
    }
    final thiefRoll = hasUseMagicDevice && cost > 0
        ? diceRoller.rollDie(6)
        : null;
    final spent = thiefRoll == 6 ? 0 : cost;
    if (mode == CharacterMode.combat && trackedCost != null) {
      setCombatActionUsed(trackedCost, true);
      if (trackedCost == CombatActionCost.action) armBoonBlinkSteps();
    } else if (trackedCost != null) {
      clearNightSpiritInvisibility();
    }
    final index = inventory.indexOf(item);
    updateInventory(
      () => inventory[index] = item.copyWith(
        quantity:
            item.category == ItemCategory.consumable &&
                details.maximumCharges == 0
            ? item.quantity - 1
            : item.quantity,
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
          dailyPropertyUsed: (metalShell || periaptHealth || hasDawnSpell)
              ? true
              : null,
        ),
        equipped:
            enemyDetection ||
                periaptHealth ||
                hasDawnSpell ||
                seeingGem ||
                wingedBoots ||
                (spellOption != null &&
                    item.normalizedEquipmentName.startsWith('ring of '))
            ? true
            : item.equipped,
      ),
    );
    if (metalShell) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {
            ...characterState.activeConditions,
            metalShellCondition,
          },
          conditionTurns: {
            ...characterState.conditionTurns,
            metalShellCondition: 100,
          },
        ),
      );
    }
    if (periaptHealth) {
      final amount = selfBeaconOfHope
          ? 10
          : const DiceExpression(
              diceCount: 2,
              dieSides: 4,
              modifier: 2,
            ).roll('Periapt of Health', diceRoller).total;
      final before = characterState.currentHp;
      updateCharacterState(
        characterState.copyWith(
          currentHp: math.min(characterState.maxHp, before + amount),
        ),
      );
      recordSessionEvent(
        SessionEventType.health,
        'Periapt of Health · Healing',
        detail:
            '2d4 + 2 · $amount HP rolled · ${characterState.currentHp - before} HP restored.',
      );
    }
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} activated',
      detail:
          '${trackedCost?.label ?? 'No action'} · $spent charges spent'
          '${item.category == ItemCategory.consumable && details.maximumCharges == 0 ? ' · One item consumed' : ''}'
          '${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}'
          '${spent > 0 && details.currentCharges == spent && !castsSpell && !paralysis && !wonder ? ' · Final charge spent; resolve any item-specific depletion effects.' : ''}',
    );
    if (wand != null) {
      endSelfOffensiveEffects('You cast ${wand.spellName} from ${item.name}.');
      recordWandDamage(wand, cost);
    }
    if ((castsSpell || paralysis || enemyDetection) &&
        item.normalizedEquipmentName != 'wand of magic detection' &&
        item.normalizedEquipmentName != 'ring of animal influence' &&
        item.normalizedEquipmentName != 'ring of shooting stars' &&
        spent > 0 &&
        spent == details.currentCharges) {
      rollFinalWandCharge(item, index);
    }
    if (spellOption != null) {
      if (healingTargets != null) {
        endSelfOffensiveEffects(
          'You cast ${spellOption.name} from a magic item.',
        );
        applySpellHealing(
          spellOption.spell,
          healingTargets,
          healingAbility,
          null,
          itemCastLevel: spellOption.castLevel,
        );
        return;
      }
      if (restorationTarget != null) {
        endSelfOffensiveEffects(
          'You cast Lesser Restoration from a magic item.',
        );
        final (self, condition) = restorationTarget;
        if (self) {
          updateCharacterState(
            characterState.copyWith(
              activeConditions: {...characterState.activeConditions}
                ..remove(condition),
              conditionTurns: {...characterState.conditionTurns}
                ..remove(condition),
            ),
          );
        }
        recordSessionEvent(
          SessionEventType.combat,
          'Lesser Restoration · $condition',
          detail: self
              ? 'Ended $condition on you.'
              : 'End $condition on the confirmed recipient at the table.',
        );
        return;
      }
      if (item.normalizedEquipmentName.startsWith('staff of ')) {
        recordStaffSpellDamage(spellOption);
      }
      await resolveItemSpell(
        spellOption,
        unanchoredWeb: unanchoredWeb,
        command: command,
        selfTarget: spellTarget,
        damageType: itemDamageType,
      );
      if (!mounted) return;
      if (itemLight != null) {
        updateCharacterState(characterState.castSpellLight(itemLight));
        recordSessionEvent(
          SessionEventType.combat,
          'Light · Magic item source',
          detail: '${itemLight.label} · ${itemLight.illumination}',
        );
      }
      if (itemDispelLevels != null) {
        await resolveDispelMagic(
          spellOption.spell,
          spellOption.castLevel ?? spellOption.spell.level,
          itemDispelLevels,
        );
      }
    } else if (seeingGem || wingedBoots) {
      final effect = seeingGem ? gemSeeingCondition : wingedBootsCondition;
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions, effect},
          conditionTurns: {
            ...characterState.conditionTurns,
            effect: seeingGem ? 100 : 600,
          },
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        seeingGem ? gemSeeingCondition : 'Winged Boots · Flight',
        detail: seeingGem
            ? 'Truesight 120 feet for 10 minutes while peering through the gem.'
            : 'Fly Speed 30 feet for one hour. If airborne at expiry, descend 30 feet per round until landing.',
      );
    } else if (secrets) {
      recordSessionEvent(
        SessionEventType.combat,
        'Wand of Secrets · Detect',
        detail:
            'Confirm the nearest secret door or trap within 60 feet. If there is one, the wand pulses and points toward it.',
      );
    } else if (enemyDetection) {
      if (!inventory[index].isDepleted) {
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {
              ...characterState.activeConditions,
              enemyDetectionWandCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              enemyDetectionWandCondition: 10,
            },
          ),
        );
        recordSessionEvent(
          SessionEventType.combat,
          'Wand of Enemy Detection activated',
          detail:
              'For one minute while holding the wand, detect the direction of the nearest Hostile creature within 60 feet, including Invisible, ethereal, disguised or hidden creatures. Its distance and identity are determined at the table.',
        );
      }
    } else if (paralysis) {
      recordSessionEvent(
        SessionEventType.combat,
        'Wand of Paralysis · Target save',
        detail:
            'Confirm a visible creature within 60 ft. DC 15 Constitution save or Paralyzed for 1 minute. Repeat at the end of each target turn. No Concentration required.',
      );
    } else if (wonderPoint != null) {
      final result = WandOfWonderResult.generate(diceRoller);
      if (spent > 0 && spent == details.currentCharges) {
        rollFinalWandCharge(item, index);
      }
      await resolveWandOfWonder(result, wonderPoint);
    }
  }

  Future<void> toggleWornMovementEffect(
    InventoryItem item,
    String condition,
  ) async {
    final invisibility = condition == ringInvisibilityCondition;
    final ending = characterState.activeConditions.contains(condition);
    final mode = currentMode;
    final round = combatRound;
    bool valid() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        combatRound == round &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null &&
        item.magicItemDetails?.attuned == true &&
        characterState.activeConditions.contains(condition) == ending &&
        (invisibility || ending || characterState.bootsSpeedRemaining > 0);
    if (!valid()) return;
    final costs = invisibility && !ending
        ? [
            CombatActionCost.action,
            if (hasFastHands) CombatActionCost.bonusAction,
          ]
        : [CombatActionCost.bonusAction];
    final cost = await showDialog<CombatActionCost>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          invisibility
              ? (ending ? 'Become visible' : 'Become Invisible')
              : (ending ? 'End Boots of Speed' : 'Activate Boots of Speed'),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              invisibility
                  ? 'Confirm you are wearing the ring. The effect persists through attacks and spellcasting until removed or ended.'
                  : '${characterState.bootsSpeedRemaining} turns of doubled Speed remain. Stop to retain unused duration; a Long Rest restores the full ten minutes. Opportunity Attacks against you have Disadvantage while active.',
            ),
          ),
          for (final option in costs)
            SimpleDialogOption(
              onPressed:
                  mode != CharacterMode.combat ||
                      !usedCombatActions.contains(option)
                  ? () => Navigator.pop(context, option)
                  : null,
              child: Text(option.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!valid() ||
        cost == null ||
        (mode == CharacterMode.combat && usedCombatActions.contains(cost))) {
      return;
    }
    if (mode == CharacterMode.combat) setCombatActionUsed(cost, true);
    final remaining = characterState.bootsSpeedRemaining;
    if (!ending) {
      updateInventory(
        () =>
            inventory[inventory.indexOf(item)] = item.copyWith(equipped: true),
      );
    }
    final conditions = {...characterState.activeConditions};
    final timers = {...characterState.conditionTurns};
    if (ending) {
      conditions.remove(condition);
      timers.remove(condition);
    } else {
      conditions.add(condition);
      if (!invisibility) timers[condition] = remaining;
    }
    updateCharacterState(
      characterState.copyWith(
        activeConditions: conditions,
        conditionTurns: timers,
        bootsSpeedTurnsAvailable: !invisibility && ending ? remaining : null,
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      '${item.name} · ${ending ? 'Ended' : 'Activated'}',
    );
  }

  Future<void> useRingOfTheRam(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat ||
            (round == combatRound &&
                !usedCombatActions.contains(CombatActionCost.action))) &&
        details.attuned &&
        details.currentCharges > 0 &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    if (!available()) return;
    final target = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Ring of the Ram'),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm you are wearing the ring and can see the target within 60 ft.',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'creature'),
            child: const Text('Attack a creature'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'object'),
            child: const Text('Break an unattended nonmagical object'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || !available() || target == null) return;
    final charges = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Ring of the Ram · Charges'),
        children: [
          for (
            var count = 1;
            count <= math.min(3, details.currentCharges);
            count++
          )
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, count),
              child: Text(
                '$count ${count == 1 ? 'charge' : 'charges'} · ${target == 'object' ? '+${5 * count} Strength check' : '${2 * count}d10 Force · Push ${5 * count} ft.'}',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!available() || charges == null) return;
    final thiefRoll = hasUseMagicDevice ? diceRoller.rollDie(6) : null;
    final spent = thiefRoll == 6 ? 0 : charges;
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
      armBoonBlinkSteps();
    } else {
      clearNightSpiritInvisibility();
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        equipped: true,
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      'Ring of the Ram · Activated',
      detail:
          '$spent charges spent${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}.',
    );
    if (target == 'object') {
      rollCheck(
        'Ring of the Ram · Strength check',
        5 * charges,
        applyExhaustion: false,
        allowLucky: false,
        describe: (_) => 'Compare with the object’s break DC at the table.',
      );
      return;
    }
    endSelfOffensiveEffects('You attack using the Ring of the Ram.');
    final attack = rollCheck(
      'Ring of the Ram · Attack',
      7,
      applyExhaustion: false,
      allowLucky: false,
    );
    if (!mounted || attack.naturalRoll == 1) return;
    final hit =
        attack.naturalRoll == 20 ||
        (await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Ring of the Ram · Hit?'),
                content: Text(
                  'Attack total ${attack.total}. Confirm it hits the target before rolling damage.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Miss'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Confirm hit'),
                  ),
                ],
              ),
            )) ==
            true;
    if (!mounted || !hit) return;
    final dice = charges * (attack.naturalRoll == 20 ? 4 : 2);
    final damage = DiceExpression(
      diceCount: dice,
      dieSides: 10,
    ).roll('Ring of the Ram', diceRoller);
    addRollNotice(
      title: 'Ring of the Ram · Force damage',
      calculation: '${dice}d10 · ${damage.dice.join(' + ')}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail:
          'Push target ${5 * charges} ft. away. Confirm target HP and defenses at the table.',
    );
  }

  Future<void> manageFlyingBroom(
    InventoryItem item,
    String choice, {
    required bool riding,
  }) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    final needsAction =
        choice != 'broom-land' && !(choice == 'broom-ride' && riding);
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat ||
            (round == combatRound &&
                (!needsAction ||
                    !usedCombatActions.contains(CombatActionCost.action)))) &&
        (!needsAction ||
            (details.attuned &&
                characterState.canConcentrate &&
                !cloudMovementOnly &&
                !characterState.antimagicFieldActive &&
                activeWildShape == null));
    if (!available()) return;
    String? destination;
    int? flightSpeed;
    if (choice == 'broom-ride') {
      flightSpeed = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Broom of Flying · Carried weight'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Confirm total weight of riders and equipment. The broom cannot carry over 400 lb.',
              ),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 50),
              child: const Text('200 lb. or less · Fly 50 ft.'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 30),
              child: const Text('Over 200, up to 400 lb. · Fly 30 ft.'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!available() || flightSpeed == null) return;
    } else if (choice == 'broom-send') {
      var location = '';
      destination = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
            title: const Text('Send Broom of Flying'),
            content: TextField(
              autofocus: true,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Familiar destination within 1 mile',
                helperText: 'Confirm you have dismounted before sending.',
              ),
              onChanged: (value) => refresh(() => location = value.trim()),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: location.isEmpty
                    ? null
                    : () => Navigator.pop(context, location),
                child: const Text('Send broom'),
              ),
            ],
          ),
        ),
      );
      if (!available() || destination == null) return;
    } else {
      final recall = choice == 'broom-recall';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(recall ? 'Recall Broom of Flying' : 'Land or dismount'),
          content: Text(
            recall
                ? 'Confirm the broom is within 1 mile and you speak its command word. Record its return when it reaches you.'
                : 'Confirm you land or stop riding the broom. Its flight ends.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(recall ? 'Record return' : 'End flight'),
            ),
          ],
        ),
      );
      if (!available() || confirmed != true) return;
    }
    if (needsAction && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
      armBoonBlinkSteps();
    } else if (needsAction) {
      clearNightSpiritInvisibility();
    }
    final index = inventory.indexOf(item);
    updateInventory(() {
      if (flightSpeed != null) {
        for (var other = 0; other < inventory.length; other++) {
          if (other != index &&
              inventory[other].normalizedEquipmentName == 'broom of flying' &&
              inventory[other].equipped) {
            inventory[other] = inventory[other].copyWith(equipped: false);
          }
        }
      }
      inventory[index] = item.copyWith(
        equipped: flightSpeed != null,
        magicItemDetails: details.copyWith(
          broomDestination: destination,
          clearBroomDestination: choice == 'broom-recall',
        ),
      );
    });
    if (riding || flightSpeed != null) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {
            ...characterState.activeConditions.difference({
              broomLightLoadCondition,
              broomHeavyLoadCondition,
            }),
            if (flightSpeed == 30) broomHeavyLoadCondition,
            if (flightSpeed == 50) broomLightLoadCondition,
          },
        ),
      );
    }
    recordSessionEvent(
      SessionEventType.inventory,
      'Broom of Flying · ${switch (choice) {
        'broom-ride' => 'Fly $flightSpeed ft.',
        'broom-send' => 'Sent to $destination',
        'broom-recall' => 'Returned',
        _ => 'Flight ended',
      }}',
    );
  }

  Future<bool> useRingEvasion(InventoryItem item, {int? saveTotal}) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat ||
            (round == combatRound &&
                !usedCombatActions.contains(CombatActionCost.reaction))) &&
        details.attuned &&
        details.currentCharges > 0 &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    if (!available()) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ring of Evasion'),
        content: Text(
          '${saveTotal == null ? '' : 'Dexterity save total $saveTotal. '}Confirm you are wearing the ring and this Dexterity save failed. Spend one charge and a Reaction to succeed instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep result'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm failed save'),
          ),
        ],
      ),
    );
    if (!available() || confirmed != true) return false;
    final thiefRoll = hasUseMagicDevice ? diceRoller.rollDie(6) : null;
    final spent = thiefRoll == 6 ? 0 : 1;
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.reaction, true);
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        equipped: true,
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
          applyPassiveBonuses: true,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Ring of Evasion · Save succeeded',
      detail:
          'Reaction · $spent charges spent${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}.',
    );
    return true;
  }

  Future<void> useRingSpellTurning(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        details.attuned &&
        currentMode == mode &&
        (mode != CharacterMode.combat || round == combatRound) &&
        !characterState.antimagicFieldActive &&
        !cloudMovementOnly &&
        activeWildShape == null;
    bool canReflect() =>
        available() &&
        characterState.canConcentrate &&
        (mode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.reaction));
    if (!available()) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ring of Spell Turning'),
        content: const Text(
          'Confirm you are wearing the ring and succeeded on a saving throw against a spell of level 7 or lower. It has no effect on you. If it targeted only you and had no area of effect, reflect it with a Reaction.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'immune'),
            child: const Text('Record no effect'),
          ),
          FilledButton(
            onPressed: canReflect()
                ? () => Navigator.pop(context, 'reflect')
                : null,
            child: const Text('Reflect single-target spell'),
          ),
        ],
      ),
    );
    if (!available() ||
        choice == null ||
        (choice == 'reflect' && !canReflect())) {
      return;
    }
    if (choice == 'reflect' && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.reaction, true);
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        equipped: true,
        magicItemDetails: details.copyWith(applyPassiveBonuses: true),
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Ring of Spell Turning · No effect',
      detail: choice == 'reflect'
          ? 'Reaction · The caster saves against their own DC; resolve the spell at the table.'
          : 'Successful save against a spell of level 7 or lower.',
    );
  }

  Future<void> useStaffEnchantmentDefense(
    InventoryItem item, {
    required bool reflect,
  }) async {
    final details = item.magicItemDetails!;
    final round = combatRound;
    final mode = currentMode;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat || round == combatRound) &&
        details.attuned &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null &&
        (reflect
            ? details.currentCharges > 0 &&
                  (mode != CharacterMode.combat ||
                      !usedCombatActions.contains(CombatActionCost.reaction))
            : !details.dailyPropertyUsed);
    if (!available()) return;
    final title = reflect ? 'Reflect Enchantment' : 'Resist Enchantment';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(
          reflect
              ? 'Confirm you are holding the staff and just succeeded on a save against an Enchantment spell that targets only you. Spend a Reaction and one charge to turn the spell back on the caster.'
              : 'Confirm you are holding the staff and just failed a save against an Enchantment spell that targets only you. Turn that failed save into a success. This property recharges at dawn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(title),
          ),
        ],
      ),
    );
    if (!available() || confirmed != true) return;
    final roll = reflect && hasUseMagicDevice ? diceRoller.rollDie(6) : null;
    final spent = reflect && roll != 6 ? 1 : 0;
    if (reflect && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.reaction, true);
    }
    final index = inventory.indexOf(item);
    updateInventory(
      () => inventory[index] = item.copyWith(
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
          dailyPropertyUsed: reflect ? null : true,
        ),
      ),
    );
    if (spent > 0 && details.currentCharges == spent) {
      rollFinalWandCharge(item, index);
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Staff of Charming · $title',
      detail: reflect
          ? 'Reaction · $spent charges spent. Resolve the reflected spell against its original caster at the table.'
          : 'Failed save changed to a success. Used until dawn.',
    );
  }

  Future<void> toggleBatCloakFlight(
    InventoryItem item, {
    required bool ending,
  }) async {
    final details = item.magicItemDetails!;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        (ending ||
            (details.attuned &&
                characterState.canConcentrate &&
                !characterState.antimagicFieldActive &&
                !cloudMovementOnly &&
                activeWildShape == null));
    if (!available()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ending ? 'End cloak flight' : 'Cloak of the Bat · Flight'),
        content: Text(
          ending
              ? 'Confirm you have released the cloak or are no longer in Dim Light or Darkness. If airborne, resolve the fall at the table.'
              : 'Confirm you are wearing the cloak, gripping its edges, and in Dim Light or Darkness. Gain a Fly Speed of 40 ft. with no action cost while those requirements continue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(ending ? 'End flight' : 'Confirm flight'),
          ),
        ],
      ),
    );
    if (!available() || confirmed != true) return;
    if (!ending && !item.equipped) {
      updateInventory(
        () =>
            inventory[inventory.indexOf(item)] = item.copyWith(equipped: true),
      );
    }
    final conditions = {...characterState.activeConditions};
    if (ending) {
      conditions.remove(batCloakFlightCondition);
    } else {
      conditions.add(batCloakFlightCondition);
    }
    updateCharacterState(characterState.copyWith(activeConditions: conditions));
    recordSessionEvent(
      SessionEventType.combat,
      'Cloak of the Bat · ${ending ? 'Flight ended' : 'Flight active'}',
    );
  }

  Future<void> useShootingStarsRing(
    InventoryItem item, {
    required bool spheres,
  }) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat || combatRound == round) &&
        details.attuned &&
        details.currentCharges >= (spheres ? 2 : 1) &&
        characterState.canConcentrate &&
        (!spheres || !characterState.isRaging) &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    if (!available()) return;
    final number = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(spheres ? 'Lightning Spheres' : 'Shooting Stars'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              spheres
                  ? 'Confirm you are wearing the ring. Expend 2 charges to create up to four spheres in visible unoccupied spaces within 120 ft. They shed Dim Light in a 30-ft. radius and require concentration up to one minute.'
                  : 'Confirm you are wearing the ring and name a visible point within 60 ft. for each star. Each creature in a 15-ft. Cube makes a DC 15 Dexterity save against 5d4 Radiant damage, half on success.',
            ),
          ),
          for (
            var count = 1;
            count <= (spheres ? 4 : math.min(3, details.currentCharges));
            count++
          )
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, count),
              child: Text(
                spheres
                    ? '$count ${count == 1 ? 'sphere' : 'spheres'}'
                    : '$count ${count == 1 ? 'star · 1 charge' : 'stars · $count charges'}',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || !available() || number == null) return;
    final action = await showDialog<CombatActionCost>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          spheres ? 'Create Lightning Spheres' : 'Launch Shooting Stars',
        ),
        children: [
          for (final cost in [
            CombatActionCost.action,
            if (hasFastHands) CombatActionCost.bonusAction,
          ])
            SimpleDialogOption(
              onPressed:
                  mode != CharacterMode.combat ||
                      !usedCombatActions.contains(cost)
                  ? () => Navigator.pop(context, cost)
                  : null,
              child: Text(cost.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!available() ||
        action == null ||
        (mode == CharacterMode.combat && usedCombatActions.contains(action))) {
      return;
    }
    final thiefRoll = hasUseMagicDevice ? diceRoller.rollDie(6) : null;
    final spent = thiefRoll == 6 ? 0 : (spheres ? 2 : number);
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(action, true);
      if (action == CombatActionCost.action) armBoonBlinkSteps();
    } else {
      clearNightSpiritInvisibility();
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        equipped: true,
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · ${spheres ? 'Lightning Spheres' : 'Shooting Stars'}',
      detail:
          '$number created · $spent charges spent${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}',
    );
    if (spheres) {
      startSpellConcentration(shootingStarsSpheresSpell);
      updateCharacterState(
        characterState.copyWith(
          concentrationTarget: '$number spheres created',
          concentrationTurnsRemaining: 10,
          concentrationAffectedTargets: {
            for (var i = 1; i <= number; i++) 'Sphere $i',
          },
        ),
      );
      return;
    }
    endSelfOffensiveEffects('You launch Shooting Stars.');
    for (var i = 1; i <= number; i++) {
      final roll = const DiceExpression(
        diceCount: 5,
        dieSides: 4,
      ).roll('Shooting Stars', diceRoller);
      addRollNotice(
        title: 'Shooting Star $i · Radiant damage',
        calculation: '5d4 · ${roll.dice.join(' + ')}',
        total: roll.total,
        tone: RollNoticeTone.damage,
        detail:
            '15-ft. Cube · DC 15 Dexterity save · Failed ${roll.total}; successful ${roll.total ~/ 2}.',
      );
    }
  }

  Future<void> manageLightningSpheres({required bool move}) async {
    final mode = currentMode;
    final round = combatRound;
    final state = characterState;
    bool available() =>
        mounted &&
        currentMode == mode &&
        (mode != CharacterMode.combat ||
            (round == combatRound &&
                (!move ||
                    !usedCombatActions.contains(
                      CombatActionCost.bonusAction,
                    )))) &&
        characterState.concentrationSpellId == shootingStarsSpheresSpell.id &&
        characterState.canConcentrate &&
        !characterState.antimagicFieldActive &&
        !characterState.isRaging &&
        !cloudMovementOnly;
    if (!available()) return;
    final remaining = state.concentrationAffectedTargets;
    final initial =
        int.tryParse(state.concentrationTarget?.split(' ').first ?? '') ??
        remaining.length;
    if (remaining.isEmpty || initial < 1 || initial > 4) return;
    final selected = <String>{};
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(
            move
                ? 'Move Lightning Spheres · Bonus Action'
                : 'Lightning Spheres · Contact',
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                move
                    ? 'Move each sphere up to 30 ft. while remaining within 120 ft. of you. Choose every sphere that came within 5 ft. of another creature not behind Total Cover.'
                    : 'Choose each sphere that came within 5 ft. of another creature not behind Total Cover since creation or movement. Each selected sphere discharges and disappears.',
              ),
              for (final sphere in remaining)
                CheckboxListTile(
                  title: Text(sphere),
                  value: selected.contains(sphere),
                  onChanged: (value) => refresh(() {
                    if (value == true) {
                      selected.add(sphere);
                    } else {
                      selected.remove(sphere);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: move || selected.isNotEmpty
                  ? () => Navigator.pop(context, true)
                  : null,
              child: Text(move ? 'Record movement' : 'Record discharges'),
            ),
          ],
        ),
      ),
    );
    if (!available() ||
        confirmed != true ||
        !characterState.concentrationAffectedTargets.containsAll(selected)) {
      return;
    }
    if (move && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    }
    final expression = DiceExpression.tryParse(switch (initial) {
      1 => '4d12',
      2 => '5d4',
      3 => '2d6',
      _ => '2d4',
    })!;
    final left = characterState.concentrationAffectedTargets.difference(
      selected,
    );
    updateCharacterState(
      left.isEmpty
          ? characterState.copyWith(clearConcentration: true)
          : characterState.copyWith(concentrationAffectedTargets: left),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Lightning Spheres · ${move ? 'Moved' : 'Discharged'}',
      detail: '${left.length} spheres remain.${move ? ' Bonus Action.' : ''}',
    );
    for (final sphere in selected) {
      final roll = expression.roll(sphere, diceRoller);
      addRollNotice(
        title: '$sphere · Lightning damage',
        calculation: '${expression.notation} · ${roll.dice.join(' + ')}',
        total: roll.total,
        tone: RollNoticeTone.damage,
        detail:
            'DC 15 Dexterity save · Failed ${roll.total}; successful ${roll.total ~/ 2}. The sphere disappears.',
      );
    }
  }

  Future<void> useStaffFormProperty(
    InventoryItem item, {
    required bool tree,
  }) async {
    final details = item.magicItemDetails!;
    final returning = tree && details.staffTreeForm;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat || combatRound == round) &&
        details.attuned &&
        (returning || details.currentCharges > 0) &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    if (!available()) return;
    final title = returning
        ? 'Return staff to normal'
        : tree
        ? 'Transform into tree'
        : 'Insect Cloud';
    final action = await showDialog<CombatActionCost>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${item.name} · $title'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              returning
                  ? 'Confirm you are touching the tree. It returns to staff form. Any creature in the tree falls; resolve the fall at the table.'
                  : tree
                  ? 'Confirm unoccupied earth and one charge. Plant the staff to form a 60-ft. tree with a 5-ft.-diameter trunk and branches spreading 20 ft. at the top.'
                  : 'Confirm you hold the staff and expend one charge. A harmless insect cloud fills a 30-ft. Emanation for 10 minutes, Heavily Obscured for other creatures. Strong wind disperses it.',
            ),
          ),
          for (final cost in [
            CombatActionCost.action,
            if (hasFastHands) CombatActionCost.bonusAction,
          ])
            SimpleDialogOption(
              onPressed:
                  mode != CharacterMode.combat ||
                      !usedCombatActions.contains(cost)
                  ? () => Navigator.pop(context, cost)
                  : null,
              child: Text(cost.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!available() ||
        action == null ||
        (mode == CharacterMode.combat && usedCombatActions.contains(action))) {
      return;
    }
    final thiefRoll = !returning && hasUseMagicDevice
        ? diceRoller.rollDie(6)
        : null;
    final spent = returning || thiefRoll == 6 ? 0 : 1;
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(action, true);
      if (action == CombatActionCost.action) armBoonBlinkSteps();
    } else {
      clearNightSpiritInvisibility();
    }
    final index = inventory.indexOf(item);
    updateInventory(
      () => inventory[index] = item.copyWith(
        equipped: !tree,
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
          staffTreeForm: tree && !returning,
          applyPassiveBonuses: tree ? false : null,
        ),
      ),
    );
    if (!tree) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {
            ...characterState.activeConditions,
            insectStaffCloudCondition,
          },
          conditionTurns: {
            ...characterState.conditionTurns,
            insectStaffCloudCondition: 100,
          },
        ),
      );
    }
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · $title',
      detail:
          '$spent charges spent${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}',
    );
    if (spent > 0 && details.currentCharges == spent) {
      rollFinalWandCharge(item, index);
    }
  }

  Future<void> disperseInsectStaffCloud() async {
    if (!characterState.hasTimedCondition(insectStaffCloudCondition)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Insect Cloud'),
        content: const Text(
          'Confirm strong wind dispersed the insects or the cloud has ended.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End cloud'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(insectStaffCloudCondition),
        conditionTurns: {...characterState.conditionTurns}
          ..remove(insectStaffCloudCondition),
      ),
    );
    recordSessionEvent(
      SessionEventType.combat,
      'Staff of Swarming Insects · Insect Cloud ended',
    );
  }

  Future<void> absorbStaffSpell(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat ||
            (round == combatRound &&
                !usedCombatActions.contains(CombatActionCost.reaction))) &&
        details.attuned &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    if (!available()) return;
    final level = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Staff of the Magi · Spell Absorption'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Confirm you are holding the staff and another creature has cast a spell targeting only you. Spend a Reaction to cancel its effect and absorb its spell level. Current charges: ${details.currentCharges}/50. Exceeding 50 destroys the staff in an explosion.',
            ),
          ),
          for (var level = 0; level <= 9; level++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, level),
              child: Text(
                '${level == 0 ? 'Cantrip' : 'Level $level'} · ${details.currentCharges + level} charges${details.currentCharges + level > 50 ? ' · Explodes' : ''}',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!available() || level == null) return;
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.reaction, true);
    }
    final total = details.currentCharges + level;
    recordSessionEvent(
      SessionEventType.combat,
      'Staff of the Magi · Spell Absorption',
      detail:
          'Level $level spell canceled · Reaction · ${details.currentCharges} → $total charges.',
    );
    if (total > 50) {
      await resolveStaffExplosion(item, total);
      return;
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        equipped: true,
        magicItemDetails: details.copyWith(
          currentCharges: total,
          applyPassiveBonuses: true,
        ),
      ),
    );
  }

  Future<void> useStaffRetributiveStrike(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        combatRound == round &&
        details.attuned &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        activeWildShape == null;
    if (!available()) return;
    final otherDamageFactor =
        item.normalizedEquipmentName == 'staff of the magi' ? 6 : 4;
    final action = await showDialog<CombatActionCost>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${item.name} · Retributive Strike'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Break the staff permanently and unleash its ${details.currentCharges} charges in a 30-foot Emanation. You have a 50% chance to escape to another plane; otherwise take ${16 * details.currentCharges} Force damage. Other creatures make a DC 17 Dexterity save against ${otherDamageFactor * details.currentCharges} Force damage, half on success.',
            ),
          ),
          for (final cost in [
            CombatActionCost.action,
            if (hasFastHands) CombatActionCost.bonusAction,
          ])
            SimpleDialogOption(
              onPressed:
                  mode != CharacterMode.combat ||
                      !usedCombatActions.contains(cost)
                  ? () => Navigator.pop(context, cost)
                  : null,
              child: Text(
                cost == CombatActionCost.action
                    ? 'Break staff · Magic action'
                    : 'Break staff · Fast Hands',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!available() ||
        action == null ||
        (mode == CharacterMode.combat && usedCombatActions.contains(action))) {
      return;
    }
    if (mode == CharacterMode.combat) setCombatActionUsed(action, true);
    await resolveStaffExplosion(item, details.currentCharges);
  }

  Future<void> resolveStaffExplosion(InventoryItem item, int charges) async {
    final otherDamageFactor =
        item.normalizedEquipmentName == 'staff of the magi' ? 6 : 4;
    final index = inventory.indexOf(item);
    updateInventory(
      () => inventory[index] = item.copyWith(
        quantity: 0,
        equipped: false,
        clearLinkedWeaponId: true,
      ),
    );
    final roll = diceRoller.rollDie(100);
    final escaped = roll <= 50;
    final selfDamage = 16 * charges;
    final otherDamage = otherDamageFactor * charges;
    recordSessionEvent(
      SessionEventType.combat,
      '${item.name} · Retributive Strike',
      detail:
          'Staff destroyed · d100 $roll · ${escaped ? 'Escape to a random plane at the table.' : '$selfDamage Force damage to you.'} Other creatures: DC 17 Dexterity save, $otherDamage Force damage or ${otherDamage ~/ 2} on success.',
    );
    if (!escaped && selfDamage > 0) {
      await applyDirectSelfDamage(selfDamage, IncomingDamageType.force);
    }
  }

  Future<void> chooseThunderStaffHit(
    InventoryItem item, {
    required bool critical,
  }) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool ready(String property) =>
        !details.usedDailyProperties.contains(property);
    bool bonusAvailable() =>
        mode != CharacterMode.combat ||
        !usedCombatActions.contains(CombatActionCost.bonusAction);
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text(
          'Staff of Thunder and Lightning · Confirmed melee hit',
        ),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Confirm that the staff hit with a melee attack. Choose ready daily properties to apply to its target.',
            ),
          ),
          if (ready('Lightning'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'Lightning'),
              child: const Text('Lightning · 2d6 extra Lightning damage'),
            ),
          if (ready('Thunder'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'Thunder'),
              child: const Text('Thunder · Constitution DC 17 or Stunned'),
            ),
          if (ready('Lightning') && ready('Thunder'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'separate'),
              child: const Text('Use Lightning and Thunder separately'),
            ),
          if (ready('Thunder and Lightning'))
            SimpleDialogOption(
              onPressed: bonusAvailable()
                  ? () => Navigator.pop(context, 'Thunder and Lightning')
                  : null,
              child: const Text('Thunder and Lightning · Bonus Action'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
        ],
      ),
    );
    if (!mounted ||
        choice == null ||
        !inventory.contains(item) ||
        currentMode != mode ||
        round != combatRound ||
        characterState.antimagicFieldActive ||
        cloudMovementOnly ||
        activeWildShape != null ||
        (choice == 'Thunder and Lightning' && !bonusAvailable())) {
      return;
    }
    final combined = choice == 'Thunder and Lightning';
    final spent = choice == 'separate' ? {'Lightning', 'Thunder'} : {choice};
    if (combined && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        magicItemDetails: details.copyWith(
          usedDailyProperties: {...details.usedDailyProperties, ...spent},
        ),
      ),
    );
    if (combined || spent.contains('Lightning')) {
      final damage = DiceExpression(
        diceCount: critical ? 4 : 2,
        dieSides: 6,
      ).roll('Staff of Thunder and Lightning', diceRoller);
      addRollNotice(
        title: 'Staff of Thunder and Lightning · Lightning damage',
        calculation: '${critical ? '4d6' : '2d6'} · ${damage.dice.join(' + ')}',
        total: damage.total,
        tone: RollNoticeTone.damage,
        detail: 'Extra Lightning damage to the confirmed hit target.',
      );
    }
    if (combined || spent.contains('Thunder')) {
      recordSessionEvent(
        SessionEventType.combat,
        'Staff of Thunder and Lightning · Thunder',
        detail:
            'Target makes a DC 17 Constitution saving throw or becomes Stunned until the end of your next turn. Audible within 300 ft.',
      );
    }
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · ${spent.join(' and ')} used until dawn',
    );
  }

  Future<void> useThunderStaffProperty(
    InventoryItem item,
    String property,
  ) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool available() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat || round == combatRound) &&
        details.attuned &&
        !details.usedDailyProperties.contains(property) &&
        characterState.canConcentrate &&
        !characterState.antimagicFieldActive &&
        !cloudMovementOnly &&
        activeWildShape == null;
    if (!available()) return;
    final lightning = property == 'Lightning Strike';
    final action = await showDialog<CombatActionCost>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${item.name} · $property'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              lightning
                  ? 'Confirm you are holding the staff. Creatures in a 5-ft.-wide, 120-ft. Line make a DC 17 Dexterity save against 9d6 Lightning damage, half on success.'
                  : 'Confirm you are holding the staff. Creatures within a 60-ft. Emanation make a DC 17 Constitution save against 2d6 Thunder damage and Deafened for 1 minute, half damage only on success. Audible within 600 ft.',
            ),
          ),
          for (final cost in [
            CombatActionCost.action,
            if (hasFastHands) CombatActionCost.bonusAction,
          ])
            SimpleDialogOption(
              onPressed:
                  mode != CharacterMode.combat ||
                      !usedCombatActions.contains(cost)
                  ? () => Navigator.pop(context, cost)
                  : null,
              child: Text(cost.label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!available() ||
        action == null ||
        (mode == CharacterMode.combat && usedCombatActions.contains(action))) {
      return;
    }
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(action, true);
      if (action == CombatActionCost.action) armBoonBlinkSteps();
    } else {
      clearNightSpiritInvisibility();
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        equipped: true,
        magicItemDetails: details.copyWith(
          usedDailyProperties: {...details.usedDailyProperties, property},
        ),
      ),
    );
    final expression = DiceExpression(
      diceCount: lightning ? 9 : 2,
      dieSides: 6,
    );
    final roll = expression.roll(property, diceRoller);
    endSelfOffensiveEffects('You activate $property.');
    addRollNotice(
      title: '$property · ${lightning ? 'Lightning' : 'Thunder'} damage',
      calculation: '${expression.notation} · ${roll.dice.join(' + ')}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail:
          'DC 17 ${lightning ? 'Dexterity' : 'Constitution'} save · Failed ${roll.total}; successful ${roll.total ~/ 2}.${lightning ? '' : ' Failed save also Deafens for 1 minute.'} Confirm targets at the table.',
    );
  }

  Future<void> offerMagicStaffHit(
    Weapon weapon, {
    required bool critical,
  }) async {
    if (!mounted ||
        activeWildShape != null ||
        characterState.antimagicFieldActive ||
        cloudMovementOnly) {
      return;
    }
    final item = inventory
        .where(
          (item) =>
              item.hasOnHitMagicStaff &&
              item.quantity == 1 &&
              item.equipped &&
              item.linkedWeaponId == weapon.id &&
              item.magicItemDetails!.attuned &&
              item.magicItemDetails!.applyPassiveBonuses &&
              (item.magicItemDetails!.currentCharges > 0 ||
                  (item.normalizedEquipmentName ==
                          'staff of thunder and lightning' &&
                      _thunderStaffHitProperties.any(
                        (property) => !item
                            .magicItemDetails!
                            .usedDailyProperties
                            .contains(property),
                      ))),
        )
        .firstOrNull;
    if (item == null) return;
    final details = item.magicItemDetails!;
    if (item.normalizedEquipmentName == 'staff of thunder and lightning') {
      await chooseThunderStaffHit(item, critical: critical);
      return;
    }
    final striking = item.normalizedEquipmentName == 'staff of striking';
    final maximum = math.min(details.currentCharges, striking ? 3 : 1);
    final mode = currentMode;
    final round = combatRound;
    final cost = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${item.name} · Confirmed hit'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              striking
                  ? 'Confirm a melee hit with the staff. Expend up to $maximum charges for 1d6 additional Force damage per charge.'
                  : 'Confirm a hit with the staff. Expend one charge for 2d10 extra Necrotic damage and a DC 15 Constitution save.',
            ),
          ),
          for (var count = 1; count <= maximum; count++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, count),
              child: Text('Spend $count ${count == 1 ? 'charge' : 'charges'}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
        ],
      ),
    );
    if (!mounted ||
        cost == null ||
        !inventory.contains(item) ||
        mode != currentMode ||
        round != combatRound ||
        characterState.antimagicFieldActive ||
        cloudMovementOnly) {
      return;
    }
    final thief = hasUseMagicDevice ? diceRoller.rollDie(6) : null;
    final spent = thief == 6 ? 0 : cost;
    final index = inventory.indexOf(item);
    updateInventory(
      () => inventory[index] = item.copyWith(
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
        ),
      ),
    );
    final expression = DiceExpression(
      diceCount: (striking ? cost : 2) * (critical ? 2 : 1),
      dieSides: striking ? 6 : 10,
    );
    final damage = expression.roll(item.name, diceRoller);
    addRollNotice(
      title: '${item.name} · ${striking ? 'Force' : 'Necrotic'} damage',
      calculation: '${expression.notation} · ${damage.dice.join(' + ')}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail:
          '$spent charges spent${thief == null ? '' : ' · Use Magic Device d6: $thief'}. ${striking ? 'Apply Force damage to the struck creature.' : 'Apply Necrotic damage and resolve DC 15 Constitution save; failure gives Disadvantage on Strength and Constitution checks and saves for one hour.'}',
    );
    if (striking && spent > 0 && spent == details.currentCharges) {
      final depletion = diceRoller.rollDie(20);
      if (depletion == 1) {
        updateInventory(
          () => inventory[index] = InventoryItem(
            id: item.id,
            name: 'Quarterstaff',
            quantity: 1,
            weightPerItem: item.weightPerItem,
            category: item.category,
            equipped: item.equipped,
            description:
                'Nonmagical Quarterstaff, exhausted Staff of Striking.',
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.inventory,
        'Staff of Striking · Final charge',
        detail:
            'd20: $depletion · ${depletion == 1 ? 'Staff becomes a nonmagical Quarterstaff.' : 'Staff survives with no charges.'}',
      );
    }
  }

  Set<Ability> get itemSpellcastingAbilities => <Ability>{
    if (character.levelInClass('Druid') > 0 ||
        character.levelInClass('Cleric') > 0 ||
        character.levelInClass('Ranger') > 0)
      Ability.wisdom,
    if (character.levelInClass('Wizard') > 0 ||
        character.levelInClass('Artificer') > 0 ||
        character.subclasses['Fighter'] == 'Eldritch Knight' ||
        character.subclasses['Rogue'] == 'Arcane Trickster')
      Ability.intelligence,
    if (character.levelInClass('Sorcerer') > 0 ||
        character.levelInClass('Warlock') > 0 ||
        character.levelInClass('Bard') > 0 ||
        character.levelInClass('Paladin') > 0)
      Ability.charisma,
  };

  Future<Ability?> chooseItemCastingAbility(Set<Ability> abilities) =>
      showDialog<Ability>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Choose spellcasting ability'),
          children: [
            for (final ability in abilities)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, ability),
                child: Text(ability.label),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

  Future<int?> chooseItemSpellSaveDc() async {
    final abilities = itemSpellcastingAbilities;
    final effective = characterForPhysicalChecks;
    int dc(Ability? ability) =>
        8 +
        effective.proficiencyBonus +
        (ability == null ? 0 : effective.abilityModifierFor(ability)) +
        effective.magicItemSpellSaveDcBonus;
    if (abilities.length <= 1) return dc(abilities.firstOrNull);
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose spellcasting ability'),
        children: [
          for (final ability in abilities)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, dc(ability)),
              child: Text('${ability.label} · DC ${dc(ability)}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void recordStaffSpellDamage(MagicItemSpellOption option) {
    if (option.name == 'Magic Missile') {
      final roll = const DiceExpression(
        diceCount: 3,
        dieSides: 4,
        modifier: 3,
      ).roll(option.name, diceRoller);
      addRollNotice(
        title: 'Magic Missile · Force damage',
        calculation: '3d4 + 3 · ${roll.dice.join(' + ')}',
        total: roll.total,
        tone: RollNoticeTone.damage,
        detail:
            'Force damage by dart: ${roll.dice.map((die) => die + 1).join(', ')}. Confirm each target and Shield at the table.',
      );
      return;
    }
    final fireballDice = 8 + ((option.castLevel ?? 3) - 3);
    final damage = switch (option.name) {
      'Burning Hands' => [('3d6', 'Fire', 'Dexterity')],
      'Fireball' => [('${fireballDice}d6', 'Fire', 'Dexterity')],
      'Lightning Bolt' => [('${fireballDice}d6', 'Lightning', 'Dexterity')],
      'Wall of Fire' => [('5d8', 'Fire', 'Dexterity')],
      'Cone of Cold' => [('8d8', 'Cold', 'Constitution')],
      'Ice Storm' => [
        ('2d10', 'Bludgeoning', 'Dexterity'),
        ('4d6', 'Cold', 'Dexterity'),
      ],
      'Wall of Ice' => [('10d6', 'Cold', 'Dexterity')],
      'Wall of Thorns' => [('7d8', 'Piercing', 'Dexterity')],
      'Insect Plague' => [('4d10', 'Piercing', 'Constitution')],
      _ => const <(String, String, String)>[],
    };
    for (final (formula, type, save) in damage) {
      final expression = DiceExpression.tryParse(formula)!;
      final roll = expression.roll(option.name, diceRoller);
      addRollNotice(
        title: '${option.name} · $type damage',
        calculation: '${expression.notation} · ${roll.dice.join(' + ')}',
        total: roll.total,
        tone: RollNoticeTone.damage,
        detail:
            'DC ${option.saveDc} $save save. Failed: ${roll.total}; successful: ${roll.total ~/ 2}. Confirm affected creatures and any ongoing terrain or wall effects at the table.',
      );
    }
  }

  void recordWandDamage(MagicItemDamageWand wand, int cost) {
    final expression = wand.damageForCharges(cost);
    final roll = expression.roll(wand.spellName, diceRoller);
    addRollNotice(
      title: '${wand.spellName} · Wand damage',
      calculation:
          '${expression.notation} · ${roll.dice.join(' + ')}${expression.modifier == 0 ? '' : ' + ${expression.modifier}'}',
      total: roll.total,
      tone: RollNoticeTone.damage,
      detail: wand.hasSavingThrow
          ? '${wand.damageType} · Level ${wand.levelForCharges(cost)} · DC 15 Dexterity save. Failed: ${roll.total}; successful: ${roll.total ~/ 2}. Resolve targets at the table.'
          : 'Force damage by dart: ${roll.dice.map((die) => die + 1).join(', ')}. Apply each dart to its confirmed target; Shield can block this damage.',
    );
  }

  Future<void> resolveWandOfWonder(
    WandOfWonderResult result,
    String point,
  ) async {
    final outcome = result.outcome;
    recordSessionEvent(
      SessionEventType.combat,
      'Wand of Wonder · ${outcome.label}',
      detail:
          'Point: $point · d100: ${result.roll}${result.secondary == null ? '' : ' · d${outcome.secondarySides}: ${result.secondary}'}',
    );
    if (result.spell case final spell?) {
      if (characterState.isRaging) {
        recordSessionEvent(
          SessionEventType.combat,
          'Wand of Wonder · $spell',
          detail:
              'Rage prevents spellcasting. Confirm the resulting effect at the table.',
        );
        return;
      }
      if (spell == 'Fireball' || spell == 'Lightning Bolt') {
        endSelfOffensiveEffects('You cast $spell from the Wand of Wonder.');
        recordWandDamage(
          spell == 'Fireball'
              ? MagicItemDamageWand.fireballs
              : MagicItemDamageWand.lightningBolts,
          1,
        );
        return;
      }
      String? target;
      if (outcome == WandOfWonderOutcome.invisibility) {
        target = 'Self';
      } else if (outcome == WandOfWonderOutcome.polymorph) {
        target = 'Forced form · ${result.polymorphForm}';
      } else if (outcome == WandOfWonderOutcome.enlarge) {
        final self = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Wand of Wonder · Enlarge'),
            content: const Text(
              'Confirm the closest creature to the point of origin. If it cannot be affected, you become the target. An unwilling target makes a Constitution save DC 15.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Resolve at table'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Other creature'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Wielder affected'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        target = self == true ? 'Self · Enlarge' : 'Other · Enlarge';
      }
      await resolveItemSpell(
        MagicItemSpellOption(
          spell,
          1,
          15,
          guidance:
              'Origin $point · Confirm any modified range and targets at the table.',
        ),
        selfTarget: target,
      );
      return;
    }
    switch (outcome) {
      case WandOfWonderOutcome.stunned:
        if (!characterState.activeConditions.contains('Stunned')) {
          updateCharacterState(
            characterState.copyWith(
              activeConditions: {...characterState.activeConditions, 'Stunned'},
              conditionTurns: {...characterState.conditionTurns, 'Stunned': 1},
            ),
          );
        }
        break;
      case WandOfWonderOutcome.psychicDamage:
        final damage = result.secondary!;
        addRollNotice(
          title: 'Wand of Wonder · Psychic damage',
          calculation: '1d6 ($damage)',
          total: damage,
          tone: RollNoticeTone.damage,
          detail: 'Apply to the wielder.',
        );
        await applyDirectSelfDamage(damage, IncomingDamageType.psychic);
        break;
      case WandOfWonderOutcome.shrink:
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {
              ...characterState.activeConditions,
              wandWonderShrinkCondition,
            },
            conditionTurns: {
              ...characterState.conditionTurns,
              wandWonderShrinkCondition: 10,
            },
          ),
        );
        break;
      case WandOfWonderOutcome.gems:
        final count = result.secondary! * 10;
        addRollNotice(
          title: 'Wand of Wonder · Gem barrage',
          calculation: '1d4 (${result.secondary}) × 10',
          total: count,
          tone: RollNoticeTone.damage,
          detail:
              '$count gems worth 1 GP each. Divide $count Bludgeoning damage equally among creatures in the 30-by-5-foot Line toward $point.',
        );
        break;
      case WandOfWonderOutcome.creature:
        recordSessionEvent(
          SessionEventType.combat,
          'Wand of Wonder · ${result.creature}',
          detail:
              'The creature appears as close as possible to $point, is uncontrolled and disappears after one hour or at 0 HP.',
        );
        break;
      case WandOfWonderOutcome.rain:
      case WandOfWonderOutcome.butterflies:
      case WandOfWonderOutcome.grass:
      case WandOfWonderOutcome.etherealObject:
      case WandOfWonderOutcome.leaves:
      case WandOfWonderOutcome.blindingLight:
      case WandOfWonderOutcome.petrification:
        final detail = switch (outcome) {
          WandOfWonderOutcome.rain =>
            'Lightly Obscured 60-ft.-radius, 120-ft.-high Cylinder at $point for 1 minute.',
          WandOfWonderOutcome.butterflies =>
            'Heavily Obscured 25-ft.-radius, 30-ft.-high Cylinder at $point for 10 minutes.',
          WandOfWonderOutcome.grass =>
            'Grass grows or enlarges in a 60-ft. Emanation at $point for 1 minute.',
          WandOfWonderOutcome.etherealObject =>
            'GM chooses an unattended object no larger than 10 ft. within 120 ft. of the wielder; it vanishes into the Ethereal Plane. If none, nothing happens.',
          WandOfWonderOutcome.leaves =>
            'Leaves appear on the nearest creature to $point and fall off after 24 hours.',
          WandOfWonderOutcome.blindingLight =>
            '30-ft. Emanation from the wielder. DC 15 Constitution saves or Blinded for 1 minute, repeat at the end of each target turn.',
          _ =>
            'Nearest creature to $point makes DC 15 Constitution save or is Restrained and repeats the save at the end of its next turn. Failure replaces Restrained with Petrified until restored.',
        };
        recordSessionEvent(
          SessionEventType.combat,
          'Wand of Wonder · Effect',
          detail: detail,
        );
        break;
      default:
        break;
    }
  }

  Future<void> endWonderShrink() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wand of Wonder · Reduced'),
        content: const Text('Confirm one minute has elapsed at the table.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End reduction'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(wandWonderShrinkCondition),
        conditionTurns: {...characterState.conditionTurns}
          ..remove(wandWonderShrinkCondition),
      ),
    );
  }

  void rollFinalWandCharge(InventoryItem item, int index) {
    if (item.normalizedEquipmentName == 'ring of three wishes') {
      updateInventory(
        () => inventory[index] = InventoryItem(
          id: item.id,
          name: 'Nonmagical Ring',
          quantity: 1,
          weightPerItem: item.weightPerItem,
          category: item.category,
          description: 'All three wishes have been expended.',
          equipped: item.equipped,
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        'Ring of Three Wishes · Final wish',
        detail: 'The ring becomes nonmagical.',
      );
      return;
    }
    final depletion = diceRoller.rollDie(20);
    if (item.normalizedEquipmentName == 'staff of the woodlands') {
      if (depletion == 1) {
        updateInventory(
          () => inventory[index] = InventoryItem(
            id: item.id,
            name: 'Quarterstaff',
            quantity: 1,
            weightPerItem: item.weightPerItem,
            category: item.category,
            description:
                'The Staff of the Woodlands lost its magical properties.',
            equipped: item.equipped,
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.inventory,
        'Staff of the Woodlands · Final charge',
        detail:
            'd20: $depletion · ${depletion == 1 ? 'The staff becomes a nonmagical Quarterstaff.' : 'The staff survives with no charges.'}',
      );
      return;
    }
    if (item.normalizedEquipmentName == 'staff of the magi') {
      final current = inventory[index];
      final recovered = depletion == 20 ? diceRoller.rollDie(12) + 1 : 0;
      if (recovered > 0) {
        updateInventory(
          () => inventory[index] = current.copyWith(
            magicItemDetails: current.magicItemDetails!.copyWith(
              currentCharges: recovered,
            ),
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.inventory,
        'Staff of the Magi · Final charge',
        detail:
            'd20: $depletion · ${recovered > 0 ? '$recovered charges recovered.' : 'Staff survives with no charges.'}',
      );
      return;
    }
    if (item.normalizedEquipmentName == 'staff of power') {
      final current = inventory[index];
      if (depletion == 1) {
        updateInventory(
          () => inventory[index] = InventoryItem(
            id: current.id,
            name: 'Quarterstaff +2',
            quantity: 1,
            weightPerItem: current.weightPerItem,
            category: current.category,
            description:
                'The Staff of Power lost its other properties. This remains a +2 magic Quarterstaff.',
            equipped: current.equipped,
            linkedWeaponId: current.linkedWeaponId,
            magicItemDetails: MagicItemDetails(
              rarity: 'rare',
              attackBonus: 2,
              damageBonus: 2,
              applyPassiveBonuses:
                  current.magicItemDetails!.applyPassiveBonuses,
            ),
          ),
        );
      } else if (depletion == 20) {
        final recovered = diceRoller.rollDie(8) + 2;
        updateInventory(
          () => inventory[index] = current.copyWith(
            magicItemDetails: current.magicItemDetails!.copyWith(
              currentCharges: recovered,
            ),
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.inventory,
        'Staff of Power · Final charge',
        detail:
            'd20: $depletion · ${depletion == 1
                ? 'Only the +2 weapon remains.'
                : depletion == 20
                ? '${inventory[index].magicItemDetails!.currentCharges} charges recovered.'
                : 'Staff survives with no charges.'}',
      );
      return;
    }
    if (depletion == 1) {
      updateInventory(
        () => inventory[index] = inventory[index].copyWith(
          quantity: 0,
          equipped: false,
        ),
      );
    }
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} · Final charge',
      detail:
          'd20: $depletion · ${depletion == 1 ? 'The item is destroyed.' : 'The item survives with no charges.'}',
    );
  }

  Future<bool?> chooseWebSupport() => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Web · Support'),
      content: const Text(
        'Confirm the webs are anchored between solid objects or layered over a floor, wall, or ceiling. Unsupported webs collapse at the start of your next turn.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Unsupported webs'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Supported webs'),
        ),
      ],
    ),
  );

  Future<void> resolveItemSpell(
    MagicItemSpellOption option, {
    bool unanchoredWeb = false,
    String? command,
    String? selfTarget,
    IncomingDamageType? damageType,
  }) async {
    final spell = option.spell;
    endSelfOffensiveEffects('You cast ${spell.name} from a magic item.');
    final timedEffect = switch (spell.name) {
      'Comprehend Languages' => (comprehendLanguagesCondition, 600),
      'Jump' => (jumpSpellCondition, 10),
      'Water Walk' => (waterWalkCondition, 600),
      'Speak with Animals' => (speakWithAnimalsCondition, 100),
      'Speak with Plants' => (speakWithPlantsCondition, 100),
      'Barkskin' when selfTarget == 'Self' => (barkskinCondition, 600),
      _ => null,
    };
    if (timedEffect != null) {
      final (condition, turns) = timedEffect;
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions, condition},
          conditionTurns: {...characterState.conditionTurns, condition: turns},
        ),
      );
    }
    if (spell.concentration) {
      startSpellConcentration(
        spell,
        slotLevel: option.castLevel ?? spell.level,
        unanchoredWeb: unanchoredWeb,
        damageType: damageType,
      );
      if (characterState.concentrationSpellId == spell.id &&
          selfTarget != null) {
        updateCharacterState(
          characterState.copyWith(concentrationTarget: selfTarget),
        );
        if (selfTarget == 'Successful save') {
          updateCharacterState(
            characterState.copyWith(clearConcentration: true),
          );
        } else if (spell.isEnlargeReduce && selfSizeChange != 0) {
          updateCharacterState(
            characterState.copyWith(
              concentrationAffectedTargets: {
                for (final weapon in character.weapons) weapon.id,
              },
            ),
          );
        }
      }
    }
    recordSessionEvent(
      SessionEventType.combat,
      '${spell.name} · Magic item cast',
      detail: [
        if (option.saveDc > 0) 'Save DC ${option.saveDc}',
        if (option.guidance != null) option.guidance!,
        if (spell.name == 'Dominate Beast' && selfTarget != null)
          'Target: $selfTarget',
        if (command != null) 'Command: $command',
        if (unanchoredWeb)
          'Unsupported webs collapse at the start of your next turn.',
        if (spell.concentration) 'Concentration tracked.',
        'No spell slot expended; confirm eligible targets at the table.',
      ].join(' · '),
    );
    if (spell.isPolymorph) {
      await managePolymorph(spell);
    } else if (spell.isLevitate && selfTarget == 'Unwilling creature') {
      await resolveLevitateSave(spell);
    } else if (spell.tracksConcentrationTargets) {
      await resolveInitialControlSaves(spell);
    }
  }

  Future<void> usePotion(
    InventoryItem item, {
    MagicItemDetails? recoveredDetails,
  }) async {
    final details = item.magicItemDetails ?? recoveredDetails!;
    final heroism = item.name.trim().toLowerCase() == 'potion of heroism';
    final resistancePotion =
        item.normalizedEquipmentName == 'potion of resistance';
    final poison = item.normalizedEquipmentName == 'potion of poison';
    final friendship =
        item.normalizedEquipmentName == 'potion of animal friendship';
    final longevity = item.normalizedEquipmentName == 'potion of longevity';
    final utilityPotion = utilityPotionConditions
        .where((effect) => effect.toLowerCase() == item.normalizedEquipmentName)
        .firstOrNull;
    final utilityGuidance = switch (utilityPotion) {
      potionFlyingCondition =>
        'Fly Speed equal to Speed and hover for one hour. Confirm safe landing before expiry.',
      potionClimbingCondition =>
        'Climb Speed equal to Speed and Advantage on Strength (Athletics) checks to climb for one hour.',
      potionSpeedCondition =>
        'Gain the Haste effect for one minute without Concentration or expiry lethargy.',
      potionInvisibilityCondition =>
        'Become Invisible for one hour or until you attack, deal damage or cast a spell.',
      potionInvulnerabilityCondition =>
        'Gain Resistance to all damage for one minute.',
      potionVitalityCondition =>
        'Remove all Exhaustion and end Poisoned. For 24 hours, any Hit Die spent to heal restores its maximum HP.',
      potionWaterBreathingCondition => 'Breathe underwater for 24 hours.',
      potionGrowthCondition =>
        'Gain Enlarge for ten minutes without Concentration.',
      potionDiminutionCondition =>
        'Gain Reduce for 1d4 hours without Concentration.',
      potionGaseousCondition =>
        'Gain Gaseous Form for one hour without Concentration. End early as a Bonus Action.',
      potionGiantStrengthCondition =>
        'Set Strength to the chosen giant type for one hour if that score is higher than your normal Strength.',
      potionClairvoyanceCondition =>
        'Create a sensor at a confirmed location within one mile for ten minutes without Concentration. Switch its sense as a Bonus Action.',
      potionMindReadingCondition =>
        'Gain Detect Thoughts for ten minutes without Concentration (DC 13).',
      _ => null,
    };
    final healing = DiceExpression.tryParse(details.healingFormula ?? '');
    if (!heroism &&
        !resistancePotion &&
        !poison &&
        !friendship &&
        !longevity &&
        utilityPotion == null &&
        healing == null) {
      return;
    }
    final mode = currentMode;
    final round = combatRound;
    bool canUse() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        !item.isDepleted &&
        characterState.canConcentrate &&
        (!friendship || !characterState.isRaging) &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        (mode != CharacterMode.combat ||
            (combatRound == round &&
                !usedCombatActions.contains(CombatActionCost.bonusAction)));
    if (!canUse()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A potion requires an available Bonus Action and the ability to use it.',
          ),
        ),
      );
      return;
    }
    final resistanceType = resistancePotion
        ? await chooseMagicResistanceType()
        : null;
    final giantStrengthScore = utilityPotion == potionGiantStrengthCondition
        ? await chooseGiantStrengthScore()
        : null;
    if (!mounted ||
        !canUse() ||
        (resistancePotion && resistanceType == null) ||
        (utilityPotion == potionGiantStrengthCondition &&
            giantStrengthScore == null)) {
      return;
    }
    final recipient = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.name),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              resistancePotion
                  ? 'Gain Resistance to $resistanceType damage for 1 hour.'
                  : heroism
                  ? 'Gain 10 Temporary HP and the effects of Bless for 1 hour without Concentration.'
                  : poison
                  ? 'Take 4d6 Poison damage, then make a DC 13 Constitution save or become Poisoned for one hour.'
                  : friendship
                  ? 'Cast level-3 Animal Friendship. Up to three visible Beasts within 30 feet make DC 13 Wisdom saves or become Charmed for 24 hours.'
                  : longevity
                  ? 'Reduce your physical age by 1d6 + 6 years, to a minimum of 13. Each previous dose adds a cumulative 10% chance to age instead.'
                  : utilityGuidance ?? 'Recover ${healing!.notation} HP.',
            ),
            const SizedBox(height: 8),
            const Text(
              'Consume one potion and spend a Bonus Action. Confirm the recipient at the table.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Administer to another'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Drink potion'),
          ),
        ],
      ),
    );
    if (!mounted || recipient == null || !canUse()) return;
    String? location;
    String? sense;
    String? thoughts;
    int? age;
    int? previousDoses;
    if (recipient && utilityPotion == potionClairvoyanceCondition) {
      location = await enterAttackTarget(
        'Clairvoyance sensor',
        description: 'Confirm a familiar or obvious location within one mile.',
      );
      if (!mounted || location == null || location.isEmpty || !canUse()) return;
      sense = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Clairvoyance · Sense'),
          children: [
            for (final choice in ['Seeing', 'Hearing'])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, choice),
                child: Text(choice),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || sense == null || !canUse()) return;
    } else if (recipient && utilityPotion == potionMindReadingCondition) {
      thoughts = await chooseThoughtsEffect();
      if (!mounted || thoughts == null || !canUse()) return;
    } else if (recipient && longevity) {
      age = await showDialog<int>(
        context: context,
        builder: (context) => StatEditDialog(
          initialValue:
              int.tryParse(character.biography.valueOf(BiographyField.age)) ??
              18,
          title: 'Confirm current physical age (years)',
        ),
      );
      if (!mounted || age == null || !canUse()) return;
      previousDoses = await showDialog<int>(
        context: context,
        builder: (context) => StatEditDialog(
          initialValue: characterState.longevityPotionUses,
          title: 'Confirm previous Longevity potions consumed',
          allowZero: true,
        ),
      );
      if (!mounted || previousDoses == null || !canUse()) return;
    }
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    } else {
      clearNightSpiritInvisibility();
    }
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        quantity: item.quantity - 1,
        magicItemDetails: details,
      ),
    );
    if (resistanceType != null) {
      if (recipient) {
        final condition = '$potionResistancePrefix$resistanceType';
        updateCharacterState(
          characterState.copyWith(
            activeConditions: {...characterState.activeConditions, condition},
            conditionTurns: {...characterState.conditionTurns, condition: 600},
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.health,
        'Potion of Resistance used',
        detail:
            'Resistance to $resistanceType for one hour · ${recipient ? 'Self' : 'confirmed recipient'}.',
      );
    } else if (poison) {
      await resolvePoisonPotion(recipient);
    } else if (friendship) {
      if (recipient) {
        endSelfOffensiveEffects('You cast Animal Friendship from a potion.');
      }
      recordSessionEvent(
        SessionEventType.combat,
        'Potion of Animal Friendship · Level 3',
        detail:
            '${recipient ? 'You' : 'Confirmed recipient'} cast the spell. Confirm up to three visible Beasts within 30 feet. DC 13 Wisdom save per target; Charmed on a failure for 24 hours or until the caster or an ally damages the Beast. No spell slot expended.',
      );
    } else if (longevity) {
      if (age != null) {
        final uses = previousDoses!;
        final risk = math.min(100, uses * 10);
        final percentile = risk == 0 ? null : diceRoller.rollDie(100);
        final change = diceRoller.rollDie(6) + 6;
        final older = percentile != null && percentile <= risk;
        final nextAge = older ? age + change : math.max(13, age - change);
        saveCharacterBiography(
          CharacterBiography({
            ...character.biography.values,
            BiographyField.age: '$nextAge',
          }),
        );
        updateCharacterState(
          characterState.copyWith(longevityPotionUses: uses + 1),
        );
        recordSessionEvent(
          SessionEventType.inventory,
          'Potion of Longevity · Age $nextAge',
          detail:
              '$age → $nextAge years. Change rolled: $change years. Reversal chance: $risk%${percentile == null ? '' : ' · d100 $percentile'}.',
        );
      } else {
        recordSessionEvent(
          SessionEventType.inventory,
          'Potion of Longevity administered',
          detail:
              'Confirm the recipient’s prior doses and current physical age, then resolve 1d6 + 6 years with cumulative reversal chance at the table.',
        );
      }
    } else if (utilityPotion != null) {
      final duration = switch (utilityPotion) {
        potionSpeedCondition || potionInvulnerabilityCondition => 10,
        potionVitalityCondition || potionWaterBreathingCondition => 14400,
        potionGrowthCondition ||
        potionClairvoyanceCondition ||
        potionMindReadingCondition => 100,
        potionDiminutionCondition => 600 * diceRoller.rollDie(4),
        _ => 600,
      };
      if (recipient) {
        final conditions = {...characterState.activeConditions, utilityPotion};
        final timers = {
          ...characterState.conditionTurns,
          utilityPotion: duration,
        };
        if (utilityPotion == potionMindReadingCondition) {
          conditions.remove(potionThoughtsReadThisTurn);
          timers.remove(potionThoughtsReadThisTurn);
          if (thoughts?.startsWith('Read · ') == true &&
              mode == CharacterMode.combat) {
            conditions.add(potionThoughtsReadThisTurn);
            timers[potionThoughtsReadThisTurn] = 1;
          }
        }
        if (utilityPotion == potionVitalityCondition) {
          conditions.remove('Poisoned');
          timers.remove('Poisoned');
        } else if (utilityPotion == potionGrowthCondition) {
          conditions.remove(potionDiminutionCondition);
          timers.remove(potionDiminutionCondition);
        } else if (utilityPotion == potionDiminutionCondition) {
          conditions.remove(potionGrowthCondition);
          timers.remove(potionGrowthCondition);
        }
        updateCharacterState(
          characterState.copyWith(
            exhaustionLevel: utilityPotion == potionVitalityCondition
                ? 0
                : null,
            potionSizeWeaponIds:
                utilityPotion == potionGrowthCondition ||
                    utilityPotion == potionDiminutionCondition
                ? {for (final weapon in character.weapons) weapon.id}
                : null,
            giantStrengthPotionScore: giantStrengthScore,
            potionClairvoyanceLocation: location,
            potionClairvoyanceSense: sense,
            potionThoughtsTarget: thoughts,
            activeConditions: conditions,
            conditionTurns: timers,
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.health,
        '${item.name} used',
        detail:
            '$utilityGuidance ${giantStrengthScore == null ? '' : 'Strength $giantStrengthScore. '}${recipient ? 'Self' : 'Confirmed recipient'}. Duration: $duration turns.',
      );
    } else if (heroism) {
      if (recipient) {
        final state = characterState;
        final ownsTemporaryHp = state.hasTimedCondition(
          potionHeroismTemporaryHpCondition,
        );
        final grantTemporary = state.temporaryHp < 10 || ownsTemporaryHp;
        updateCharacterState(
          state.copyWith(
            temporaryHp: grantTemporary ? 10 : state.temporaryHp,
            renewPotionHeroismTemporaryHp: grantTemporary,
            activeConditions: {
              ...state.activeConditions,
              potionHeroismCondition,
              if (grantTemporary) potionHeroismTemporaryHpCondition,
            },
            conditionTurns: {
              ...state.conditionTurns,
              potionHeroismCondition: 600,
              if (grantTemporary) potionHeroismTemporaryHpCondition: 600,
            },
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.health,
        'Potion of Heroism used',
        detail: recipient
            ? 'Bless effect for one hour and up to 10 Temporary HP. No Concentration.'
            : 'Apply the one-hour Bless and Temporary HP effects to the confirmed recipient.',
      );
    } else {
      final formula = healing!;
      final total = recipient && selfBeaconOfHope
          ? formula.diceCount * formula.dieSides + formula.modifier
          : formula.roll(item.name, diceRoller).total;
      final restored = recipient
          ? total.clamp(0, characterState.maxHp - characterState.currentHp)
          : 0;
      if (recipient) {
        updateCharacterState(
          characterState.copyWith(
            currentHp: characterState.currentHp + restored,
          ),
        );
      }
      recordSessionEvent(
        SessionEventType.health,
        '${item.name} · $total HP',
        detail: recipient
            ? '$restored HP recovered; one potion consumed.'
            : 'Apply $total HP to the confirmed recipient; one potion consumed.',
      );
    }
  }

  Future<void> resolvePoisonPotion(bool self) async {
    final damage = const DiceExpression(
      diceCount: 4,
      dieSides: 6,
    ).roll('Potion of Poison', diceRoller);
    addRollNotice(
      title: 'Potion of Poison · Damage',
      calculation: '4d6 · ${damage.dice.join(' + ')}',
      total: damage.total,
      tone: RollNoticeTone.damage,
      detail: self
          ? 'Apply Poison damage to you.'
          : 'Apply Poison damage to the confirmed recipient; DC 13 Constitution save or Poisoned for one hour.',
    );
    if (!self) return;
    await applyDirectSelfDamage(damage.total, IncomingDamageType.poison);
    if (!mounted) return;
    const dc = 13;
    final save = characterForPhysicalChecks.savingThrowFor(
      Ability.constitution,
    );
    final advantage =
        characterState.hasPoisonProtection ||
        hasActiveMagicItem('periapt of health') ||
        selfGaseous ||
        speciesSaveBenefit(character.origin?.speciesId)?.$2 == 'Poisoned';
    final mode = prospectiveD20Mode(hasAdvantage: advantage);
    var roll = rollCheck(
      'Potion of Poison · Constitution save',
      save.modifier,
      savingThrow: true,
      checkAbility: Ability.constitution,
      hasAdvantage: advantage,
      describe: (roll) => 'DC $dc · ${roll.total >= dc ? 'Passed' : 'Failed'}',
    );
    if (roll.total < dc) {
      roll = await rerollWithDisciplinedSurvivor(
        roll,
        mode,
        knownFailure: true,
      );
      if (!mounted) return;
      final indomitable = resourceWithId(indomitableResourceId);
      final fighterLevel = character.levelInClass('Fighter');
      if (roll.total < dc &&
          fighterLevel >= 9 &&
          indomitable != null &&
          remainingUses(indomitable) > 0) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Indomitable'),
            content: Text(
              'Failed save against DC $dc. Spend one use to reroll with +$fighterLevel?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep Result'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Reroll Failed Save'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (confirmed == true && spendCastResource(indomitable.id)) {
          roll = rollCheck(
            'Potion of Poison · Indomitable',
            save.modifier + fighterLevel,
            savingThrow: true,
            checkAbility: Ability.constitution,
            modeOverride: mode,
            allowLucky: false,
          );
        }
      }
      roll = await boostFailedSaveWithDarkLuck(roll, dc: dc);
    }
    if (!mounted || roll.total >= dc) return;
    final alreadyPoisoned = characterState.activeConditions.contains(
      'Poisoned',
    );
    final existingDuration = characterState.conditionTurns['Poisoned'];
    final potionOwnsDuration =
        !alreadyPoisoned ||
        (existingDuration != null && existingDuration <= 600);
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {
          ...characterState.activeConditions,
          'Poisoned',
          if (potionOwnsDuration) poisonPotionCondition,
        },
        conditionTurns: {
          ...characterState.conditionTurns,
          if (potionOwnsDuration) ...{
            'Poisoned': 600,
            poisonPotionCondition: 600,
          },
        },
      ),
    );
    recordSessionEvent(
      SessionEventType.health,
      'Potion of Poison · Failed save',
      detail:
          'Poisoned for one hour unless an applicable protection prevents the condition.',
    );
  }

  Future<void> managePotionHeroism() async {
    if (!characterState.hasTimedCondition(potionHeroismCondition)) return;
    await advancePotionTimers('Potion of Heroism', const [
      potionHeroismCondition,
      potionHeroismTemporaryHpCondition,
    ]);
  }

  Future<void> managePotionResistance() => advancePotionTimers(
    'Potion of Resistance',
    characterState.activeConditions
        .where((condition) => condition.startsWith(potionResistancePrefix))
        .toList(),
  );

  Future<void> manageUtilityPotions() => advancePotionTimers(
    'Timed potions',
    [
      ...utilityPotionConditions,
      potionThoughtsReadThisTurn,
    ].where(characterState.hasTimedCondition).toList(),
  );

  Future<void> switchPotionClairvoyanceSense() async {
    final state = characterState;
    final mode = currentMode;
    final round = combatRound;
    final next = state.potionClairvoyanceSense == 'Seeing'
        ? 'Hearing'
        : 'Seeing';
    bool canSwitch() =>
        state.hasEffectiveTimedSpellCondition(potionClairvoyanceCondition) &&
        state.canConcentrate &&
        identical(state, characterState) &&
        mode == currentMode &&
        round == combatRound &&
        (mode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canSwitch()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Potion of Clairvoyance'),
        content: Text(
          '${state.potionClairvoyanceSense} at ${state.potionClairvoyanceLocation}. Switch to $next using a Bonus Action?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Switch to $next'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canSwitch()) return;
    if (mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    }
    updateCharacterState(
      characterState.copyWith(potionClairvoyanceSense: next),
    );
    recordSessionEvent(SessionEventType.combat, 'Clairvoyance potion · $next');
  }

  Future<void> managePotionThoughts() async {
    final state = characterState;
    final target = state.potionThoughtsTarget;
    final mode = currentMode;
    final round = combatRound;
    bool valid() =>
        mounted &&
        identical(state, characterState) &&
        state.hasEffectiveTimedSpellCondition(potionMindReadingCondition) &&
        mode == currentMode &&
        round == combatRound;
    bool canAct() =>
        valid() &&
        state.canConcentrate &&
        (mode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.action));
    if (!valid()) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Potion of Mind Reading · DC 13'),
        children: [
          if (target != null)
            Padding(padding: const EdgeInsets.all(16), child: Text(target)),
          SimpleDialogOption(
            onPressed: canAct()
                ? () => Navigator.pop(context, 'thoughts')
                : null,
            child: const Text('Sense or read thoughts · Magic action'),
          ),
          if (target?.startsWith('Read · ') == true)
            SimpleDialogOption(
              onPressed:
                  canAct() &&
                      !state.hasTimedCondition(potionThoughtsReadThisTurn)
                  ? () => Navigator.pop(context, 'probe')
                  : null,
              child: const Text('Probe deeper · Magic action'),
            ),
          if (target?.startsWith('Probed · ') == true)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'escape'),
              child: const Text('Target attempts Arcana check'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!valid() || choice == null) return;
    if (choice == 'thoughts') {
      final effect = await chooseThoughtsEffect();
      if (!canAct() || effect == null) return;
      if (mode == CharacterMode.combat) {
        setCombatActionUsed(CombatActionCost.action, true);
      }
      final conditions = {...characterState.activeConditions}
        ..remove(potionThoughtsReadThisTurn);
      final timers = {...characterState.conditionTurns}
        ..remove(potionThoughtsReadThisTurn);
      if (effect.startsWith('Read · ') && mode == CharacterMode.combat) {
        conditions.add(potionThoughtsReadThisTurn);
        timers[potionThoughtsReadThisTurn] = 1;
      }
      updateCharacterState(
        characterState.copyWith(
          potionThoughtsTarget: effect,
          activeConditions: conditions,
          conditionTurns: timers,
        ),
      );
      recordSessionEvent(
        SessionEventType.combat,
        'Mind Reading potion · $effect',
      );
      return;
    }
    final escape = choice == 'escape';
    final name = target!.substring((escape ? 'Probed · ' : 'Read · ').length);
    if (!mounted) return;
    final success = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          escape
              ? 'Mind Reading · Arcana check'
              : 'Mind Reading · Probe deeper',
        ),
        content: Text(
          escape
              ? 'Confirm $name spends an action on a DC 13 Intelligence (Arcana) check. A success ends the potion effect.'
              : 'Confirm this is your next turn after reading $name. It makes a DC 13 Wisdom saving throw and knows you are probing. A success ends the potion effect.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Failed'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Succeeded'),
          ),
        ],
      ),
    );
    if (!valid() || success == null || (!escape && !canAct())) return;
    if (!escape && mode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.action, true);
    }
    if (success) {
      updateCharacterState(
        characterState.copyWith(
          activeConditions: {...characterState.activeConditions}
            ..removeAll({
              potionMindReadingCondition,
              potionThoughtsReadThisTurn,
            }),
          conditionTurns: {...characterState.conditionTurns}
            ..remove(potionMindReadingCondition)
            ..remove(potionThoughtsReadThisTurn),
        ),
      );
    } else if (!escape) {
      updateCharacterState(
        characterState.copyWith(potionThoughtsTarget: 'Probed · $name'),
      );
    }
    recordSessionEvent(
      SessionEventType.combat,
      'Mind Reading potion · ${escape ? 'Arcana check' : 'Wisdom save'}',
      detail:
          '$name · ${success
              ? 'Succeeded; potion effect ended.'
              : escape
              ? 'Failed; probing continues.'
              : 'Failed; confirm the target’s reasoning and emotions at the table.'}',
    );
  }

  Future<void> endGaseousPotion() async {
    bool canEnd() =>
        characterState.hasEffectiveTimedSpellCondition(
          potionGaseousCondition,
        ) &&
        characterState.canConcentrate &&
        (currentMode != CharacterMode.combat ||
            !usedCombatActions.contains(CombatActionCost.bonusAction));
    if (!canEnd()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Gaseous Form'),
        content: const Text(
          'Confirm you return to normal form and spend a Bonus Action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End form'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !canEnd()) return;
    if (currentMode == CharacterMode.combat) {
      setCombatActionUsed(CombatActionCost.bonusAction, true);
    }
    updateCharacterState(
      characterState.copyWith(
        activeConditions: {...characterState.activeConditions}
          ..remove(potionGaseousCondition),
        conditionTurns: {...characterState.conditionTurns}
          ..remove(potionGaseousCondition),
      ),
    );
    recordSessionEvent(SessionEventType.combat, 'Potion of Gaseous Form ended');
  }

  Future<void> restorePotionWeaponSize() async {
    final state = characterState;
    final weaponId = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Weapon returned to normal size'),
        children: [
          for (final weapon in character.weapons.where(
            (weapon) => state.potionSizeWeaponIds.contains(weapon.id),
          ))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, weapon.id),
              child: Text(weapon.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || weaponId == null || !identical(state, characterState)) {
      return;
    }
    updateCharacterState(
      state.copyWith(
        potionSizeWeaponIds: state.potionSizeWeaponIds.difference({weaponId}),
      ),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      'Weapon returned to normal size',
    );
  }

  Future<void> advancePotionTimers(String title, List<String> effects) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) =>
          StatEditDialog(initialValue: 1, title: 'Minutes elapsed · $title'),
    );
    if (!mounted ||
        minutes == null ||
        !effects.any(characterState.hasTimedCondition)) {
      return;
    }
    final state = characterState;
    final elapsed = minutes.clamp(0, 1440) * 10;
    final conditions = {...state.activeConditions};
    final timers = {...state.conditionTurns};
    for (final effect in effects) {
      final remaining = (timers[effect] ?? 0) - elapsed;
      if (remaining > 0) {
        timers[effect] = remaining;
      } else {
        timers.remove(effect);
        conditions.remove(effect);
      }
    }
    updateCharacterState(
      state.copyWith(activeConditions: conditions, conditionTurns: timers),
    );
    recordSessionEvent(
      SessionEventType.health,
      '$title · Time advanced',
      detail: '$minutes minutes confirmed.',
    );
  }
}
