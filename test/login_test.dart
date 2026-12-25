import 'package:malete_marketplace/logic/api.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/pages/login.dart';
import 'package:malete_marketplace/pages/welcome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';

/// Lets the page after "That's it" come in.
Future<void> typeCode(Robot r, String code) async {
  await r.t.enterText(r.within(find.byType(EditableText)).first, code);
  await r.settle();
  await r.settle(600);
  await r.settle();
}

void main() {
  buyer('creating an account with an email and a password', (r) async {
    r.server.user
      ..['name'] = ''
      ..['email'] = '';
    await r.tab('Account');
    await r.tap('Create account');
    await r.tap('Create account', last: true);
    r.has(['Enter your full name', 'Enter your email address']);
    r.hasNot(['Phone', 'phone']);
    await r.fill('name', 'Tobi Ola');
    await r.fill('email', 'tobi@example.com');
    await r.fill('pw', 'short');
    await r.tap('Create account', last: true);
    expect(r.page, 'signup');
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Create account', last: true);
    expect(r.page, 'code');
    r.has(['We emailed a 6-digit code to tobi@example.com']);
    await typeCode(r, '111111');
    r.has(['That’s not the code']);
    expect(r.store.who, isNull);
    await typeCode(r, '123456');
    expect(r.store.who!.name, 'Tobi Ola');
    expect(r.page, 'account');
    r.has(['Tobi Ola', 'tobi@example.com']);
  });

  buyer('an email that already has an account', (r) async {
    await r.go('signup');
    await r.fill('name', 'Aisha Bello');
    await r.fill('email', Server.email);
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Create account', last: true);
    r.has(['This email has an account. Log in instead.']);
  });

  buyer('logging in, wrong and then right', (r) async {
    await r.go('login');
    await r.tap('Log in', last: true);
    r.has(['Enter your email address', 'Enter your password']);
    await r.fill('email', Server.email);
    await r.fill('pw', 'not it at all');
    await r.tap('Log in', last: true);
    r.has(['That email and password don’t match.']);
    await r.fill('pw', Server.secret);
    await r.enter();
    expect(r.store.who!.email, Server.email);
    expect(r.page, isNot('login'));
  });

  buyer('a forgotten password', (r) async {
    await r.go('login');
    await r.tap('Forgot password?');
    await r.fill('email', Server.email);
    await r.tap('Send code');
    expect(r.page, 'code');
    await typeCode(r, '123456');
    expect(r.page, 'newpass');
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Save password');
    expect(r.server.accounts[Server.email], 'blue kettle 22');
    expect(r.store.who, isNotNull);
    expect(r.page, isNot('newpass'));
  });

  buyer('no email yet: another code after a minute', (r) async {
    await r.go('forgot');
    await r.fill('email', Server.email);
    await r.tap('Send code');
    expect(r.shows('Send a new code'), isFalse);
    for (var i = 0; i < 62; i++) {
      await r.t.pump(const Duration(seconds: 1));
    }
    await r.tap('Send a new code');
    expect(r.server.asked.where((a) => a == 'login/send'), hasLength(2));
    expect(r.toast, 'New code sent');
  });

  group('Google', () {
    buyer('it isn’t offered until it’s set up', (r) async {
      await r.go('login');
      expect(find.byType(GoogleBtn), findsNothing);
      expect(r.shows('Log in'), isTrue);
    });

    for (final page in ['login', 'signup']) {
      testWidgets('it comes first on $page, then email', (t) async {
        final r = await Robot.start(t, server: Server()..google = 'x.apps.googleusercontent.com');
        await r.go(page);
        expect(find.byType(GoogleBtn), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        final other = t.getTopLeft(r.button('Use email'));
        expect(other.dy, greaterThan(t.getTopLeft(find.byType(GoogleBtn)).dy));
        await r.tap('Use email');
        expect(r.field('email'), findsOneWidget);
        expect(find.byType(GoogleBtn), findsOneWidget);
      });
    }
  });

  group('sellers and bikers', () {
    Future<Robot> welcome(WidgetTester t, {Server? server}) async {
      final r = await Robot.start(t, server: server, welcomed: false, side: null);
      await r.settle(2500);
      return r;
    }

    testWidgets('the welcome has a way in for each of them, and no other log in', (t) async {
      await welcome(t);
      expect(find.byType(WelcomePage), findsOneWidget);
      double y(String s) => t.getTopLeft(find.text(s)).dy;
      expect(y('Get started'), lessThan(y('Sign in as a seller')));
      expect(y('Get started'), lessThan(y('Sign in as a biker')));
      expect(find.textContaining('lready have'), findsNothing);
      expect(find.text('Log in'), findsNothing);
    });

    for (final (who, side, page) in const [('seller', Side.shop, 'today'), ('biker', Side.ride, 'rides')]) {
      testWidgets('a $who signs in and lands at work', (t) async {
        final s = Server();
        who == 'seller' ? s.makeSeller() : s.makeBiker();
        final r = await welcome(t, server: s);
        await t.tap(find.text('Sign in as a $who'));
        await r.settle(400);
        expect(r.page, 'login');
        r.has(['Sign in as a $who', 'Don’t have an account?', 'Sign up']);
        await r.fill('email', Server.email);
        await r.fill('pw', Server.secret);
        await r.tap('Sign in', last: true);
        await r.settle(900);
        expect(r.store.side, side);
        expect(r.page, page);
      });
    }

    for (final (who, path, side) in const [('seller', '/signup', Side.shop), ('biker', '/drive/join', Side.ride)]) {
      testWidgets('a new $who signs up, comes back, and is already logged in', (t) async {
        final r = await welcome(t);
        await t.tap(find.text('Sign in as a $who'));
        await r.settle(400);
        // While they're away they make their account.
        r.answers['site'] = {'pass': 'their-new-pass'};
        who == 'seller' ? r.server.makeSeller() : r.server.makeBiker(status: 'waiting');
        await r.tap('Sign up');
        await r.settle(900);
        final (_, sent) = r.asked.firstWhere((a) => a.$1 == 'site');
        expect((sent! as Map)['path'], path);
        expect(r.server.pass, 'their-new-pass');
        expect(r.store.who!.name, 'Aisha Bello');
        expect(r.store.side, side);
        expect(r.page, who == 'seller' ? 'today' : 'rides');
      });
    }

    testWidgets('someone who came back without signing up is still here', (t) async {
      final r = await welcome(t);
      await t.tap(find.text('Sign in as a seller'));
      await r.settle(400);
      r.answers['site'] = {'pass': null, 'go': null};
      await r.tap('Sign up');
      expect(r.page, 'login');
      expect(r.store.who, isNull);
      await r.back();
      await r.settle(400);
      expect(find.byType(WelcomePage).evaluate().isNotEmpty || r.nav.choosing, isTrue);
    });

    group('staying logged in', () {
      testWidgets('an old answer doesn’t log out someone who has just logged in', (t) async {
        final r = await Robot.start(t);
        r.server.waitFor = 500;
        final old = r.store.pullMe();
        await t.pump(const Duration(milliseconds: 100));
        r.server.waitFor = 0;
        await r.store.bring('let-me-in');
        expect(r.store.who!.email, Server.email);
        await t.pump(const Duration(milliseconds: 600));
        await old;
        expect(r.store.who, isNotNull);
        expect(r.server.pass, isNotNull);
      });

      testWidgets('a Wi-Fi’s own page logs nobody out, and our server does', (t) async {
        final r = await Robot.start(t, member: true);
        r.server.broken = const Problem('Log in to the Wi-Fi', status: 401);
        await r.store.pullMe();
        await r.settle();
        expect(r.store.who, isNotNull);
        r.server.broken = Problem('Log in first.', status: 401, data: J(const {'error': 'Log in first.'}));
        await r.store.pull();
        await r.settle();
        expect(r.store.who, isNull);
      });

      testWidgets('closing the app keeps them logged in, on every side', (t) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final r = await Robot.start(t, prefs: prefs);
        await r.go('login');
        await r.fill('email', Server.email);
        await r.fill('pw', Server.secret);
        await r.enter();
        await r.settle(400);
        expect(prefs.getString('malete.pass'), isNotNull);
        // Opened again without a connection, and then with one.
        for (final offline in const [true, false]) {
          final store = Store(api: Server(), prefs: prefs);
          expect(store.api.pass, isNotNull);
          expect(store.who!.email, Server.email);
          if (!offline) await store.refresh();
          expect(store.who, isNotNull);
          store.dispose();
        }
        await r.open('account');
        await r.tap('Log out');
        if (r.sheetOpen) await r.tap('Log out', last: true);
        await r.settle(400);
        expect(prefs.getString('malete.pass'), isNull);
      });
    });

    testWidgets('a buyer signing in as a seller opens a shop first', (t) async {
      final r = await welcome(t);
      await t.tap(find.text('Sign in as a seller'));
      await r.settle(400);
      await r.fill('email', Server.email);
      await r.fill('pw', Server.secret);
      await r.tap('Sign in', last: true);
      await r.settle(400);
      expect(r.page, 'apply');
      r.has(['Open your shop']);
      r.server.makeSeller();
      r.answers['site'] = {'pass': r.server.pass};
      await r.tap('Open a shop');
      await r.settle(900);
      expect(r.page, 'today');
    });
  });
}
