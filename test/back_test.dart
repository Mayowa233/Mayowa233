import 'package:flutter/services.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/pages/choose.dart';
import 'package:malete_marketplace/pages/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';
import 'scenes.dart';

/// Which page is on screen, by side.
String at(Robot r) {
  if (find.byType(WelcomePage).evaluate().isNotEmpty) return 'welcome';
  if (find.byType(ChoosePage).evaluate().isNotEmpty) return 'choose';
  return '${r.nav.side.name} ${r.page}${r.nav.top.args.isEmpty ? '' : ' ${r.nav.top.args.join(' ')}'}';
}

/// Whether the app asked the phone to leave it.
List<String> leaving(WidgetTester t) {
  final said = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
    if (c.method == 'SystemNavigator.pop') said.add(c.method);
    return null;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return said;
}

/// Presses Back until the welcome, and says what was on screen after each time.
Future<List<String>> home(Robot r) async {
  final seen = <String>[];
  for (var i = 0; i < 30 && at(r) != 'welcome'; i++) {
    await r.back();
    seen.add(at(r));
  }
  return seen;
}

void main() {
  testWidgets('a buyer goes back through every page they came by', (t) async {
    final out = leaving(t);
    final r = await Robot.start(t, welcomed: false, side: null);
    expect(at(r), 'welcome');
    final way = <String>['welcome'];
    Future<void> then(Future<void> Function() move) async {
      await move();
      expect(at(r), isNot(way.last), reason: 'nothing happened after ${way.last}');
      way.add(at(r));
    }

    await then(() => r.pick('Get started'));
    expect(way.last, 'choose');
    await then(() => r.pick('Marketplace. Shoes, gadgets, bags'));
    await then(() => r.tab('Categories'));
    await then(() => r.tap('Shoes'));
    await then(() => r.tab('Account'));
    await then(() => r.tap('Help'));
    await then(() => r.pick('Back'));
    way.removeRange(way.length - 2, way.length);
    await then(() => r.tap('Settings'));
    await then(() => r.tab('Cart'));
    await then(() => r.pick('Switch to Food'));
    await then(() => r.tab('Search'));
    await then(() => r.tab('Orders'));
    // A tab they return to is only there once, where they were last.
    await r.tab('Search');
    way
      ..remove('food fsearch')
      ..add('food fsearch');
    expect(way.length, 11, reason: '$way');
    expect(await home(r), way.reversed.skip(1).toList());
    expect(out, isEmpty);
    await r.back();
    expect(out, hasLength(1), reason: 'only the welcome leaves the app');
  });

  testWidgets('a seller can leave their shop, and come back to it', (t) async {
    final out = leaving(t);
    final s = Server()..makeSeller();
    s.sell(shop: 1);
    final r = await Robot.start(t, server: s, welcomed: false, side: null);
    await r.pick('Sign in as a seller');
    expect(at(r), 'market login shop');
    await r.back();
    expect(at(r), 'welcome', reason: 'the circles were never shown');
    await r.pick('Sign in as a seller');
    await r.fill('email', Server.email);
    await r.fill('pw', Server.secret);
    await r.tap('Sign in', last: true);
    await r.settle(600);
    expect(at(r), 'shop today');
    // The arrow on the page does the same as the phone's own.
    await r.pick('Back');
    expect(at(r), 'welcome');
    expect(out, isEmpty);
    await r.pick('My shop');
    expect(at(r), 'shop today');
    await r.tap('Record it or pick a day');
    expect(r.page, 'sale');
    await r.back();
    expect(at(r), 'shop today');
    await r.tab('Orders');
    await r.tab('Messages');
    await r.tab('Orders');
    await r.tab('Account');
    await r.tap('Go shopping');
    expect(at(r), 'market home');
    expect(await home(r), ['shop desk', 'shop sales', 'shop messages', 'shop today', 'welcome']);
    expect(out, isEmpty);
  });

  for (final side in [Side.shop, Side.ride]) {
    testWidgets('someone at work (${side.name}) starts at the welcome when the app opens again', (t) async {
      SharedPreferences.setMockInitialValues({'malete.pass': 'let-me-in'});
      final prefs = await SharedPreferences.getInstance();
      Server work() => side == Side.shop ? (Server()..makeSeller()) : (Server()..makeBiker());
      final before = Store(api: work()..enter(), prefs: prefs)
        ..started = true
        ..side = side;
      await before.refresh();
      before.changed();
      await t.pump();
      before.dispose();

      final r = await Robot.start(t, server: work()..enter(), welcomed: false, side: null, prefs: prefs);
      expect(at(r), 'welcome');
      final button = side == Side.shop ? 'My shop' : 'My deliveries';
      expect(r.button('Go shopping', any: true), findsOneWidget);
      await r.pick(button);
      expect(at(r), side == Side.shop ? 'shop today' : 'ride rides');
      expect(await home(r), ['welcome']);
    });
  }

  testWidgets('an alert opens its page, and Back works from there', (t) async {
    final s = Server()..makeSeller();
    final o = s.sell(shop: 1), mine = s.sell();
    final r = await Robot.start(t, server: s, member: true, welcomed: false, side: null, live: true);
    expect(at(r), 'welcome');
    await r.phone('open', '/orders/${o.id}');
    expect(at(r), 'shop sale ${o.id}');
    // Something they bought themselves is on the other side.
    await r.phone('open', '/my/${mine.id}');
    expect(at(r), 'market order ${mine.id}');
    expect(await home(r), ['shop sale ${o.id}', 'shop sales', 'shop today', 'welcome']);
  });

  testWidgets('once something is paid for, Back doesn’t return to paying', (t) async {
    final r = await Robot.start(t, member: true);
    await r.go('product', ['11']);
    await r.go('details');
    await r.go('payment');
    await r.go('transfer', ['1']);
    r.nav.tab('home');
    await r.settle();
    await r.back();
    expect(at(r), 'market product 11');
  });

  testWidgets('logging out leaves nothing private behind Back', (t) async {
    final r = await Robot.start(t, member: true);
    await r.go('wallet');
    await r.open('account');
    await r.tap('Log out');
    if (r.sheetOpen) await r.tap('Log out', last: true);
    await r.settle(400);
    expect(at(r), 'market account');
    expect(await home(r), ['market home', 'welcome']);
  });

  testWidgets('being logged out by the server doesn’t lead back into a shop', (t) async {
    final r = await Robot.start(t, side: Side.shop);
    await r.open('desk');
    await r.tap('Go shopping');
    r.store.forget();
    await r.settle();
    expect(await home(r), ['welcome']);
  });

  // From every page there is, however it was reached.
  // An app that's too old has no pages, and Back leaves it.
  for (final s in scenes.where((s) => s.name != 'too old')) {
    testWidgets('Back from ${s.name} leads to the welcome', (t) async {
      final out = leaving(t);
      final r = await s.show(t);
      var steps = 0;
      while (at(r) != 'welcome') {
        final before = '${at(r)} ${r.sheetOpen}';
        await r.back();
        await r.settle(400);
        if (r.sheetOpen && r.shows('Don’t save')) await r.tap('Don’t save');
        expect('${at(r)} ${r.sheetOpen}', isNot(before), reason: 'Back did nothing');
        expect(++steps, lessThan(12));
      }
      expect(out, isEmpty);
    });
  }

  for (final (size, scale) in const [(Size(320, 568), 1.3), (Size(360, 640), 1.0), (Size(430, 932), 1.0)]) {
    testWidgets('the two circles fit ${size.width.round()} wide with the arrow', (t) async {
      final r = await Robot.start(t, side: null, size: size, textScale: scale);
      expect(at(r), 'choose');
      final arrow = t.getRect(r.button('Back', any: true)), title = t.getRect(find.text('What do you need today?'));
      final shop = t.getRect(r.button('Marketplace', any: true)), food = t.getRect(r.button('Food', any: true));
      expect(arrow.bottom, lessThanOrEqualTo(title.top));
      expect(title.bottom, lessThanOrEqualTo(shop.top));
      expect(food.bottom, lessThanOrEqualTo(size.height - 16));
      expect(shop.width, greaterThan(150));
    });
  }
}
