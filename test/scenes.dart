import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/data/stock.dart';
import 'package:malete_marketplace/logic/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'robot.dart';

/// One page as somebody would see it, with what has to be true before it's opened.
class Scene {
  const Scene(this.name, this.open, {this.side = Side.market, this.member = false, this.before});
  final String name;
  final Side side;
  final bool member;
  final void Function(Server s)? before;
  final Future<void> Function(Robot r) open;

  /// Opens the app on this page.
  Future<Robot> show(WidgetTester t, {Size size = const Size(390, 844), double textScale = 1, bool motion = false}) async {
    openCamera = NoCamera.new;
    final server = Server();
    before?.call(server);
    final r = await Robot.start(t, server: server, side: side, member: member, size: size, textScale: textScale, motion: motion);
    await open(r);
    await r.settle(100);
    return r;
  }
}

/// Takes pictures of nothing.
class NoCamera extends Recorder {
  static bool allowed = true, broken = false;

  /// How long it takes to open, and how often it was opened.
  static Duration slow = Duration.zero;
  static int opened = 0, _open = 0;
  static void reset() {
    allowed = true;
    broken = false;
    slow = Duration.zero;
    opened = _open = 0;
  }

  /// Like a real one, it can't be opened twice at once.
  @override
  Future<Opened> open(int seconds) async {
    opened++;
    if (++_open > 1) return Opened.failed;
    if (slow > Duration.zero) await Future<void>.delayed(slow);
    if (!allowed || broken) _open = 0;
    return !allowed
        ? Opened.refused
        : broken
            ? Opened.failed
            : Opened.yes;
  }

  @override
  Widget preview() => const ColoredBox(color: Color(0xFF6B5A50));
  @override
  Future<void> start() async {}
  @override
  Future<String> stop() async => 'recording.mp4';
  @override
  Future<void> close() async => _open = 0;
  @override
  Future<Uint8List> read(String path) async => Uint8List(4000);
  @override
  VideoPlayerController player(String path) => VideoPlayerController.networkUrl(Uri.parse('https://example.com/$path'));
}

void fillForm(Robot r) => r.store.form
  ..name = 'Aisha Bello'
  ..phone = '0803 000 0000'
  ..address = 'Room 12, Unity Hostel'
  ..ready = true;

/// Two shops, and one of them sells something large as well as something small.
void fillCart(Robot r) => r.store.cart = [
      CartItem(id: '11', size: '41'),
      CartItem(id: '13'),
      CartItem(id: '14'),
    ];

void fillBasket(Robot r) => r.store.food = [
      FoodLine(dish: '21', quantity: 2),
      FoodLine(dish: '22', picks: {'Large'}),
      FoodLine(dish: '23'),
    ];

/// The buyer's own order, paid for.
Sale mine(Server s, {int shop = 1, List<(int, String, int)> what = const [(11, '41', 1)], String way = 'delivery'}) =>
    s.sell(shop: shop, what: what, way: way, name: 'Aisha Bello', place: 'Room 12, Unity Hostel')..payment = 99;

void _shapes(Server s) {
  s
    ..addItem(31, 1, 'Cold drink in a tall bottle', 'Shoes', 500, ['bottle', 'bottle-wide'], left: 9)
    ..addItem(32, 1, 'Cold drinks', 'Shoes', 900, ['bottle-wide'], left: 9)
    ..addItem(33, 4, 'Chilled drink', 'Drinks', 700, ['bottle'], left: 9)
    ..addItem(34, 4, 'Pepper rice', 'Rice', 1700, ['bottle-wide'], left: 9);
  s.shops.first['photo'] = '/media/bottle.webp';
}

Scene _page(String name, [List<String> args = const []]) => Scene('$name ${args.join(' ')}'.trim(), (r) {
      r.store.auth['email'] = 'aisha@example.com';
      return r.go(name, args);
    }, member: name == 'apply');

/// A page about one order, at every step it can be on.
Scene _order(String what, void Function(Server s, Sale o) then, {int shop = 1, List<(int, String, int)> lines = const [(11, '41', 1)], String way = 'delivery'}) =>
    Scene(
      'order, $what',
      (r) => r.go('order', ['MM-20418']),
      member: true,
      side: shop > 3 ? Side.food : Side.market,
      before: (s) => then(s, mine(s, shop: shop, what: lines, way: way)),
    );

Scene _sale(String what, void Function(Server s, Sale o) then,
        {int shop = 1, List<(int, String, int)> lines = const [(11, '41', 1)], String way = 'delivery', String page = 'sale', String note = ''}) =>
    Scene(
      page == 'sale' ? 'sale, $what' : what,
      (r) => page == 'sale' || page == 'record' ? r.go(page, ['MM-20418']) : r.open(page),
      side: Side.shop,
      before: (s) {
        s.makeSeller(id: shop);
        then(s, s.sell(shop: shop, what: lines, way: way, note: note));
      },
    );

/// Records an item, and goes on until it has a score.
Future<void> _recorded(Robot r) async {
  r.answers['frames'] = [base64Encode(File('assets/img/runner.webp').readAsBytesSync())];
  await r.go('record', ['MM-20418']);
  await r.tap('Start recording');
  for (var i = 0; i < 24; i++) {
    await r.settle(480);
  }
  await r.tap('Continue');
  await r.settle(1700);
  await r.settle(1300);
}

Scene _job(String what, void Function(Server s, Sale o) then, {int shop = 1, List<(int, String, int)> lines = const [(11, '41', 1)]}) =>
    Scene(
      'job, $what',
      (r) => r.go('job', ['MM-20418']),
      side: Side.ride,
      before: (s) {
        s.makeBiker();
        final o = s.sell(shop: shop, what: lines, note: 'Call me when you’re at the gate');
        s
          ..accept(o)
          ..ready(o)
          ..take(o, other: false);
        then(s, o);
      },
    );

Server s(Robot r) => r.server;

void _liked(Server s) => s
  ..liked()
  ..boost(14, 40)
  ..boost(21, 40);

/// A shop with some points, and something boosted.
void _earned(Server s, int shop) {
  s
    ..makeSeller(id: shop)
    ..earn('photo', 10)
    ..earn('bank', 10)
    ..earn('quick', 2, 'MM-20401')
    ..earn('done', 5, 'MM-20401')
    ..earn('stars', 5, 'MM-20401');
  if (shop < 4) s.earn('match', 5, 'MM-20407');
  s
    ..earn('done', 5, 'MM-20407')
    ..boost(shop < 4 ? 11 : 21, 40, now + 2 * day);
}

/// A shop that has been busy for a while.
void _busyShop(Server s, {int shop = 1}) {
  s.makeSeller(id: shop);
  final food = shop > 3;
  final what = food ? const [(21, '', 2), (23, '', 1)] : const [(11, '41', 1)];
  for (var i = 0; i < 7; i++) {
    final o = s.sell(shop: shop, what: what, name: ['Grace Ade', 'Sola Musa', 'Bola Kareem'][i % 3]);
    s
      ..accept(o)
      ..ready(o)
      ..take(o)
      ..collect(o)
      ..finish(o);
    o.done = now - (i * i % 7) * day;
    if (i > 3) o.settled = now;
  }
  final cook = s.sell(shop: shop, what: what, name: 'Kemi Alabi');
  s.accept(cook);
  if (!food) s.sell(shop: shop, name: 'Ife Bamidele').waitDay = now + 3 * day;
  final way = s.sell(shop: shop, what: what);
  s
    ..accept(way)
    ..ready(way)
    ..take(way)
    ..collect(way);
  s.sell(shop: shop, what: food ? what : const [(12, '40', 2)], name: 'Musa Ibrahim', note: 'Please call before you come');
}

void _news(Server s) {
  s
    ..tell('Your order will be ready in 3 days', 'Fola Footwear will have Running shoes on 28 December.', '/my/MM-20418')
    ..tell('Sani is at your door', 'Check your order, then give Sani your code.', '/my/MM-20418', 'door')
    ..tell('Fola Footwear', 'Yes, we have size 42.', '/chat/1', 'message');
}

void _chats(Server s, {bool theirs = false}) {
  final c = s.chat(shop: 1, item: 11, theirs: theirs);
  s.write(c, 'Good morning');
  (c['messages']! as List).add({'me': true, 'text': 'Good morning. Do you have size 42?', 'auto': false, 'at': now});
  s.write(c, 'Yes, we have it in white and in black.');
}

final scenes = <Scene>[
  // Looking around
  for (final p in const ['home', 'categories', 'shops', 'cart', 'account']) Scene(p, (r) => r.open(p)),
  Scene('saved', (r) => r.go('saved')),
  for (final (page, side) in const [('shops', Side.market), ('kitchens', Side.food)]) ...[
    Scene('many $page', (r) => r.open(page), side: side, before: (s) => s.grow()),
    for (final typed in const ['iya', 'mamats', 'nobody here'])
      Scene('many $page, $typed', (r) async {
        await r.open(page);
        await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), typed);
        await r.settle();
      }, side: side, before: (s) => s.grow()),
  ],
  Scene('searching for a shop', (r) => r.go('list', ['Results', 'fola']), before: (s) => s.grow()),
  const Scene('the welcome', _outside),
  const Scene('the welcome, buyer', _outside, member: true),
  Scene('the welcome, seller', _outside, member: true, before: (s) => s.makeSeller()),
  Scene('the welcome, biker', _outside, member: true, before: (s) => s.makeBiker()),
  Scene('the welcome, seller and biker', _outside, member: true, before: (s) => s..makeSeller()..makeBiker()),
  Scene('the two circles', (r) async {
    r.store.side = null;
    r.nav.crossed();
  }),
  for (final (name, args) in const <(String, List<String>)>[
    ('list', ['Shoes']),
    ('list', ['Results', 'shoe']),
    ('search', []),
    ('search', ['', 'sh']),
    ('none', ['drone']),
    ('product', ['11']),
    ('product', ['13']),
    ('product', ['16']),
    ('product', ['17']),
    ('reviews', ['11']),
    ('shop', ['1']),
    ('shop', ['3']),
    ('terms', []),
    ('biker-terms', []),
    ('privacy', []),
    ('settings', []),
    ('help', []),
    ('topic', ['0']),
    ('answer', ['3', '1']),
    ('signup', []),
    ('login', []),
    ('login', ['shop']),
    ('login', ['ride']),
    ('code', ['signup']),
    ('forgot', []),
    ('newpass', []),
    ('apply', ['shop']),
    ('apply', ['ride']),
    ('orders', []),
    ('messages', []),
    ('notes', []),
    ('wallet', []),
  ])
    _page(name, args),
  Scene('with Google, login', (r) => r.go('login'), before: (s) => s.google = 'x.apps.googleusercontent.com'),
  Scene('with Google, login shop', (r) => r.go('login', ['shop']), before: (s) => s.google = 'x.apps.googleusercontent.com'),
  Scene('with Google, login ride', (r) => r.go('login', ['ride']), before: (s) => s.google = 'x.apps.googleusercontent.com'),
  for (final (name, args) in const <(String, List<String>)>[
    ('home', []), ('categories', []), ('shops', []), ('list', ['Shoes']), ('saved', []), ('search', []), //
  ])
    Scene('nothing on sale, $name', (r) => name == 'home' || name == 'categories' || name == 'shops' ? r.open(name) : r.go(name, args), before: _empty),
  for (final name in const ['fhome', 'kitchens', 'fsearch', 'forders'])
    Scene('nothing on sale, $name', (r) => r.open(name), side: Side.food, before: _empty),
  for (final side in const [Side.market, Side.food]) ...[
    Scene('loading, ${side.name}', (r) => _unstocked(r, side), side: side),
    for (final (what, works) in [('provider', true), ('no data left', false)])
      Scene('$what, ${side.name}', (r) async {
        r.server
          ..dead = r.server.blocked = true
          ..works = works;
        await _unstocked(r, side);
        r.store.refresh().ignore();
        await r.settle(200);
      }, side: side),
    Scene('didn’t load, ${side.name}', (r) async {
      r.server.dead = true;
      await _unstocked(r, side);
      r.store.refresh().ignore();
      await r.settle(200);
    }, side: side),
  ],
  for (final side in Side.values)
    Scene('a newer app, ${side.name}', (r) async {
      r.store
        ..build = 20
        ..changed();
      await r.settle();
      await r.settle(600);
      await r.settle(400);
    }, side: side, before: (s) => s.app = {'build': 25, 'least': 10, 'url': 'https://example.com/app.apk'}),
  Scene('too old', (r) async => r.store
    ..build = 5
    ..changed(), before: (s) => s.app = {'build': 25, 'least': 10, 'url': 'https://example.com/app.apk'}),
  // After Later, it stays on their account.
  for (final (page, side, member) in const [('account', Side.market, false), ('account', Side.market, true), ('faccount', Side.food, true), ('desk', Side.shop, true), ('rider', Side.ride, true)])
    Scene('an update waiting, $page${member ? '' : ', not logged in'}', (r) async {
      r.store
        ..later = now + day
        ..build = 20;
      await r.open(page);
    }, side: side, member: member, before: (s) {
      s.app = {'build': 25, 'least': 10, 'url': 'https://example.com/app.apk'};
      if (side == Side.shop) s.makeSeller();
      if (side == Side.ride) s.makeBiker();
    }),

  // Asking us, and leaving
  Scene('support, nothing yet', (r) => r.go('support', ['Order MM-20418']), member: true),
  for (final side in const [Side.market, Side.food, Side.shop, Side.ride])
    Scene('support, ${side.name}', (r) => r.go('support'), side: side, member: true, before: _asked),
  Scene('delete, buyer', (r) => r.go('delacc'), member: true),
  Scene('delete, with money', (r) => r.go('delacc'), member: true, before: (s) => s.give(2500, 'Money back for MM-1')),
  Scene('delete, not yet', (r) => r.go('delacc'), member: true, before: (s) => s.unfinished = const ['MM-20418 is still on its way to you.', 'We’re still checking a transfer you sent.']),
  Scene('delete, seller', (r) => r.go('delacc'), side: Side.shop, before: (s) => s.owed = 14000),
  Scene('delete, seller without a bank', (r) => r.go('delacc'), side: Side.shop, before: (s) => s..owed = 14000..shopBank = false),
  Scene('delete, closing', (r) => r.go('delacc'), side: Side.shop, before: (s) {
    s.owed = 14000;
    s.closing = now;
  }),
  Scene('delete, biker', (r) => r.go('delacc'), side: Side.ride),

  // Buying
  for (final p in const ['cart', 'details', 'payment'])
    Scene('buying, $p', (r) async {
      fillCart(r);
      if (p == 'payment') fillForm(r);
      await r.open('cart', p == 'cart' ? null : p);
    }, member: p != 'cart'),
  for (final p in const ['cart', 'details', 'payment'])
    Scene('buying from a closed shop too, $p', (r) async {
      fillCart(r);
      r.store.cart.add(CartItem(id: '15'));
      fillForm(r);
      await r.open('cart', p == 'cart' ? null : p);
    }, member: true, before: (s) => s.shut(3)),
  Scene('buying, two shops', (r) async {
    r.store.cart = [CartItem(id: '11', size: '41'), CartItem(id: '14'), CartItem(id: '15')];
    await r.open('cart');
  }, member: true),
  for (final p in const ['cart', 'payment'])
    Scene('buying, all closed, $p', (r) async {
      r.store.cart = [CartItem(id: '15')];
      fillForm(r);
      await r.open('cart', p == 'cart' ? null : p);
    }, member: true, before: (s) => s.shut(3)),
  // Sellers take photos of every shape.
  for (final p in const ['home', 'product 31', 'list Shoes', 'shop 1', 'cart'])
    Scene('tall and wide photos, $p', (r) async {
      final [name, ...args] = p.split(' ');
      if (p == 'cart') r.store.cart = [CartItem(id: '31'), CartItem(id: '32')];
      p == 'home' || p == 'cart' ? await r.open(p) : await r.go(name, args);
    }, before: _shapes),
  for (final p in const ['fhome', 'dish 33', 'kitchen 4'])
    Scene('tall and wide photos, $p', (r) async {
      final [name, ...args] = p.split(' ');
      p == 'fhome' ? await r.open(p) : await r.go(name, args);
    }, side: Side.food, before: _shapes),
  Scene('a closed shop', (r) => r.go('shop', ['3']), before: (s) => s.shut(3)),
  Scene('a closed shop, product', (r) => r.go('product', ['15']), before: (s) => s.shut(3)),
  Scene('buying, payment with a wallet', (r) async {
    fillCart(r);
    fillForm(r);
    await r.open('cart', 'payment');
  }, member: true, before: (s) => s.give(20000, 'Money back for MM-20001')),
  for (final p in const ['transfer', 'checking', 'placed', 'called off'])
    Scene('buying, $p', (r) async {
      fillCart(r);
      fillForm(r);
      await r.open('cart', 'payment');
      await r.tap('Pay ');
      if (p == 'checking' || p == 'placed') {
        r.server.payments.first
          ..['status'] = 'said'
          ..['sender'] = 'Aisha Bello';
      }
      if (p == 'placed') r.server.confirm();
      if (p == 'called off') {
        r.server.payments.first['status'] = 'never';
        for (final o in r.server.orders) {
          o.cancelled = 'You didn’t pay for it.';
        }
      }
      await r.news();
    }, member: true),

  // Following an order
  _order('new', (s, o) {}),
  _order('asked to wait', (s, o) => o.waitDay = now + 4 * day),
  _order('waiting', (s, o) => o
    ..waitDay = now + 4 * day
    ..waitOk = true),
  _order('accepted', (s, o) => s.accept(o)),
  _order('finding a biker', (s, o) => s
    ..accept(o)
    ..ready(o)),
  _order('biker going to the shop', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..take(o)),
  _order('on the way', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..take(o)
    ..collect(o)),
  _order('delivered', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..take(o)
    ..finish(o)),
  _order('cancelled', (s, o) => s.cancel(o, 'The shop didn’t answer in time.')),
  _order('ready to collect', (s, o) => s
    ..accept(o)
    ..ready(o), way: 'pickup'),
  _order('large', (s, o) => s
    ..accept(o)
    ..ready(o), shop: 2, lines: const [(13, '', 1)], way: 'seller'),
  _order('food, new', (s, o) {}, shop: 4, lines: const [(21, '', 2), (23, '', 1)]),
  _order('food, cooking', (s, o) => s.accept(o), shop: 4, lines: const [(21, '', 2)]),
  _order('food, on the way', (s, o) => s
    ..accept(o)
    ..take(o)
    ..collect(o), shop: 4, lines: const [(21, '', 2)]),
  _order('food, ready to collect', (s, o) => s
    ..accept(o)
    ..ready(o), shop: 4, lines: const [(21, '', 2)], way: 'pickup'),
  for (final side in const [Side.market, Side.food])
    Scene('many orders, ${side.name}', (r) => side == Side.food ? r.open('forders') : r.go('orders'), side: side, member: true, before: (s) {
      final a = mine(s, shop: 4, what: const [(21, '', 2)]), b = mine(s), c = mine(s, shop: 3, what: const [(15, '', 1)], way: 'pickup');
      final d = mine(s, shop: 4, what: const [(22, 'Large', 1)]);
      s
        ..accept(a)
        ..accept(b)
        ..ready(b)
        ..take(b)
        ..collect(b)
        ..accept(c)
        ..ready(c)
        ..finish(c)
        ..cancel(d, 'It’s sold out');
    }),

  // A member's own pages
  for (final p in const ['home', 'account', 'orders', 'messages', 'notes', 'wallet', 'cashout', 'edit', 'addresses', 'addr', 'password', 'delacc', 'settings'])
    Scene('member, $p', (r) => p == 'home' || p == 'account' ? r.open(p) : r.go(p), member: true, before: (s) {
      mine(s);
      s
        ..give(16200, 'Money back for MM-20031')
        ..give(-4000, 'Paid for MM-20077');
      _news(s);
      _chats(s);
    }),
  Scene('member, chat', (r) => r.go('chat', ['1']), member: true, before: _chats),
  Scene('member, alerts', (r) => r.go('alerts'), member: true),

  // Food
  Scene('food, wallet', (r) => r.go('wallet'), side: Side.food, member: true, before: (s) {
    s
      ..give(16200, 'Money back for MM-20031')
      ..give(-4000, 'Paid for MM-20077');
  }),
  for (final p in const ['fhome', 'kitchens', 'fsearch', 'forders', 'faccount']) Scene(p, (r) => r.open(p), side: Side.food),
  for (final (name, args) in const <(String, List<String>)>[
    ('kitchen', ['4']),
    ('kitchen', ['5']),
    ('dish', ['21']),
    ('dish', ['22']),
    ('dish', ['24']),
    ('dish', ['25']),
    ('basket', []),
    ('login', []),
    ('settings', []),
  ])
    Scene('food, $name ${args.join(' ')}'.trim(), (r) => r.go(name, args), side: Side.food),
  for (final p in const ['fhome', 'kitchen', 'basket', 'fwhere'])
    Scene('a full basket, $p', (r) async {
      fillBasket(r);
      if (p == 'basket') fillForm(r);
      await r.open('fhome', p == 'fhome' ? null : p, [if (p == 'kitchen') '4']);
    }, side: Side.food, member: true),
  for (final open in const [true, false])
    Scene('a basket from two kitchens${open ? '' : ', one closed'}', (r) async {
      fillBasket(r);
      r.store.food.add(FoodLine(dish: '24'));
      fillForm(r);
      await r.open('fhome', 'basket');
    }, side: Side.food, member: true, before: (s) => s.shut(5, !open)),
  Scene('food, transfer', (r) async {
    fillBasket(r);
    fillForm(r);
    await r.open('fhome', 'basket');
    await r.tap('Pay ');
  }, side: Side.food, member: true),

  // A shop's card
  Scene('the card', (r) => r.open('desk', 'card'), side: Side.shop),
  Scene('the card, liked', (r) => r.open('desk', 'card'), side: Side.shop, before: _liked),
  Scene('the card, a kitchen', (r) => r.open('desk', 'card'), side: Side.shop, before: (s) => s..liked()..makeSeller(id: 4)),
  Scene('the card, a kitchen with no photo', (r) => r.open('desk', 'card'), side: Side.shop, before: (s) => s..shopBy(4)['photo'] = null..makeSeller(id: 4)),
  Scene('the card, no photo', (r) => r.open('desk', 'card'), side: Side.shop, before: (s) => s.makeSeller(id: 3)),
  Scene('the card, nothing on sale', (r) => r.open('desk', 'card'), side: Side.shop, before: (s) => s..makeSeller(id: 3)..empty = true),
  Scene('the card, a photo and nothing on sale', (r) => r.open('desk', 'card'), side: Side.shop, before: (s) => s..makeSeller(id: 2)..empty = true),
  Scene('the card, long names', (r) => r.open('desk', 'card'), side: Side.shop, before: (s) {
    s
      ..shopBy(1)['name'] = 'Alhaja Fabrics and More'
      ..shopBy(1)['area'] = 'Shop 14, beside the big pharmacy opposite the main gate, Westend Road, Malete'
      ..makeSeller();
  }),

  // Stars, and things that are seen more
  for (final (name, args) in const <(String, List<String>)>[
    ('home', []), ('list', ['Results', 'shoe']), ('product', ['11']), ('shop', ['1']), ('shops', []), ('saved', []), ('reviews', ['11']), //
  ])
    Scene('liked, $name', (r) async {
      r.store.saved = {'11', '14', '15'};
      await (name == 'home' || name == 'shops' ? r.open(name) : r.go(name, args));
    }, member: true, before: _liked),
  for (final (name, args) in const <(String, List<String>)>[
    ('fhome', []), ('fsearch', []), ('dish', ['21']), ('dish', ['25']), ('kitchen', ['4']), ('reviews', ['21']), ('reviews', ['4', '', 'kitchen']), //
  ])
    Scene('liked, $name ${args.join(' ')}'.trim(), (r) async {
      await (name.startsWith('f') ? r.open(name) : r.go(name, args));
      if (name == 'fsearch') await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), 'jollof');
    }, side: Side.food, member: true, before: _liked),
  for (final side in const [Side.market, Side.food])
    Scene('to rate, ${side.name}', (r) => r.open(side == Side.food ? 'fhome' : 'home'), side: side, member: true, before: (s) {
      _liked(s);
      final o = side == Side.food ? mine(s, shop: 4, what: const [(21, '', 2), (23, '', 1)]) : mine(s);
      s
        ..accept(o)
        ..ready(o)
        ..finish(o);
    }),

  // Points
  for (final shop in const [1, 4])
    Scene('points, ${shop == 1 ? 'shop' : 'kitchen'}', (r) => r.go('points'), side: Side.shop, before: (s) => _earned(s, shop)),
  Scene('points, first page', (r) => r.open('today'), side: Side.shop, before: (s) => _earned(s, 1)),
  Scene('points, a new shop', (r) => r.go('points'), side: Side.shop),
  Scene('points, boosting', (r) async {
    await r.go('points');
    await r.tap('Boost Classic slip-on');
    await r.tap('More points');
  }, side: Side.shop, before: (s) => _earned(s, 1)),
  Scene('points, adding to a boost', (r) async {
    await r.go('points');
    await r.tap('Add points to Smoky jollof rice');
  }, side: Side.shop, before: (s) => _earned(s, 4)),
  Scene('points, not enough', (r) async {
    s(r).points.clear();
    await r.news();
    await r.go('points');
    await r.tap('Boost Running shoes');
  }, side: Side.shop),

  // The shop takes it there itself.
  _sale('taking it there', (s, o) => s
    ..accept(o)
    ..ready(o..self = true)),
  _sale('on the way there', (s, o) => s
    ..accept(o)
    ..ready(o..self = true)
    ..collect(o)),
  _sale('cooking it, then taking it there', (s, o) => s.accept(o..self = true), shop: 4, lines: const [(21, '', 2)]),
  _order('the shop is bringing it', (s, o) => s
    ..accept(o)
    ..ready(o..self = true)),
  _order('the shop left with it', (s, o) => s
    ..accept(o)
    ..ready(o..self = true)
    ..collect(o)),
  _order('the kitchen is bringing it', (s, o) => s
    ..accept(o..self = true)
    ..collect(o), shop: 4, lines: const [(21, '', 2)]),

  // Selling
  for (final p in const ['today', 'sales', 'messages', 'desk'])
    Scene('shop, $p', (r) => r.open(p), side: Side.shop, before: (s) {
      _busyShop(s);
      _chats(s, theirs: true);
    }),
  for (final p in const ['today', 'sales', 'desk']) Scene('kitchen, $p', (r) => r.open(p), side: Side.shop, before: (s) => _busyShop(s, shop: 4)),
  for (final p in const ['today', 'sales', 'messages']) Scene('a new shop, $p', (r) => r.open(p), side: Side.shop),
  for (final p in const ['today', 'sales', 'messages', 'desk'])
    Scene('two shops, $p', (r) => r.open(p), side: Side.shop, before: (s) {
      _busyShop(s);
      s
        ..makeSecond()
        ..sell(shop: 4, what: [(23, '', 1)]);
    }),
  Scene('two shops, the kitchen', (r) async {
    await r.open('today');
    await r.tap('Food');
  }, side: Side.shop, before: (s) => s
    ..makeSeller()
    ..makeSecond()
    ..sell(shop: 4, what: [(23, '', 1)])),
  Scene('opening the other shop', (r) async {
    await r.open('today');
    await r.tap('Food');
  }, side: Side.shop),
  Scene('new terms, today', (r) => r.open('today'), side: Side.shop, before: (s) => s
    ..makeSeller()
    ..agreed = false),
  Scene('new terms, in short', (r) async {
    await r.open('today');
    await r.tap('Our terms have changed');
  }, side: Side.shop, before: (s) => s
    ..makeSeller()
    ..agreed = false),
  Scene('cart, before launch', (r) async {
    r.store.cart = [CartItem(id: '14')];
    await r.open('cart');
  }, before: (s) => s
    ..bank = false
    ..launched = false),
  Scene('points, before launch', (r) => r.go('points'), side: Side.shop, before: (s) {
    _earned(s, 1);
    s.launched = false;
  }),
  Scene('shop, hours', (r) => r.go('hours'), side: Side.shop),
  Scene('shop after hours, today', (r) => r.open('today'), side: Side.shop, before: (s) {
    s
      ..makeSeller()
      ..shut(1);
    (s.shop!['hours']! as Map)['set'] = false;
  }),
  Scene('a shop with nothing in it, today', (r) => r.open('today'), side: Side.shop, before: (s) => s.empty = true),
  Scene('shop, chat', (r) => r.go('chat', ['1']), side: Side.shop, before: (s) {
    s.makeSeller();
    _chats(s, theirs: true);
  }),
  Scene('shop, alerts', (r) => r.go('alerts'), side: Side.shop),
  _sale('new', (s, o) {}, note: 'Please call before you come'),
  _sale('waiting', (s, o) => o
    ..waitDay = now + 3 * day
    ..waitOk = true),
  for (final (score, look) in const [(92, <String>[]), (58, ['The video is dark.']), (21, ['This doesn’t look like Running shoes.'])])
    _sale('to accept, $score', (s, o) => o
      ..video = '/private/video1'
      ..score = score
      ..look = look),
  _sale('being checked', (s, o) => o
    ..video = '/private/video1'
    ..checking = true),
  _sale('to record again', (s, o) {
    s.accept(o);
    o.problem = 'The biker said the item doesn’t match your video.';
  }),
  _sale('finding a biker', (s, o) => s
    ..accept(o)
    ..ready(o)),
  _sale('biker coming', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..take(o)),
  _sale('on the way', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..take(o)
    ..collect(o)),
  _sale('coming back', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..take(o)
    ..collect(o)
    ..by('MM-20418').back = 'It’s damaged'),
  _sale('collecting', (s, o) => s
    ..accept(o)
    ..ready(o), way: 'pickup'),
  _sale('large', (s, o) => s
    ..accept(o)
    ..ready(o), shop: 2, lines: const [(13, '', 1)], way: 'seller'),
  _sale('sold', (s, o) => s
    ..accept(o)
    ..ready(o)
    ..finish(o)),
  _sale('cancelled', (s, o) => s.cancel(o, 'The buyer cancelled it.')),
  _sale('food, new', (s, o) {}, shop: 4, lines: const [(21, '', 2), (23, '', 1)]),
  _sale('food, cooking', (s, o) => s.accept(o), shop: 4, lines: const [(21, '', 2)]),
  _sale('food, collecting', (s, o) => s.accept(o), shop: 4, lines: const [(21, '', 2)], way: 'pickup'),
  _sale('record', (s, o) {}, page: 'record'),
  for (final (what, queue, score, look) in const [('checking', 99, 0, <String>[]), ('good', 0, 92, <String>[]), ('fair', 0, 58, ['The video is dark.']), ('low', 0, 21, ['This doesn’t look like Running shoes.']), ('no score', 0, null, <String>[])])
    Scene('record, $what', _recorded, side: Side.shop, before: (s) {
      s
        ..makeSeller()
        ..queue = queue
        ..score = score
        ..look = look
        ..sell(what: const [(11, '41', 1)]);
    }),

  // Delivering
  for (final p in const ['rides', 'earned', 'rider'])
    Scene('biker, $p', (r) => r.open(p), side: Side.ride, before: (s) {
      s.makeBiker();
      for (var i = 0; i < 5; i++) {
        final o = s.sell(shop: i.isEven ? 1 : 4, what: i.isEven ? const [(11, '41', 1)] : const [(21, '', 1)]);
        s
          ..accept(o)
          ..ready(o)
          ..take(o, other: false)
          ..collect(o)
          ..finish(o);
        o.done = now - i * day;
        if (i > 1) o.settled = now;
      }
      final a = s.sell(shop: 4, what: const [(21, '', 2)]), b = s.sell(name: 'Grace Ade', place: 'Al-Furqan Lodge, behind the market');
      s
        ..accept(a)
        ..accept(b)
        ..ready(b);
      final c = s.sell(shop: 3, what: const [(15, '', 1)]);
      s
        ..accept(c)
        ..ready(c)
        ..take(c, other: false);
    }),
  for (final (name, set) in <(String, void Function(Server))>[
    ('nothing chosen', (s) => s.makeBiker(every: null)),
    ('weekly, coming', (s) => s.makeBiker(every: 'week')),
    ('no bank account', (s) => s.biker!['bank'] = null),
    ('asked', (s) => s.askPayout()),
    ('not sent', (s) => s
      ..askPayout()
      ..answerPayout(back: 'The name on the account is different.')),
  ])
    Scene('biker earnings, $name', (r) => r.open('earned'), side: Side.ride, before: (s) {
      s.makeBiker();
      for (var i = 0; i < 3; i++) {
        final o = s.sell(shop: i.isEven ? 1 : 4, what: i.isEven ? const [(11, '41', 1)] : const [(21, '', 1)]);
        s
          ..accept(o)
          ..ready(o)
          ..take(o, other: false)
          ..collect(o)
          ..finish(o);
        o.done = now - i * day;
      }
      set(s);
    }),
  Scene('biker paused, earnings', (r) => r.open('earned'), side: Side.ride, before: (s) => s.makeBiker(status: 'paused')),
  Scene('biker off work, rides', (r) => r.open('rides'), side: Side.ride, before: (s) => s.makeBiker(duty: false)),
  for (final (status, note) in const [('waiting', ''), ('fix', 'The photo of your ID isn’t clear.'), ('declined', 'We have enough bikers in Malete now.'), ('paused', 'Call us about MM-20031.')])
    Scene('biker $status, rides', (r) => r.open('rides'), side: Side.ride, before: (s) => s.makeBiker(status: status, note: note)),
  Scene('biker, alerts', (r) => r.go('alerts'), side: Side.ride),
  _job('to the shop', (s, o) {}),
  _job('comparing', (s, o) => o.here = true),
  _job('food, collecting', (s, o) => o.here = true, shop: 4, lines: const [(21, '', 2)]),
  _job('to the buyer', (s, o) => s.collect(o)),
  _job('at the door', (s, o) => s
    ..collect(o)
    ..by('MM-20418').here = true),
  _job('going back', (s, o) => s
    ..collect(o)
    ..by('MM-20418').back = 'It’s damaged'),
];

Future<void> _outside(Robot r) async {
  r.store
    ..side = null
    ..started = false
    ..changed();
  await r.settle(2500);
}

/// The shops haven't arrived yet.
Future<void> _unstocked(Robot r, Side side) async {
  clearShelves();
  r.store
    ..stocked = false
    ..lost = false
    ..changed();
  await r.open(side == Side.food ? 'fhome' : 'home');
}

/// They wrote to us, and we answered.
void _asked(Server s) => s.help.addAll([
      {'me': true, 'about': '', 'text': 'Good morning. I sent the money but it still says waiting.', 'at': now - 40 * 60000},
      {'me': false, 'about': '', 'text': 'Good morning. Which name is on the account you sent it from?', 'at': now - 30 * 60000},
      {'me': true, 'about': '', 'text': 'Aisha Bello, GTBank', 'at': now - 28 * 60000},
      {'me': false, 'about': '', 'text': 'We’ve found it. Your order is with the shop now.', 'at': now - 5 * 60000},
    ]);

/// Nothing is on sale yet.
void _empty(Server s) {
  s.shops.clear();
  s.items.clear();
}
