import 'package:malete_marketplace/pages/buying.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/dishes.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'checks.dart';
import 'robot.dart';
import 'scenes.dart';

void main() {
  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(360, 640), 1.0),
    (Size(390, 844), 1.0),
    (Size(430, 932), 1.0),
    (Size(360, 740), 1.3),
    (Size(320, 568), 1.3),
  ]) {
    for (final s in scenes) {
      testWidgets('${s.name} fits ${size.width.round()} wide, text x$scale', (t) async {
        final r = await s.show(t, size: size, textScale: scale);
        expect(problems(r), isEmpty);
        expect(strange(r), isEmpty);
      });
    }
  }
  // The page runs behind the bars at the bottom, so its end has to come out from under it.
  for (final s in scenes) {
    testWidgets('the end of ${s.name} is not hidden by the bars', (t) async {
      final r = await s.show(t);
      if (r.sheetOpen) return;
      final bars = [
        for (final f in [
          r.within(find.byType(Foot)),
          r.within(find.byType(PayBar)),
          find.byType(BasketBar),
          if (r.nav.showsTabs) find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Tabs'),
        ])
          ...f.evaluate().map((e) => t.getRect(find.byElementPredicate((x) => x == e)).top),
      ];
      if (bars.isEmpty) return;
      final edge = bars.reduce((a, b) => a < b ? a : b);
      for (final x in r.within(find.byType(Scrollable)).evaluate()) {
        final p = ((x as StatefulElement).state as ScrollableState).position;
        if (p.axis != Axis.vertical || p.viewportDimension < 300) continue;
        // A chat starts at its end.
        // How long a list is shows only once its last rows are there.
        final end = p.axisDirection == AxisDirection.up ? () => 0.0 : () => p.maxScrollExtent;
        for (var i = 0; i == 0 || p.pixels != end(); i++) {
          expect(i, lessThan(20), reason: 'It has an end');
          p.jumpTo(end());
          await t.pump();
          await t.pump();
        }
        for (final w in find.descendant(
          of: find.byElementPredicate((y) => y == x),
          matching: find.byType(RichText),
        ).evaluate()) {
          final b = w.renderObject! as RenderParagraph;
          expect(b.localToGlobal(Offset(0, b.size.height)).dy, lessThanOrEqualTo(edge),
              reason: b.text.toPlainText());
        }
      }
    });
  }

  // Many phones have back, home and recent as three buttons, over the bottom of the page.
  for (final s in scenes) {
    testWidgets('no words run behind the phone’s own buttons on ${s.name}', (t) async {
      final r = await s.show(t);
      t.view
        ..padding = const FakeViewPadding(top: 24, bottom: 48)
        ..viewPadding = const FakeViewPadding(top: 24, bottom: 48);
      await r.settle();
      if (r.sheetOpen) return;
      final height = t.view.physicalSize.height;
      final over = [
        r.within(find.byType(PhoneKeys)),
        r.within(find.byType(Foot)),
        r.within(find.byType(PayBar)),
        if (r.nav.showsTabs) find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Tabs'),
      ];
      if (over.any((f) => f.evaluate().any((e) => t.getSize(find.byElementPredicate((x) => x == e)).height >= 48 && t.getRect(find.byElementPredicate((x) => x == e)).bottom >= height - 1))) return;
      final low = [
        for (final e in find.byType(RichText).hitTestable().evaluate())
          if (e.renderObject case final RenderParagraph p
              when p.localToGlobal(Offset(0, p.size.height)).dy > height - 48)
            p.text.toPlainText(),
      ];
      expect(low, isEmpty);
    });
  }

  testWidgets('a box being typed in is not under the button', (t) async {
    final r = await Robot.start(t, size: const Size(360, 640), member: true);
    await r.open('account', 'edit');
    t.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(t.view.resetViewInsets);
    await r.settle();
    await t.showKeyboard(r.field('phone'));
    // It scrolls there.
    for (var i = 0; i < 5; i++) {
      await r.settle(100);
    }
    expect(t.getRect(r.field('phone')).bottom, lessThan(t.getRect(r.within(find.byType(Foot))).top));
  });
}
