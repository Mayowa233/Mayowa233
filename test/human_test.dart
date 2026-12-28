// What really happens to people: the network goes in the middle, the phone closes the app, they leave before it has
// loaded, they tap again because nothing seems to happen.
import 'dart:io';
import 'dart:typed_data';

import 'package:malete_marketplace/actions.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/api.dart';
import 'package:malete_marketplace/logic/camera.dart';
import 'package:malete_marketplace/shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';
import 'scenes.dart';

const _lost = 'We can’t reach Malete. Check your connection and try again.';

/// A phone that was full while it recorded.
class FullPhone extends NoCamera {
  @override
  Future<Uint8List> read(String path) async => throw const FileSystemException('No space left on device');
}

void main() {
  Future<SharedPreferences> phone([Map<String, Object> has = const {}]) {
    SharedPreferences.setMockInitialValues(has);
    return SharedPreferences.getInstance();
  }

  /// Past the welcome, the way someone gets there.
  Future<void> inside(Robot r) async {
    await r.pick('Continue');
    await r.pick('Marketplace');
    await r.settle(900);
  }

  /// At the last step before paying, on a phone that remembers.
  Future<Robot> paying(WidgetTester t) async {
    final r = await Robot.start(t, member: true, prefs: await phone());
    r.store.cart = [CartItem(id: '14')];
    fillForm(r);
    r.store.changed();
    await r.open('cart', 'payment');
    return r;
  }

  testWidgets('the phone closes the app before they paid: the cart and what they typed are still there', (t) async {
    var r = await Robot.start(t, member: true, prefs: await phone());
    r.store.cart = [CartItem(id: '11', size: '41', quantity: 2)];
    r.store.changed();
    await r.open('cart');
    await r.tap('Checkout');
    await r.fill('address', 'Room 12, Unity Hostel');
    await r.fill('landmark', 'Opposite the mosque');
    await t.pump(const Duration(seconds: 1));
    r = await r.killed();
    await inside(r);
    await r.open('cart');
    r.has(['Running shoes']);
    await r.tap('Checkout');
    expect((r.value('address'), r.value('landmark')), ('Room 12, Unity Hostel', 'Opposite the mosque'));
  });

  testWidgets('closed while they were at the bank: the transfer is still there', (t) async {
    var r = await paying(t);
    await r.tap('Pay ₦3,700');
    expect(r.page, 'transfer');
    r = await r.killed();
    await inside(r);
    await r.go('orders');
    r.has(['Waiting for your transfer', 'Coffee mug']);
    await r.tap('Waiting for your transfer');
    await r.tap('Pay for it');
    expect(r.page, 'transfer');
    r.has(['₦3,700']);
    expect(r.store.cartCount, 0);
    expect(r.server.orders, hasLength(1));
  });

  testWidgets('the order went through, but the answer never came', (t) async {
    final r = await paying(t);
    r.server.lose = true;
    await r.tap('Pay ₦3,700');
    expect(r.toast, _lost);
    expect(r.server.orders, hasLength(1));
    // They look at their orders, and it's there.
    await r.news();
    await r.go('orders');
    r.has(['Waiting for your transfer', 'Coffee mug']);
  });

  testWidgets('they leave while it’s still paying, and hear about it where they are', (t) async {
    final r = await paying(t);
    r.server.waitFor = 4000;
    await r.tap('Pay ₦3,700');
    await r.back();
    final page = r.page;
    expect(page, isNot('payment'));
    await r.settle(4200);
    expect(r.page, page, reason: 'Nobody is pulled away from what they’re looking at');
    expect(r.toast, 'Your order is waiting for your transfer');
    r.server.waitFor = 0;
    await r.tapToast();
    expect(r.page, 'transfer');
    r.has(['₦3,700']);
    await r.settle(5000);
  });

  testWidgets('they tap again and again because it’s slow', (t) async {
    final r = await paying(t);
    r.server.waitFor = 3000;
    final at = t.getCenter(r.button('Pay ₦3,700'));
    for (var i = 0; i < 6; i++) {
      await t.tapAt(at);
      await t.pump(const Duration(milliseconds: 250));
    }
    r.server.waitFor = 0;
    await r.settle(4000);
    expect(r.server.orders, hasLength(1));
    expect(r.page, 'transfer');
  });

  testWidgets('something slow shows that it’s busy, and something quick doesn’t', (t) async {
    final r = await Robot.start(t, member: true);
    Finder line() => find.descendant(of: find.byType(Working), matching: find.byType(CustomPaint));
    await r.go('product', ['11']);
    r.server.waitFor = 300;
    await r.tap('Chat with seller');
    await r.settle(200);
    expect(line(), findsNothing);
    await r.settle(500);
    expect(r.page, 'chat');
    await r.back();
    r.server.waitFor = 5000;
    await r.go('product', ['14']);
    await r.tap('Chat with seller');
    await r.settle(900);
    expect(line(), findsOneWidget);
    // They had enough of it, and look at something else.
    await r.back();
    final page = r.page;
    r.server.waitFor = 0;
    await r.settle(5000);
    expect((r.page, line().evaluate().length), (page, 0));
  });

  testWidgets('logging out doesn’t wait for the network', (t) async {
    final r = await Robot.start(t, member: true, prefs: await phone());
    await r.go('settings');
    r.server.waitFor = 30000;
    r.nav.logOut().ignore();
    await r.settle();
    expect(r.store.who, isNull);
    expect(r.store.prefs!.getString('malete.pass'), isNull);
    await r.settle(31000);
    expect(r.store.who, isNull);
  });

  group('messages', () {
    Future<(Robot, Map<String, Object?>)> chat(WidgetTester t) async {
      final s = Server(), c = s.chat(shop: 1);
      final r = await Robot.start(t, server: s, member: true, prefs: await phone());
      await r.go('chat', ['${c['id']}']);
      return (r, c);
    }

    Future<void> say(Robot r, String text) async {
      await r.fill('message', text);
      await r.tap('Send');
      await r.settle(100);
    }

    List<String> got(Map<String, Object?> c) => [for (final m in c['messages']! as List) '${(m as Map)['text']}'];

    testWidgets('written without a network, they go by themselves when it’s back, in order', (t) async {
      final (r, c) = await chat(t);
      r.server.dead = true;
      await say(r, 'Good morning');
      await say(r, 'Do you have size 42?');
      expect('Not sent.'.allMatches(r.text), hasLength(2));
      expect(got(c), isEmpty);
      r.server.dead = false;
      await r.store.sendUnsent();
      await r.settle();
      expect(got(c), ['Good morning', 'Do you have size 42?']);
      r.hasNot(['Not sent.']);
      await r.news();
      expect('Good morning'.allMatches(r.text), hasLength(1));
    });

    testWidgets('they survive the app being closed', (t) async {
      var (r, c) = await chat(t);
      r.server.dead = true;
      await say(r, 'Good morning');
      r = await r.killed();
      expect(got(c), isEmpty);
      r.server.dead = false;
      await inside(r);
      await r.go('chat', ['${c['id']}']);
      r.has(['Good morning', 'Not sent.']);
      await r.store.sendUnsent();
      await r.settle();
      expect(got(c), ['Good morning']);
      r.hasNot(['Not sent.']);
    });

    testWidgets('one that did arrive isn’t shown or sent twice', (t) async {
      final (r, c) = await chat(t);
      await say(r, 'Ok');
      r.server.lose = true;
      await say(r, 'Ok');
      expect(got(c), ['Ok', 'Ok']);
      r.has(['Not sent.']);
      await r.news();
      r.hasNot(['Not sent.']);
      expect(RegExp(r'^Ok$', multiLine: true).allMatches(r.text), hasLength(2));
      await r.store.sendUnsent();
      await r.settle();
      expect(got(c), ['Ok', 'Ok']);
    });

    testWidgets('they aren’t kept for the next person on this phone', (t) async {
      final (r, _) = await chat(t);
      r.server.dead = true;
      await say(r, 'Good morning');
      await r.nav.logOut();
      await r.settle();
      expect(r.store.unsent, isEmpty);
      expect(r.store.prefs!.getString('malete.v2'), isNot(contains('Good morning')));
    });
  });

  group('a seller', () {
    Future<(Robot, Sale)> recorded(WidgetTester t, {Recorder Function() camera = NoCamera.new}) async {
      NoCamera.reset();
      openCamera = camera;
      final s = Server()..makeSeller(), o = s.sell(shop: 1, what: const [(11, '41', 1)]);
      final r = await Robot.start(t, server: s, side: Side.shop, prefs: await phone());
      await r.go('record', [o.ref]);
      await r.tap('Start recording');
      for (var i = 0; i < 24; i++) {
        await r.settle(480);
      }
      return (r, o);
    }

    testWidgets('loses the network while the video is sent, and doesn’t have to record it again', (t) async {
      final (r, o) = await recorded(t);
      r.server.dead = true;
      await r.tap('Continue');
      await r.settle(1700);
      expect(r.toast, isNotNull);
      expect(r.shows('Record again'), isTrue);
      r.server.dead = false;
      await r.tap('Continue');
      await r.settle(1700);
      await r.settle(1200);
      r.has(['86%']);
      expect(NoCamera.opened, 1);
      await r.tap('Accept');
      expect(o.accepted, greaterThan(0));
    });

    testWidgets('has a full phone', (t) async {
      final (r, _) = await recorded(t, camera: FullPhone.new);
      await r.tap('Continue');
      await r.settle(200);
      expect(r.toast, contains('Free up some space'));
      expect(r.shows('Record again'), isTrue);
    });

    testWidgets('accepts, and never hears that it worked', (t) async {
      final (r, o) = await recorded(t);
      await r.tap('Continue');
      await r.settle(1700);
      await r.settle(1200);
      r.server.lose = true;
      await r.tap('Accept');
      expect(o.accepted, greaterThan(0));
      expect(r.toast, _lost);
      await r.news();
      await r.back();
      await r.go('sale', [o.ref]);
      r.has(['Finding a biker']);
      expect(r.shows('Record it'), isFalse);
    });

    testWidgets('gets a call in the middle of recording', (t) async {
      NoCamera.reset();
      openCamera = NoCamera.new;
      final s = Server()..makeSeller(), o = s.sell(shop: 1, what: const [(11, '41', 1)]);
      final r = await Robot.start(t, server: s, side: Side.shop);
      await r.go('record', [o.ref]);
      await r.tap('Start recording');
      await r.settle(3000);
      for (final a in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        t.binding.handleAppLifecycleStateChanged(a);
      }
      await r.settle(60000);
      for (final a in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(a);
      }
      await r.settle(200);
      expect(r.shows('Start recording'), isTrue);
    });
  });

  testWidgets('a biker at the door without a network keeps the code they typed', (t) async {
    final s = Server()..makeBiker(), o = s.sell(shop: 1, what: const [(11, '41', 1)]);
    s
      ..accept(o)
      ..ready(o)
      ..take(o, other: false)
      ..collect(o);
    final r = await Robot.start(t, server: s, side: Side.ride);
    await r.go('job', [o.ref]);
    await r.tap('I’m at the door');
    await r.fill('code', '4821');
    s.dead = true;
    await r.tap('Delivered');
    await r.settle(100);
    expect((r.toast, r.value('code'), o.stage), (_lost, '4821', 2));
    s.dead = false;
    await r.tap('Delivered');
    expect(o.stage, 3);
  });

  testWidgets('someone who gave up on logging in isn’t taken anywhere later', (t) async {
    final r = await Robot.start(t);
    await r.go('login');
    await r.fill('email', Server.email);
    await r.fill('pw', Server.secret);
    r.server.waitFor = 5000;
    await r.tap('Log in', last: true);
    await r.back();
    await r.go('product', ['11']);
    await r.settle(5200);
    expect(r.page, 'product');
    expect(r.store.who, isNotNull);
    r.server.waitFor = 0;
    await r.settle(6000);
  });

  testWidgets('photos that didn’t come are fetched again when the network is back', (t) async {
    final s = Server()..noPhotos = true;
    final r = await Robot.start(t, server: s);
    r.has(['Running shoes', '₦15,000']);
    await r.go('product', ['11']);
    expect(r.shows('Add to cart'), isTrue);
    expect(t.takeException(), isNull);
  });

  group('what was saved on the phone is damaged', () {
    for (final (what, text) in [
      ('cut off', '{"welcomed":true,"cart":[{"i"'),
      ('empty', ''),
      ('something else', '[1,2,3]'),
      ('from another version', '{"welcomed":true,"cart":5,"form":{"n":4},"unsent":{"3":"x"},"tours":[1]}'),
    ]) {
      testWidgets(what, (t) async {
        final r = await Robot.start(t, prefs: await phone({'malete.v2': text, 'malete.front': text, 'malete.unheard': text}));
        r.has(['Running shoes']);
      });
    }
  });

  testWidgets('the shops changed while they were looking', (t) async {
    final r = await Robot.start(t, member: true);
    r.store.cart = [CartItem(id: '11', size: '41'), CartItem(id: '15')];
    await r.go('product', ['15']);
    r.server.items.removeWhere((i) => i['id'] == 15);
    await r.store.refresh();
    await r.settle();
    expect(t.takeException(), isNull);
    r.has(['Headphones']);
    await r.open('cart');
    r
      ..has(['Running shoes'])
      ..hasNot(['Headphones']);
  });

  testWidgets('nobody answers at all, on every page', (t) async {
    final r = await Robot.start(t, member: true);
    r.server.dead = true;
    for (final (name, args) in [
      ('home', <String>[]), ('product', ['11']), ('shop', ['1']), ('search', <String>[]), ('orders', <String>[]), ('wallet', <String>[]), //
      ('messages', <String>[]), ('notes', <String>[]), ('support', <String>[]), ('delacc', <String>[]), ('reviews', ['11']), ('settings', <String>[]),
    ]) {
      await r.go(name, args);
      await r.settle(300);
      expect(t.takeException(), isNull, reason: name);
      expect(r.text.trim(), isNotEmpty, reason: name);
      await r.back();
    }
  });

  testWidgets('a problem says what to do in plain words', (t) async {
    final r = await paying(t);
    for (final p in [const Problem(_lost), const Problem('Something went wrong on our side. Please try again in a minute.', status: 502)]) {
      r.server.broken = p;
      await r.tap('Pay ₦3,700');
      expect(r.toast, p.message);
      expect(r.enabled('Pay ₦3,700'), isTrue);
    }
  });
}
