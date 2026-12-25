import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:malete_marketplace/theme.dart';
import 'package:malete_marketplace/widgets/board.dart';
import 'package:malete_marketplace/widgets/pic.dart';
import 'package:malete_marketplace/widgets/plate.dart';
import 'package:material_ui/material_ui.dart';

import 'layout_test.dart' show fillForm, memberPages, pages;
import 'robot.dart';

double _light(Color c) => c.computeLuminance();
double contrast(Color a, Color b) {
  final x = _light(a), y = _light(b);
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
    for (final f in [find.byType(Places), find.byType(PlateBar)])
      for (final b in f.evaluate()) r.t.getRect(find.byElementPredicate((e) => e == b)),
  ];
  for (final e in r.within(find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final at = p.localToGlobal(Offset.zero) & p.size, words = p.text.toPlainText().trim();
    if (words.isEmpty || at.width < 4 || at.height < 6) continue;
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

/// Pages of someone's account that Food opens as well.
const inFood = {'edit', 'newphone', 'addresses', 'addr', 'password', 'phones', 'delacc', 'inside', 'chat'};

void main() {
  test('words can be read on every background they are used on', () {
    const text = {
      'ink': C.ink, 'soft': C.soft, 'mute': C.mute, 'link': C.link,
      'green': C.green, 'red': C.red, 'amber': C.amber, //
    };
    const behind = {
      'page': C.page, 'panel': C.panel, 'card': C.card, 'field': C.field, 'raised': C.raised,
      'deep': C.deep, 'sand': C.sand, 'sage': C.sage, 'sky': C.sky, 'blush': C.blush,
      'dusk': C.dusk, //
    };
    for (final t in text.entries) {
      for (final b in behind.entries) {
        expect(contrast(t.value, b.value), greaterThan(4.5), reason: '${t.key} on ${b.key}');
      }
    }
    expect(contrast(C.on, C.main), greaterThan(4.5));
    expect(contrast(C.on, C.danger), greaterThan(4.5));
    expect(contrast(C.offInk, C.line), greaterThan(4.5));
    expect(contrast(C.plateInk, C.plate), greaterThan(7));
    // The edge of a text box.
    expect(contrast(C.outline, C.page), greaterThan(3));
  });

  test('nothing is pure black or white', () {
    for (final c in [C.ink, F.page, F.bar]) {
      expect(_light(c), greaterThan(.004));
    }
    for (final c in [C.page, C.card, C.bar, C.on, F.ink]) {
      expect(c, isNot(const Color(0xFFFFFFFF)));
    }
    // Bright enough to read, but not glaring.
    expect(contrast(C.ink, C.page), inInclusiveRange(11, 15.5));
  });

  test('words can be read on boards, chips and the tabs', () {
    for (final (skin, words) in [
      (Skin.market, [C.ink, C.soft, C.mute]),
      (Skin.food, [F.ink, F.soft, F.mute]),
    ]) {
      final chip = Color.alphaBlend(skin.wash, skin.page);
      for (final on in [
        chip, Color.alphaBlend(skin.wash, skin.panel), Color.alphaBlend(skin.wash, skin.bar), //
        skin.bar, skin.raised, skin.chosen,
      ]) {
        for (final c in words) {
          expect(contrast(c, on), greaterThan(4.5), reason: '$c on $on');
        }
      }
      expect(contrast(skin.on, skin.main), greaterThan(4.5));
      expect(contrast(skin.onPick, skin.pick), greaterThan(4.5));
      expect(contrast(skin.main, skin.page), greaterThan(3), reason: 'the main button stands out');
      // Too faint to see on the page would be no use.
      expect(contrast(chip, skin.page), greaterThan(1.2));
    }
  });

  test('the shop is light and Food is dark', () {
    for (final s in [Skin.market, Skin.food]) {
      for (final c in [s.page, s.panel, s.card, s.field, s.bar, s.raised, s.chosen, s.good, s.warn, s.street]) {
        expect(_light(c), s == Skin.market ? greaterThan(.75) : lessThan(.12), reason: '$c');
      }
    }
  });

  // Bright blue next to orange and deep red looked wrong.
  test('both sides use one family of colours', () {
    for (final c in [
      C.main, C.link, C.door, C.window, C.far, C.road, C.line, C.outline, C.ink, //
      F.page, F.panel, F.bar, F.orange, F.link,
    ]) {
      final hue = HSVColor.fromColor(c).hue;
      expect(hue <= 45 || hue >= 345, isTrue, reason: '$c');
    }
  });

  test('no part of Food is black or grey', () {
    // How far a colour is from grey.
    double tint(Color c) {
      final all = [c.r, c.g, c.b]..sort();
      return all.last - all.first;
    }

    const skin = Skin.food;
    for (final c in [skin.page, skin.panel, skin.card, skin.line, skin.raised, skin.bar]) {
      expect(tint(c), greaterThan(.14), reason: '$c');
    }
  });

  test('every photo stands on a light tile of its own', () {
    for (final f in Directory('assets/img').listSync()) {
      final c = tintOf(f.uri.pathSegments.last.split('.').first);
      // Light enough for dark things, and dark enough for white ones.
      expect(_light(c), inInclusiveRange(.6, .9), reason: f.path);
      // The heart, the dots and an icon on it.
      expect(contrast(C.tileInk, c), greaterThan(7));
    }
    expect(contrast(C.heart, C.plate), greaterThan(4));
    expect(contrast(C.plateInk, C.plate), greaterThan(7));
    expect(contrast(C.on, C.door), greaterThan(4.5));
    expect(contrast(C.on, C.badge), greaterThan(4.5));
  });

  // The colours words come in, on everything they're written on in Food.
  test('Food can be read', () {
    for (final on in [F.page, F.panel, F.card, F.field, F.chosen, F.good, F.warn, F.bad]) {
      for (final c in [F.ink, F.soft, F.mute, F.link, F.green, F.amber, F.red]) {
        expect(contrast(c, on), greaterThan(4.5), reason: '$c on $on');
      }
    }
    expect(contrast(F.on, F.orange), greaterThan(4.5));
    expect(contrast(F.on, F.enamel), greaterThan(4.5));
    expect(contrast(F.link, F.on), greaterThan(4.5));
    // The button that leads to the shop has to stand out.
    expect(contrast(C.plate, F.page), greaterThan(4.5));
    expect(contrast(C.main, C.plate), greaterThan(4.5));
  });

  // The same words are dark on the shop and light on Food.
  for (final e in memberPages.entries.where((e) => inFood.contains(e.key.split(' ').first))) {
    testWidgets('${e.key} can be read in Food too', (t) async {
      final r = await Robot.start(t, size: const Size(390, 2400), member: true);
      final [name, ...args] = e.key.split(' ');
      await r.open('faccount', name, [for (final a in args) if (a.isNotEmpty) a]);
      await r.settle(400);
      expect(await faint(r), isEmpty);
    });
  }

  for (final p in ['home', 'fhome']) {
    testWidgets('a message over $p can be read', (t) async {
      final r = await Robot.start(t);
      await r.open(p);
      r.nav.toast('Saved for later', action: 'Undo');
      r.nav.sms.value = () {};
      await r.settle(400);
      expect(find.text('Saved for later'), findsOneWidget);
      expect(await faint(r), isEmpty);
      r.nav
        ..hideToast()
        ..sms.value = null;
      await r.settle(400);
    });
  }

  for (final member in [false, true]) {
    for (final e in {...pages, if (member) ...memberPages}.entries) {
      testWidgets('${e.key} can be read${member ? ', logged in' : ''}', (t) async {
        // Tall, so that the whole page is on screen.
        final r = await Robot.start(t, size: const Size(390, 2400), member: member);
        if (e.key == 'payment') fillForm(r);
        await e.value(r);
        await r.settle(400);
        expect(await faint(r), isEmpty);
      });
    }
  }
}
