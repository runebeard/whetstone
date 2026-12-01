import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'known_wild_shape_forms_test.dart' as known;
import 'draconic_spell_grants_test.dart' as helpers;
import 'lucky_feat_test.dart' as lucky;
import 'tiger_wild_shape_test.dart' as tiger;
import 'trait_beast_forms_test.dart' show RecordedDice;

void main() {
  for (final manager in [false, true]) {
    for (final keyboardHidden in [false, true]) {
      testWidgets(
        'preview return leaves search unfocused: manager=$manager keyboardHidden=$keyboardHidden',
        (t) async {
          var c = tiger.druid();
          var s = lucky.sessionFor(c, combat: true);
          final dice = RecordedDice([]);
          await known.show(t, c, s, (v) => c = v, (v) => s = v, dice: dice);
          final before = s.toJson();
          if (manager) {
            await known.manage(t);
          } else {
            await helpers.tap(t, find.byTooltip('Wild Shape'));
          }
          final search = manager ? known.search : find.byType(TextField).first;
          await t.enterText(search, 'Hawk');
          await t.pumpAndSettle();
          final editable = t.widget<EditableText>(
            find.descendant(of: search, matching: find.byType(EditableText)),
          );
          expect(editable.focusNode.hasFocus, isTrue);
          expect(t.testTextInput.isVisible, isTrue);
          if (keyboardHidden) {
            t.testTextInput.hide();
            await t.pump();
            expect(editable.focusNode.hasFocus, isTrue);
          }
          // Deliberately bypass the generic helper, which unfocuses before taps:
          // real taps in Android must exercise the preview's own focus handling.
          await t.ensureVisible(find.byTooltip('Preview Hawk'));
          await t.tap(find.byTooltip('Preview Hawk'));
          await t.pumpAndSettle();
          await t.tap(find.text('Close'));
          await t.pumpAndSettle();
          expect(editable.controller.text, 'Hawk');
          expect(editable.focusNode.hasFocus, isFalse);
          expect(t.testTextInput.isVisible, isFalse);
          expect(s.toJson(), before);
          expect(dice.requestedSides, isEmpty);
          await helpers.tap(t, find.text('Cancel'));
        },
      );
    }
  }
}
