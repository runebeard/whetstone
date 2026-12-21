import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/content/origin_grants.dart';
import 'package:whetstone/content/warlock_invocations.dart';
import 'package:whetstone/models/character.dart';
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/models/feature.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;
import 'quick_warlock_progression_test.dart' as warlock;

void main() {
  test('Lessons enforce class level, unique feats, and invocation limits', () {
    const invocation = WarlockInvocation.lessonsOfTheFirstOnes;
    final base = warlock.buildWarlock(2);
    final tough = warlockLessonFeature('tough');
    final alert = warlockLessonFeature('alert');
    final lucky = warlockLessonFeature('lucky');
    final selected = base.copyWith(
      features: [
        ...base.features,
        tough,
        tough,
        alert,
        Feature(id: invocation.featureId, name: invocation.label, summary: ''),
        lucky,
        warlockLessonFeature('healer'),
      ],
    );
    final restored = Character.fromJson(selected.toJson());
    expect(selectedWarlockLessonFeats(restored), {'tough', 'alert', 'lucky'});
    expect(selectedWarlockLessonFeats(restored.copyWith(level: 1)), isEmpty);
    expect(availableWarlockInvocations(restored), isEmpty);
    expect(availableWarlockLessonFeats(restored), isNot(contains('alert')));
    expect(restored.hasOriginFeat('tough'), isTrue);
  });

  test('Lesson permanent bonuses and Luck Points are granted and revoked', () {
    final base = warlock.buildWarlock(5);
    final updated = applyWarlockLessonChanges(
      base,
      base.copyWith(
        features: [
          ...base.features,
          warlockLessonFeature('tough'),
          warlockLessonFeature('alert'),
          warlockLessonFeature('lucky'),
        ],
      ),
    );
    final granted = withBuiltInSpellGrants(updated);
    expect(granted.maxHp, base.maxHp + 10);
    expect(granted.currentHp, base.currentHp + 10);
    expect(granted.initiativeModifier, base.initiativeModifier + 3);
    expect(granted.originHpPerLevel, base.originHpPerLevel + 2);
    const luckId = '${originGrantPrefix}luck';
    expect(granted.resources.singleWhere((r) => r.id == luckId).maximum, 3);
    final removed = withBuiltInSpellGrants(
      applyWarlockLessonChanges(
        granted,
        granted.copyWith(features: base.features),
      ),
    );
    expect(removed.maxHp, base.maxHp);
    expect(removed.currentHp, base.currentHp);
    expect(removed.initiativeModifier, base.initiativeModifier);
    expect(removed.resources.any((r) => r.id == luckId), isFalse);
  });

  testWidgets('Profile selects distinct Lessons and updates live bonuses', (
    tester,
  ) async {
    var character = warlock.buildWarlock(2);
    final base = character;
    var session = CharacterSession.fromCharacter(character);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterOverview(
          character: character,
          initialSession: session,
          onCharacterChanged: (value) => character = value,
          onSessionChanged: (value) => session = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await helpers.tap(tester, find.text('Profile'));
    final choose = find.text('Eldritch Invocations · Choose');
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text('Lessons of the First Ones'));
    await helpers.tap(tester, find.text('Tough'));
    expect(character.maxHp, base.maxHp + 4);
    expect(session.characterState.maxHp, character.maxHp);
    await quick.scrollTap(tester, choose);
    await helpers.tap(tester, find.text('Lessons of the First Ones'));
    expect(find.text('Tough'), findsNothing);
    await helpers.tap(tester, find.text('Alert'));
    expect(character.initiativeModifier, base.initiativeModifier + 2);
    expect(
      session.characterState.initiativeModifier,
      character.initiativeModifier,
    );
  });
}
