import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/beta5_equipment_reference.dart';
import 'package:whetstone/content/sample_characters.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/models/weapon.dart';
import 'package:whetstone/modes/combat_mode.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const weapon = Weapon(
    id: 'staff-hit',
    name: 'Quarterstaff',
    attackModifier: 2,
    damage: '1d6',
    damageFormula: '1d6',
    damageType: 'bludgeoning',
    usesStrength: true,
  );
  for (final striking in [true, false]) {
    testWidgets(
      'Staff of ${striking ? 'Striking' : 'Withering'} uses charges only on a confirmed linked hit',
      (tester) async {
        final catalog = (await tester.runAsync(loadBeta5EquipmentReference))!;
        final name = striking ? 'Staff of Striking' : 'Staff of Withering';
        final source = catalog.singleWhere((item) => item.name == name);
        final item = source.copyWith(
          magicItemDetails: source.magicItemDetails!.copyWith(
            attuned: true,
            currentCharges: striking ? 2 : 1,
          ),
        );
        final c = seedCharacters.first.copyWith(
          characterClass: 'Fighter',
          level: 1,
          weapons: [weapon],
          initiallyPinnedActionKeys: {weapon.actionKey},
        );
        var s = CharacterSession(
          characterState: CharacterState.fromCharacter(c),
          inventory: [item],
          archivedInventory: [],
          isInCombat: true,
        );
        final dice = SequenceDiceRoller([4, 3, 2, 1]);
        await lucky.show(tester, c, s, dice, (value) => s = value);
        await helpers.tap(tester, find.byTooltip('Magic items'));
        await helpers.tap(tester, find.text(name));
        expect(find.text('Use charges'), findsNothing);
        await helpers.tap(tester, find.text('Link weapon'));
        await helpers.tap(tester, find.text('Quarterstaff').last);
        expect(s.inventory.single.linkedWeaponId, weapon.id);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('damage-attacks-weapon:staff-hit')),
        );
        await helpers.tap(
          tester,
          find.text(striking ? 'Spend 2 charges' : 'Spend 1 charge'),
        );
        expect(
          s.timeline.any(
            (event) =>
                event.title ==
                '$name · ${striking ? 'Force' : 'Necrotic'} damage: 5',
          ),
          isTrue,
        );
        expect(s.usedCombatActions, isEmpty);
        if (striking) {
          expect(s.inventory.single.name, 'Quarterstaff');
          expect(s.inventory.single.magicItemDetails, isNull);
          expect(
            tester
                .widget<CombatModeView>(find.byType(CombatModeView))
                .character
                .weapons
                .single
                .attackModifier,
            2,
          );
          expect(dice.index, 4);
        } else {
          expect(s.inventory.single.magicItemDetails!.currentCharges, 0);
          expect(
            s.timeline.any(
              (event) => event.detail?.contains('DC 15 Constitution') == true,
            ),
            isTrue,
          );
          expect(dice.index, 3);
        }
      },
    );
  }
}
