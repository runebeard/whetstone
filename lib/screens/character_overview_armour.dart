part of 'character_overview.dart';

extension _ArmourActions on _CharacterOverviewState {
  int get defenseStyleBonus =>
      activeWildShape == null ? character.defenseBonusFor(inventory) : 0;

  int get armourStrengthSpeedPenalty =>
      activeWildShape == null &&
          !magicItemStridingBoots &&
          inventory.any(
            (item) =>
                !item.isDepleted &&
                item.equipped &&
                (item.armourDetails?.strengthRequirement ?? 0) >
                    characterForPhysicalChecks.scoreFor(Ability.strength),
          )
      ? 10
      : 0;

  Future<void> manageInventoryEquipment(int index) async {
    if (index < 0 || index >= inventory.length) return;
    if (inventory[index].isKnownArmour) {
      await manageArmourEquipment(preferred: index);
    } else {
      await manageMagicItem(index);
    }
  }

  Future<void> manageArmourEquipment({int? preferred}) async {
    if (activeWildShape != null) return;
    final reference = await loadBeta5EquipmentReference();
    if (!mounted || activeWildShape != null) return;
    final training = ClassEquipmentTraining.of(character);
    final referenceArmour = {
      for (final item in reference)
        if (item.armourDetails != null)
          item.normalizedEquipmentName: item.armourDetails!,
    };
    final before = [...inventory];
    final available = <int, ArmourDetails>{};
    for (var index = 0; index < before.length; index++) {
      final item = before[index];
      if (item.isDepleted || !item.isKnownArmour) continue;
      final details =
          item.armourDetails ?? referenceArmour[item.armourReferenceName];
      if (details != null) available[index] = details;
    }
    if (available.isEmpty) return;
    final bodyChoices = available.keys.where(
      (index) => !available[index]!.isShield,
    );
    final shieldChoices = available.keys.where(
      (index) => available[index]!.isShield,
    );
    var body =
        bodyChoices.where((index) => before[index].equipped).firstOrNull ?? -1;
    var shield =
        shieldChoices.where((index) => before[index].equipped).firstOrNull ??
        -1;
    if (preferred != null && available.containsKey(preferred)) {
      if (available[preferred]!.isShield) {
        shield = preferred;
      } else {
        body = preferred;
      }
    }
    final dexterity = character.abilityModifierFor(Ability.dexterity);
    final unarmoredOptions = {
      'Normal': 10 + dexterity,
      if (character.levelInClass('Barbarian') > 0)
        'Barbarian Unarmored Defense':
            10 + dexterity + character.abilityModifierFor(Ability.constitution),
      if (character.levelInClass('Monk') > 0)
        'Monk Unarmored Defense':
            10 + dexterity + character.abilityModifierFor(Ability.wisdom),
      if (character.hasDraconicResilience)
        'Draconic Resilience':
            10 + dexterity + character.abilityModifierFor(Ability.charisma),
    };
    var unarmored = 'Normal';
    int? additional = 0;
    final selected = await showDialog<(int, int, int)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final armor = available[body];
          final shieldDetails = available[shield];
          final strengthPenalty =
              (armor?.strengthRequirement ?? 0) >
              characterForPhysicalChecks.scoreFor(Ability.strength);
          final base =
              armor?.wornArmourClass(dexterity) ?? unarmoredOptions[unarmored]!;
          final total =
              base + (shieldDetails?.armourClassBonus ?? 0) + (additional ?? 0);
          final valid =
              additional != null &&
              total > 0 &&
              (body != -1 ||
                  shield == -1 ||
                  unarmored != 'Monk Unarmored Defense');
          return AlertDialog(
            title: const Text('Armor and shield'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirm what you are wearing and resolve any donning or doffing requirements at the table.',
                ),
                DropdownButtonFormField<int>(
                  initialValue: body,
                  decoration: const InputDecoration(labelText: 'Body armor'),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: -1, child: Text('No armor')),
                    for (final index in bodyChoices)
                      DropdownMenuItem(
                        value: index,
                        child: Text(before[index].name),
                      ),
                  ],
                  onChanged: (value) => update(() => body = value ?? -1),
                ),
                DropdownButtonFormField<int>(
                  initialValue: shield,
                  decoration: const InputDecoration(labelText: 'Shield'),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: -1, child: Text('No shield')),
                    for (final index in shieldChoices)
                      DropdownMenuItem(
                        value: index,
                        child: Text(before[index].name),
                      ),
                  ],
                  onChanged: (value) => update(() {
                    shield = value ?? -1;
                    if (shield != -1 && unarmored == 'Monk Unarmored Defense') {
                      unarmored = 'Normal';
                    }
                  }),
                ),
                if (body == -1 && unarmoredOptions.length > 1)
                  DropdownButtonFormField<String>(
                    key: ValueKey(shield == -1),
                    initialValue: unarmored,
                    decoration: const InputDecoration(
                      labelText: 'Unarmored formula',
                    ),
                    isExpanded: true,
                    items: [
                      for (final entry in unarmoredOptions.entries)
                        if (shield == -1 ||
                            entry.key != 'Monk Unarmored Defense')
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text('${entry.key} · AC ${entry.value}'),
                          ),
                    ],
                    onChanged: (value) =>
                        update(() => unarmored = value ?? 'Normal'),
                  ),
                TextFormField(
                  initialValue: '0',
                  decoration: const InputDecoration(
                    labelText: 'Other confirmed AC bonuses',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  onChanged: (value) => update(() {
                    final parsed = int.tryParse(value);
                    additional = parsed != null && parsed.abs() <= 20
                        ? parsed
                        : null;
                  }),
                ),
                const SizedBox(height: 12),
                Text('Armor Class $total'),
                if (armor != null && !training.armour.contains(armor.category))
                  Text(
                    'Class training does not cover ${before[body].name}. Confirm another source of training. Otherwise resolve untrained armor and spellcasting restrictions at the table.',
                  ),
                if (shieldDetails != null &&
                    !training.armour.contains(ArmourCategory.shield))
                  Text(
                    'Confirm shield training from another source before including the +${shieldDetails.armourClassBonus} AC. Select No shield to leave it out.',
                  ),
                if (character.hasDefenseStyle && armor != null)
                  Text(
                    'Defense adds +1 separately · Effective AC ${total + 1} before magic items and spells.',
                  ),
                if (armor?.stealthDisadvantage == true)
                  const Text('Disadvantage on Stealth checks.'),
                if (strengthPenalty)
                  Text(
                    'Strength requirement ${armor!.strengthRequirement} not met. Speed reduced by 10 ft.',
                  ),
                if (armor?.category == ArmourCategory.heavy &&
                    character.levelInClass('Barbarian') > 0)
                  const Text('Heavy armor prevents Rage.'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid
                    ? () => Navigator.pop(context, (body, shield, total))
                    : null,
                child: Text('Apply AC $total'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted ||
        selected == null ||
        activeWildShape != null ||
        inventory.length != before.length ||
        before.indexed.any(
          (entry) => !identical(entry.$2, inventory[entry.$1]),
        )) {
      return;
    }
    applyArmourEquipment(available, selected.$1, selected.$2, selected.$3);
  }
}
