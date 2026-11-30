import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/ranger_spells.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/character_state.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'package:whetstone/widgets/hunter_superior_prey_dialog.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'ranger_favored_enemy_test.dart' as marks;
import 'support/sequence_dice_roller.dart';

const control = 'Superior Hunter’s Prey · Second creature';
const confirm = 'Confirmed damage · Apply to second creature';
Character hunter(int level) => marks.ranger(level);
CharacterSession marked(Character c, {bool used = false}) => CharacterSession(
  characterState: CharacterState.fromCharacter(c).copyWith(
    concentrationSpellId: huntersMarkSpellId,
    concentrationTarget: 'Ogre',
    concentrationTurnsRemaining: 600,
  ),
  inventory: [],
  archivedInventory: [],
  isInCombat: true,
  superiorHunterPreyUsedThisTurn: used,
  usedCombatActions: CombatActionCost.values.toSet(),
);
Future<void> open(WidgetTester t) async {
  await marks.concentration(t);
  await helpers.tap(t, find.text(control));
}

Future<void> choose(WidgetTester t, String name) async {
  await t.enterText(
    find.byKey(const ValueKey('superior-hunter-prey-target')),
    name,
  );
  await helpers.tap(t, find.text(confirm));
}

void main() {
  testWidgets('Ranger 11 Fighter 9 uses d6 despite total level 20', (t) async {
    final c = withBuiltInSpellGrants(
      hunter(20).copyWith(additionalClassLevels: {'Fighter': 9}),
    );
    expect(c.levelInClass('Ranger'), 11);
    var s = marked(c);
    await lucky.show(t, c, s, SequenceDiceRoller([4]), (v) => s = v);
    await open(t);
    await choose(t, 'Wolf');
    expect(s.timeline.first.detail, contains('1d6'));
    expect(s.superiorHunterPreyUsedThisTurn, isTrue);
  });

  testWidgets(
    'ordinary mark damage leaves Superior Prey available and ending the mark does not refresh it',
    (t) async {
      final c = hunter(11);
      var s = marked(c);
      final dice = SequenceDiceRoller([4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await marks.concentration(t);
      await helpers.tap(t, find.text('Roll marked-target damage'));
      await helpers.tap(t, find.text('Normal hit · Roll mark damage'));
      expect(s.superiorHunterPreyUsedThisTurn, isFalse);
      await open(t);
      await choose(t, 'Wolf');
      expect(s.superiorHunterPreyUsedThisTurn, isTrue);
      expect(dice.index, 2);
      await marks.concentration(t);
      await helpers.tap(t, find.text('End Concentration'));
      expect(s.characterState.concentrationSpellId, isNull);
      expect(s.superiorHunterPreyUsedThisTurn, isTrue);
      expect(s.usedCombatActions, CombatActionCost.values.toSet());
    },
  );

  test(
    'feature uses Ranger subclass level rather than total character level',
    () {
      for (final (c, expected) in [
        (hunter(10), false),
        (hunter(11), true),
        (hunter(11).copyWith(subclasses: {}), false),
        (hunter(20).copyWith(additionalClassLevels: {'Fighter': 10}), false),
        (hunter(20).copyWith(additionalClassLevels: {'Fighter': 9}), true),
      ]) {
        final updated = withBuiltInSpellGrants(c);
        expect(
          updated.features.any((f) => f.name == 'Superior Hunter’s Prey'),
          expected,
        );
      }
    },
  );

  for (final level in [11, 20]) {
    testWidgets(
      'Ranger $level confirms another creature and spends only its turn use',
      (t) async {
        final c = hunter(level);
        var s = marked(c);
        final dice = SequenceDiceRoller([5]);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await open(t);
        await helpers.tap(t, find.text('Cancel'));
        expect(dice.index, 0);
        expect(s.superiorHunterPreyUsedThisTurn, isFalse);
        await open(t);
        await helpers.tap(t, find.text(confirm));
        expect(find.text('Name the second creature'), findsOneWidget);
        await choose(t, '  OGRE  ');
        expect(find.text('Choose a different creature'), findsOneWidget);
        await choose(t, '  Wolf  ');
        expect(dice.index, 1);
        expect(s.superiorHunterPreyUsedThisTurn, isTrue);
        expect(s.usedCombatActions, CombatActionCost.values.toSet());
        expect(s.characterState.currentHp, 20);
        expect(s.characterState.concentrationTarget, 'Ogre');
        expect(s.characterState.concentrationTurnsRemaining, 600);
        expect(
          s.characterState.resourceValues,
          marked(c).characterState.resourceValues,
        );
        expect(s.timeline.first.title, 'Superior Hunter’s Prey damage: 5');
        expect(s.timeline.first.detail, contains('Force damage to Wolf'));
        expect(s.timeline.first.detail, contains(level == 20 ? '1d10' : '1d6'));
        await marks.concentration(t);
        expect(find.text(control), findsNothing);
        await helpers.tap(t, find.text('Close'));
        s = CharacterSession.fromJson(s.toJson());
        expect(s.superiorHunterPreyUsedThisTurn, isTrue);
        await lucky.show(t, c, s, dice, (v) => s = v);
        await marks.concentration(t);
        expect(find.text(control), findsNothing);
        await helpers.tap(t, find.text('Close'));
        await helpers.tap(t, find.text('Next Turn'));
        expect(s.superiorHunterPreyUsedThisTurn, isFalse);
      },
    );
  }

  testWidgets(
    'confirmed other creature turn refreshes use without restoring actions',
    (t) async {
      final c = hunter(11);
      var s = marked(c, used: true);
      await lucky.show(t, c, s, SequenceDiceRoller([]), (v) => s = v);
      await helpers.tap(t, find.byKey(const ValueKey('hunter-another-turn')));
      await helpers.tap(t, find.text('Cancel'));
      expect(s.superiorHunterPreyUsedThisTurn, isTrue);
      await helpers.tap(t, find.byKey(const ValueKey('hunter-another-turn')));
      await helpers.tap(t, find.text('Different turn confirmed'));
      expect(s.superiorHunterPreyUsedThisTurn, isFalse);
      expect(s.usedCombatActions, CombatActionCost.values.toSet());
      expect(s.characterState.concentrationTarget, 'Ogre');
      await marks.concentration(t);
      expect(find.text(control), findsOneWidget);
    },
  );

  testWidgets(
    'lower-level and non-Hunter marks have no second-creature control',
    (t) async {
      for (final c in [hunter(10), hunter(11).copyWith(subclasses: {})]) {
        await lucky.show(t, c, marked(c), SequenceDiceRoller([]), (_) {});
        await marks.concentration(t);
        expect(find.text(control), findsNothing);
        await helpers.tap(t, find.text('Close'));
      }
    },
  );

  test(
    'portable export retains the independent turn flag and legacy saves default false',
    () {
      final c = hunter(11);
      final document = PortableCharacterDocument(
        character: c,
        session: marked(c, used: true),
      );
      final restored = PortableCharacterDocument.decode(document.encode());
      expect(restored.session.superiorHunterPreyUsedThisTurn, isTrue);
      expect(restored.session.colossusSlayerUsedThisTurn, isFalse);
      expect(restored.session.hordeBreakerUsedThisTurn, isFalse);
      final old = marked(c).toJson()..remove('superiorHunterPreyUsedThisTurn');
      expect(
        CharacterSession.fromJson(old).superiorHunterPreyUsedThisTurn,
        isFalse,
      );
    },
  );

  testWidgets(
    'second-creature confirmation fits narrow screens with larger text',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  showDialog<String>(
                    context: context,
                    builder: (_) =>
                        const HunterSuperiorPreyDialog(markedTarget: 'Ogre'),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(t, find.text('Open'));
      await choose(t, 'Wolf');
      expect(t.takeException(), isNull);
    },
  );
}
