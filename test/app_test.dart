import 'dart:convert';

import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/pages/choose.dart';
import 'package:malete_marketplace/pages/welcome.dart';
import 'package:malete_marketplace/widgets/doors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';
import 'scenes.dart';

void main() {
  testWidgets('the welcome plays for a while without trouble, then opens the choice', (t) async {
    final r = await Robot.start(t, welcomed: false, side: null, motion: true);
    expect(find.byType(WelcomePage), findsOneWidget);
    for (var i = 0; i < 400; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.text('Get started'));
    await r.settle(300);
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byType(ChoosePage), findsOneWidget);
    expect(r.store.welcomed, isTrue);
  });

  for (final member in [false, true]) {
    testWidgets('it’s there every time the app opens${member ? ', logged in' : ''}', (t) async {
      SharedPreferences.setMockInitialValues({if (member) 'malete.pass': 'let-me-in'});
      final prefs = await SharedPreferences.getInstance();
      final before = Store(api: Server(), prefs: prefs)
        ..started = true
        ..welcomed = true
        ..side = Side.food
        ..changed();
      await t.pump();
      before.dispose();

      final r = await Robot.start(t, welcomed: false, side: null, prefs: prefs, motion: true);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.text('Welcome, Aisha'), member ? findsOneWidget : findsNothing);
      // The button is up within two seconds.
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

  buyer('pages slide in and out, one at a time', motion: true, (r) async {
    r.nav.go('help');
    await r.t.pump();
    await r.t.pump(const Duration(milliseconds: 80));
    double left() => r.t.getTopLeft(find.byKey(r.nav.top.key)).dx;
    expect(r.nav.top.settled, isFalse);
    expect(find.text('Shops in Malete'), findsOneWidget, reason: 'Home still shows underneath');
    await r.settle(300);
    expect(r.nav.top.settled, isTrue);
    expect(left(), 0);
    expect(find.text('Shops in Malete'), findsNothing, reason: 'Home rests while it is covered');
    r.nav.back();
    await r.t.pump();
    await r.t.pump(const Duration(milliseconds: 60));
    expect(r.pages, ['home', 'help']);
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

  buyer('Back returns to the same place on the page', motion: true, (r) async {
    ScrollPosition at() => r.t
        .state<ScrollableState>(
          r.within(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)).first,
        )
        .position;
    at().jumpTo(180);
    await r.settle();
    await r.go('product', ['11']);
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

    final o = mine(r.server);
    r.server
      ..accept(o)
      ..ready(o)
      ..take(o)
      ..collect(o);
    await r.news();
    // The biker on the road, then leaving, and the door opening.
    await r.go('order', [o.ref]);
    await watch();
    expect(find.byType(Rider), findsOneWidget);
    r.server.finish(o);
    await r.store.pull();
    await r.t.pump();
    expect(find.byType(Rider), findsOneWidget, reason: 'It drives off first');
    await watch();
    expect(find.byType(Rider), findsNothing);
    await watch();
  });

  test('everything is remembered after closing the app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = Store(api: Server(), prefs: prefs)..welcomed = true;
    await a.logIn(Server.email, Server.secret);
    await a.pullFront();
    a.saved.add('14');
    a.cart = [CartItem(id: '11', size: '41')];
    a.food = [FoodLine(dish: '21', quantity: 2)];
    a
      ..lite = true
      ..changed();
    await Future<void>.delayed(Duration.zero);
    a.dispose();

    final s = Server(), b = Store(api: s, prefs: prefs);
    expect(s.pass, 'let-me-in');
    await b.refresh();
    expect(b.welcomed, isTrue);
    expect(b.who!.name, 'Aisha Bello');
    expect(b.saved, contains('14'));
    expect(b.cart.single.size, '41');
    expect(b.food.single.quantity, 2);
    expect(b.lite, isTrue);
    for (final k in prefs.getKeys()) {
      expect('${prefs.get(k)}', isNot(contains(Server.secret)));
    }
    b.dispose();
  });

  for (final bad in ['not json', '{}', jsonEncode({'welcomed': true, 'cart': 5})]) {
    test('damaged data does not stop the app opening: $bad', () async {
      SharedPreferences.setMockInitialValues({'malete.v1': bad, 'malete.v2': bad});
      final s = Store(api: Server(), prefs: await SharedPreferences.getInstance());
      expect(s.cartCount, 0);
      s.dispose();
    });
  }

  buyer('logged out somewhere else', member: true, (r) async {
    r.server.pass = null;
    await r.store.pull();
    await r.settle();
    expect(r.store.who, isNull);
    await r.tab('Account');
    expect(r.shows('Log in'), isTrue);
  });
}
