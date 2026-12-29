// What people do with their phone while the app is away, and what they find when they come back.
import 'package:flutter/services.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/data/stock.dart';
import 'package:malete_marketplace/logic/api.dart';
import 'package:malete_marketplace/logic/net.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

const _ask = MethodChannel('malete/net');
const _news = EventChannel('malete/net/news');

/// A phone the way Android has it: MainActivity asks for the network, and one that saves its battery hides it
/// from an app that isn't on screen. Then nobody hears that it came back.
class Handset {
  Handset(this.t, this.r) {
    final m = t.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_ask, (c) async => c.method == 'connected' ? sees : true);
    m.setMockStreamHandler(_news, MockStreamHandler.inline(onListen: (_, out) {
      _out = out;
      _tell();
    }));
    addTearDown(() {
      m.setMockMethodCallHandler(_ask, null);
      m.setMockStreamHandler(_news, null);
    });
  }
  final WidgetTester t;
  final Robot r;
  MockStreamHandlerEventSink? _out;
  bool data = true, saver = true, shown = true;

  /// For a moment after it's opened, the phone still hides the network. Some never stop.
  bool late = false;
  int net = 101;
  bool get sees => data && !(saver && (!shown || late));
  bool works = true;
  void _tell() => _out?.success([sees, sees ? '$net' : '', works]);

  /// They go over to another network, or turn a VPN on. The old one can't get to us, or its data is finished.
  Future<void> change({required bool blocked, bool works = true}) async {
    net++;
    this.works = works;
    r.server.dead = r.server.blocked = blocked;
    _tell();
    await t.pump(const Duration(milliseconds: 200));
  }

  Future<void> minimise() async {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    shown = false;
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> open() async {
    shown = true;
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump(const Duration(milliseconds: 50));
  }

  /// [quiet] when the app isn't told.
  Future<void> flip(bool on, {bool quiet = false}) async {
    data = on;
    r.server.dead = !on;
    if (on) net++;
    if (!quiet) _tell();
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  const band = 'No internet connection';
  Future<(Robot, Handset)> start(WidgetTester t, {Side? side = Side.market, bool member = false}) async {
    final r = await Robot.start(t, side: side, live: true, member: member), h = Handset(t, r);
    await Net.watch(r.store);
    await r.settle(300);
    expect(find.text(band), findsNothing);
    return (r, h);
  }

  for (final saver in [true, false]) {
    testWidgets('away, data off and on again, and back: there’s no wrong message (battery saver ${saver ? 'on' : 'off'})', (t) async {
      final (r, h) = await start(t);
      h.saver = saver;
      await h.minimise();
      await h.flip(false);
      await h.flip(true);
      r.server.asked.clear();
      await h.open();
      await r.settle(400);
      expect(r.store.offline, isFalse);
      expect(find.text(band), findsNothing);
      expect(r.server.asked, contains('front'), reason: 'and it fetches what they missed');
      await r.settle(3000);
    });
  }

  testWidgets('the phone needs a moment to let the app through again', (t) async {
    final (r, h) = await start(t);
    h.late = true;
    await h.minimise();
    await h.flip(false);
    await h.flip(true);
    r.server.dead = true;
    await h.open();
    await r.settle(300);
    h.late = false;
    r.server.dead = false;
    await r.settle(1200);
    expect(find.text(band), findsNothing);
    await r.settle(4000);
  });

  testWidgets('the phone is wrong and never says so: our server decides', (t) async {
    final (r, h) = await start(t);
    h.late = true;
    await h.minimise();
    await h.flip(false);
    await h.flip(true);
    await h.open();
    await r.settle(400);
    expect(h.sees, isFalse);
    expect(find.text(band), findsNothing);
    await r.settle(4000);
  });

  testWidgets('data off and on from the top of the screen, and nobody tells the app', (t) async {
    final (r, h) = await start(t);
    await h.flip(false);
    await r.settle(500);
    expect(find.text(band), findsOneWidget);
    await h.flip(true, quiet: true);
    await r.settle(5400);
    expect(find.text(band), findsNothing);
    await r.settle(3000);
  });

  testWidgets('it really is off: it says so, and stays saying so', (t) async {
    final (r, h) = await start(t);
    await h.minimise();
    await h.flip(false);
    await h.open();
    await r.settle(8000);
    expect(find.text(band), findsOneWidget);
    await h.flip(true);
    await r.settle(500);
    expect(find.text('You’re back online'), findsOneWidget);
    await r.settle(3000);
    expect(find.text('You’re back online'), findsNothing);
  });

  testWidgets('ten times in a row, quickly', (t) async {
    final (r, h) = await start(t);
    for (var i = 0; i < 10; i++) {
      await h.minimise();
      await h.flip(false, quiet: i.isOdd);
      await h.flip(true, quiet: i % 3 == 0);
      await h.open();
    }
    await r.settle(4500);
    expect(r.store.offline, isFalse);
    expect(find.text(band), findsNothing);
    await r.settle(3000);
  });

  testWidgets('pulling the page down on a network that goes nowhere always ends', (t) async {
    final (r, _) = await start(t);
    r.server.waitFor = 90000;
    await t.fling(find.byType(Scrollable).first, const Offset(0, 420), 1200);
    await r.settle(1500);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    var told = false, ended = 0;
    for (var i = 1; i <= 34; i++) {
      await t.pump(const Duration(milliseconds: 500));
      told |= find.textContaining('That didn’t load').evaluate().isNotEmpty;
      if (ended == 0 && find.byType(RefreshProgressIndicator).evaluate().isEmpty) ended = i;
    }
    expect(told, isTrue);
    expect(ended, inInclusiveRange(1, 30), reason: 'it stops turning within 15 seconds');
    r.server.waitFor = 0;
    await t.pump(const Duration(seconds: 95));
    await r.settle(4000);
  });

  testWidgets('the network goes while they sign in, and they try again', (t) async {
    final (r, h) = await start(t);
    await r.go('login');
    if (find.text('Continue with email').evaluate().isNotEmpty) await r.tap('Continue with email');
    await h.flip(false);
    await r.settle(600);
    expect(find.text(band), findsOneWidget);
    await h.minimise();
    await h.flip(true);
    await h.open();
    await r.settle(700);
    expect(find.text(band), findsNothing);
    await r.settle(3000);
  });

  for (final (side, page) in [(Side.market, 'cart'), (Side.food, 'forders'), (Side.shop, 'today'), (Side.ride, 'rides')]) {
    testWidgets('plane mode for a while, on ${side.name}', (t) async {
      final (r, h) = await start(t, side: side);
      await r.open(page);
      await h.flip(false);
      await r.settle(400);
      expect(find.text(band), findsOneWidget);
      // The phone is in their pocket.
      await h.minimise();
      await t.pump(const Duration(minutes: 40));
      await h.open();
      await r.settle(700);
      expect(find.text(band), findsOneWidget);
      await h.flip(true);
      await r.settle(900);
      expect(find.text(band), findsNothing);
      expect(r.page, page);
      await r.settle(3000);
    });
  }

  testWidgets('from Wi-Fi to mobile data while the app is open', (t) async {
    final (r, h) = await start(t);
    for (var i = 0; i < 4; i++) {
      await h.flip(true);
      await r.settle(300);
      expect(find.text(band), findsNothing);
    }
    expect(r.store.offline, isFalse);
    await r.settle(3000);
  });

  testWidgets('they go to their bank’s app to pay, and turn data off and on there', (t) async {
    final (r, h) = await start(t, member: true);
    r.store.cart = [CartItem(id: '11', size: '41')];
    r.store.changed();
    await r.open('cart');
    await r.tap('Checkout');
    await r.fill('name', 'Aisha Bello');
    await r.fill('phone', '08030000000');
    await r.fill('address', 'Room 12, Unity Hostel');
    await r.tap('Continue');
    await r.tap('Pay ₦16,200');
    expect(r.page, 'transfer');
    await h.minimise();
    await h.flip(false);
    await t.pump(const Duration(minutes: 4));
    await h.flip(true);
    await h.open();
    await r.settle(700);
    expect(find.text(band), findsNothing);
    r.has(['Send exactly', '₦16,200']);
    await r.tap('I’ve sent the money');
    await r.settle(600);
    expect(r.server.orders.length, 1);
    await r.settle(3000);
  });

  testWidgets('a call while they’re filling something in: what they typed is still there', (t) async {
    final (r, h) = await start(t);
    await r.go('signup');
    await r.fill('name', 'Aisha Bello');
    await r.fill('email', 'aisha.b@example.com');
    await h.minimise();
    await h.flip(false);
    await t.pump(const Duration(minutes: 12));
    await h.flip(true);
    await h.open();
    await r.settle(700);
    expect((r.page, r.value('name'), r.value('email')), ('signup', 'Aisha Bello', 'aisha.b@example.com'));
    expect(find.text(band), findsNothing);
    await r.settle(3000);
  });

  testWidgets('an order comes while a seller’s phone is off the network', (t) async {
    final (r, h) = await start(t, side: Side.shop);
    await h.minimise();
    await h.flip(false);
    r.server.sell(what: const [(11, '41', 1)]);
    await t.pump(const Duration(minutes: 9));
    await h.flip(true);
    await h.open();
    await r.settle(900);
    r.has(['New order', 'Running shoes']);
    expect(find.text(band), findsNothing);
    await r.settle(3000);
  });

  testWidgets('data is on but it’s finished: every button gives an answer, and works again after', (t) async {
    final (r, _) = await start(t, side: Side.shop);
    final o = r.server.sell(what: const [(11, '41', 1)]);
    r.server
      ..accept(o)
      ..ready(o);
    await r.store.refresh();
    await r.go('sale', [o.ref]);
    r.server.dead = true;
    await r.tap('I’ll take it there, +₦1,200');
    await r.settle(400);
    expect(o.self, isFalse);
    expect(r.toast, isNotNull);
    r.server.dead = false;
    await r.settle(3000);
    // It arrives, but its answer doesn't. Then they tap again.
    r.server.lose = true;
    await r.tap('I’ll take it there, +₦1,200');
    await r.settle(600);
    expect(o.self, isTrue);
    for (var i = 0; i < 40 && !r.shows('I’m on my way'); i++) {
      await r.settle(500);
    }
    await r.tap('I’m on my way');
    await r.settle(400);
    expect(o.stage, 2);
    await r.settle(4000);
  });

  testWidgets('their network can’t get to us: signing in says so, and works on another network', (t) async {
    final (r, h) = await start(t);
    await r.go('login');
    await r.fill('email', Server.email);
    await r.fill('pw', Server.secret);
    await h.change(blocked: true);
    await r.tap('Log in', last: true);
    await r.settle(500);
    expect(r.page, 'login');
    expect(r.shows(Api.far) || r.toast == Api.far, isTrue, reason: 'it says why');
    await h.change(blocked: false);
    await r.tap('Log in', last: true);
    await r.settle(500);
    expect(r.store.who, isNotNull);
    await r.settle(6000);
  });

  testWidgets('opened on a network that can’t get to us: it says so, and the shops come by themselves on another one', (t) async {
    final (r, h) = await start(t);
    clearShelves();
    r.store
      ..stocked = false
      ..changed();
    await h.change(blocked: true);
    r.store.refresh().ignore();
    await r.open('home');
    await r.settle(300);
    r.has([Api.farTitle, Api.far]);
    // Then the phone finds that nothing else opens either.
    h.works = false;
    h._tell();
    await r.settle(300);
    r.has([Api.emptyTitle, Api.empty]);
    r.hasNot(['VPN']);
    await h.change(blocked: false);
    await r.settle(1200);
    r.hasNot([Api.farTitle, Api.emptyTitle]);
    expect(r.store.stocked, isTrue);
    await r.settle(6000);
  });

  testWidgets('pulling the page down on a network that can’t get to us', (t) async {
    final (r, h) = await start(t);
    await h.change(blocked: true);
    r.nav.again().ignore();
    await r.settle(600);
    expect(r.toast, Api.far);
    // Long enough to read.
    await r.settle(3500);
    expect(r.toast, Api.far);
    await r.settle(4000);
    expect(r.toast, isNull);
  });
}
