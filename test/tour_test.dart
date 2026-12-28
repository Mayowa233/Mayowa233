import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'checks.dart';
import 'robot.dart';
import 'scenes.dart' show mine;

/// Everyone a tour is for, with what's on their phone.
final people = <(String, Side?, void Function(Server s)?, bool)>[
  ('start', null, null, false),
  ('market', Side.market, null, false),
  ('market', Side.market, null, true),
  ('market', Side.market, (s) => s..shops.clear()..items.clear(), false),
  ('food', Side.food, null, true),
  ('food', Side.food, (s) => s..shops.clear()..items.clear(), false),
  ('shop', Side.shop, (s) => s.makeSeller(), true),
  ('shop', Side.shop, (s) => s.makeSeller(id: 4), true),
  ('ride', Side.ride, null, true),
];

Finder get card => find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_Card');
Finder get _next => find.descendant(of: card, matching: find.byType(Btn)).last;

/// What's lit, or null when nothing is.
Rect? lit(WidgetTester t) {
  final p = t.widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_Dark')).painter!;
  return (p as dynamic).lit as Rect?;
}

String said(WidgetTester t) => [
      for (final w in find.descendant(of: card, matching: find.byType(RichText)).evaluate()) (w.widget as RichText).text.toPlainText(),
    ].join('\n');

Future<Robot> begin(WidgetTester t, (String, Side?, void Function(Server s)?, bool) who, {Size size = const Size(390, 844), double textScale = 1, SharedPreferences? prefs, Server? server}) async {
  final s = server ?? Server();
  who.$3?.call(s);
  final r = await Robot.start(t, server: s, side: who.$2, member: who.$4, size: size, textScale: textScale, tour: true, prefs: prefs);
  await wait(r);
  return r;
}

/// Until the first step is there.
Future<void> wait(Robot r) async {
  for (var i = 0; i < 12; i++) {
    await r.settle(200);
  }
}

Future<void> next(Robot r, [Finder? what]) async {
  await r.t.tap(what ?? _next);
  for (var i = 0; i < 5; i++) {
    await r.settle(90);
  }
}

String nameOf((String, Side?, void Function(Server s)?, bool) p) => '${p.$1}${p.$2 == Side.shop ? p.$3 == people[7].$3 ? ', a kitchen' : '' : p.$3 != null ? ', with nothing on sale' : p.$4 ? '' : ', as a guest'}';

void main() {
  final to = Platform.environment['SHOTS'], small = Platform.environment['SMALL'] != null;
  for (final p in people) {
    testWidgets('pictures of the ${nameOf(p)} tour', skip: to == null, (t) async {
      final r = await begin(t, p, size: small ? const Size(320, 568) : const Size(390, 844), textScale: small ? 1.3 : 1);
      for (var i = 0; r.store.tours[p.$1] != -1; i++) {
        for (var n = 0; n < 3; n++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await r.settle(120);
        }
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        await t.runAsync(() async {
          final image = await layer.toImage(Offset.zero & r.t.view.physicalSize, pixelRatio: double.parse(Platform.environment['SCALE'] ?? '1'));
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$to/${people.indexOf(p)}-${'$i'.padLeft(2, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
        await next(r);
      }
    });

    for (final (size, scale) in const [(Size(320, 568), 1.3), (Size(360, 640), 1.0), (Size(390, 844), 1.0), (Size(430, 932), 1.6), (Size(740, 360), 1.0)]) {
      testWidgets('the ${nameOf(p)} tour can be followed at ${size.width.round()} by ${size.height.round()}, text x$scale', (t) async {
        final r = await begin(t, p, size: size, textScale: scale);
        final stops = stopsOf(p.$1, r.store), screen = Offset.zero & size, where = '${r.pages}';
        expect(stops.length, greaterThanOrEqualTo(p.$1 == 'start' ? 3 : 8));
        for (final (i, s) in stops.indexed) {
          expect(card, findsOneWidget, reason: '${s.title}: nothing is said');
          expect(said(t), allOf(contains(s.title), contains('${i + 1} of ${stops.length}'), contains(s.text)));
          if (s.at != null) expect(r.page, s.at, reason: s.title);
          final b = t.getRect(card), hole = lit(t);
          expect(screen.deflate(6).contains(b.topLeft) && screen.deflate(6).contains(b.bottomRight), isTrue, reason: '${s.title}: $b is off the screen');
          // What it's about can be seen.
          if (s.on.isEmpty) {
            expect(hole, isNull, reason: s.title);
          } else {
            expect(hole, isNotNull, reason: '${s.title}: points at nothing');
            expect(screen.contains(hole!.center) || screen.overlaps(hole), isTrue, reason: '${s.title}: $hole');
            final seen = hole.height - (b.overlaps(hole) ? b.intersect(hole).height : 0);
            if (size.height > size.width) expect(seen, greaterThan(hole.height > 60 ? 50 : hole.height - 1), reason: '${s.title}: the words are over it');
          }
          for (final b in find.descendant(of: card, matching: find.byType(Btn)).evaluate()) {
            expect(b.size!.height, greaterThanOrEqualTo(44));
          }
          expect(t.takeException(), isNull, reason: s.title);
          expect(problems(r), isEmpty, reason: s.title);
          await next(r);
        }
        expect(card, findsNothing);
        expect(r.store.tours[p.$1], -1);
        // Everything is as it was.
        expect('${r.pages}', where);
        await wait(r);
        expect(card, findsNothing, reason: 'it isn’t shown twice');
      });
    }
  }

  testWidgets('Skip ends it for good', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final r = await begin(t, people[1], prefs: prefs);
    await next(r);
    await next(r);
    await next(r, find.descendant(of: card, matching: find.text('Skip')));
    expect(card, findsNothing);
    expect((r.page, r.store.tours['market']), ('home', -1));
    // The page works again.
    await r.tap('Shoes');
    expect(r.page, 'list');
    await r.settle();
    final again = await begin(t, people[1], prefs: prefs);
    expect(card, findsNothing);
    expect(again.store.tours['market'], -1);
  });

  testWidgets('closing the app half way carries on from there', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final r = await begin(t, people[1], prefs: prefs);
    for (var i = 0; i < 5; i++) {
      await next(r);
    }
    final was = said(t);
    expect(r.page, 'product');
    expect(was, contains('6 of'));
    await t.pumpWidget(const SizedBox());
    final again = await begin(t, people[1], prefs: prefs);
    expect(said(t), was);
    expect(again.page, 'product');
  });

  testWidgets('Back goes back a step, and from the first one closes it', (t) async {
    final r = await begin(t, people[1]);
    await next(r);
    await next(r);
    expect(said(t), contains('3 of'));
    await r.back();
    await r.settle(400);
    expect(said(t), contains('2 of'));
    await next(r, find.descendant(of: card, matching: find.text('Back')));
    expect(said(t), contains('1 of'));
    await r.back();
    await r.settle(400);
    expect(card, findsNothing);
    expect((r.page, r.store.started), ('home', true));
  });

  testWidgets('tapping what it points at goes on, and nothing else on the page can be tapped', (t) async {
    final r = await begin(t, people[1]);
    await next(r);
    expect(said(t), contains('2 of'));
    await t.tapAt(lit(t)!.center);
    await r.settle(400);
    expect(said(t), contains('3 of'));
    expect(r.page, 'home');
    // The dark part does nothing, whatever is under it.
    for (final at in const [Offset(40, 46), Offset(195, 820), Offset(320, 46)]) {
      await t.tapAt(at);
      await r.settle(400);
    }
    expect(said(t), contains('3 of'));
    expect('${r.pages}', '[home]');
  });

  testWidgets('tapping Next many times quickly doesn’t skip past the end or break it', (t) async {
    final r = await begin(t, people[2]);
    for (var i = 0; i < 200 && r.store.tours['market'] != -1; i++) {
      if (card.evaluate().isNotEmpty) await t.tap(_next, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 16));
    }
    await wait(r);
    expect(t.takeException(), isNull);
    expect((card.evaluate().length, r.page, r.pages.length), (0, 'home', 1));
  });

  testWidgets('an alert that’s tapped in the middle wins, and the tour comes back later', (t) async {
    final s = Server();
    final r = await begin(t, people[2], server: s);
    final o = mine(s);
    await r.store.pull();
    for (var i = 0; i < 5; i++) {
      await next(r);
    }
    expect(r.page, 'product');
    r.nav.openUrl('/my/${o.id}');
    await wait(r);
    expect(card, findsNothing);
    expect(r.page, 'order');
    await r.back();
    await r.settle(400);
    while (r.page != 'home') {
      await r.back();
      await r.settle(400);
    }
    await wait(r);
    expect(said(t), contains('6 of'));
  });

  testWidgets('losing the connection in the middle doesn’t stop it', (t) async {
    final r = await begin(t, people[1]);
    for (var i = 0; i < 3; i++) {
      await next(r);
    }
    r.store.offline = true;
    await r.settle(400);
    for (var i = 0; i < 30 && card.evaluate().isNotEmpty; i++) {
      for (var n = 0; n < 12; n++) {
        await r.settle(90);
      }
      expect(card, findsOneWidget);
      await next(r);
    }
    expect(t.takeException(), isNull);
    expect(r.store.tours['market'], -1);
  });

  testWidgets('it waits for the shops to arrive', (t) async {
    final s = Server()..waitFor = 1500;
    final r = await Robot.start(t, server: s, tour: true, offline: true);
    r.store.offline = false;
    r.store.refresh().ignore();
    await r.settle(900);
    expect(card, findsNothing);
    await wait(r);
    expect(card, findsOneWidget);
  });

  testWidgets('it can be taken again from Settings', (t) async {
    final r = await Robot.start(t, member: true);
    await r.open('account', 'settings');
    await r.tap('Take the tour');
    await wait(r);
    expect(said(t), contains('1 of'));
    expect(r.page, 'home');
    await next(r, find.descendant(of: card, matching: find.text('Skip')));
    await r.back();
    expect(r.page, 'settings');
  });

  testWidgets('a biker who isn’t approved yet has none', (t) async {
    final s = Server()..makeBiker();
    s.biker!['status'] = 'waiting';
    final r = await Robot.start(t, server: s, side: Side.ride, tour: true);
    await wait(r);
    expect(card, findsNothing);
  });

  testWidgets('from the welcome: the two circles first, then the side that’s picked', (t) async {
    final r = await Robot.start(t, welcomed: false, side: null, tour: true);
    await t.tap(find.text('Get started'));
    await wait(r);
    expect(said(t), contains('1 of 4'));
    for (var i = 0; i < 4; i++) {
      await next(r);
    }
    expect(card, findsNothing);
    await r.pick('Food. Rice, suya, cold drinks');
    await wait(r);
    expect(said(t), contains('Welcome to Food'));
  });

  test('the words are short, and say nothing twice', () async {
    final s = Store(api: Server());
    await s.refresh();
    for (final n in ['start', 'market', 'food']) {
      final l = stopsOf(n, s);
      expect({for (final x in l) x.title}.length, l.length);
      for (final x in l) {
        expect(x.text.length, lessThan(150), reason: x.title);
        expect(x.on.isEmpty, x.icon != null, reason: x.title);
      }
    }
    s.dispose();
  });
}
