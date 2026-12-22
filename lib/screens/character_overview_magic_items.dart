part of 'character_overview.dart';

extension _MagicItemActions on _CharacterOverviewState {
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
          !details.applyPassiveBonuses ||
          (details.requiresAttunement && !details.attuned) ||
          !seen.add(item.normalizedEquipmentName)) {
        continue;
      }
      yield item;
    }
  }

  Iterable<MagicItemDetails> get activeMagicItemPassives =>
      activeMagicItems.map((item) => item.magicItemDetails!);

  bool get magicItemInitiativeAdvantage =>
      activeMagicItems.any((item) => item.hasReadinessEffect);

  bool get magicItemPerceptionAdvantage => activeMagicItems.any(
    (item) => item.normalizedEquipmentName == 'sentinel shield',
  );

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
    if (item.category == ItemCategory.consumable &&
        (details.healingFormula != null ||
            item.name.toLowerCase() == 'potion of heroism')) {
      await usePotion(item);
      return;
    }
    final singleItem = item.quantity == 1 || !item.requiresSeparateMagicItem;
    bool canActivate() =>
        singleItem &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive &&
        (!details.requiresAttunement || details.attuned) &&
        (details.maximumCharges == 0
            ? details.useReminder != null || details.useActionCost != null
            : details.currentCharges > 0);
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
            if (item.canLinkMagicWeapon)
              Text(
                'Weapon bonuses · Attack ${details.attackBonus}, damage ${details.damageBonus} · ${character.weapons.where((weapon) => weapon.id == item.linkedWeaponId).firstOrNull?.name ?? 'No weapon linked'}',
              ),
            if (details.maximumCharges > 0)
              Text(
                '${details.currentCharges}/${details.maximumCharges} charges',
              ),
            if (!singleItem)
              const Text(
                'Track charge and attunement state on individual items.',
              ),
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
          if (item.canLinkMagicWeapon && item.linkedWeaponId != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'unlink'),
              child: const Text('Unlink weapon'),
            ),
          if (details.hasPassiveBonuses ||
              item.hasReadinessEffect ||
              (item.canLinkMagicWeapon && item.linkedWeaponId != null))
            TextButton(
              onPressed:
                  details.applyPassiveBonuses ||
                      (singleItem &&
                          (!details.requiresAttunement || details.attuned))
                  ? () => Navigator.pop(context, 'passives')
                  : null,
              child: Text(
                details.applyPassiveBonuses
                    ? 'Disable passive bonuses'
                    : 'Enable passive bonuses',
              ),
            ),
          if (singleItem && details.maximumCharges > 0) ...[
            if (details.rechargeTrigger == 'dawn' &&
                details.currentCharges < details.maximumCharges)
              TextButton(
                onPressed: () => Navigator.pop(context, 'dawn'),
                child: const Text('Record dawn recharge'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'edit'),
              child: const Text('Adjust charges'),
            ),
          ],
          if (details.maximumCharges > 0 ||
              details.useReminder != null ||
              details.useActionCost != null)
            FilledButton(
              onPressed: canActivate()
                  ? () => Navigator.pop(context, 'use')
                  : null,
              child: Text(
                details.maximumCharges > 0 ? 'Use charges' : 'Use property',
              ),
            ),
        ],
      ),
    );
    if (!mounted || !stillCarried() || choice == null) return;
    if (choice == 'attune') {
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
          magicItemDetails: details.copyWith(applyPassiveBonuses: enable),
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
      final recovered =
          formula?.roll(item.name, diceRoller).total ?? details.rechargeAmount;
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
          magicItemDetails: details.copyWith(currentCharges: amount),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · Dawn recharge',
        detail:
            '${details.currentCharges} → $amount ($recovered rolled or granted)',
      );
    } else if (choice == 'use' && canActivate()) {
      await activateMagicItem(item);
    }
  }

  Future<void> activateMagicItem(InventoryItem item) async {
    final details = item.magicItemDetails!;
    final mode = currentMode;
    final round = combatRound;
    bool canUse() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        (mode != CharacterMode.combat || combatRound == round) &&
        characterState.canConcentrate &&
        !cloudMovementOnly &&
        !characterState.antimagicFieldActive;
    final cost = details.maximumCharges > 0
        ? await showDialog<int>(
            context: context,
            builder: (_) => const StatEditDialog(
              initialValue: 1,
              title: 'Charges for this property',
            ),
          )
        : 0;
    if (!mounted ||
        !canUse() ||
        cost == null ||
        cost < 0 ||
        cost > details.currentCharges) {
      return;
    }
    final printedAction = CombatActionCost.values
        .where((action) => action.name == details.useActionCost)
        .firstOrNull;
    final availableActions = printedAction == null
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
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
    updateInventory(
      () => inventory[inventory.indexOf(item)] = item.copyWith(
        quantity:
            item.category == ItemCategory.consumable &&
                details.maximumCharges == 0
            ? item.quantity - 1
            : item.quantity,
        magicItemDetails: details.copyWith(
          currentCharges: details.currentCharges - spent,
        ),
      ),
    );
    recordSessionEvent(
      SessionEventType.inventory,
      '${item.name} activated',
      detail:
          '${trackedCost?.label ?? 'No action'} · $spent charges spent'
          '${item.category == ItemCategory.consumable && details.maximumCharges == 0 ? ' · One item consumed' : ''}'
          '${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}'
          '${spent > 0 && details.currentCharges == spent ? ' · Final charge spent; resolve any item-specific depletion effects.' : ''}',
    );
  }

  Future<void> usePotion(
    InventoryItem item, {
    MagicItemDetails? recoveredDetails,
  }) async {
    final details = item.magicItemDetails ?? recoveredDetails!;
    final heroism = item.name.trim().toLowerCase() == 'potion of heroism';
    final healing = DiceExpression.tryParse(details.healingFormula ?? '');
    if (!heroism && healing == null) return;
    final mode = currentMode;
    final round = combatRound;
    bool canUse() =>
        mounted &&
        inventory.contains(item) &&
        currentMode == mode &&
        !item.isDepleted &&
        characterState.canConcentrate &&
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
    final recipient = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.name),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              heroism
                  ? 'Gain 10 Temporary HP and the effects of Bless for 1 hour without Concentration.'
                  : 'Recover ${healing!.notation} HP.',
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
    if (heroism) {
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

  Future<void> managePotionHeroism() async {
    if (!characterState.hasTimedCondition(potionHeroismCondition)) return;
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => const StatEditDialog(
        initialValue: 1,
        title: 'Minutes elapsed · Potion of Heroism',
      ),
    );
    if (!mounted ||
        minutes == null ||
        !characterState.hasTimedCondition(potionHeroismCondition)) {
      return;
    }
    final state = characterState;
    final elapsed = minutes.clamp(0, 60) * 10;
    final conditions = {...state.activeConditions};
    final timers = {...state.conditionTurns};
    for (final effect in [
      potionHeroismCondition,
      potionHeroismTemporaryHpCondition,
    ]) {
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
      'Potion of Heroism · Time advanced',
      detail: '$minutes minutes confirmed.',
    );
  }
}
