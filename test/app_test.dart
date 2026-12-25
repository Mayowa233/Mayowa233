import 'dart:convert';

import 'package:malete_marketplace/data/catalog.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/search.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/pages/choose.dart';
import 'package:malete_marketplace/pages/welcome.dart';
import 'package:malete_marketplace/widgets/doors.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';

void main() {
  testWidgets('the welcome screen plays, then opens the shop', (t) async {
    final r = await Robot.start(t, welcomed: false, motion: true);
    expect(find.byType(WelcomePage), findsOneWidget);
    // The whole opening, and several rounds of changing products.
    for (var i = 0; i < 400; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.text('Get started'));
    await r.settle(300);
    expect(find.byType(WelcomePage), findsNothing);
    expect(r.page, 'home');
    expect(r.store.welcomed, isTrue);
  });

  for (final member in [false, true]) {
    testWidgets('it’s there every time the app opens${member ? ', logged in' : ''}', (t) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final before = Store(startAt: morning, prefs: prefs)
        ..started = true
        ..welcomed = true
        ..side = Side.food;
      if (member) before.enter(sampleUser(phone, passwordHash: hashPassword(password)));
      before.changed();
      await t.pump();
      before.dispose();

      final r = await Robot.start(t, welcomed: false, side: null, prefs: prefs, motion: true);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.text('Welcome, Aisha'), member ? findsOneWidget : findsNothing);
      expect(find.text('Log in'), member ? findsNothing : findsOneWidget);
      // The logo is already there, so the button is up within two seconds.
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      final button = find.text(member ? 'Continue' : 'Get started');
      final seen = t.widget<Opacity>(find.ancestor(of: button, matching: find.byType(Opacity)).first);
      expect(seen.opacity, 1);
      await t.tap(button);
      await r.settle(300);
      expect(find.byType(WelcomePage), findsNothing);
      expect(find.byType(ChoosePage), findsOneWidget);
    });
  }

  testWidgets('logging in from the welcome screen', (t) async {
    final r = await Robot.start(t, welcomed: false);
    await t.tap(find.text('Log in'));
    await r.settle(300);
    expect(r.page, 'login');
  });

  buyer('pages slide in and out, one at a time', motion: true, (r) async {
    r.nav.go('shops');
    await r.t.pump();
    await r.t.pump(const Duration(milliseconds: 80));
    double left() => r.t.getTopLeft(find.byKey(r.nav.top.key)).dx;
    expect(find.text('Shops in Malete'), findsWidgets);
    expect(r.nav.top.settled, isFalse);
    expect(find.text('New today'), findsOneWidget, reason: 'Home still shows underneath');
    await r.settle(300);
    expect(r.nav.top.settled, isTrue);
    expect(left(), 0);
    expect(find.text('New today'), findsNothing, reason: 'Home rests while it is covered');
    r.nav.back();
    await r.t.pump();
    await r.t.pump(const Duration(milliseconds: 60));
    expect(r.pages, ['home', 'shops']);
    expect(r.page, 'home');
    await r.settle(300);
    expect(r.pages, ['home']);
  });

  buyer('tapping quickly between pages leaves nothing behind', motion: true, (r) async {
    for (final p in ['shops', 'help', 'settings']) {
      r.nav.go(p);
      await r.t.pump(const Duration(milliseconds: 40));
    }
    r.nav
      ..back()
      ..back();
    await r.t.pump(const Duration(milliseconds: 30));
    r.nav.go('categories');
    await r.settle(400);
    await r.settle(400);
    expect(r.pages, ['home', 'shops', 'categories']);
    r.nav.swap('help');
    await r.settle(400);
    await r.settle(400);
    expect(r.pages, ['home', 'shops', 'help']);
  });

  buyer('Back returns to the same place in the list', motion: true, (r) async {
    await r.go('list', ['Shoes']);
    await r.settle(300);
    ScrollPosition at() => r.t
        .state<ScrollableState>(
          r.within(find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )).first,
        )
        .position;
    at().jumpTo(180);
    await r.settle();
    await r.go('product', ['navy']);
    await r.settle(300);
    await r.back();
    await r.settle(300);
    expect(at().pixels, 180);
  });

  buyer('Back from another tab goes home first, then leaves the app', (r) async {
    await r.tab('Categories');
    expect(r.nav.atRoot, isFalse);
    await r.back();
    expect(r.page, 'home');
    expect(r.nav.atRoot, isTrue);
  });

  buyer('every animation runs from start to end', motion: true, member: true, (r) async {
    Future<void> watch() async {
      for (var i = 0; i < 60; i++) {
        await r.t.pump(const Duration(milliseconds: 33));
      }
    }

    // The rider on the road, leaving, and the door opening.
    await r.open('account', 'order', ['a']);
    await watch();
    expect(find.byType(Rider), findsOneWidget);
    await r.t.ensureVisible(r.button('Show the next step'));
    await r.t.pump();
    await r.t.tap(r.button('Show the next step'));
    await r.t.pump();
    expect(find.byType(Rider), findsOneWidget, reason: 'It drives off first');
    await watch();
    expect(find.byType(Rider), findsNothing);
    await r.t.pump(const Duration(seconds: 2));
    // The order doors.
    r.store.placeOrder();
    await r.open('placed');
    await watch();
    expect(find.byType(PlacedDoors), findsOneWidget);
    // The buyer's own door.
    await r.open('account', 'inside', ['new']);
    await watch();
    expect(r.t.widget<Street>(find.byType(Street)).open, isTrue);
    // Chat bubbles and typing dots.
    await r.open('home', 'chat', ['fola']);
    await r.settle(300);
    await r.t.tap(r.button('Can I collect it today?'));
    await watch();
    await watch();
    r.has(['near the school gate']);
  });

  test('everything is remembered after closing the app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = Store(prefs: prefs, startAt: morning)..welcomed = true;
    a.enter(sampleUser(phone, passwordHash: hashPassword(password)));
    a.saved.add('mug');
    a.placeOrder();
    a.startShopChat('campus', const About.product('pack'));
    a.sendMessage(a.chatBy('campus')!, text: 'Hello');
    a
      ..push = true
      ..lite = true
      ..changed();
    await Future<void>.delayed(Duration.zero);
    a.dispose();

    final b = Store(prefs: prefs, startAt: morning);
    expect(b.welcomed, isTrue);
    expect(b.user!.name, 'Aisha Bello');
    expect(passwordMatches(b.user!, password), isTrue);
    expect(b.saved, contains('mug'));
    expect(b.cart, isEmpty);
    expect(b.mine, hasLength(2));
    expect(b.mine.first.number, 'MM-20418');
    expect(b.push, isTrue);
    expect(b.lite, isTrue);
    expect(prefs.getString('malete.v1'), isNot(contains(password)));
    b.dispose();
  });

  for (final bad in ['not json', '{}', jsonEncode({'welcomed': true, 'cart': 5})]) {
    test('damaged data does not stop the app opening: $bad', () async {
      SharedPreferences.setMockInitialValues({'malete.v1': bad});
      final s = Store(prefs: await SharedPreferences.getInstance(), startAt: morning);
      expect(s.cartCount, 2);
      s.dispose();
    });
  }

  test('small spelling mistakes still find things', () {
    for (final typed in ['sneker', 'snekers', 'runing', 'bakpack', 'hedphones']) {
      expect(search(typed).items, isNotEmpty, reason: typed);
    }
    expect(search('drone').items, isEmpty);
  });

  test('every picture named in the catalogue is in the app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files = manifest.listAssets().toSet();
    for (final p in products.values) {
      for (final n in {...p.photos(), for (var c = 0; c < p.colours.length; c++) ...p.photos(c)}) {
        expect(files, contains('assets/img/$n.webp'), reason: p.id);
      }
      expect(shops, contains(p.shop));
      expect(categories.map((c) => c.name), contains(p.cat));
    }
    for (final s in shops.values) {
      if (s.photo != null) expect(files, contains('assets/img/${s.photo}.webp'), reason: s.id);
    }
  });

  testWidgets('opened in the middle of the night, the samples still make sense', (t) async {
    // The test clock starts at whatever time it is, so only check it is a daytime clock.
    final s = Store();
    expect(s.now().hour, inInclusiveRange(8, 17));
    s.dispose();
  });
}
