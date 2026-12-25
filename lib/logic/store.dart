import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import 'food.dart';
import 'samples.dart';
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

/// The colour and size picked on a product page.
class Pick {
  int colour = 0;
  String? size;
}

class Device {
  const Device(this.name, this.note);
  final String name, note;
  bool get isComputer => name.contains('omputer');
}

/// One shop's part of an order that was just placed.
typedef PlacedPart = ({
  String shop,
  List<CartItem> items,
  Way way,
  String when,
  String code,
});

class PlacedOrder {
  const PlacedOrder({
    required this.number,
    required this.name,
    required this.phone,
    required this.total,
    required this.delivery,
    required this.parts,
  });
  final String number, name, phone;
  final int total;
  final bool delivery;
  final List<PlacedPart> parts;
}

/// Everything the app remembers. The work is split by subject:
/// cart.dart, account.dart, orders.dart and chats.dart extend this class.
///
/// There is no server yet, so accounts, orders and replies live on this phone only.
class Store extends ChangeNotifier {
  Store({this.prefs, DateTime? startAt}) {
    final real = clock.now();
    // Opened at night, the samples run on a morning clock, so nothing is delivered at 2 am.
    _shift = startAt != null
        ? startAt.difference(real)
        : real.hour > 7 && real.hour < 17
        ? Duration.zero
        : DateTime(real.year, real.month, real.day, 9, 41).difference(real);
    opened = now();
    sampleOrders = makeSampleOrders(this);
    sampleChats = makeSampleChats(this);
    sampleNotes = makeSampleNotes(this);
    sampleFood = makeSampleFood(this);
    _load();
  }

  final SharedPreferences? prefs;
  late final Duration _shift;
  late final DateTime opened;
  DateTime now() => clock.now().add(_shift);

  /// Someone has been past the welcome page on this phone before.
  bool welcomed = false;

  /// Past the welcome page since the app was opened. This and [side] aren't kept, so opening the
  /// app always starts with the welcome page and then the choice.
  bool started = false;

  /// Marketplace or Food. Null until the buyer has picked one.
  Side? side;

  // Shopping
  List<CartItem> cart = [CartItem(id: 'slip', colour: 1, size: '41'), CartItem(id: 'buds')];
  Map<String, Way> ways = {};
  CheckoutForm form = CheckoutForm();
  Set<String> saved = {'cush', 'head'};
  Set<String> following = {};
  Set<String> tellMe = {};
  List<String> recent = ['Backpack', 'Phone case', 'Size 42 shoes'];
  final picks = <String, Pick>{};
  Pick pick(String id) => picks.putIfAbsent(id, Pick.new);

  // Food. It has its own order, apart from the cart.
  List<FoodLine> food = [];
  bool foodBring = true;

  /// Said to the kitchen.
  String foodNote = '';
  List<FoodOrder> ownFood = [];
  int foodMade = 0;
  late final FoodOrder sampleFood;
  List<String> foodRecent = [];

  // Account
  User? user;
  Map<String, User> known = {};

  /// What is being typed on the sign up and log in pages: name, phone, no.
  final auth = <String, String>{};
  int wrongPasswords = 0;
  DateTime? lockedUntil;
  List<Device> devices = const [
    Device('Tecno Spark 10', 'Malete, last used 14 December'),
    Device('Chrome on a computer', 'Ilorin, last used 2 December'),
  ];

  // Orders
  List<Order> mine = [];
  int madeCount = 0;
  PlacedOrder? placed;
  late final List<Order> sampleOrders;

  // Messages and notifications
  List<Chat> ownChats = [];
  late final List<Chat> sampleChats;
  late final List<Note> sampleNotes;

  /// Which chat is on screen, so replies elsewhere count as unread.
  bool Function(String id) isReading = (_) => false;

  /// The phone isn't connected. [Net] keeps this right.
  bool get offline => _offline;
  bool _offline = false;
  set offline(bool v) {
    if (v == _offline) return;
    _offline = v;
    backOnline = !v;
    if (!v) {
      after(const Duration(milliseconds: 2200), () {
        backOnline = false;
        if (!_disposed) notifyListeners();
      });
    }
    // Nothing to save.
    if (!_disposed) notifyListeners();
  }

  /// For a moment after the connection returns.
  bool backOnline = false;

  /// Opened without a connection, and chose to look around anyway.
  bool goOn = false;

  // Settings. [push] is null until the buyer answers.
  bool? push;
  Map<String, bool> tellAbout = {
    'orders': true,
    'messages': true,
    'saved': true,
    'shops': false,
    'quiet': true,
  };
  bool lite = false;

  final _timers = <Timer>{};
  bool _disposed = false, _saving = false;

  /// Runs [then] later, unless the app has closed.
  void after(Duration d, VoidCallback then) {
    late Timer t;
    t = Timer(d, () {
      _timers.remove(t);
      then();
    });
    _timers.add(t);
  }

  /// Call after any change: redraws the screens and saves.
  void changed() {
    if (_disposed) return;
    notifyListeners();
    keep();
  }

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

  static const _key = 'malete.v1';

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
    'tellMe': [...tellMe],
    'recent': recent,
    'user': user?.phone,
    'known': [for (final u in known.values) u.toJson()],
    'mine': [for (final o in mine) o.toJson()],
    'made': madeCount,
    'chats': [for (final c in ownChats) c.toJson()],
    'push': push,
    'tellAbout': tellAbout,
    'lite': lite,
    'devices': [
      for (final d in devices) [d.name, d.note],
    ],
    'locked': lockedUntil?.millisecondsSinceEpoch,
    'wrong': wrongPasswords,
    'food': [for (final l in food) l.toJson()],
    'foodBring': foodBring,
    'foodNote': foodNote,
    'foodMine': [for (final o in ownFood) o.toJson()],
    'foodMade': foodMade,
    'foodRecent': foodRecent,
  };

  void _load() {
    final text = prefs?.getString(_key);
    if (text == null) return;
    try {
      _fromJson(jsonDecode(text));
    } catch (e, s) {
      // Saved by a different version, or damaged. Start fresh rather than not open at all.
      debugPrint('Could not read what was saved: $e\n$s');
      prefs!.remove(_key);
    }
  }

  void _fromJson(Map<String, dynamic> j) {
    // Read everything first, so damaged data never leaves the app half loaded.
    final items = [for (final i in j['cart']) CartItem.fromJson(i)]
      ..removeWhere((i) => !products.containsKey(i.id));
    final wayMap = {
      for (final e in (j['ways'] as Map).entries) e.key as String: Way.values.byName(e.value),
    };
    final f = CheckoutForm.fromJson(j['form']);
    final accounts = [for (final u in j['known']) User.fromJson(u)];
    final orders = [for (final o in j['mine']) Order.fromJson(o)];
    final chats = [for (final c in j['chats']) Chat.fromJson(c)];
    final phones = [for (final d in j['devices']) Device(d[0], d[1])];
    final savedIds = {...(j['saved'] as List).cast<String>()}
      ..removeWhere((i) => !products.containsKey(i));
    final follows = {...(j['following'] as List).cast<String>()}
      ..removeWhere((i) => !shops.containsKey(i));

    // Not there if it was saved before Food was added.
    bool onMenu(FoodLine l) => dishes.containsKey(l.dish);
    final plates = [for (final l in j['food'] ?? const []) FoodLine.fromJson(l)]
      ..retainWhere(onMenu);
    final eaten = [for (final o in j['foodMine'] ?? const []) FoodOrder.fromJson(o)]
      ..retainWhere((o) => kitchens.containsKey(o.kitchen) && o.lines.every(onMenu));

    welcomed = j['welcomed'];
    food = plates;
    foodBring = j['foodBring'] ?? true;
    foodNote = j['foodNote'] ?? '';
    ownFood = eaten;
    foodMade = j['foodMade'] ?? 0;
    foodRecent = ((j['foodRecent'] ?? const []) as List).cast<String>();
    cart = items;
    ways = wayMap;
    form = f;
    saved = savedIds;
    following = follows;
    tellMe = {...(j['tellMe'] as List).cast<String>()};
    recent = (j['recent'] as List).cast<String>();
    known = {for (final u in accounts) u.phone: u};
    user = known[j['user']];
    mine = orders;
    madeCount = j['made'];
    ownChats = chats;
    push = j['push'];
    tellAbout = {...tellAbout, ...(j['tellAbout'] as Map).cast<String, bool>()};
    lite = j['lite'];
    devices = phones;
    final l = j['locked'];
    lockedUntil = l == null ? null : DateTime.fromMillisecondsSinceEpoch(l);
    wrongPasswords = j['wrong'];

    // A promise made yesterday would read oddly today, so sample orders get a new time.
    for (final o in mine) {
      if (o.open && o.due != null && o.due!.isBefore(now())) o.due = nextSlot(o.shop, o.way);
    }
  }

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

  /// [minutes] from now, rounded up to the next [step] minutes.
  DateTime soon(int minutes, [int step = 30]) {
    final t = now();
    final m = t.hour * 60 + t.minute + t.second / 60 + minutes;
    return DateTime(t.year, t.month, t.day, 0, (m / step).ceil() * step);
  }

  static const cutOffHour = 12;

  /// When something ordered now would arrive, or be ready to collect.
  DateTime nextSlot(String shop, Way way) {
    final t = now();
    final open = shops[shop]!.open;
    DateTime at(int day, int minute) => DateTime(t.year, t.month, t.day + day, 0, minute);
    if (way != Way.pickup) {
      return open && t.hour < cutOffHour ? at(0, 18 * 60) : at(1, 13 * 60);
    }
    final m = ((t.hour * 60 + t.minute + 120) / 30).ceil() * 30;
    final h = m ~/ 60;
    return !open || h >= 18 || h < 9 ? at(1, 11 * 60) : at(0, m);
  }

  /// Today, 20 December, by 6 pm
  String slotText(String shop, Way way) {
    final t = nextSlot(shop, way);
    return '${cap(dayOf(t))}, ${dayMonth(t)}, ${way == Way.delivery ? 'by' : 'from'}$nb${clock12(t)}';
  }

  /// How long is left to order for delivery today, or null after the cut-off.
  String? timeLeftToday() {
    final t = now();
    final m = cutOffHour * 60 - t.hour * 60 - t.minute;
    if (m <= 0) return null;
    return '${m >= 60 ? '${m ~/ 60} hr ' : ''}${m % 60} min';
  }
}
