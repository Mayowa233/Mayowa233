import 'dart:async';
import 'dart:convert';
import 'dart:math' show Random;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog.dart';
import '../data/menu.dart';
import '../data/models.dart';
import '../data/stock.dart';
import '../data/times.dart';
import 'api.dart';
import 'text.dart';

/// What was typed at checkout.
class CheckoutForm {
  String name = '', phone = '', address = '', landmark = '';
  String? note;
  int? addressId;

  /// Filled in and checked, so checkout shows a summary instead of the form.
  bool ready = false;

  String operator [](String k) => switch (k) {
    'name' => name,
    'phone' => phone,
    'address' => address,
    'landmark' => landmark,
    _ => note ?? '',
  };
  void operator []=(String k, String v) {
    switch (k) {
      case 'name':
        name = v;
      case 'phone':
        phone = v;
      case 'address':
        address = v;
      case 'landmark':
        landmark = v;
      default:
        note = v;
    }
  }

  Map<String, dynamic> toJson() => {
    'n': name, 'p': phone, 'a': address, 'm': landmark, 'o': note, 'i': addressId, 'r': ready, //
  };
  CheckoutForm();
  CheckoutForm.fromJson(Map<String, dynamic> j)
    : name = j['n'],
      phone = j['p'],
      address = j['a'],
      landmark = j['m'],
      note = j['o'],
      addressId = j['i'],
      ready = j['r'];
}

/// The size picked on a product page.
class Pick {
  String? size;
}

/// What a buyer has on the server: their wallet, orders, chats and notifications.
class Mine {
  Mine.of(this.json)
    : who = Who.of(json),
      wallet = json.j('wallet').n('sum'),
      moves = [for (final w in json.j('wallet').l('lines')) WalletLine.of(w)],
      cashouts = [for (final c in json.j('wallet').l('cashouts')) Cashout.of(c)],
      orders = [for (final o in json.l('orders')) Order.of(o)],
      payments = [for (final p in json.l('payments')) Payment.of(p)],
      bank = json.maybe('bank') == null ? null : Bank.of(json.j('bank')),
      chats = [for (final c in json.l('chats')) Chat.of(c)],
      bells = [for (final b in json.l('bells')) Bell.of(b)],
      reminds = {...json.words('reminds')},
      kept = json.maybe('kept');
  final J json;
  final Who who;
  final int wallet;
  final List<WalletLine> moves;
  final List<Cashout> cashouts;
  final List<Order> orders;
  final List<Payment> payments;

  /// Where buyers send their transfers.
  final Bank? bank;
  final List<Chat> chats;
  final List<Bell> bells;

  /// Closed shops they'll hear from us about.
  final Set<String> reminds;

  /// What they saved, on this phone or another. See kept.dart.
  final J? kept;
}

/// What a seller has: their shop, its orders and its chats.
class Desk {
  Desk.of(this.json)
    : shop = json.j('shop'),
      items = json.l('items'),
      orders = [
        for (final o in json.l('orders'))
          Order.of(o, side: json.j('shop').s('side') == 'food' ? Side.food : Side.market),
      ],
      chats = [for (final c in json.l('chats')) Chat.of(c)],
      days = json.numbers('days');
  final J json, shop;
  final List<J> items;
  final List<Order> orders;
  final List<Chat> chats;

  /// What was sold on each of the last 7 days, today last.
  final List<int> days;
  String get name => shop.s('name');
  bool get food => shop.s('side') == 'food';
  Side get side => food ? Side.food : Side.market;

  /// How many orders and messages are waiting for the seller.
  int get waiting =>
      orders.where((o) => o.open && o.stage == 0 && o.accepted == null && o.waitDay == null).length + chats.fold(0, (n, c) => n + c.unread);

  /// False if the seller closed it, whatever the time is.
  bool get taking => shop.b('open');

  /// People can order now.
  bool get open => shop.j('now').b('open');
  DateTime? get opensAt => shop.j('now').t('opensAt');
  DateTime? get closesAt => shop.j('now').t('closesAt');
  J get hours => shop.j('hours');

  /// How many points the shop has.
  int get points => json.j('points').n('sum');

  /// They're saved up until launch day.
  bool get pointsLocked => json.j('points').b('locked');

  /// The most days a buyer can be asked to wait.
  int get most => json.n('most') == 0 ? 7 : json.n('most');
}

/// What a biker has: the deliveries they can take, the ones they've got, and the ones they've done.
class Ride {
  Ride.of(this.json)
    : biker = json.j('driver'),
      free = [for (final o in json.l('free')) Job.of(o)],
      mine = [for (final o in json.l('mine')) Job.of(o)],
      past = [for (final o in json.l('past')) PastJob.of(o)],
      money = json.maybe('money') == null ? null : Earnings.of(json.j('money'));
  final J json, biker;
  final List<Job> free, mine;
  final List<PastJob> past;

  /// Null until they're approved.
  final Earnings? money;

  /// waiting, fix, approved, declined or paused. Empty if they never applied.
  String get status => biker.s('status');
  bool get duty => biker.b('duty');
  int get pay => json.n('pay');
}

/// Everything the app remembers. The work is split by subject: server.dart, cart.dart, food.dart,
/// account.dart, orders.dart, chats.dart, desk.dart and ride.dart extend this class.
class Store extends ChangeNotifier {
  Store({this.prefs, required this.api}) {
    api.pass = prefs?.getString(passKey);
    api.onPass = (v) => v == null ? prefs?.remove(passKey) : prefs?.setString(passKey, v);
    api.unheard = prefs?.getString(_unheardKey);
    api.onUnheard = (v) => prefs?.setString(_unheardKey, v);
    api.roads = prefs?.getString(_roadsKey)?.replaceFirst('!', '').split(',') ?? const [];
    api.onRoads = (v, detour) => prefs?.setString(_roadsKey, '${detour ? '!' : ''}${v.join(',')}');
    _load();
  }

  final SharedPreferences? prefs;
  final Api api;
  DateTime now() => rightNow();

  /// Someone has been past the welcome page on this phone before.
  bool welcomed = false;

  /// Past the welcome page since the app was opened. This isn't kept, so the app always opens
  /// with the welcome page, for people at work too.
  bool started = false;

  /// Marketplace, Food, a shop's own pages or a biker's. Null until one has been picked.
  Side? side;

  /// Decides what the front pages show first. It's different every time the app opens.
  int luck = Random().nextInt(1 << 30);

  /// Holds the front pages still at one moment. Only tests set it.
  @visibleForTesting
  DateTime? mixedAt;

  // Shopping
  List<CartItem> cart = [];
  Map<String, Way> ways = {};
  CheckoutForm form = CheckoutForm();
  Set<String> saved = {}, following = {};
  List<String> recent = [];
  final picks = <String, Pick>{};
  Pick pick(String id) => picks.putIfAbsent(id, Pick.new);

  // Food. It has its own order, apart from the cart. [ways] has kitchens in it too.
  List<FoodLine> food = [];

  /// Said to each kitchen.
  Map<String, String> foodNotes = {};
  List<String> foodRecent = [];

  /// Orders they'd rather not rate.
  List<String> unrated = [];

  /// Which orders a seller is looking at.
  String? salesTab;

  // From the server
  Mine? mine;
  Ride? ride;
  Who? who;

  /// A seller's shops: one in the Marketplace, one in Food, or both.
  final desks = <Side, Desk>{};

  /// The one they're working on.
  Side? counter;
  Desk? get desk => desks[counter] ?? desks.values.firstOrNull;

  /// The one on the other side, if there is one.
  Desk? get otherDesk => desks.values.where((d) => d != desk).firstOrNull;

  void stand(Side? s) {
    counter = s;
    api.counter = s?.name;
  }

  /// The website can send emails. Without them, nobody is asked for a code.
  bool mailOn = true;

  /// The shops have arrived at least once, now or on another day.
  bool stocked = false;

  /// The last time we asked for the shops, nobody answered.
  bool lost = false;
  int deliveryFee = 1200, foodDeliveryFee = 1000;

  /// Shops are filling up, and nobody can order until launch day.
  bool early = false;

  /// Lets Google tell the server who someone is. Null until it's set up.
  String? google;

  List<Address> addresses = [];

  /// Whose saved things these are, and how they were when the server last had them. See kept.dart.
  String? keptFor, keptAs;
  bool keptSoon = false, keeping = false;

  /// The build of this app, and the newest one there is. See version.dart.
  int build = 0;
  J? newest;

  /// They've been told of it since the app was opened.
  bool toldOfNew = false;

  /// When to tell them again, after "Later".
  int later = 0;

  /// How far they are in each tour: the step they're at, or -1 once they've seen it or skipped it.
  final tours = <String, int>{};

  /// Typed on one log in page and needed on the next.
  final auth = <String, String>{};

  /// Messages that haven't reached the server, by chat.
  final unsent = <String, List<Message>>{};
  bool sendingUnsent = false;

  /// Which chat is on screen, so it isn't counted as unread.
  bool Function(String id) isReading = (_) => false;

  /// The phone isn't connected. [Net] keeps this right.
  bool get offline => _offline;
  bool _offline = false;
  set offline(bool v) {
    if (v == _offline) return;
    _offline = v;
    api.connected = !v;
    backOnline = !v;
    if (!v) {
      onBack?.call();
      after(const Duration(milliseconds: 2200), () {
        backOnline = false;
        if (!_disposed) notifyListeners();
      });
    }
    // Nothing to save.
    if (!_disposed) notifyListeners();
  }

  /// Fetches what was missed.
  VoidCallback? onBack;

  /// For a moment after the connection returns.
  bool backOnline = false;

  /// Opened without a connection, and chose to look around anyway.
  bool goOn = false;

  /// Use less data.
  bool lite = false;

  final _timers = <Timer>{};
  bool _disposed = false, _saving = false;
  bool get closed => _disposed;

  /// Runs [then] later, unless the app has closed. Gives back a way to stop it.
  VoidCallback after(Duration d, VoidCallback then) {
    late Timer t;
    t = Timer(d, () {
      _timers.remove(t);
      then();
    });
    _timers.add(t);
    return () {
      t.cancel();
      _timers.remove(t);
    };
  }

  /// Call after any change: redraws the screens and saves.
  void changed() {
    if (_disposed) return;
    notifyListeners();
    keep();
    onChange?.call();
  }

  /// Sends what they saved to the server. See kept.dart.
  VoidCallback? onChange;

  /// Saves without redrawing. Several calls in a row save once.
  void keep() {
    if (_saving || prefs == null) return;
    _saving = true;
    scheduleMicrotask(() {
      _saving = false;
      if (!_disposed) prefs!.setString(_key, jsonEncode(_toJson()));
    });
  }

  @override
  void dispose() {
    _disposed = true;
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  /// MainActivity and the alerts read [passKey] and [_roadsKey] too.
  static const _roadsKey = 'malete.roads';
  static const _key = 'malete.v2', _frontKey = 'malete.front', _tagKey = 'malete.tag', _unheardKey = 'malete.unheard', passKey = 'malete.pass';

  Map<String, dynamic> _toJson() => {
    'welcomed': welcomed,
    'cart': [
      for (final i in cart)
        if (i.undo == null) i.toJson(),
    ],
    'ways': {for (final e in ways.entries) e.key: e.value.name},
    'form': form.toJson(),
    'saved': [...saved],
    'following': [...following],
    'recent': recent,
    'addresses': [for (final a in addresses) a.toJson()],
    'mine': mine?.json,
    'who': who?.json,
    'desks': [for (final d in desks.values) d.json],
    'counter': counter?.name,
    'ride': ride?.json,
    'lite': lite,
    'food': [for (final l in food) l.toJson()],
    'foodNotes': foodNotes,
    'foodRecent': foodRecent,
    'unrated': unrated,
    'keptFor': keptFor,
    'keptAs': keptAs,
    'later': later,
    'tours': tours,
    'unsent': {
      for (final e in unsent.entries)
        e.key: [
          for (final m in e.value) {'text': m.text, 'at': m.at.millisecondsSinceEpoch, 'before': m.before},
        ],
    },
  };

  void _load() {
    clearShelves();
    // Saved before there was a server.
    prefs?.remove('malete.v1');
    try {
      final front = prefs?.getString(_frontKey);
      if (front != null) {
        final j = J.of(jsonDecode(front)), tag = prefs?.getString(_tagKey);
        if (tag != null) api.remember(tag, j);
        _stock(j);
      }
      final text = prefs?.getString(_key);
      if (text != null) _fromJson(J.of(jsonDecode(text)));
    } catch (e, s) {
      // Saved by a different version, or damaged. Start fresh rather than not open at all.
      debugPrint('Could not read what was saved: $e\n$s');
      prefs!
        ..remove(_key)
        ..remove(_frontKey)
        ..remove(_tagKey);
    }
  }

  void _fromJson(J j) {
    // Read everything first, so damaged data never leaves the app half loaded.
    final items = [for (final i in j.l('cart')) CartItem.fromJson(i.map)];
    final wayMap = {
      for (final e in j.j('ways').map.entries) e.key: Way.values.byName(e.value as String),
    };
    final f = CheckoutForm.fromJson(j.j('form').map);
    final places = [for (final a in j.l('addresses')) Address.fromJson(a.map)];
    final dishes = [for (final l in j.l('food')) FoodLine.fromJson(l.map)];
    final me = j.maybe('who') == null ? null : Who.of(j.j('who'));
    final my = j.maybe('mine') == null ? null : Mine.of(j.j('mine'));
    // Before build 28 there was one.
    final sold = [for (final d in [...j.l('desks'), ?j.maybe('desk')]) Desk.of(d)];
    final road = j.maybe('ride') == null ? null : Ride.of(j.j('ride'));

    welcomed = j.b('welcomed');
    cart = items;
    ways = wayMap;
    form = f;
    saved = {...j.words('saved')};
    following = {...j.words('following')};
    recent = j.words('recent');
    addresses = places;
    if (api.pass != null) {
      who = me;
      mine = my;
      desks.addAll({for (final d in sold) d.side: d});
      stand(Side.values.where((s) => s.name == j.s('counter')).firstOrNull);
      ride = road;
    }
    lite = j.b('lite');
    food = dishes;
    foodNotes = {for (final k in j.j('foodNotes').map.keys) k: j.j('foodNotes').s(k)};
    foodRecent = j.words('foodRecent');
    unrated = j.words('unrated');
    keptFor = j.has('keptFor') ? j.s('keptFor') : null;
    keptAs = j.has('keptAs') ? j.s('keptAs') : null;
    later = j.n('later');
    tours.addAll({for (final k in j.j('tours').map.keys) k: j.j('tours').n(k)});
    if (api.pass != null) {
      for (final k in j.j('unsent').map.keys) {
        unsent[k] = [
          for (final m in j.j('unsent').l(k))
            Message(text: m.s('text'), mine: true, at: m.t('at') ?? now(), failed: true, before: m.n('before')),
        ];
      }
    }
    tidy();
  }

  /// The shops and what they sell, fresh from the server.
  void stock(J front) {
    if (_stock(front)) {
      final tag = api.tag;
      prefs?.setString(_frontKey, jsonEncode(front));
      tag == null ? prefs?.remove(_tagKey) : prefs?.setString(_tagKey, tag);
    }
    tidy();
    changed();
  }

  J? _front;
  bool _stock(J j) {
    if (identical(j, _front)) return false;
    _front = j;
    stocked = true;
    if (j.n('delivery') > 0) deliveryFee = j.n('delivery');
    if (j.n('foodDelivery') > 0) foodDeliveryFee = j.n('foodDelivery');
    early = j.b('early');
    google = j.has('google') ? j.s('google') : null;
    newest = j.maybe('app');
    if (j.words('roads') case final v when v.isNotEmpty) {
      api
        ..roads = v
        ..onRoads?.call(api.roads, api.detour);
    }
    stockShops(j);
    stockKitchens(j);
    return true;
  }

  /// Lets go of things that aren't sold any more.
  void tidy() {
    // Nothing is on the shelves before the shops have arrived.
    if (!stocked) return;
    cart.removeWhere((i) => !products.containsKey(i.id));
    for (final i in cart) {
      final p = products[i.id]!;
      i.gone = p.sold || i.size != null && (p.out.contains(i.size) || !p.sizes.contains(i.size));
      if (!i.gone && i.quantity > p.maxOf(i.size)) i.quantity = p.maxOf(i.size);
    }
    food.removeWhere((l) => !dishes.containsKey(l.dish));
  }

  /// They're logged in, and what they ordered hasn't arrived yet.
  bool get unheard => who != null && mine == null;

  /// What they saved that's still sold, newest first. Things a shop took off for a while come back with it.
  List<String> get savedItems => [for (final i in saved.toList().reversed) if (products.containsKey(i)) i];
  List<String> get followed => [for (final i in following) if (shops.containsKey(i)) i];

  // ---- days and times, as the buyer reads them ----

  String dayOf(DateTime t) {
    final days = midnight(now()).difference(midnight(t)).inHours / 24;
    return switch (days.round()) {
      0 => 'today',
      1 => 'yesterday',
      -1 => 'tomorrow',
      _ => dayMonth(t),
    };
  }

  String when(DateTime t) => '${dayOf(t)}, ${clock12(t)}';

  /// The time too if it was today or yesterday, otherwise only the day.
  String whenShort(DateTime t) =>
      const ['today', 'yesterday'].contains(dayOf(t)) ? when(t) : dayOf(t);

  /// For lists: 9:41 am, Yesterday, 17 Dec.
  String listTime(DateTime t) => switch (dayOf(t)) {
    'today' => clock12(t),
    'yesterday' => 'Yesterday',
    'tomorrow' => 'Tomorrow',
    _ => '${t.day}$nb${months[t.month - 1].substring(0, 3)}',
  };
}
