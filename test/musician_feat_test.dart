import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/widgets/musician_performance_dialog.dart';
import 'character_origins_test.dart' as origins;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'support/sequence_dice_roller.dart';

Character musician({String feat = 'musician'}) => withOriginGrants(
  origins
      .baseline(
        origins.makeOrigin(
          species: 'human',
          choices: {
            'size': 'Medium',
            'speciesSkill': 'perception',
            'humanFeat': feat,
            'human.training1': 'Flute',
            'human.training2': 'Drum',
            'human.training3': 'Lute',
          },
        ),
      )
      .copyWith(name: 'Aria', proficiencyBonus: 3),
);

Future<void> rest(WidgetTester tester, {bool long = false}) async {
  final label = long ? 'Long Rest' : 'Short Rest';
  await helpers.tap(tester, find.text(label));
  await helpers.tap(tester, find.text('Take $label'));
}

void main() {
  for (final scenario in [
    'zero bonus',
    'no trained instrument',
    'incapacitated',
  ]) {
    testWidgets('$scenario offers no short-rest performance', (tester) async {
      var c = musician();
      if (scenario == 'zero bonus') c = c.copyWith(proficiencyBonus: 0);
      if (scenario == 'no trained instrument') {
        c = c.copyWith(
          origin: origins.makeOrigin(
            species: 'human',
            choices: {'humanFeat': 'musician', 'human.training1': 'Flute case'},
          ),
        );
      }
      var s = lucky.sessionFor(c);
      if (scenario == 'incapacitated') {
        s = CharacterSession(
          inventory: [],
          archivedInventory: [],
          characterState: s.characterState.copyWith(currentHp: 0),
        );
      }
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(tester, find.text('Short Rest'));
      expect(find.textContaining('Offer Musician performance'), findsNothing);
      await helpers.tap(tester, find.text('Close'));
      expect(find.byType(MusicianPerformanceDialog), findsNothing);
      expect(s.timeline, isEmpty);
    });
  }

  testWidgets('class instrument proficiency is eligible for Musician', (
    tester,
  ) async {
    final c = withOriginGrants(
      origins.baseline(
        origins.makeOrigin(
          species: 'human',
          characterClass: 'Bard',
          choices: {
            'humanFeat': 'musician',
            'classTool1': 'Horn',
            'human.training1': 'Flute',
            'human.training2': 'Drum',
            'human.training3': 'Lute',
          },
        ),
      ),
    );
    var s = lucky.sessionFor(c);
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await rest(tester);
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('musician-instrument')),
    );
    await helpers.tap(tester, find.text('Horn').last);
    await tester.enterText(
      find.byKey(const ValueKey('musician-allies')),
      'Rowan',
    );
    await helpers.tap(
      tester,
      find.byKey(const ValueKey('musician-confirm-hearing')),
    );
    await helpers.tap(tester, find.text('Record Heroic Inspiration'));
    expect(
      s.timeline
          .singleWhere((e) => e.title == 'Musician · Heroic Inspiration')
          .detail,
      contains('Horn'),
    );
  });

  testWidgets(
    'completed short rest records listening allies without inspiring the performer or spending gear',
    (tester) async {
      final c = musician();
      var s = lucky.sessionFor(c);
      s = CharacterSession(
        inventory: [],
        archivedInventory: [],
        characterState: s.characterState.copyWith(
          resourceValues: {
            ...s.characterState.resourceValues,
            '${originGrantPrefix}inspiration': 0,
          },
          healerKitUsesRemaining: 4,
        ),
      );
      final dice = SequenceDiceRoller([]);
      await lucky.show(tester, c, s, dice, (value) => s = value);
      await rest(tester);
      expect(s.timeline.any((e) => e.title == 'Short Rest completed'), isTrue);
      expect(find.byType(MusicianPerformanceDialog), findsOneWidget);
      expect(find.text('Drum'), findsWidgets);
      // A proficient borrowed instrument is valid even with no inventory.
      await tester.enterText(
        find.byKey(const ValueKey('musician-allies')),
        '  Rowan  \nBryn\n\n Kai',
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('musician-confirm-hearing')),
      );
      await helpers.tap(tester, find.text('Record Heroic Inspiration'));
      final event = s.timeline.singleWhere(
        (e) => e.title == 'Musician · Heroic Inspiration',
      );
      expect(event.detail, contains('Rowan, Bryn, Kai'));
      expect(event.detail, contains('Drum'));
      expect(
        s.characterState.resourceValues['${originGrantPrefix}inspiration'],
        0,
      );
      expect(s.characterState.healerKitUsesRemaining, 4);
      expect(s.characterState.hitDiceSpent, 0);
      expect(s.inventory, isEmpty);
      expect(dice.index, 0);
      final reloaded = CharacterSession.fromJson(s.toJson());
      expect(
        reloaded.timeline
            .singleWhere((e) => e.title == 'Musician · Heroic Inspiration')
            .detail,
        event.detail,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rest cancellation offers no song and skipping preserves ordinary long rest recovery',
    (tester) async {
      final c = musician();
      var s = lucky.sessionFor(c);
      s = CharacterSession(
        inventory: [],
        archivedInventory: [],
        characterState: s.characterState.copyWith(
          currentHp: 3,
          resourceValues: {
            ...s.characterState.resourceValues,
            '${originGrantPrefix}inspiration': 0,
          },
        ),
      );
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      await helpers.tap(tester, find.text('Long Rest'));
      await helpers.tap(tester, find.text('Cancel'));
      expect(s.characterState.currentHp, 3);
      expect(s.timeline, isEmpty);
      expect(find.byType(MusicianPerformanceDialog), findsNothing);
      await rest(tester, long: true);
      expect(s.characterState.currentHp, c.maxHp);
      expect(
        s.characterState.resourceValues['${originGrantPrefix}inspiration'],
        1,
      );
      await helpers.tap(tester, find.text('Skip performance'));
      expect(
        s.timeline.where((e) => e.title == 'Musician · Heroic Inspiration'),
        isEmpty,
      );
      expect(s.timeline.any((e) => e.title == 'Long Rest completed'), isTrue);
      await lucky.show(
        tester,
        c,
        s,
        SequenceDiceRoller([]),
        (value) => s = value,
      );
      expect(find.byType(MusicianPerformanceDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('training without Musician never offers a song', (tester) async {
    final c = musician(feat: 'skilled');
    var s = lucky.sessionFor(c);
    s = CharacterSession(
      inventory: [],
      archivedInventory: [],
      characterState: s.characterState.copyWith(currentHp: 2),
    );
    await lucky.show(
      tester,
      c,
      s,
      SequenceDiceRoller([]),
      (value) => s = value,
    );
    await rest(tester, long: true);
    expect(find.byType(MusicianPerformanceDialog), findsNothing);
    expect(s.characterState.currentHp, c.maxHp);
  });

  testWidgets(
    'invalid recipients are rejected and hearing confirmation is required',
    (tester) async {
      MusicianPerformance? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    result = await showDialog<MusicianPerformance>(
                      context: context,
                      builder: (_) => const MusicianPerformanceDialog(
                        performer: 'Aria',
                        maximumAllies: 2,
                        instruments: ['Flute', 'Horn'],
                      ),
                    ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Record Heroic Inspiration'),
            )
            .onPressed,
        isNull,
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('musician-confirm-hearing')),
      );
      for (final entry in <String, String>{
        '  \n ': 'Enter 1–2 allies.',
        'A\nB\nC': 'Enter 1–2 allies.',
        'Rowan\n rowan ': 'Enter each ally only once.',
        ' ARIA ': 'Choose allies other than yourself.',
      }.entries) {
        await tester.enterText(
          find.byKey(const ValueKey('musician-allies')),
          entry.key,
        );
        await helpers.tap(tester, find.text('Record Heroic Inspiration'));
        expect(find.text(entry.value), findsOneWidget);
        expect(result, isNull);
      }
      await tester.enterText(
        find.byKey(const ValueKey('musician-allies')),
        'Rowan\nBryn',
      );
      await helpers.tap(
        tester,
        find.byKey(const ValueKey('musician-instrument')),
      );
      await helpers.tap(tester, find.text('Horn').last);
      await helpers.tap(tester, find.text('Record Heroic Inspiration'));
      expect(result!.instrument, 'Horn');
      expect(result!.allies, ['Rowan', 'Bryn']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'small screen and large text keep optional performance reachable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const MusicianPerformanceDialog(
                    performer: 'Aria',
                    maximumAllies: 2,
                    instruments: ['Flute'],
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await helpers.tap(tester, find.text('Open'));
      await helpers.tap(tester, find.text('Skip performance'));
      expect(find.byType(MusicianPerformanceDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
