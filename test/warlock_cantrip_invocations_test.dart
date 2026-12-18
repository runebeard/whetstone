import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/beta5_spell_reference.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/ability.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/screens/character_overview.dart';

import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'quick_create_test.dart' as quick;
import 'quick_warlock_progression_test.dart' as warlock;
import 'support/sequence_dice_roller.dart';

void main() {
  final blast = originSpell(
    'quick',
    'Eldritch Blast',
    Ability.charisma,
    id: 'whetstone:quick:warlock:spell:eldritch-blast',
  );
  final poison = originSpell(
    'quick',
    'Poison Spray',
    Ability.charisma,
    id: 'whetstone:quick:warlock:spell:poison-spray',
  );
  final chill = originSpell(
    'quick',
    'Chill Touch',
    Ability.charisma,
    id: 'whetstone:quick:warlock:spell:chill-touch',
  );
  const agonizing = WarlockInvocation.agonizingBlast;
  const spear = WarlockInvocation.eldritchSpear;
  const repelling = WarlockInvocation.repellingBlast;

  test(
    'Cantrip invocations use distinct slots and persist the exact spell',
    () {
      final base = warlock
          .buildWarlock(2)
          .copyWith(spells: [blast, poison, chill]);
      expect(
        invocationCantripOptions(base, spear),
        containsAll([blast, poison]),
      );
      expect(invocationCantripOptions(base, spear), isNot(contains(chill)));
      final character = base.copyWith(
        features: [
          ...base.features,
          agonizing.forCantrip(blast),
          agonizing.forCantrip(poison),
          spear.forCantrip(blast),
        ],
        warlockInvocationThroughLevel: 2,
      );
      final saved = Character.fromJson(character.toJson());
      expect(selectedWarlockInvocations(saved).length, 3);
      expect(availableWarlockInvocations(saved), isEmpty);
      expect(invocationCantripOptions(saved, agonizing).map((s) => s.id), [
        chill.id,
      ]);
      expect(saved.rangeForSpell(blast), '180 feet');
      final bonus = saved.abilityModifierFor(Ability.charisma);
      expect(saved.damageFormulaFor(blast), '1d10 + $bonus');
      expect(
        saved.damageFormulaFor(blast, applyCantripInvocation: false),
        '1d10',
      );
      expect(saved.damageFormulaFor(chill), '1d10');
      final progressed = saved.copyWith(level: 3);
      final before = selectedWarlockInvocations(progressed).singleWhere(
        (selection) => selection.feature.id == agonizing.forCantrip(poison).id,
      );
      final swapped = replaceSelectedWarlockInvocation(
        progressed,
        before,
        repelling.forCantrip(poison),
      );
      expect(warlockInvocationReplacements(swapped), 0);
      expect(swapped.rangeForSpell(blast), '210 feet');
      expect(hasCantripInvocation(swapped, agonizing, poison), isFalse);
      expect(hasCantripInvocation(swapped, repelling, poison), isTrue);
      expect(hasCantripInvocation(swapped, agonizing, blast), isTrue);
    },
  );

  testWidgets('Profile can bind Agonizing Blast twice to different cantrips', (
    tester,
  ) async {
    var character = warlock
        .buildWarlock(2)
        .copyWith(spells: [blast, poison, chill]);
    var session = lucky.sessionFor(character);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onCharacterChanged: (c) => character = c,
          onSessionChanged: (s) => session = s,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Profile'));
    final choose = find.text('Eldritch Invocations · Choose');
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text(agonizing.label));
    await helpers.tap(tester, find.text(blast.name).last);
    expect(hasCantripInvocation(character, agonizing, blast), isTrue);
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text(agonizing.label));
    expect(
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text(blast.name),
      ),
      findsNothing,
    );
    await helpers.tap(tester, find.text(poison.name).last);
    expect(hasCantripInvocation(character, agonizing, poison), isTrue);
    expect(selectedWarlockInvocations(character).length, 2);
    expect(session.usedCombatActions, isEmpty);
  });

  testWidgets(
    'A recovered Chill Touch cantrip blocks healing and rolls with Agonizing Blast',
    (tester) async {
      final spell = beta5ReferenceSpell(
        'Chill Touch',
        id: 'catalog-chill-touch',
        castingAbility: Ability.charisma,
      );
      final base = warlock.buildWarlock(5);
      final character = base.copyWith(
        spells: [spell],
        features: [
          ...base.features,
          agonizing.forCantrip(spell),
          repelling.forCantrip(spell),
        ],
        initiallyPinnedActionKeys: {spell.actionKey},
      );
      expect(spell.deriveAttackModifier, isTrue);
      final dice = SequenceDiceRoller([12, 3, 4]);
      var session = lucky.sessionFor(character, combat: true);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(
        tester,
        find.text('Hit · Push Large or smaller creature'),
      );
      expect(session.timeline.first.title, 'Chill Touch · Healing blocked');
      expect(session.timeline.first.detail, contains('Repelling Blast'));
      await helpers.tap(tester, find.text(spell.name).first);
      await helpers.tap(tester, find.text('Roll Damage'));
      final bonus = character.abilityModifierFor(Ability.charisma);
      expect(session.timeline.first.title, 'Chill Touch Damage: ${7 + bonus}');
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 3);
    },
  );

  testWidgets(
    'Each Eldritch Blast hit adds Charisma once, including a critical, and can repel',
    (tester) async {
      final base = warlock.buildWarlock(5);
      final character = base.copyWith(
        spells: [blast],
        features: [
          ...base.features,
          agonizing.forCantrip(blast),
          repelling.forCantrip(blast),
        ],
        initiallyPinnedActionKeys: {blast.actionKey},
      );
      var session = lucky.sessionFor(character, combat: true);
      final dice = SequenceDiceRoller([13, 5, 20, 3, 4]);
      await lucky.show(tester, character, session, dice, (s) => session = s);
      await helpers.tap(tester, find.text(blast.name).first);
      await helpers.tap(tester, find.text('Cast'));
      await helpers.tap(tester, find.text('Hit · Roll damage'));
      await helpers.tap(tester, find.text('Push up to 10 feet'));
      await helpers.tap(tester, find.text('Roll · Normal'));
      await helpers.tap(tester, find.text('Skip'));
      final bonus = character.abilityModifierFor(Ability.charisma);
      expect(
        session.timeline
            .where((e) => e.title.contains(' Damage: '))
            .map((e) => e.title),
        [
          'Eldritch Blast · Beam 2 of 2 Damage: ${7 + bonus}',
          'Eldritch Blast · Beam 1 of 2 Damage: ${5 + bonus}',
        ],
      );
      expect(
        session.timeline.where((e) => e.title == 'Repelling Blast'),
        hasLength(1),
      );
      expect(session.usedCombatActions, {CombatActionCost.action});
      expect(dice.index, 5);
    },
  );
}
