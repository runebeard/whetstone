import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'horde_breaker_test.dart' as horde;
import 'lucky_feat_test.dart' as lucky;
import 'precise_hunter_test.dart' as precise;
import 'support/sequence_dice_roller.dart';

Character extraCharacter(String kind) {
  if (kind == 'Horde Breaker') {
    return horde.hunter(
      level: 17,
      weapon: const Weapon(
        id: 'primary',
        name: 'Extra bow',
        attackModifier: 5,
        damage: '1d8+3',
        damageFormula: '1d8+3',
        category: WeaponCategory.martialRanged,
        ammunitionName: 'Arrows',
      ),
    );
  }
  return precise.ranger().copyWith(
    weapons: [
      Weapon(
        id: 'primary',
        name: kind == 'Cleave' ? 'Greataxe' : 'Handaxe',
        attackModifier: 5,
        damage: '1d6+3',
        damageFormula: '1d6+3',
        mastery: kind == 'Cleave' ? WeaponMastery.cleave : null,
      ),
      if (kind == 'Nick')
        const Weapon(
          id: 'dagger',
          name: 'Dagger',
          attackModifier: 5,
          damage: '1d4+3',
          damageFormula: '1d4+3',
          mastery: WeaponMastery.nick,
        ),
    ],
  );
}

Future<void> start(WidgetTester t, Character c, String kind) async {
  await horde.attack(t, weapon: c.weapons.first);
  if (kind == 'Cleave') {
    await helpers.tap(t, find.text('Hit · Make Cleave Attack'));
  } else if (kind == 'Nick') {
    await helpers.tap(t, find.text('Nick · Dagger'));
  } else {
    await horde.confirm(t);
  }
}

bool extraUsed(CharacterSession s, String kind) => switch (kind) {
  'Cleave' => s.cleaveUsedThisTurn,
  'Nick' => s.nickUsedThisTurn,
  _ => s.hordeBreakerUsedThisTurn,
};

CharacterSession session(Character c) => CharacterSession(
  characterState: precise.markedState(c),
  inventory: [
    if (c.weapons.first.ammunitionName != null)
      const InventoryItem(
        name: 'Arrows',
        quantity: 3,
        weightPerItem: 0,
        category: ItemCategory.consumable,
      ),
  ],
  archivedInventory: [],
  isInCombat: true,
);

void main() {
  for (final kind in ['Cleave', 'Nick', 'Horde Breaker']) {
    testWidgets(
      '$kind another target never inherits the first attack confirmation',
      (t) async {
        final c = extraCharacter(kind);
        var s = session(c);
        final dice = SequenceDiceRoller([8, 18, 6]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await precise.arm(t);
        await start(t, c, kind);
        await helpers.tap(t, find.text('Another target'));
        expect(dice.index, 3);
        expect(s.timeline.first.detail, isNot(contains('Precise Hunter')));
        expect(extraUsed(s, kind), isTrue);
        await helpers.tap(t, find.text('Miss'));
      },
    );
    testWidgets(
      '$kind confirms its own marked target and adds Advantage once',
      (t) async {
        final c = extraCharacter(kind);
        var s = session(c);
        final resources = s.characterState.resourceValues;
        final dice = SequenceDiceRoller([10, 8, 18]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await start(t, c, kind);
        expect(dice.index, 1);
        expect(extraUsed(s, kind), isFalse);
        await helpers.tap(t, find.text('Attack marked creature'));
        expect(dice.index, 3);
        expect(s.timeline.first.detail, contains('Precise Hunter · Ogre'));
        expect(extraUsed(s, kind), isTrue);
        expect(s.characterState.resourceValues, resources);
        expect(s.attackActionAttacksRemaining, 1);
        if (kind == 'Horde Breaker') expect(s.inventory.single.quantity, 1);
        await helpers.tap(t, find.text('Miss'));
        expect(precise.armed(t), isFalse);
      },
    );

    testWidgets(
      '$kind target cancellation preserves its limit and unspent ammunition',
      (t) async {
        final c = extraCharacter(kind);
        var s = session(c);
        final dice = SequenceDiceRoller([10]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await start(t, c, kind);
        await helpers.tap(t, find.text('Cancel extra attack'));
        expect(dice.index, 1);
        expect(extraUsed(s, kind), isFalse);
        expect(s.attackActionAttacksRemaining, 1);
        if (kind == 'Horde Breaker') expect(s.inventory.single.quantity, 2);
        expect(precise.armed(t), isFalse);
      },
    );
  }

  testWidgets(
    'follow-up target selection fits narrow screens with large text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = extraCharacter('Horde Breaker');
      var s = session(c);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: CharacterOverview(
            character: c,
            initialSession: s,
            onCharacterChanged: (_) {},
            onSessionChanged: (v) => s = v,
            diceRoller: SequenceDiceRoller([10]),
          ),
        ),
      );
      await start(t, c, 'Horde Breaker');
      await helpers.tap(t, find.text('Cancel extra attack'));
      expect(extraUsed(s, 'Horde Breaker'), isFalse);
      expect(s.inventory.single.quantity, 2);
      expect(t.takeException(), isNull);
    },
  );
}
