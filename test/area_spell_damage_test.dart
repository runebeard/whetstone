import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/spell_slots.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  for (final (name, tier, slots, diceCount, save, successful, guidance) in [
    ('Burning Hands', 2, 3, 4, Ability.dexterity, false, '15-ft. cone'),
    ('Fireball', 4, 1, 9, Ability.dexterity, true, '20-ft.-radius Sphere'),
    ('Lightning Bolt', 4, 1, 9, Ability.dexterity, true, '100-ft. by 5-ft.'),
    (
      'Shatter',
      3,
      3,
      4,
      Ability.constitution,
      true,
      'Constructs have Disadvantage',
    ),
    ('Thunderwave', 2, 3, 3, Ability.constitution, false, '15-ft. Cube'),
  ]) {
    testWidgets('$name uses the cast tier and confirmed save', (tester) async {
      final spell = beta5ReferenceSpell(
        name,
        id: 'area-test',
        castingAbility: Ability.intelligence,
      ).withPrepared(true);
      final character = seedCharacters.first.copyWith(
        characterClass: 'Wizard',
        level: 7,
        spells: [spell],
        resources: fullCasterSlots(7),
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller(List.filled(diceCount, 3));
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Level $tier · $slots remaining'));
      expect(find.textContaining(guidance), findsOneWidget);
      expect(
        find.textContaining(
          'DC ${character.spellSaveDc(spell)} ${save.label} save',
        ),
        findsOneWidget,
      );
      await helpers.tap(
        tester,
        find.text(successful ? 'Successful save' : 'Failed save'),
      );
      final total = successful ? diceCount * 3 ~/ 2 : diceCount * 3;
      expect(session.timeline.first.title, '$name Damage: $total');
      if (name == 'Thunderwave') {
        expect(
          session.timeline.first.detail,
          contains('Push this failed-save target 10 ft.'),
        );
      }
      expect(
        session.characterState.resourceValues[spellSlotId(tier)],
        slots - 1,
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, diceCount);
    });
  }

  test('Quick Create and older saves use the same Thunderwave damage', () {
    const id = 'whetstone:quick:wizard:spell:thunderwave';
    final spell = originSpell(
      'quick',
      'Thunderwave',
      Ability.intelligence,
      id: id,
    );
    expect(spell.damageFormula, '2d8');
    expect(spell.halfDamageOnSave, isTrue);
    final character = seedCharacters.first.copyWith(spells: [spell]);
    final old = character.toJson();
    final entry = (old['spells'] as List).single as Map<String, Object?>;
    entry.remove('damageFormula');
    entry.remove('damageType');
    entry.remove('rollEffectOnCast');
    entry.remove('halfDamageOnSave');
    expect(Character.fromJson(old).spells.single.damageFormula, '2d8');
  });
}
