import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/inventory_item.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'Magic Missile upcast rolls simultaneous automatic hits by dart',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Magic Missile',
        id: 'magic-missile-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 2, 3, 4, 3]);
      await lucky.show(
        tester,
        character,
        session,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(dice.index, 0);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(session.characterState.resourceValues[spellSlotId(1)], 4);
      expect(dice.index, 5);
      expect(session.timeline.first.title, 'Magic Missile Damage: 18');
      expect(session.timeline.first.detail, contains('2, 3, 4, 5, 4'));
      expect(session.timeline.first.detail, contains('Shield'));
    },
  );

  testWidgets('An Eldritch Blast scroll rolls one beam at the scroll bonus', (
    tester,
  ) async {
    const scroll = 'Spell Scroll: Eldritch Blast';
    final character = seedCharacters.first.copyWith(
      characterClass: 'Warlock',
      level: 17,
      spells: [],
      resources: [],
    );
    var session = CharacterSession(
      characterState: CharacterState.fromCharacter(character),
      archivedInventory: [],
      inventory: [
        const InventoryItem(
          name: scroll,
          quantity: 1,
          weightPerItem: 0,
          category: ItemCategory.consumable,
        ),
      ],
    );
    final dice = SequenceDiceRoller([12, 6]);
    await lucky.show(
      tester,
      character,
      session,
      dice,
      (value) => session = value,
    );
    await helpers.tap(tester, find.text(scroll));
    await helpers.tap(tester, find.text('Cast from Scroll'));
    expect(find.text('Eldritch Blast · Beam 1 of 1'), findsOneWidget);
    expect(find.textContaining('Attack total 17'), findsOneWidget);
    await helpers.tap(tester, find.text('Hit · Roll damage'));
    expect(session.inventory.single.quantity, 0);
    expect(
      session.timeline.first.title,
      'Eldritch Blast · Beam 1 of 1 Damage: 6',
    );
    expect(dice.index, 2);
  });

  testWidgets(
    'Upcast Scorching Ray spends one slot and rolls each ray separately',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Scorching Ray',
        id: 'scorching-ray-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 5,
        spells: [spell],
        resources: fullCasterSlots(5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([1, 20, 1, 2, 3, 4, 13, 4, 5, 1]);
      await lucky.show(
        tester,
        character,
        session,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level 3 · 2 remaining'));
      expect(find.text('Scorching Ray · Ray 2 of 4'), findsOneWidget);
      await helpers.tap(tester, find.text('Roll · Normal'));
      expect(find.text('Scorching Ray · Ray 3 of 4'), findsOneWidget);
      await helpers.tap(tester, find.text('Roll · Normal'));
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      expect(find.text('Scorching Ray · Ray 4 of 4'), findsOneWidget);
      await helpers.tap(tester, find.text('Roll · Normal'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.characterState.resourceValues[spellSlotId(3)], 1);
      expect(session.characterState.resourceValues[spellSlotId(2)], 3);
      expect(dice.index, 10);
      final damage = session.timeline.where(
        (event) => event.title.contains(' Damage: '),
      );
      expect(damage.map((event) => event.title), [
        'Scorching Ray · Ray 3 of 4 Damage: 9',
        'Scorching Ray · Ray 2 of 4 Damage: 10',
      ]);
      expect(
        damage.every((event) => event.detail?.contains('Fire') == true),
        isTrue,
      );
    },
  );

  for (final (level, beams) in [(1, 1), (5, 2), (11, 3), (17, 4)]) {
    testWidgets('Eldritch Blast resolves $beams beams at total level $level', (
      tester,
    ) async {
      final spell = beta5ReferenceSpell(
        'Eldritch Blast',
        id: 'eldritch-blast-test',
        castingAbility: Ability.charisma,
      );
      final character = seedCharacters.first.copyWith(
        characterClass: 'Warlock',
        level: level,
        additionalClassLevels: {if (level > 1) 'Fighter': level - 1},
        spells: [spell],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([
        8,
        if (beams >= 2) ...[20, 4, 7],
        if (beams >= 3) 1,
        if (beams >= 4) ...[3, 15, 9],
      ]);
      await lucky.show(
        tester,
        character,
        session,
        dice,
        (value) => session = value,
      );
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      expect(find.text('Eldritch Blast · Beam 1 of $beams'), findsOneWidget);
      await helpers.tap(tester, find.text('Miss'));
      if (beams >= 2) {
        expect(find.text('Eldritch Blast · Beam 2 of $beams'), findsOneWidget);
        await helpers.tap(tester, find.text('Roll · Normal'));
      }
      if (beams >= 3) {
        expect(find.text('Eldritch Blast · Beam 3 of $beams'), findsOneWidget);
        await helpers.tap(tester, find.text('Roll · Normal'));
      }
      if (beams >= 4) {
        expect(find.text('Eldritch Blast · Beam 4 of $beams'), findsOneWidget);
        await helpers.tap(tester, find.text('Roll · Advantage'));
        expect(
          find.textContaining(
            'Attack total ${15 + character.attackModifierFor(spell)!}',
          ),
          findsOneWidget,
        );
        await helpers.tap(tester, find.text('Hit · Roll damage'));
      }
      expect(find.byType(SimpleDialog), findsNothing);
      final snapshot = CharacterSession.fromJson(session.toJson());
      expect(snapshot.usedCombatActions, {CombatActionCost.action});
      final attacks = snapshot.timeline.where(
        (event) => event.title.contains('Attack:'),
      );
      expect(attacks, hasLength(beams));
      final damage = snapshot.timeline.where(
        (event) => event.title.contains(' Damage: '),
      );
      expect(damage.map((event) => event.title), [
        if (beams >= 4) 'Eldritch Blast · Beam 4 of $beams Damage: 9',
        if (beams >= 2) 'Eldritch Blast · Beam 2 of $beams Damage: 11',
      ]);
      expect(dice.index, switch (beams) {
        1 => 1,
        2 => 4,
        3 => 5,
        _ => 8,
      });
    });
  }
}
