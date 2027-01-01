import 'dart:io';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:malete_marketplace/logic/api.dart';

const hour = 3600000, day = 24 * hour;
int get now => clock.now().millisecondsSinceEpoch;
DateTime get _midnight => DateTime(clock.now().year, clock.now().month, clock.now().day);

/// One order, as the server keeps it. Everyone gets their own view of it.
class Sale {
  Sale(this.id, this.shop, this.way, this.lines, this.name, this.phone, this.place, this.note);
  final int id;
  final Map<String, Object?> shop;
  final String way, name, phone, place, note;
  final List<Map<String, Object?>> lines;
  final int at = now;
  final String code = '4821';
  bool paid = false, waitOk = false, here = false, test = false;
  int payout = 0, payment = 0, stage = 0, accepted = 0, answerBy = 0, waitDay = 0, recordBy = 0, packed = 0;
  int taken = 0, collected = 0, done = 0, settled = 0, refunded = 0, stars = 0;
  String cancelled = '', back = '', problem = '', report = '', video = '';
  bool biker = false, checking = false;

  /// How well the recording matches, and what the check noticed.
  int? score;
  List<String> look = const [];

  /// A biker has it who isn't the one using the app.
  bool other = false;
  bool get food => shop['side'] == 'food';
  String get ref => 'MM-$id';
  int get goods => lines.fold(0, (n, l) => n + (l['price']! as int) * (l['qty']! as int));
  int get gets => lines.fold(0, (n, l) => n + (l['gets']! as int) * (l['qty']! as int));
  int get fee => way == 'delivery' ? (food ? 1000 : 1200) : 0;

  /// The shop brings it instead of a biker.
  bool self = false;
}

/// Our server, from memory. It follows the same rules as website/public/api, so what the app sends
/// is checked the way it would be. test/real_test.dart asks the real one.
class Server extends Api {
  Server({bool stocked = true}) {
    if (stocked) stock();
  }

  static const secret = 'rice beans', email = 'aisha@example.com';

  /// The one person who uses the app, and what they can do.
  final user = <String, Object?>{'name': 'Aisha Bello', 'email': email, 'phone': '0803 000 0000'};
  Map<String, Object?>? shop, biker;

  /// The seller's shop on the other side, if they have two. One of them can be paused.
  Map<String, Object?>? second;
  String? pausedSide;
  bool agreed = true, launched = true;
  List<Map<String, Object?>> get _own => [for (final s in [shop, second]) if (s != null && s['side'] != pausedSide) s];

  /// The one the app says it's about.
  Map<String, Object?> get _at => _own.firstWhere((s) => s['side'] == counter, orElse: () => _own.first);
  final Map<String, String> accounts = {email: secret};

  /// Everything that was asked, in order.
  final asked = <String>[];

  /// What the next question gets instead of an answer.
  Problem? broken;
  bool mail = true, bank = true;

  /// Nobody answers any more, until this is off again.
  bool dead = false;

  /// And that's because of their network, though the phone is connected.
  bool blocked = false;

  /// What happens to the next answer after the work is done: it's lost on the way.
  bool lose = false;

  /// What the server says about a newer app.
  Map<String, Object?>? app;

  /// What they saved, and what they wrote to us.
  Map<String, Object?> kept = {'items': <String>[], 'shops': <String>[], 'places': <Object>[]};
  final help = <Map<String, Object?>>[];

  /// What stands in the way of deleting the account, and what they're owed.
  List<String> unfinished = const [];
  int owed = 0;
  bool shopBank = true, asksPassword = true, news = true;
  int closing = 0;
  String? google;
  int waitFor = 0;

  final shops = <Map<String, Object?>>[], items = <Map<String, Object?>>[];
  final orders = <Sale>[];

  /// Shops somebody wants to hear from us about.
  final reminds = <String>[];
  final payments = <Map<String, Object?>>[], moves = <Map<String, Object?>>[], cashouts = <Map<String, Object?>>[];
  final bells = <Map<String, Object?>>[], chats = <Map<String, Object?>>[], reviews = <Map<String, Object?>>[];

  /// What our check says about the next recording.
  int? score = 86;
  List<String> look = const [];

  /// How many recordings are checked before the next one.
  int queue = 0;
  void _check(Sale o) {
    if (queue-- > 0) return;
    queue = 0;
    o
      ..checking = false
      ..score = score
      ..look = look;
  }
  int _next = 20418;

  // ---- what's on sale ----

  void stock() {
    addShop(1, 'Fola Footwear', kind: 'Shoes', photo: 's-fola');
    addShop(2, 'Kike Home', kind: 'Home', photo: 's-home', area: 'Oke-Odo');
    addShop(3, 'Tobi Gadgets', kind: 'Gadgets');
    addShop(4, 'Iya Basira Kitchen', kind: 'Local food', food: true, photo: 'c-iya');
    addShop(5, 'The Oven Boys', kind: 'Pizza', food: true, photo: 'c-oven', open: false);
    addItem(11, 1, 'Running shoes', 'Shoes', 15000, ['runner', 'white'], sizes: {'41': 3, '42': 1, '43': 0});
    addItem(12, 1, 'Classic slip-on', 'Shoes', 12000, ['slip-b3', 'slip-b1'], sizes: {'40': 5, '41': 5});
    addItem(13, 2, 'Armchair', 'Home', 85000, ['armchair'], large: true);
    addItem(14, 2, 'Coffee mug', 'Home', 2500, ['mug'], left: 9);
    addItem(15, 3, 'Headphones', 'Gadgets', 22000, ['headphones'], left: 4, was: 26000);
    addItem(16, 3, 'Smart watch', 'Gadgets', 30000, ['watch'], left: 0);
    addItem(17, 3, 'Game controller for phones and laptops, with a very long name', 'Gadgets', 18500, ['game-controller'], left: 2, used: true);
    addItem(21, 4, 'Smoky jollof rice', 'Rice', 2200, ['f-jollof'], left: 20, about: 'Party jollof with peppered beef.');
    addItem(22, 4, 'Egusi and pounded yam', 'Swallow', 2800, ['f-egusi'], sizes: {'Small': 5, 'Large': 5}, about: 'Rich egusi with spinach and beef.');
    addItem(23, 4, 'Fried plantain', 'Sides', 800, ['f-dodo'], left: 30, about: 'Sweet, soft and golden.');
    addItem(25, 4, 'Amala and ewedu', 'Swallow', 1800, [], left: 12, about: '');
    addItem(26, 4, 'Cold zobo', 'Drinks', 600, [], left: 40, about: '');
    addItem(24, 5, 'Pepperoni pizza', 'Pizza', 6500, ['f-pizza'], left: 6, about: 'Pepperoni, mozzarella and basil.');
    review(item: 11, shop: 1, name: 'Musa', stars: 5, words: 'Very comfortable, and it came the same day.');
    review(item: 11, shop: 1, name: 'Grace', stars: 4, words: 'Good shoe. A little tight at first.');
  }

  /// As many as there may be in a year.
  void grow() {
    const names = ['Mama T’s Store', 'Ìyá Ọlá Foods', 'Campus Phones and Accessories, Malete Main Gate', 'Zee', 'Bright Kicks', 'KWASU Bookshop', 'Sola’s Closet', 'Alhaja Fabrics'];
    const kinds = ['Clothes', 'Food items', 'Gadgets', 'Bags', 'Shoes', 'Books', 'Clothes', 'Clothes'];
    for (var i = 0; i < 40; i++) {
      final n = i < 8 ? names[i] : '${names[i % 8].split(' ').first} ${i + 1}';
      addShop(100 + i, n, kind: kinds[i % 8], area: i.isEven ? 'Under G' : 'Beside the main gate, after the pharmacy', open: i % 3 > 0);
      addItem(1000 + i, 100 + i, 'Thing $i', 'Clothes', 3000, ['mug']);
      addShop(200 + i, i == 0 ? 'Ìyá Moría Buka' : i == 1 ? 'Grill and Chill Spot, Westend Road' : 'Kitchen ${i + 1}', kind: const ['Local food', 'Grills', 'Rice', 'Snacks'][i % 4], food: true, open: i % 4 > 0);
      addItem(2000 + i, 200 + i, 'Dish $i', 'Rice', 1500, i.isEven ? ['f-jollof'] : []);
    }
  }

  void addShop(int id, String name, {required String kind, bool food = false, String? photo, String area = 'Under G', bool open = true, bool pickup = true}) =>
      shops.add({
        'id': id, 'name': name, 'side': food ? 'food' : 'market', 'kind': kind, 'photo': _photo(photo), 'area': area, //
        'about': 'Good things at a fair price.', 'open': true, 'out': !open, 'pickup': pickup, 'badge': id == 1, 'since': now - 90 * day,
        'hours': {'days': 'Every day', 'on': [1, 2, 3, 4, 5, 6, 7], 'opens': '9 am', 'closes': '8 pm', 'set': true},
      });

  Map<String, Object?> shopBy(int id) => shops.firstWhere((s) => s['id'] == id);

  /// It's after closing time there, or it's open again. It opens at 9 am tomorrow.
  void shut(int shop, [bool out = true]) => shopBy(shop)['out'] = out;

  /// Whether people can order, as the real server works it out from the days and times.
  Map<String, Object?> _hoursNow(Map<String, Object?> s) {
    final on = s['open'] == true, out = s['out'] == true;
    return {
      'open': on && !out,
      'opensAt': on && out ? _midnight.add(const Duration(hours: 33)).millisecondsSinceEpoch : 0,
      'closesAt': on && !out ? _midnight.add(const Duration(hours: 20)).millisecondsSinceEpoch : 0,
    };
  }

  void addItem(int id, int shop, String name, String kind, int price, List<String> photos,
          {Map<String, int>? sizes, int left = 5, bool large = false, bool used = false, int was = 0, String about = 'It’s in good shape, and it works well.'}) =>
      items.add({
        'id': id, 'shop': shop, 'name': name, 'kind': kind, 'price': price, 'was': was, 'large': large, 'used': used, //
        'about': about, 'at': now - id * hour,
        // The real server sends a drawing for a dish without a photo.
        'photos': photos.isEmpty ? ['/img/dish-${kind.toLowerCase()}.webp'] : [for (final p in photos) _photo(p)],
        'stock': [for (final e in (sizes ?? {'': left}).entries) {'label': e.key, 'left': e.value}],
      });

  void review({required int item, required int shop, required String name, required int stars, required String words}) =>
      reviews.add({'item': item, 'shop': shop, 'name': name, 'stars': stars, 'words': words, 'at': now - 3 * day});

  /// People have bought here for a while, and said what they think.
  void liked() {
    const names = ['Aisha', 'Musa', 'Grace', 'Sola', 'Kemi'], words = ['Very good, and it came fast.', 'I’ll buy it again.', '', 'Good, but the packing could be better.'];
    const marks = {11: 12, 12: 5, 13: 3, 14: 8, 15: 4, 17: 6, 21: 38, 22: 21, 23: 9, 26: 14, 24: 17};
    for (final MapEntry(key: item, value: n) in marks.entries) {
      for (var i = 0; i < n; i++) {
        review(item: item, shop: items.firstWhere((x) => x['id'] == item)['shop']! as int, name: names[i % 5], stars: (i + item) % 6 == 0 ? 3 : (i * item) % 4 == 1 ? 4 : 5, words: words[i % 4]);
      }
    }
  }

  static String? _photo(String? name) => name == null ? null : '/media/$name.webp';

  Map<String, Object?> _rated(Iterable<Map<String, Object?>> l) => {
        'count': l.length,
        'rating': l.isEmpty ? 0 : l.fold(0, (n, r) => n + (r['stars']! as int)) / l.length,
      };

  Map<String, Object?> get _front => {
        'shops': [
          for (final s in shops)
            if (items.any((i) => i['shop'] == s['id'])) {...s, ..._hoursNow(s), ..._rated(reviews.where((r) => r['shop'] == s['id']))},
        ],
        'items': [
          for (final i in items)
            {...i, 'boost': ?boosted(i['id']! as int)?['power'], ..._rated(reviews.where((r) => r['item'] == i['id']))},
        ],
        'delivery': 1200,
        'foodDelivery': 1000,
        'transfer': bank,
        'early': !bank && !launched,
        'google': google,
        'app': app,
      };

  // ---- points ----

  /// What the shop has got and spent, newest first. The first times are ticked off by name.
  final points = <Map<String, Object?>>[];

  /// What's seen more: how many points a day are on it, and until when.
  final boosts = <({int item, int power, int until})>[];
  void boost(int item, [int power = 20, int until = 0]) =>
      boosts.add((item: item, power: power, until: until == 0 ? now + day : until));
  Map<String, Object?>? boosted(int item) {
    final on = [for (final b in boosts) if (b.item == item && b.until > now) b]..sort((a, b) => a.until - b.until);
    return on.isEmpty ? null : {'power': on.fold<int>(0, (n, b) => n + b.power), 'until': on.first.until};
  }
  int get sum => points.fold(0, (n, p) => n + (p['sum']! as int));
  void earn(String what, int sum, [String about = '']) {
    if (points.any((p) => p['what'] == '$what$about')) return;
    points.insert(0, {'what': '$what$about', 'name': _names[what] ?? what, 'about': about, 'sum': sum, 'at': now});
  }

  static const _names = {
    'hours': 'Set your opening hours', 'photo': 'Add a picture of your shop', 'bank': 'Add your bank account', //
    'about': 'Write about your shop', 'item': 'Your first item on sale', 'five': 'Five items on sale', 'badge': 'Get verified',
    'match': 'Video matches 90% or more', 'quick': 'Accept an order in 10 minutes', 'done': 'Order delivered', 'stars': 'A 5-star rating',
  };
  static const _once = {'hours': 10, 'photo': 10, 'bank': 10, 'about': 5, 'item': 10, 'five': 20, 'badge': 30};
  static const _each = {'match': 5, 'quick': 2, 'done': 5, 'stars': 5};

  Map<String, Object?> _points(Map<String, Object?> own) => {
        'sum': sum, 'locked': !launched,
        'once': [
          for (final e in _once.entries)
            {'id': e.key, 'name': _names[e.key], 'sum': e.value, 'done': points.any((p) => p['what'] == e.key)},
        ],
        'each': [
          for (final e in _each.entries)
            if (e.key != 'match' || own['side'] != 'food') {'id': e.key, 'name': _names[e.key], 'sum': e.value},
        ],
        'least': 20,
        'from': 1000,
        'shops': shops.where((s) => s['side'] == own['side']).length,
        'board': {
          for (final i in items)
            if (boosted(i['id']! as int) != null)
              i['kind']! as String: [
                for (final x in items) if (x['kind'] == i['kind']) ?(boosted(x['id']! as int)?['power']),
              ],
        },
        'lines': points,
      };

  // ---- the people ----

  /// Logs in without the pages for it.
  void enter() => pass = 'let-me-in';

  /// The shop has nothing in it yet.
  bool empty = false;
  void makeSeller({int id = 1}) {
    shop = shops.firstWhere((s) => s['id'] == id);
    earn('hours', 10);
    earn('item', 10);
  }
  void makeSecond({int id = 4}) => second = shops.firstWhere((s) => s['id'] == id);
  void makeBiker({String status = 'approved', bool duty = true, String note = '', String? every = 'day'}) => biker = {
        'every': ?every,
        'status': status, 'note': note, 'duty': duty, 'byEmail': false, 'vehicle': 'Motorcycle', 'plate': 'KWL 214 QA', //
        'area': 'Malete', 'face': null, 'bank': {'bank': 'GTBank', 'number': '0123456789', 'name': 'AISHA BELLO'},
      };

  int get _unread => help.where((m) => m['me'] != true && m['seen'] != true).length;
  Map<String, Object?> get _who => {
        'user': user, 'shop': shop != null, 'shops': [for (final s in [shop, second]) ?s?['side']], 'paused': [?pausedSide], 'agreed': agreed, 'driver': biker?['status'], //
        'news': news, 'password': asksPassword, 'closing': closing, 'help': _unread,
      };

  Map<String, Object?> _leaving() => {
        'unfinished': unfinished, 'wallet': wallet, 'owed': owed, 'bank': shopBank, 'password': asksPassword, //
        'closing': closing, 'shop': shop?['name'] ?? '', 'biker': biker != null,
      };
  Map<String, Object?> _delete(J b) {
    if (unfinished.isNotEmpty) fail(unfinished.first, status: 409);
    if (wallet > 0 && !b.b('leave')) fail('There’s still money in your wallet. Send it to your bank first.', status: 409);
    if (asksPassword) check({'pw': b.s('password') == accounts[user['email']] ? null : 'That’s not your password'});
    if (owed > 0) {
      closing = now;
      return {'gone': false, 'who': _who, ..._leaving()};
    }
    accounts.remove(user['email']);
    pass = null;
    return {'gone': true, 'who': null};
  }

  int get wallet => moves.fold(0, (n, m) => n + (m['sum']! as int));
  void give(int sum, String why) => moves.insert(0, {'id': moves.length + 1, 'sum': sum, 'why': why, 'at': now});
  void tell(String title, String body, String url, [String kind = 'order']) => bells.insert(0, {
        'id': bells.length + 1, 'kind': kind, 'title': title, 'body': body, 'url': url, 'seen': false, 'at': now, //
      });

  // ---- orders ----

  Sale by(String ref) => orders.firstWhere((o) => o.ref == ref);

  /// An order from somebody else, already paid for.
  Sale sell({
    int shop = 1,
    List<(int item, String label, int qty)> what = const [(11, '41', 1)],
    String way = 'delivery',
    String name = 'Musa Ibrahim',
    String place = 'Room 4, Al-Amin Hostel',
    String note = '',
  }) {
    final s = shops.firstWhere((s) => s['id'] == shop);
    final o = Sale(_next++, s, way, [for (final w in what) _line(w.$1, w.$2, w.$3)], name, '0806 111 2222',
        way == 'pickup' ? '' : place, note);
    orders.insert(0, o);
    pay(o);
    return o;
  }

  Map<String, Object?> _line(int item, String label, int qty) {
    final i = items.firstWhere((i) => i['id'] == item);
    return {
      'item': item, 'name': i['name'], 'photo': (i['photos']! as List).first, 'label': label, 'qty': qty, //
      'price': i['price'], 'gets': ((i['price']! as int) / 1.12).round(),
    };
  }

  void pay(Sale o) => o
    ..paid = true
    ..answerBy = now + hour;

  void cancel(Sale o, String why) {
    o
      ..cancelled = why
      ..refunded = o.goods + o.fee;
    if (o.payment > 0) give(o.refunded, 'Money back for ${o.ref}');
  }

  void accept(Sale o) {
    o
      ..accepted = now
      ..waitDay = 0;
    if (o.food) {
      if (o.way == 'delivery') o.stage = 1;
    } else {
      o.recordBy = now + day;
    }
  }

  /// The recording is there, or the food is ready to collect.
  void ready(Sale o) => o
    ..video = o.food ? '' : '/private/video1'
    ..score = o.food ? null : o.score ?? 86
    ..problem = ''
    ..packed = now
    ..stage = o.way == 'delivery' ? 1 : 2;

  void take(Sale o, {bool other = true}) => o
    ..biker = true
    ..other = other
    ..taken = now;

  void collect(Sale o) => o
    ..stage = 2
    ..here = false
    ..collected = now;

  void finish(Sale o) => o
    ..stage = 3
    ..done = now;

  Map<String, Object?>? _card(Sale o) => !o.biker || o.stage > 2
      ? null
      : {'name': 'Sani Garba', 'phone': '0805 222 3333', 'vehicle': 'Motorcycle', 'plate': 'KWL 214 QA', 'face': null};

  bool _canCancel(Sale o) => o.paid && o.cancelled == '' && o.stage == 0 && o.accepted == 0;

  Map<String, Object?> _toBuyer(Sale o) => {
        'id': o.ref, 'shop': o.shop['id'], 'shopName': o.shop['name'], 'side': o.shop['side'], 'area': o.shop['area'], //
        'shopPhone': o.way == 'delivery' && !o.self ? null : '0807 444 5555', 'way': o.way, 'name': o.name, 'phone': o.phone,
        'place': o.place, 'note': o.note, 'lines': o.lines, 'fee': o.fee, 'total': o.goods + o.fee, 'paid': o.paid,
        'payment': o.payment, 'stage': o.stage, 'accepted': o.accepted, 'answerBy': o.answerBy, 'waitDay': o.waitDay,
        'waitOk': o.waitOk, 'code': o.paid && o.cancelled == '' ? o.code : '', 'canCancel': _canCancel(o),
        'cancelled': o.cancelled == '' ? null : o.cancelled, 'back': o.refunded, 'coming': o.back != '', 'at': o.at,
        'packed': o.packed, 'taken': o.taken, 'collected': o.collected, 'done': o.done,
        'dueAt': o.done == 0 ? 0 : o.done + day, 'report': o.report == '' ? null : o.report, 'stars': o.stars,
        'test': o.test, 'self': o.self,
        'driver': o.self && o.stage < 3
            ? {'name': '${o.shop['name']}'.replaceAll(' ', '\u00a0'), 'phone': '0807 444 5555', 'vehicle': '', 'plate': '', 'face': o.shop['photo']}
            : _card(o),
      };

  Map<String, Object?> _toSeller(Sale o) => {
        'id': o.ref, 'buyer': o.name, 'way': o.way, 'place': o.way == 'pickup' ? 'Collecting from your shop' : o.place, //
        'phone': o.way == 'seller' || o.self && o.stage < 3 ? o.phone : null, 'self': o.self, 'trip': o.fee, 'paid': o.paid, 'stage': o.stage, 'accepted': o.accepted,
        'answerBy': o.answerBy, 'waitDay': o.waitDay, 'waitOk': o.waitOk, 'packedAt': o.packed, 'collectedAt': o.collected,
        'doneAt': o.done, 'lines': [for (final l in o.lines) {...l, 'option': l['label']}],
        'cancelled': o.cancelled == '' ? null : o.cancelled, 'at': o.at, 'note': o.note == '' ? null : o.note,
        'video': o.video, 'filmBy': o.recordBy, 'back': o.back == '' ? null : o.back,
        'report': o.report == '' ? null : o.report, 'dueAt': o.stage == 3 ? o.done + day : 0, 'settledAt': o.settled,
        'pay': 700, 'test': o.test, 'problem': o.problem == '' ? null : o.problem, 'driver': _card(o), //
        'score': o.score, 'checking': o.checking, 'look': o.look,
      };

  Map<String, Object?> _toBiker(Sale o, {required bool mine}) => {
        'id': o.ref, 'shop': o.shop['name'], 'area': o.shop['area'], 'place': o.place, 'pay': 700, //
        'count': o.lines.fold<int>(0, (n, l) => n + (l['qty']! as int)), 'side': o.shop['side'], 'photo': o.lines.first['photo'],
        'packed': o.packed, 'test': o.test, 'stage': o.stage, 'video': o.video, 'score': o.score, 'look': o.look,
        'lines': [for (final l in o.lines) {...l, 'option': l['label']}],
        if (mine) ...{
          'shopPhone': '0807 444 5555', 'buyer': o.name, 'buyerPhone': o.phone, 'note': o.note, //
          'back': o.back, 'problem': o.problem, 'here': o.here,
        },
      };

  // ---- what each page asks for ----

  Map<String, Object?> _mine() => {
        'mine': {
          ..._who,
          'wallet': {'sum': wallet, 'lines': moves, 'cashouts': cashouts},
          'orders': [for (final o in orders) if (o.payment > 0 && (o.paid || o.cancelled == '')) _toBuyer(o)],
          'payments': [for (final p in payments) if (p['status'] == 'waiting' || p['status'] == 'said') p],
          'bank': bank ? {'bank': 'Moniepoint', 'number': '5012345678', 'name': 'MALETE MARKETPLACE'} : null,
          'chats': [for (final c in chats) if (c['theirs'] != true) c],
          'bells': bells,
          'reminds': reminds,
          'kept': kept,
        },
      };

  Map<String, Object?> _shopState() {
    final other = _own.where((s) => s != _at).firstOrNull;
    return {'state': _shopOf(_at), 'also': other == null ? null : _shopOf(other)};
  }

  Map<String, Object?> _shopOf(Map<String, Object?> own) {
    final mine = [for (final o in orders) if (o.shop == own && o.paid) o];
    final sold = List.filled(7, 0);
    for (final o in mine) {
      if (o.stage != 3 || o.cancelled != '' || o.test) continue;
      final ago = _midnight.difference(DateTime.fromMillisecondsSinceEpoch(o.done)).inHours / 24;
      final back = ago <= 0 ? 0 : ago.ceil();
      if (back < 7) sold[6 - back] += o.gets;
    }
    return {
        'user': user, 'shop': {...own, 'now': _hoursNow(own)}, 'orders': [for (final o in mine) _toSeller(o)], //
        'items': [for (final i in items) if (!empty && i['shop'] == own['id']) {...i, 'status': 'live', 'boost': boosted(i['id']! as int)}],
        'chats': [for (final c in chats) if (c['theirs'] == true && c['shop'] == own['id']) c], 'days': sold, 'most': 7, 'bells': bells,
        'bank': {'bank': 'GTBank', 'number': '0123456789', 'name': 'AISHA BELLO'},
        'points': _points(own), 'help': _unread,
    };
  }

  Map<String, Object?> _bikerState() {
    final d = biker!, free = d['duty'] == true && d['status'] == 'approved';
    bool open(Sale o) => o.way == 'delivery' && o.cancelled == '' && o.paid;
    return {
      'state': {
        'user': user, 'driver': d, 'pay': 700, 'bells': bells, 'help': _unread, //
        'free': [if (free) for (final o in orders) if (open(o) && o.stage == 1 && !o.biker) _toBiker(o, mine: false)],
        'mine': [
          for (final o in orders)
            if (open(o) && o.biker && !o.other && (o.stage == 1 || o.stage == 2)) _toBiker(o, mine: true),
        ],
        'past': [
          for (final o in orders)
            if (o.biker && !o.other && o.stage == 3)
              {
                'id': o.ref, 'shop': o.shop['name'], 'place': o.place, 'at': o.done, 'back': false, 'pay': 700, 'test': o.test, //
                'paid': o.settled > 0, 'asked': o.settled == 0 && o.payout > 0, 'ready': _ready(o),
              },
        ],
        'money': const ['approved', 'paused'].contains(d['status']) ? _earnings() : null,
      },
    };
  }

  /// What a biker asked for, newest first.
  final payouts = <Map<String, Object?>>[];

  /// When the day, week or month began, and when the next one does.
  (int, int) _period(String every) {
    final d = clock.now(), y = d.year, m = d.month;
    final (a, b) = switch (every) {
      'week' => (DateTime(y, m, d.day - d.weekday + 1), DateTime(y, m, d.day - d.weekday + 8)),
      'month' => (DateTime(y, m), DateTime(y, m + 1)),
      _ => (DateTime(y, m, d.day), DateTime(y, m, d.day + 1)),
    };
    return (a.millisecondsSinceEpoch, b.millisecondsSinceEpoch);
  }

  List<Sale> get _trips => [for (final o in orders) if (o.biker && !o.other && o.stage == 3 && !o.test) o];
  bool _ready(Sale o) {
    final every = '${biker!['every'] ?? ''}', from = biker!['from'] as int? ?? 0;
    return every != '' && o.settled == 0 && o.payout == 0 && o.done < math.max(_period(every).$1, from);
  }

  Map<String, Object?> _earnings() {
    final every = '${biker!['every'] ?? ''}', free = _trips.where((o) => o.settled == 0 && o.payout == 0), ready = free.where(_ready).length;
    int since(String e) => _trips.where((o) => o.done >= _period(e).$1).length * 700;
    return {
      'every': every, 'opens': every == '' ? 0 : _period(every).$2, 'ready': ready * 700, 'readyCount': ready, 'coming': (free.length - ready) * 700, //
      'today': since('day'), 'week': since('week'), 'month': since('month'), 'earned': _trips.length * 700, 'payouts': payouts,
    };
  }

  void askPayout() {
    final ready = _trips.where(_ready).toList();
    if (payouts.any((p) => p['status'] == 'waiting')) return;
    if (ready.isEmpty) fail('There’s nothing to request yet.', status: 409);
    if (biker!['bank'] == null) fail('Add your bank account first.', status: 409);
    payouts.insert(0, {'id': payouts.length + 1, 'sum': ready.length * 700, 'count': ready.length, 'status': 'waiting', 'note': '', 'at': now, 'done': 0});
    for (final o in ready) {
      o.payout = payouts.length;
    }
  }

  /// The team sent what a biker asked for, or couldn't.
  void answerPayout({String back = ''}) {
    final p = payouts.first
      ..['status'] = back == '' ? 'sent' : 'back'
      ..['note'] = back
      ..['done'] = now;
    for (final o in orders.where((o) => o.payout == p['id'])) {
      if (back == '') {
        o.settled = now;
      } else {
        o.payout = 0;
      }
    }
  }

  // ---- answering ----

  Never fail(String s, {int status = 400, Map<String, String> fields = const {}}) =>
      throw Problem(s, status: status, fields: fields, data: J({'error': s}));

  void check(Map<String, String?> all) {
    final bad = {for (final e in all.entries) if (e.value != null) e.key: e.value!};
    if (bad.isNotEmpty) fail(bad.values.first, status: 422, fields: bad);
  }

  Future<J> _answer(String at, Map<String, Object?> Function() job) async {
    asked.add(at);
    if (dead) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      if (blocked) {
        trouble = Trouble.far;
        throw Problem(why?.$2 ?? 'We can’t reach Malete right now. Check your internet and try again.');
      }
      throw const Problem('We can’t reach Malete. Check your connection and try again.');
    }
    final b = broken;
    if (b != null) {
      broken = null;
      throw b;
    }
    trouble = null;
    // The answer is how things are now, even if it takes a while to arrive.
    final r = J(Map<String, dynamic>.from(job()));
    if (waitFor > 0) await Future<void>.delayed(Duration(milliseconds: waitFor));
    if (lose) {
      lose = false;
      throw const Problem('We can’t reach Malete. Check your connection and try again.');
    }
    return r;
  }

  void _in() {
    if (pass == null) fail('Log in first.', status: 401);
  }

  @override
  Future<J> get(String at) => _answer(at, () {
        if (at == 'front') return _front;
        if (at == 'me') return {'mail': mail, if (pass != null) 'who': _who};
        if (at.startsWith('reviews')) {
          final q = Uri.parse(at).queryParameters;
          return {
            'reviews': [
              for (final r in reviews)
                if ('${r['item']}' == q['item'] || '${r['shop']}' == q['shop']) r,
            ],
          };
        }
        _in();
        return switch (at) {
          'buyer/state' => _mine(),
          'seller/state' => _shopState(),
          'driver/state' => _bikerState(),
          'me/delete' => _leaving(),
          'help' => {'help': help},
          _ => fail('Nothing at $at', status: 404),
        };
      });

  @override
  Future<J> post(String at, [Map<String, Object?> body = const {}]) => _answer(at, () => _post(at, J(Map.from(body))));

  void _enter() {
    pass = 'let-me-in';
    onPass?.call(pass);
  }

  Map<String, Object?> _post(String at, J b) {
    switch (at) {
      case 'signup':
        if (accounts.containsKey(b.s('email'))) fail('', status: 422, fields: {'email': 'This email has an account. Log in instead.'});
        user
          ..['name'] = b.s('name')
          ..['email'] = b.s('email')
          ..['phone'] = '';
        accounts[b.s('email')] = b.s('password');
        if (mail) return {'sent': true};
        _enter();
        return {'who': _who};
      case 'login':
        if (accounts[b.s('login')] != b.s('password')) {
          fail('', status: 422, fields: {'pw': 'That email and password don’t match.'});
        }
        _enter();
        return {'who': _who};
      case 'login/send':
        return {'sent': true};
      case 'signup/code' || 'login/code':
        if (b.s('code') != '123456') fail('', status: 422, fields: {'code': 'That’s not the code. Check the email again.'});
        _enter();
        return {'who': _who};
      case 'google':
        _enter();
        return {'who': _who};
      case 'logout':
        return const {};
    }
    _in();
    if (at.startsWith('seller/') && !at.startsWith('seller/chat')) return _seller(at, b);
    if (at.startsWith('driver/')) return _biker(at, b);
    return _buyer(at, b);
  }

  Map<String, Object?> _buyer(String at, J b) {
    switch (at) {
      case 'me/edit':
        user
          ..['name'] = b.s('name')
          ..['phone'] = b.s('phone');
        return {'who': _who};
      case 'me/delete':
        return _delete(b);
      case 'agree':
        agreed = true;
        return {'who': _who};
      case 'me/keep':
        closing = 0;
        return {'who': _who};
      case 'me/news':
        news = b.b('on');
        return {'who': _who};
      case 'me/saved':
        kept = {'items': b.words('items'), 'shops': b.words('shops'), 'places': [for (final p in b.l('places')) p.map]};
        return {'kept': kept};
      case 'help/send':
        check({'text': b.s('text').isEmpty ? 'Write something first' : null});
        help.add({'me': true, 'about': b.s('about'), 'text': b.s('text'), 'at': now});
        return {'help': help};
      case 'help/read':
        for (final m in help) {
          m['seen'] = true;
        }
        return {'who': _who};
      case 'password':
        if (b.has('old') && asksPassword && b.s('old') != accounts[user['email']]) {
          fail('', status: 422, fields: {'old': 'That’s not your password.'});
        }
        accounts['${user['email']}'] = b.s('password');
        return const {};
      case 'bells/read':
        for (final n in bells) {
          n['seen'] = true;
        }
        return const {};
      case 'buy':
        return _buy(b);
      case 'buyer/remind':
        final id = '${b.n('shop')}';
        reminds.remove(id);
        if (b.b('on')) reminds.add(id);
      case 'buy/sent' || 'buy/off':
        final p = payments.firstWhere((p) => p['id'] == b.n('payment'));
        if (at == 'buy/off') {
          p['status'] = 'never';
          for (final o in orders.where((o) => o.payment == p['id'])) {
            o.cancelled = 'You didn’t pay for it.';
          }
        } else {
          check({'sender': b.s('sender').length < 2 ? 'Enter the name on the account you sent it from' : null});
          p
            ..['status'] = 'said'
            ..['sender'] = b.s('sender');
        }
      case 'buy/cancel':
        final o = by(b.s('id'));
        if (o.accepted > 0) fail('The shop has accepted this order, so it can’t be cancelled now.', status: 409);
        cancel(o, 'The buyer cancelled it.');
      case 'buy/wait':
        by(b.s('id')).waitOk = true;
      case 'buy/report':
        by(b.s('id')).report = b.s('what');
      case 'buy/rate':
        final o = by(b.s('id'))..stars = b.n('stars');
        for (final l in o.lines) {
          review(item: l['item']! as int, shop: o.shop['id']! as int, name: 'Aisha', stars: o.stars, words: b.s('words'));
        }
      case 'wallet/cashout':
        check({
          'number': b.s('number').length == 10 ? null : 'Enter the 10 digits',
          'sum': b.n('sum') < 100 ? 'Enter at least ₦100' : b.n('sum') > wallet ? 'You don’t have that much in your wallet' : null,
        });
        cashouts.insert(0, {
          'id': cashouts.length + 1, 'sum': b.n('sum'), 'status': 'waiting', 'note': '', 'at': now, 'done': 0, //
          'bank': {'bank': b.s('bank'), 'number': b.s('number'), 'name': b.s('holder')},
        });
        give(-b.n('sum'), 'Sent to ${b.s('bank')}');
      case 'buyer/chat':
        final o = b.s('order').isEmpty ? null : by(b.s('order'));
        final s = shops.firstWhere((s) => s['id'] == (o?.shop['id'] ?? b.n('shop')));
        final c = chat(shop: s['id']! as int, order: o?.ref, item: b.has('item') ? b.n('item') : null);
        return {'chat': c['id'], ..._mine()};
      case 'buyer/chat/send' || 'seller/chat/send':
        if (b.s('text').isEmpty) fail('Write a message first.');
        final c = chats.firstWhere((c) => c['id'] == b.s('id'));
        (c['messages']! as List).add({'me': true, 'text': b.s('text'), 'auto': false, 'at': now});
      case 'buyer/chat/read' || 'seller/chat/read':
        chats.firstWhere((c) => c['id'] == b.s('id'))['unread'] = 0;
      case 'seller/chat/start':
        final o = by(b.s('id').isEmpty ? b.s('order') : b.s('id'));
        final c = chat(shop: o.shop['id']! as int, order: o.ref, theirs: true, buyer: o.name);
        return {'chat': c['id'], ..._shopState()};
      default:
        fail('Nothing at $at', status: 404);
    }
    return at.startsWith('seller') ? _shopState() : _mine();
  }

  /// A conversation. The seller's own ones are "theirs".
  Map<String, Object?> chat({required int shop, String? order, int? item, bool theirs = false, String buyer = 'Musa Ibrahim'}) {
    final had = chats.where((c) => c['shop'] == shop && c['order'] == order && (c['theirs'] == true) == theirs).firstOrNull;
    if (had != null) return had;
    final c = <String, Object?>{
      'id': '${chats.length + 1}', 'shop': shop, 'item': item, 'order': order, 'unread': 0, 'messages': <Object?>[], //
      if (theirs) ...{'theirs': true, 'buyer': buyer} else 'shopName': shops.firstWhere((s) => s['id'] == shop)['name'],
    };
    chats.insert(0, c);
    return c;
  }

  /// The other side writes.
  void write(Map<String, Object?> chat, String text) {
    (chat['messages']! as List).add({'me': false, 'text': text, 'auto': false, 'at': now});
    chat['unread'] = (chat['unread']! as int) + 1;
  }

  Map<String, Object?> _buy(J b) {
    final parts = b.l('parts');
    final far = parts.any((p) => p.s('way') != 'pickup');
    check({
      'name': b.s('name').length < 2 ? 'Enter your full name' : null,
      'phone': b.s('phone').replaceAll(RegExp(r'\D'), '').length == 11 ? null : 'Enter an 11-digit number, like 0803 000 0000',
      'place': far && b.s('place').length < 4 ? 'Say where to bring it' : null,
    });
    final made = <Sale>[];
    for (final p in parts) {
      final s = shops.firstWhere((s) => '${s['id']}' == p.s('shop'));
      if (_hoursNow(s)['open'] != true) fail('${s['name']} is closed. It opens tomorrow at 9 am.', status: 409);
      made.add(Sale(
        _next++, s, p.s('way'), //
        [for (final l in p.l('lines')) _line(l.n('item'), l.s('label'), l.n('qty'))],
        b.s('name'), b.s('phone'), p.s('way') == 'pickup' ? '' : b.s('place'), p.s('note'),
      ));
    }
    final total = made.fold(0, (n, o) => n + o.goods + o.fee);
    if (total != b.n('total')) fail('A price has changed since you opened this page. Look at it again.', status: 409);
    final use = b.b('wallet') ? math.min(total, wallet) : 0, rest = total - use;
    final p = <String, Object?>{
      'id': payments.length + 1, 'ref': made.first.ref, 'sum': rest, 'wallet': use, 'sender': '', 'at': now, //
      'status': rest == 0 ? 'paid' : 'waiting', 'until': now + hour,
    };
    payments.insert(0, p);
    for (final o in made) {
      o.payment = p['id']! as int;
      if (rest == 0) pay(o);
      orders.insert(0, o);
    }
    if (use > 0) give(-use, 'Paid for ${made.map((o) => o.ref).join(', ')}');
    return {'payment': p, ..._mine()};
  }

  /// The team has seen the money.
  void confirm([Object? id]) {
    final p = payments.firstWhere((p) => id == null || p['id'] == id)..['status'] = 'paid';
    orders.where((o) => o.payment == p['id']).forEach(pay);
  }

  Map<String, Object?> _seller(String at, J b) {
    if (at == 'seller/open') {
      _at['open'] = b.b('open');
      return _shopState();
    }
    if (at == 'seller/hours') {
      check({'days': b.numbers('on').isEmpty ? 'Choose at least one day' : null});
      _at['hours'] = {'days': 'Some days', 'on': b.numbers('on'), 'opens': b.s('opens'), 'closes': b.s('closes'), 'set': true};
      return _shopState();
    }
    if (at == 'seller/boost') {
      if (!launched) fail('You can use your points from launch day.', status: 409);
      final power = b.n('power'), days = b.n('days'), cost = power * days;
      if (power < 20) fail('Use at least 20 points a day');
      if (days < 1 || days > 7) fail('Choose for how long');
      if (sum < cost) fail('You don’t have enough points for that yet.', status: 409);
      final id = b.n('id'), name = items.firstWhere((i) => i['id'] == id)['name'];
      boost(id, power, now + days * day);
      points.insert(0, {'what': 'boost $now', 'name': 'Boosted $name', 'about': '$power a day for ${days == 1 ? '1 day' : '$days days'}', 'sum': -cost, 'at': now});
      return _shopState();
    }
    final o = by(b.s('id'));
    if (!_own.contains(o.shop)) fail('We can’t find that order.', status: 404);
    switch (at) {
      case 'seller/order/accept':
        if (o.stage > 0 || o.food && o.accepted > 0) fail('This order has moved on.', status: 409);
        if (!o.food && o.video.isEmpty) fail('Record the item first.');
        if (!o.test && (o.score ?? 0) >= 90) earn('match', 5, o.ref);
        if (!o.test && o.waitDay == 0) earn('quick', 2, o.ref);
        accept(o);
        if (!o.food) ready(o);
        o.self = b.b('self') && o.way == 'delivery';
      case 'seller/order/bring':
        if (o.stage != 1 || o.biker) fail('A biker is already coming for this one.', status: 409);
        o.self = true;
      case 'seller/order/biker':
        if (o.stage != 1 || !o.self) fail('This order has moved on.', status: 409);
        o.self = false;
      case 'seller/order/leave':
        if (o.stage != 1 || !o.self) fail('This order has moved on.', status: 409);
        collect(o);
      case 'seller/order/days':
        if (o.food) fail('Food has to be made today.');
        if (b.n('days') < 1 || b.n('days') > 7) fail('Choose from 1 to 7 days.');
        o
          ..waitDay = _midnight.add(Duration(days: b.n('days'))).millisecondsSinceEpoch
          ..waitOk = false
          ..answerBy = 0;
      case 'seller/order/ready':
        ready(o);
      case 'seller/order/film':
        o
          ..video = b.s('video')
          ..checking = true;
        _check(o);
      case 'seller/order/score':
        _check(o);
      case 'seller/order/hand':
        if (o.stage != 2 || o.way == 'delivery' && !o.self) fail('This order has moved on.', status: 409);
        check({'code': b.s('code') == o.code ? null : 'That’s not the code for this order.'});
        finish(o);
        if (!o.test) earn('done', 5, o.ref);
      case 'seller/order/cancel' || 'seller/order/untaken':
        cancel(o, b.s('why'));
      case 'seller/order/returned':
        cancel(o, o.back);
      default:
        fail('Nothing at $at', status: 404);
    }
    return _shopState();
  }

  Map<String, Object?> _biker(String at, J b) {
    if (at == 'driver/duty') {
      biker!['duty'] = b.b('on');
      return _bikerState();
    }
    if (at == 'driver/every') {
      if (!const ['day', 'week', 'month'].contains(b.s('every'))) fail('Choose daily, weekly or monthly.');
      // What was ready stays ready.
      biker!
        ..['from'] = biker!['every'] == null ? 0 : math.max(_period('${biker!['every']}').$1, biker!['from'] as int? ?? 0)
        ..['every'] = b.s('every');
      return _bikerState();
    }
    if (at == 'driver/payout') {
      askPayout();
      return _bikerState();
    }
    final o = by(b.s('id'));
    if (at == 'driver/take') {
      if (o.biker) throw Problem('Another biker got this one first.', status: 409, data: J(Map.from(_bikerState())));
      take(o, other: false);
      return _bikerState();
    }
    if (!o.biker || o.other) fail('This delivery has moved on. Pull down to refresh.', status: 409);
    switch (at) {
      case 'driver/drop':
        o.biker = false;
      case 'driver/here':
        o.here = true;
      case 'driver/collect':
        collect(o);
      case 'driver/mismatch' || 'driver/too-big':
        o
          ..biker = false
          ..stage = 0
          ..problem = 'The biker said the item doesn’t match your video.';
      case 'driver/back':
        o.back = b.s('why');
      case 'driver/done':
        check({'code': b.s('code') == o.code ? null : 'That’s not the code for this order. Ask the buyer to check it.'});
        finish(o);
      case 'driver/problem':
        o.problem = b.s('what');
      default:
        fail('Nothing at $at', status: 404);
    }
    return _bikerState();
  }

  @override
  Future<String> video(Uint8List bytes, void Function(double done) tell) async {
    asked.add('upload/video');
    tell(1);
    return 'video1';
  }

  /// The pictures are the app's own.
  @override
  Future<Uint8List> file(String url) {
    if (noPhotos) return Future.error(const Problem('No connection'));
    final name = url.split('/').last, mine = File('test/img/$name');
    return SynchronousFuture((mine.existsSync() ? mine : File('assets/img/$name')).readAsBytesSync());
  }

  /// Photos don't arrive.
  bool noPhotos = false;
}
