import 'dart:async';

import 'package:flutter/material.dart';

import '../models/character.dart';
import '../models/character_state.dart';
import '../models/check_roll.dart';
import '../models/epic_boon.dart';
import '../models/currency_purse.dart';
import '../models/inventory_item.dart';
import '../models/journal_entry.dart';
import '../models/skill.dart';
import '../models/rest.dart';
import '../widgets/combat_summary.dart';
import '../widgets/content_add_buttons.dart';
import '../widgets/inventory_section.dart';
import '../widgets/journal_section.dart';
import '../widgets/skill_grid.dart';
import '../widgets/rest_section.dart';

class ExplorationModeView extends StatelessWidget {
  final Character character;
  final CharacterState characterState;
  final int? formArmourClass;
  final int magicItemArmourClassBonus;
  final int defenseStyleBonus;
  final bool magicItemInitiativeAdvantage;
  final int? walkingSpeed;
  final bool matchingClimbAndSwim;
  final bool matchingClimb;
  final int? itemSwimSpeed;
  final Widget? formReferenceCard;
  final Widget? companionCards;
  final ValueChanged<CharacterState> onCharacterStateChanged;
  final ValueChanged<int>? onDamageTaken;
  final Future<int?> Function(int, IncomingDamageType)? adjustIncomingDamage;
  final FutureOr<CharacterState> Function(CharacterState, int)? resolveDamage;
  final List<InventoryItem> inventory;
  final VoidCallback? onManagePurse;
  final VoidCallback onBeginCombat;
  final VoidCallback? onRecordFall;
  final VoidCallback? onWholenessOfBody;
  final VoidCallback? onTireless;
  final bool tirelessAvailable;
  final VoidCallback? onMonkDefense;
  final VoidCallback? onBarbarianDefense;
  final VoidCallback? onDraconicDefense;
  final VoidCallback? onDraconicHp;
  final VoidCallback? onElementalAffinity;
  final VoidCallback? onArcaneRecovery;
  final VoidCallback? onMemorizeSpell;
  final VoidCallback? onMagicalCunning;
  final VoidCallback? onSlotToSorceryPoints;
  final VoidCallback? onInnateSorcery;
  final VoidCallback? onDragonWings;
  final bool dragonWingsAvailable;
  final VoidCallback? onRestoreDragonWings;
  final bool restoreDragonWingsAvailable;
  final bool innateSorceryAvailable;
  final VoidCallback? onCreateFontSlot;
  final bool createFontSlotAvailable;
  final bool slotToSorceryPointsAvailable;
  final VoidCallback? onRestoreHurlThroughHell;
  final bool restoreHurlThroughHellAvailable;
  final VoidCallback? onDarkLuck;
  final bool darkLuckAvailable;
  final VoidCallback? onFiendishResilience;
  final VoidCallback? onDarkOnesBlessing;
  final bool darkOnesBlessingAvailable;
  final bool magicalCunningAvailable;
  final VoidCallback? onBardicInspiration;
  final VoidCallback? onPeerlessSkill;
  final bool peerlessSkillAvailable;
  final bool bardicInspirationAvailable;
  final VoidCallback onAddItemFromLibrary;
  final VoidCallback? onBrowseEquipment;
  final ValueChanged<int>? onManageEquipment;
  final VoidCallback onCreateCustomItem;
  final VoidCallback onRestockItem;
  final ValueChanged<int> onConsumeItem;
  final ValueChanged<int> onEditItem;
  final ValueChanged<SkillCheck> onSkillTap;
  final ValueChanged<RestType> onRestSelected;
  final VoidCallback onAddJournalEntry;
  final ValueChanged<JournalEntry> onJournalEntryTap;
  final ValueChanged<JournalEntry> onJournalEntryLongPress;

  const ExplorationModeView({
    super.key,
    required this.character,
    required this.characterState,
    this.formArmourClass,
    this.magicItemArmourClassBonus = 0,
    this.defenseStyleBonus = 0,
    this.magicItemInitiativeAdvantage = false,
    this.walkingSpeed,
    this.matchingClimbAndSwim = false,
    this.matchingClimb = false,
    this.itemSwimSpeed,
    this.formReferenceCard,
    this.companionCards,
    required this.onCharacterStateChanged,
    this.onDamageTaken,
    this.adjustIncomingDamage,
    this.resolveDamage,
    required this.inventory,
    this.onManagePurse,
    required this.onBeginCombat,
    this.onRecordFall,
    this.onWholenessOfBody,
    this.onTireless,
    this.tirelessAvailable = false,
    this.onMonkDefense,
    this.onBarbarianDefense,
    this.onDraconicDefense,
    this.onDraconicHp,
    this.onElementalAffinity,
    this.onArcaneRecovery,
    this.onMemorizeSpell,
    this.onMagicalCunning,
    this.onSlotToSorceryPoints,
    this.onInnateSorcery,
    this.onDragonWings,
    this.dragonWingsAvailable = false,
    this.onRestoreDragonWings,
    this.restoreDragonWingsAvailable = false,
    this.innateSorceryAvailable = false,
    this.onCreateFontSlot,
    this.createFontSlotAvailable = false,
    this.slotToSorceryPointsAvailable = false,
    this.onRestoreHurlThroughHell,
    this.restoreHurlThroughHellAvailable = false,
    this.onDarkLuck,
    this.darkLuckAvailable = false,
    this.onFiendishResilience,
    this.onDarkOnesBlessing,
    this.darkOnesBlessingAvailable = false,
    this.magicalCunningAvailable = false,
    this.onBardicInspiration,
    this.onPeerlessSkill,
    this.peerlessSkillAvailable = false,
    this.bardicInspirationAvailable = false,
    required this.onAddItemFromLibrary,
    this.onBrowseEquipment,
    this.onManageEquipment,
    required this.onCreateCustomItem,
    required this.onRestockItem,
    required this.onConsumeItem,
    required this.onEditItem,
    required this.onSkillTap,
    required this.onRestSelected,
    required this.onAddJournalEntry,
    required this.onJournalEntryTap,
    required this.onJournalEntryLongPress,
  });

  int get totalItemCount {
    return inventory.fold(0, (sum, item) => sum + item.quantity);
  }

  double get totalCarryWeight {
    return inventory.fold(0, (sum, item) => sum + item.totalWeight);
  }

  List<InventoryItem> itemsIn(ItemCategory category) {
    return inventory
        .where(
          (item) =>
              item.category == category &&
              (onManagePurse == null || CoinDenomination.forItem(item) == null),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final purse = CurrencyPurse.fromInventory(inventory);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Level ${character.level} ${character.characterClass}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          CombatSummary(
            characterState: characterState,
            formArmourClass: formArmourClass,
            magicArmourClass: characterState.mageArmorClassFor(character),
            initiativeBonus: character.magicItemAbilityCheckBonus,
            initiativeMode: magicItemInitiativeAdvantage
                ? D20Mode.advantage
                : D20Mode.normal,
            armourClassBonus:
                defenseStyleBonus +
                magicItemArmourClassBonus +
                characterState.concentrationArmourBonusFor(character),
            conditionProtections: (state) =>
                state.conditionProtectionsFor(character),
            magicMovementWard: character.magicItemFreeAction
                ? 'Ring of Free Action'
                : characterState.hasEffectiveTimedSpellCondition(
                    freedomOfMovementCondition,
                  )
                ? 'Freedom of Movement'
                : null,
            magicItemWebImmunity: character.magicItemWebImmunity,
            walkingSpeed: walkingSpeed,
            matchingClimbAndSwim: matchingClimbAndSwim,
            matchingClimb: matchingClimb,
            itemSwimSpeed: itemSwimSpeed,
            needsTypedDamage:
                character.magicItemPoisonImmunity ||
                character.magicItemColdReduction ||
                characterState.resistanceCantripTypeFor(character) != null,
            additionalResistances: characterState.classResistancesFor(
              character,
            ),
            onChanged: onCharacterStateChanged,
            onDamageTaken: onDamageTaken,
            adjustIncomingDamage: adjustIncomingDamage,
            resolveDamage: resolveDamage,
          ),
          for (final guidance in characterState.timedSpellGuidance)
            Text(guidance),
          if (character.level >= 19 &&
              character.epicBoon == EpicBoon.truesight &&
              !characterState.hasEffectiveTimedSpellCondition(
                trueSeeingCondition,
              ))
            const Text('Boon of Truesight · 60 ft.'),
          if (characterState.hasNightSpiritShadowFor(character))
            const Text('Night Spirit · Resistance except Psychic and Radiant.'),
          if (characterState.hasNightSpiritInvisibilityFor(character))
            const Text('Night Spirit · Invisible until your next action.'),
          if (character.level >= 19 &&
              character.epicBoon == EpicBoon.irresistibleOffense)
            const Text(
              'Irresistible Offense · Bludgeoning, Piercing and Slashing damage ignores Resistance.',
            ),
          if (characterState.hasEffectiveTimedSpellCondition(
            darkvisionSpellCondition,
          ))
            const Text('Darkvision spell · 150 ft.'),
          if (characterState.hasEffectiveTimedSpellCondition(
            featherFallCondition,
          ))
            const Text('Feather Fall · Descend up to 60 ft. per round.'),
          if (characterState.hasTimedCondition(seeInvisibilityCondition))
            const Text(
              'See Invisibility · See invisible creatures and objects.',
            ),
          ?formReferenceCard,
          const SizedBox(height: 16),
          if (characterState.windWalkCloud)
            FilledButton.icon(
              onPressed: onBeginCombat,
              icon: const Icon(Icons.shield_outlined),
              label: const Text('Combat'),
            ),
          if (!characterState.windWalkCloud) ...[
            if (onMonkDefense != null)
              OutlinedButton(
                onPressed: onMonkDefense,
                child: const Text('Monk · Unarmored defense and movement'),
              ),
            if (onWholenessOfBody != null)
              OutlinedButton(
                onPressed: onWholenessOfBody,
                child: const Text('Wholeness of Body'),
              ),
            if (onTireless != null)
              OutlinedButton(
                onPressed: tirelessAvailable ? onTireless : null,
                child: const Text('Tireless · Temporary HP'),
              ),
            FilledButton.icon(
              onPressed: onBeginCombat,
              icon: const Icon(Icons.shield_outlined),
              label: const Text('Combat'),
            ),
            if (onRecordFall != null)
              TextButton(
                onPressed: onRecordFall,
                child: const Text('Record a fall'),
              ),
            if (onElementalAffinity != null)
              OutlinedButton(
                onPressed: onElementalAffinity,
                child: Text(
                  'Elemental Affinity · ${character.elementalAffinity?.label ?? 'Choose damage type'}',
                ),
              ),
            if (onDraconicHp != null)
              OutlinedButton(
                onPressed: onDraconicHp,
                child: const Text('Draconic Resilience · HP'),
              ),
            if (onDraconicDefense != null)
              OutlinedButton(
                onPressed: onDraconicDefense,
                child: const Text('Draconic Resilience · Unarmored AC'),
              ),
            if (onDragonWings != null)
              OutlinedButton(
                onPressed: dragonWingsAvailable ? onDragonWings : null,
                child: Text(
                  characterState.activeConditions.contains(dragonWingsCondition)
                      ? 'Dismiss Dragon Wings'
                      : 'Dragon Wings',
                ),
              ),
            if (onRestoreDragonWings != null)
              OutlinedButton(
                onPressed: restoreDragonWingsAvailable
                    ? onRestoreDragonWings
                    : null,
                child: const Text('Dragon Wings · Restore use'),
              ),
            if (characterState.activeConditions.contains(dragonWingsCondition))
              const Text(
                'Dragon Wings · Fly Speed 60 feet · Track elapsed time at the table',
              ),
            if (onInnateSorcery != null)
              OutlinedButton(
                onPressed: innateSorceryAvailable ? onInnateSorcery : null,
                child: Text(
                  character.innateSorceryActive
                      ? 'End Innate Sorcery'
                      : 'Innate Sorcery',
                ),
              ),
            if (character.innateSorceryActive)
              const Text(
                'Innate Sorcery active · Track elapsed time at the table',
              ),
            if (onSlotToSorceryPoints != null)
              OutlinedButton(
                onPressed: slotToSorceryPointsAvailable
                    ? onSlotToSorceryPoints
                    : null,
                child: const Text('Font of Magic · Slot to points'),
              ),
            if (onCreateFontSlot != null)
              OutlinedButton(
                onPressed: createFontSlotAvailable ? onCreateFontSlot : null,
                child: const Text('Font of Magic · Create slot'),
              ),
            if (onMemorizeSpell != null)
              OutlinedButton(
                onPressed: onMemorizeSpell,
                child: const Text('Memorize Spell · After Short Rest'),
              ),
            if (onMagicalCunning != null)
              OutlinedButton(
                onPressed: magicalCunningAvailable ? onMagicalCunning : null,
                child: Text(
                  character.levelInClass('Warlock') >= 20
                      ? 'Eldritch Master · Magical Cunning'
                      : 'Magical Cunning · Pact slots',
                ),
              ),
            if (onRestoreHurlThroughHell != null)
              OutlinedButton(
                onPressed: restoreHurlThroughHellAvailable
                    ? onRestoreHurlThroughHell
                    : null,
                child: const Text('Hurl Through Hell · Restore use'),
              ),
            if (onFiendishResilience != null)
              OutlinedButton(
                onPressed:
                    characterState.fiendishResilienceAvailable &&
                        characterState.canConcentrate
                    ? onFiendishResilience
                    : null,
                child: const Text('Fiendish Resilience · After Rest'),
              ),
            if (onDarkLuck != null)
              OutlinedButton(
                onPressed: darkLuckAvailable ? onDarkLuck : null,
                child: const Text('Dark One’s Own Luck · Last check or save'),
              ),
            if (characterState.fiendishResistance != null)
              Text(
                'Fiendish Resilience: ${characterState.fiendishResistance!.label} Resistance',
              ),
            if (onDarkOnesBlessing != null)
              OutlinedButton(
                onPressed: darkOnesBlessingAvailable
                    ? onDarkOnesBlessing
                    : null,
                child: const Text('Dark One’s Blessing'),
              ),
            if (onBarbarianDefense != null)
              OutlinedButton(
                onPressed: onBarbarianDefense,
                child: const Text('Barbarian · Unarmored Defense'),
              ),
            if (onBardicInspiration != null)
              OutlinedButton(
                onPressed: bardicInspirationAvailable
                    ? onBardicInspiration
                    : null,
                child: const Text('Grant Bardic Inspiration'),
              ),
            if (onPeerlessSkill != null)
              OutlinedButton(
                onPressed: peerlessSkillAvailable ? onPeerlessSkill : null,
                child: const Text('Peerless Skill · Last check or attack'),
              ),
            if (onArcaneRecovery != null)
              OutlinedButton(
                onPressed: onArcaneRecovery,
                child: const Text('Arcane Recovery · After Short Rest'),
              ),
          ],
          const SizedBox(height: 24),
          const Text(
            'Skills',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SkillGrid(character: character, onSkillTap: onSkillTap),
          ?companionCards,
          const SizedBox(height: 24),
          const Text(
            'Inventory',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('${inventory.length} unique items'),
          Text('$totalItemCount items carried'),
          Text('${totalCarryWeight.toStringAsFixed(1)} lb total'),
          if (onManagePurse != null)
            ListTile(
              key: const ValueKey('currency-purse-card'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.paid_outlined),
              title: const Text('Purse'),
              subtitle: Text(
                '${purse.goldValue} · ${purse.weight.toStringAsFixed(2)} lb of coins',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onManagePurse,
            ),
          const SizedBox(height: 12),
          ContentAddButtons(
            libraryKey: 'inventory-library-item',
            customKey: 'inventory-create-item',
            onAddFromLibrary: onAddItemFromLibrary,
            onCreateCustom: onCreateCustomItem,
          ),
          if (onBrowseEquipment != null)
            TextButton.icon(
              key: const ValueKey('inventory-browse-srd'),
              onPressed: onBrowseEquipment,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Browse SRD equipment'),
            ),
          TextButton.icon(
            key: const ValueKey('inventory-restock-item'),
            onPressed: onRestockItem,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Restock or restore an item'),
          ),
          const SizedBox(height: 16),
          InventorySection(
            icon: Icons.description_outlined,
            title: 'Quest Items',
            items: itemsIn(ItemCategory.quest),
            onConsume: onConsumeItem,
            fullInventory: inventory,
            onEdit: onEditItem,
            onManageEquipment: onManageEquipment,
          ),
          InventorySection(
            icon: Icons.local_drink_outlined,
            title: 'Consumables',
            items: itemsIn(ItemCategory.consumable),
            onConsume: onConsumeItem,
            fullInventory: inventory,
            onEdit: onEditItem,
            onManageEquipment: onManageEquipment,
          ),
          InventorySection(
            icon: Icons.shield_outlined,
            title: 'Equipment',
            items: itemsIn(ItemCategory.equipment),
            onConsume: onConsumeItem,
            fullInventory: inventory,
            onEdit: onEditItem,
            onManageEquipment: onManageEquipment,
          ),
          InventorySection(
            icon: Icons.handyman_outlined,
            title: 'Tools',
            items: itemsIn(ItemCategory.tool),
            onConsume: onConsumeItem,
            fullInventory: inventory,
            onEdit: onEditItem,
            onManageEquipment: onManageEquipment,
          ),
          InventorySection(
            icon: Icons.backpack_outlined,
            title: 'General',
            items: itemsIn(ItemCategory.general),
            onConsume: onConsumeItem,
            fullInventory: inventory,
            onEdit: onEditItem,
            onManageEquipment: onManageEquipment,
          ),
          const SizedBox(height: 20),
          JournalSection(
            entries: character.journalEntries,
            onAdd: onAddJournalEntry,
            onTap: onJournalEntryTap,
            onLongPress: onJournalEntryLongPress,
          ),
          const SizedBox(height: 16),
          RestSection(onRestSelected: onRestSelected),
        ],
      ),
    );
  }
}
