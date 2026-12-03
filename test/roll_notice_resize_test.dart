import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/roll_notice.dart';
import 'package:whetstone/widgets/roll_notice_stack.dart';
import 'companion_hp_maximum_test.dart' as maximum;
import 'tiger_wild_shape_test.dart' as tiger;
import 'lucky_feat_test.dart' as lucky;
import 'additional_beast_forms_test.dart' as beasts;
import 'trait_beast_forms_test.dart' show RecordedDice;

const critical = RollNotice(
  id: 1,
  title: 'Tiger Rend Attack',
  calculation: 'Natural 20 + 5',
  total: 25,
  detail: 'Critical Hit',
  tone: RollNoticeTone.criticalSuccess,
);
const damage = RollNotice(
  id: 2,
  title: 'Tiger Rend Critical Damage',
  calculation: '2 + 3 + 4 + 5 + 3',
  total: 17,
  tone: RollNoticeTone.damage,
);
Widget scene(double scale, List<RollNotice> notices) => MaterialApp(
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(
        size: const Size(320, 568),
        textScaler: TextScaler.linear(scale),
      ),
      child: Align(
        alignment: Alignment.topRight,
        child: RollNoticeStack(notices: notices),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'real critical roll survives screen and text resize without changing recorded results',
    (t) async {
      final c = tiger.druid();
      var s = maximum.damaged();
      final dice = RecordedDice([20, 2, 3, 4, 5]);
      await lucky.show(t, c, s, dice, (v) => s = v);
      await beasts.attack(t, 'tiger');
      await beasts.damage(t, 'tiger');
      final before = s.toJson();
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pump();
      expect(t.takeException(), isNull);
      await t.pump(const Duration(milliseconds: 110));
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(s.toJson(), before);
      expect(dice.requestedSides, [20, 6, 6, 6, 6]);
      expect(
        s.timeline.any((e) => e.title == 'Tiger Rend Critical Damage: 17'),
        isTrue,
      );
    },
  );

  testWidgets(
    'growing text resizes active roll cards without an overflowing animation frame',
    (t) async {
      await t.pumpWidget(scene(1, [damage, critical]));
      await t.pumpAndSettle();
      await t.pumpWidget(scene(1.6, [damage, critical]));
      expect(t.takeException(), isNull);
      await t.pump(const Duration(milliseconds: 110));
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Critical Hit'), findsOneWidget);
      expect(find.text('17'), findsOneWidget);
      await t.pumpWidget(scene(1, [damage, critical]));
      await t.pump(const Duration(milliseconds: 110));
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'new roll position and fade still animate while card geometry stays valid',
    (t) async {
      await t.pumpWidget(scene(1.6, [critical]));
      await t.pumpAndSettle();
      final before = t
          .getTopLeft(find.byKey(const ValueKey('roll-notice-1')))
          .dy;
      await t.pumpWidget(scene(1.6, [damage, critical]));
      await t.pump(const Duration(milliseconds: 110));
      final middle = t
          .getTopLeft(find.byKey(const ValueKey('roll-notice-1')))
          .dy;
      await t.pumpAndSettle();
      final after = t
          .getTopLeft(find.byKey(const ValueKey('roll-notice-1')))
          .dy;
      expect(middle, greaterThan(before));
      expect(after, greaterThanOrEqualTo(middle));
      expect(t.takeException(), isNull);
      await t.pumpWidget(
        scene(1.6, [damage.copyWith(visible: false), critical]),
      );
      await t.pump(const Duration(milliseconds: 400));
      final fade = t.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.byKey(const ValueKey('roll-notice-2')),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(fade.opacity, 0);
      final transition = t.widget<FadeTransition>(
        find.descendant(
          of: find.byWidget(fade),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(transition.opacity.value, greaterThan(0));
      expect(transition.opacity.value, lessThan(1));
      await t.pumpAndSettle();
      expect(transition.opacity.value, 0);
      expect(t.takeException(), isNull);
    },
  );
}
