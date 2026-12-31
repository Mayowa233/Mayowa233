import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:malete_marketplace/pages/buying.dart' show Steps;
import 'package:malete_marketplace/shell.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/dishes.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

/// What doesn't fit: buttons too small to tap, and words that are cut off or run off the side.
List<String> problems(Robot r) {
  final bad = <String>[], size = r.t.view.physicalSize, bar = r.t.view.padding.top;
  for (final e in r.within(find.byType(Tap)).evaluate()) {
    final box = e.renderObject! as RenderBox;
    // The bars that show how many people gave each star are thin in the design.
    // The links to the terms sit inside a sentence, and each day's sales are a bar in a chart.
    final what = Robot.wordsOn(e);
    if (what.contains(RegExp(r'reviews? with|^Terms$|^Privacy policy$|^(Mon|Tue|Wed|Thu|Fri|Sat|Sun|Today), ₦'))) continue;
    if (box.size.height < 43.5 || box.size.width < 43.5) {
      bad.add('small ${box.size}: $what');
    }
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < bar && Scrollable.maybeOf(e) == null) bad.add('under the status bar: $what');
  }
  for (final e in r.within(find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    // Rows that scroll sideways, and pictures with words in them, may go past the edge.
    var skip = false;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is SingleChildScrollView && w.scrollDirection == Axis.horizontal ||
          w is ExcludeSemantics && w.excluding) {
        skip = true;
      }
      return !skip && w is! Shell;
    });
    if (skip) continue;
    final words = p.text.toPlainText();
    // Where it really is, also when it's been scaled to fit.
    double at(double x) => p.localToGlobal(Offset(x, 0)).dx;
    final lines = p.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: words.length),
    );
    if (lines.any((l) => at(l.left) < 4 || at(l.right) > size.width - 4)) {
      bad.add('off the side: $words');
    }
    if (p.didExceedMaxLines && p.overflow != TextOverflow.ellipsis) {
      bad.add('cut off: ${p.text.toPlainText()}');
    }
  }
  // Food in a circle is really in a circle.
  for (final e in r.within(find.byType(RoundPic)).evaluate()) {
    final box = (e.renderObject! as RenderBox).size;
    if ((box.width - box.height).abs() > .5) bad.add('not round, $box: ${(e.widget as RoundPic).photo}');
  }
  // So do the days a seller can pick from.
  final days = {
    for (final e in r.within(find.byType(Tap)).evaluate())
      if (RegExp(r'^\d days?$').hasMatch((e.widget as Tap).label ?? ''))
        (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy.round(),
  };
  if (days.length > 1) bad.add('the days are in ${days.length} rows');

  // The steps of an order stay on one row, and each one's name on one line.
  for (final e in r.within(find.byType(Steps)).evaluate()) {
    final rows = <double>{};
    for (final w in find.descendant(of: find.byElementPredicate((x) => x == e), matching: find.byType(RichText)).evaluate()) {
      final p = w.renderObject! as RenderParagraph, words = p.text.toPlainText();
      final lines = {for (final b in p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: words.length))) b.top.round()};
      if (lines.length > 1) bad.add('a step on two lines: $words');
      rows.add((p.localToGlobal(Offset.zero).dy + p.size.height / 2).roundToDouble());
    }
    if (rows.length > 1) bad.add('steps on ${rows.length} rows');
  }
  return bad;
}

double light(Color c) => c.computeLuminance();
double contrast(Color a, Color b) {
  final x = light(a), y = light(b);
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

/// Words that don't stand out enough from what is really behind them on screen.
Future<List<String>> faint(Robot r) async {
  final bad = <String>[], view = r.t.view.physicalSize;
  final layer = r.t.binding.renderViews.first.debugLayer! as OffsetLayer;
  late final ByteData px;
  await r.t.runAsync(() async {
    final image = await layer.toImage(Offset.zero & view);
    px = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    image.dispose();
  });
  final w = view.width.round(), h = view.height.round();

  /// The usual colour along one row, just above or below the letters.
  Color row(int y, int x1, int x2) {
    final seen = <int, int>{};
    for (var x = x1; x < x2; x++) {
      final c = px.getUint32((y * w + x) * 4);
      seen[c] = (seen[c] ?? 0) + 1;
    }
    final c = seen.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return Color.fromARGB(255, c >> 24 & 255, c >> 16 & 255, c >> 8 & 255);
  }

  // The tabs, and the food order over them.
  final bars = [
    for (final f in [find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Tabs'), find.byType(BasketBar)])
      for (final b in f.evaluate()) r.t.getRect(find.byElementPredicate((e) => e == b)),
  ];
  for (final e in r.within(find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final at = p.localToGlobal(Offset.zero) & p.size, words = p.text.toPlainText().trim();
    if (words.isEmpty || at.width < 4 || at.height < 6) continue;
    if (e.findAncestorWidgetOfExactType<Opacity>()?.opacity == 0) continue;
    if (at.left < 0 || at.top < 0 || at.right > w || at.bottom > h) continue;
    // Words scrolled under a bar can't be seen, or only partly.
    if (bars.any((b) => b.overlaps(at) && !b.contains(at.topLeft))) continue;
    if (!r.t.hitTestOnBinding(at.center).path.any((t) => t.target == p)) continue;
    final x1 = at.left.ceil(), x2 = at.right.floor();
    final behind = [row(at.top.ceil(), x1, x2), row(at.bottom.floor() - 1, x1, x2)];
    p.text.visitChildren((s) {
      if (s is! TextSpan) return true;
      final style = s.style, words = s.text?.trim() ?? '';
      final color = style?.color ?? p.text.style?.color;
      if (words.isEmpty || color == null) return true;
      final size = style?.fontSize ?? p.text.style?.fontSize ?? 14;
      final bold = (style?.fontWeight ?? p.text.style?.fontWeight ?? FontWeight.w400).value >= 600;
      final need = size >= 24 || size >= 18.5 && bold ? 3 : 4.5;
      for (final b in behind) {
        final c = contrast(color, b);
        if (c < need) {
          String hex(Color c) => c.toARGB32().toRadixString(16);
          bad.add('${c.toStringAsFixed(2)} "$words" ${hex(color)} on ${hex(b)}');
          break;
        }
      }
      return true;
    });
  }
  return bad;
}

/// Words people using the app shouldn't meet: what we call things among ourselves, and how the app was made.
List<String> strange(Robot r) => [
      for (final w in const [
        r'\bfilm', r'\bdrivers?\b', r'\briders?\b', r'\bwebsite\b', r'in the app\b', r'Malete app', r'on silent',
        r'stops by itself', r'automatic', r'\bserver\b', r'\bnull\b', r'\bfor now, we\b', r'no recording', r'\bseller side\b',
      ])
        if (RegExp(w, caseSensitive: false).firstMatch(r.text) case final m?)
          r.text.substring(math.max(0, m.start - 30), math.min(r.text.length, m.end + 30)),
    ];
