import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';
import 'package:whetstone/models/weapon.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  testWidgets(
    'True Strike substitutes the casting ability and rolls a separate Radiant rider',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'True Strike',
        id: 'true-strike',
        castingAbility: Ability.charisma,
      );
      final base = seedCharacters.first;
      final character = base.copyWith(
        characterClass: 'Warlock',
        level: 5,
        abilityScores: {
          ...base.abilityScores,
          Ability.strength: 12,
          Ability.charisma: 18,
        },
        spells: [spell],
        features: [
          ...base.features,
          WarlockInvocation.agonizingBlast.forCantrip(spell),
          WarlockInvocation.repellingBlast.forCantrip(spell),
        ],
        weapons: const [
          Weapon(
            id: 'sword',
            name: 'Longsword',
            attackModifier: 4,
            damage: '1d8 + 1',
            damageFormula: '1d8 + 1',
            versatileDamageFormula: '1d10 + 1',
            damageType: 'Slashing',
            usesStrength: true,
          ),
        ],
        resources: spellSlotsForClass('Warlock', 5),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([20, 3, 4, 2, 5]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      Future<void> startCast() async {
        await helpers.tap(tester, find.text(spell.name).first);
        await helpers.tap(tester, find.text('Cast'));
      }

      await startCast();
      await helpers.tap(tester, find.text('Cancel'));
      expect(session.usedCombatActions, isEmpty);
      expect(dice.index, 0);

      await startCast();
      await helpers.tap(tester, find.text('Longsword · Two hands'));
      expect(
        session.timeline.first.title,
        'True Strike · Longsword Attack: 27',
      );
      await helpers.tap(tester, find.text('Hit · Slashing'));
      await helpers.tap(tester, find.text('Push up to 10 feet'));
      expect(session.timeline.first.title, 'Repelling Blast');
      final damage = session.timeline.singleWhere(
        (event) => event.title.startsWith('True Strike Damage:'),
      );
      expect(damage.title, 'True Strike Damage: 22');
      expect(damage.detail, contains('15 Slashing + 7 Radiant'));
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(session.attackActionAttacksRemaining, 0);
      expect(dice.index, 5);
      expect(character.weapons.single.damageFormula, '1d8 + 1');
      final restored = CharacterSession.fromJson(session.toJson());
      expect(restored.usedCombatActions, {CombatActionCost.action});
    },
  );
}
