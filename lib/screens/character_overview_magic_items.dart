part of 'character_overview.dart';

extension _MagicItemActions on _CharacterOverviewState {
  bool get hasUseMagicDevice =>
      hasFastHands && character.levelInClass('Rogue') >= 13;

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
                child: Text(item.name),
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
    if (index >= 0) await manageMagicItem(index);
  }

  Future<void> manageMagicItem(int index) async {
    if (index < 0 || index >= inventory.length) return;
    final item = inventory[index];
    final details = item.magicItemDetails;
    if (details == null || item.isDepleted) return;
    final singleItem = item.quantity == 1;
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
                          attunedItemCount < attunementLimit)
                  ? () => Navigator.pop(context, 'attune')
                  : null,
              child: Text(details.attuned ? 'End attunement' : 'Attune'),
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
                  attunedItemCount >= attunementLimit))) {
        return;
      }
      updateInventory(
        () => inventory[inventory.indexOf(item)] = item.copyWith(
          magicItemDetails: details.copyWith(attuned: !ending),
        ),
      );
      recordSessionEvent(
        SessionEventType.inventory,
        '${item.name} · ${ending ? 'Attunement ended' : 'Attuned'}',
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
          '${thiefRoll == null ? '' : ' · Use Magic Device d6: $thiefRoll'}'
          '${spent > 0 && details.currentCharges == spent ? ' · Final charge spent; resolve any item-specific depletion effects.' : ''}',
    );
  }
}
