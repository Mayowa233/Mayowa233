import '../logic/api.dart' show J;
import '../logic/text.dart';
import 'times.dart';

/// The parts of the app. Each keeps its own pages and tabs. People buy in the first two, sellers work
/// in [shop], and bikers in [ride].
enum Side {
  market,
  food,
  shop,
  ride;

  bool get buying => this == market || this == food;
}

class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.kind,
    required this.rating,
    required this.count,
    required this.area,
    required this.open,
    this.opensAt,
    this.closesAt,
    required this.verified,
    required this.since,
    required this.about,
    this.photo,
    this.pickup = true,
    this.week = '',
  });

  final String id, name, kind, area, since, about;

  /// Monday to Saturday, 9 am to 6 pm
  final String week;

  /// Set while it's closed, unless the seller hasn't said when it opens.
  final DateTime? opensAt;
  final DateTime? closesAt;
  /// Closes at 6 pm, or Opens tomorrow at 9 am.
  String get hours => open ? (closesAt == null ? '' : 'Closes at ${clock12(closesAt!)}') : opensText(opensAt);
  final double rating;
  final int count;

  /// Buyers can collect things from [pickup] shops themselves.
  final bool open, verified, pickup;

  /// The shop's own picture. Without one, it gets a drawing of a shop with its name on it.
  final String? photo;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.shop,
    required this.cat,
    required this.photos,
    required this.rating,
    required this.count,
    required this.keywords,
    required this.rank,
    this.sizes = const [],
    this.out = const [],
    this.condition = 'New',
    this.left,
    this.sold = false,
    this.large = false,
    this.about,
    this.was = 0,
    this.stock = const {},
    this.boost = 0,
  });

  final String id, name, shop, cat, keywords, condition;

  /// [was] is the price before it came down, or 0.
  final int price, was, count;

  /// How many there are of each size.
  final Map<String, int> stock;

  /// Lower is newer.
  final int rank;
  final List<String> photos, sizes, out;
  final double rating;
  final int? left;

  /// [large] items are too big for a bike.
  final bool sold, large;

  /// The points a day its seller puts into having it seen more.
  final int boost;
  final String? about;

  /// Its choices are sizes, like 41 or XL, and not kinds, like Red.
  bool get sized => sizes.isNotEmpty && sizes.every(RegExp(r'^(UK |EU )?(\d{1,3}(\.5)?|[2-5]?X{0,3}[SL]|M)$', caseSensitive: false).hasMatch);
  String sizeText(String z) => sized ? 'size $z' : z;

  bool get needsChoice => sizes.length > 1;
  int maxOf(String? size) => (size == null ? null : stock[size]) ?? left ?? 5;
  String get searchText => '$keywords ${name.toLowerCase()}';
}

class Category {
  const Category(this.name, this.image, this.width, this.note, this.subs);
  final String name, image, note;
  final int width;
  final List<String> subs;
}

class Review {
  const Review({required this.name, required this.stars, required this.text, required this.at});
  Review.of(J j) : name = j.s('name'), stars = j.n('stars'), text = j.s('words'), at = j.t('at')!;
  final String name, text;
  final int stars;
  final DateTime at;
}

class HelpTopic {
  const HelpTopic(this.title, this.icon, this.items);
  final String title, icon;
  final List<HelpItem> items;
}

class HelpItem {
  const HelpItem(
    this.question,
    this.answer, {
    required this.link,
    required this.target,
    required this.keywords,
  });
  final String question, link, target, keywords;
  final List<String> answer;
}

/// One line in the cart, or one item in an order.
class CartItem {
  CartItem({required this.id, this.size, this.quantity = 1, this.gone = false});

  final String id;
  final String? size;
  int quantity;

  /// Sold out after it was added.
  bool gone;

  /// 'removed' or 'saved' while Undo is still offered.
  String? undo;

  bool sameAs(CartItem o) => id == o.id && size == o.size;
  CartItem copy() => CartItem(id: id, size: size, quantity: quantity);

  Map<String, dynamic> toJson() => {
    'id': id,
    'z': size,
    'q': quantity,
    if (gone) 'gone': true,
  };
  static CartItem fromJson(Map<String, dynamic> j) => CartItem(
    id: j['id'],
    size: j['z'],
    quantity: j['q'],
    gone: j['gone'] ?? false,
  );
}

/// How an order gets to the buyer. With [seller], the item is too big for a bike,
/// so the shop delivers it or the buyer picks it up, and they agree on that in their chat.
enum Way { delivery, pickup, seller }

class Address {
  Address({
    required this.id,
    required this.label,
    required this.address,
    this.landmark = '',
    this.who = '',
    this.phone = '',
    this.main = false,
  });
  final int id;
  String label, address, landmark, who, phone;
  bool main;

  /// True until the card has moved into place on the addresses page.
  bool fresh = false;

  Map<String, dynamic> toJson() => {
    'id': id,
    'l': label,
    'a': address,
    'm': landmark,
    'who': who,
    'ph': phone,
    'main': main,
  };
  static Address fromJson(Map<String, dynamic> j) => Address(
    id: j['id'],
    label: j['l'],
    address: j['a'],
    landmark: j['m'],
    who: j['who'],
    phone: j['ph'],
    main: j['main'],
  );
}

/// Who is logged in, and what they can do.
class Who {
  Who.of(this.json);
  final J json;
  J get _u => json.j('user');
  String get name => _u.s('name');
  String get email => _u.s('email');
  String get phone => _u.s('phone');
  bool get shop => json.b('shop');

  /// Where they sell: the Marketplace, Food, or both. And which of those shops we've paused.
  bool sells(Side s) => json.words('shops').contains(s.name);
  bool paused(Side s) => json.words('paused').contains(s.name);

  /// They said yes to the terms as they are now.
  bool get agreed => json.map['agreed'] != false;

  /// They get news from us by email.
  bool get news => json.b('news');

  /// Someone who joined with Google has no password until they choose one.
  bool get password => json.map['password'] != false;

  /// They've asked us to delete the account, and we're still sending their money.
  bool get closing => json.n('closing') > 0;

  /// Null for someone who never asked to deliver. Otherwise waiting, fix, approved or refused.
  String? get biker => json.has('driver') ? json.s('driver') : null;
}

/// One thing that was bought. It's kept as it was that day, even if the shop changes it later.
class Line {
  Line.of(J j)
    : item = j.s('item'),
      name = j.s('name'),
      photo = j.s('photo'),
      label = j.has('label') ? j.s('label') : j.s('option'),
      price = j.n('price'),
      gets = j.n('gets'),
      quantity = j.n('qty');
  final String item, name, photo, label;

  /// What the buyer pays for one, and what the seller gets for it.
  final int price, gets, quantity;

  /// Smoky jollof rice and 2 more
  static String all(List<Line> l) => l.isEmpty
      ? 'Order'
      : l.first.name + (l.length > 1 ? ' and ${l.length - 1} more' : '');
}

/// The biker with an order.
class Biker {
  Biker.of(J j)
    : name = j.s('name'),
      phone = j.s('phone'),
      vehicle = j.s('vehicle'),
      plate = j.s('plate'),
      face = j.s('face');
  final String name, phone, vehicle, plate, face;
  String get first => name.split(' ').first;
}

/// One shop's part of what somebody bought. Buyers and sellers each get their own details of it.
///
/// [stage] is 0 while the shop has it, 1 while a biker is on the way to the shop, 2 when it's on the way
/// or ready to collect, and 3 when the buyer has it.
class Order {
  Order.of(this.json, {Side? side})
    : id = json.s('id'),
      food = side == null ? json.s('side') == 'food' : side == Side.food,
      way = Way.values.byName(json.s('way').isEmpty ? 'delivery' : json.s('way')),
      stage = json.n('stage'),
      lines = [for (final l in json.l('lines')) Line.of(l)],
      biker = json.maybe('driver') == null ? null : Biker.of(json.j('driver'));

  final J json;

  /// Like MM-20418.
  final String id;
  final bool food;
  final Way way;
  final int stage;
  final List<Line> lines;
  final Biker? biker;

  String get shop => json.s('shop');
  String get shopName => json.s('shopName');
  String get area => json.s('area');
  String get place => json.s('place');
  String get note => json.s('note');

  /// Who it's for. Sellers get it as "buyer".
  String get name => json.has('name') ? json.s('name') : json.s('buyer');
  String get phone => json.s('phone');
  String get shopPhone => json.s('shopPhone');

  int get fee => json.n('fee');
  int get total => json.n('total');
  int get gets => lines.fold(0, (n, l) => n + l.gets * l.quantity);

  /// The shop brings it instead of a biker, and gets what the buyer paid for that. Then [biker] is the shop.
  bool get self => json.b('self');
  int get trip => json.n('trip');
  int get earns => gets + (self ? trip : 0);
  int get count => lines.fold(0, (n, l) => n + l.quantity);
  bool get paid => json.b('paid');
  int get payment => json.n('payment');

  DateTime get at => json.t('at')!;
  DateTime? get accepted => json.t('accepted');

  /// When the shop's time to answer runs out.
  DateTime? get answerBy => json.t('answerBy');

  /// The day the shop says it'll have it, and whether the buyer said yes to that.
  DateTime? get waitDay => json.t('waitDay');
  bool get waitOk => json.b('waitOk');
  DateTime? get recordBy => json.t('filmBy');
  DateTime? get packed => json.t('packed') ?? json.t('packedAt');
  DateTime? get taken => json.t('taken');
  DateTime? get collected => json.t('collected') ?? json.t('collectedAt');
  DateTime? get finished => json.t('done') ?? json.t('doneAt');

  /// The shop's money is kept until then, in case something is wrong.
  DateTime? get dueAt => json.t('dueAt');
  bool get settled => json.n('settledAt') > 0;

  String get code => json.s('code');
  bool get canCancel => json.b('canCancel');

  /// Why it was cancelled, or empty.
  String get why => json.s('cancelled');
  bool get cancelled => why.isNotEmpty;
  bool get open => !cancelled && stage < 3;
  bool get done => !cancelled && stage == 3;

  /// Went back to the buyer's wallet.
  int get back => json.n('back');

  /// A biker is bringing it back to the shop.
  bool get returning => json.b('coming') || json.map['back'] is String && json.s('back').isNotEmpty;
  String get report => json.s('report');
  int get stars => json.n('stars');
  bool get test => json.b('test');

  /// For sellers: the recording, and why a biker sent it back to be recorded again.
  String get video => json.s('video');

  /// How well the recording matches the listing, out of 100. Null when nobody could work it out, or not yet.
  int? get score => json.has('score') ? json.n('score') : null;
  bool get checking => json.b('checking');

  /// What our check noticed in the recording.
  List<String> get noticed => json.words('look');
  String get problem => json.s('problem');

  bool get delivery => way == Way.delivery;
  bool get large => way == Way.seller;
  bool get canReport => done && report.isEmpty && dueAt != null && dueAt!.isAfter(rightNow());
}

/// A transfer that hasn't been confirmed yet.
class Payment {
  Payment.of(J j)
    : id = j.n('id'),
      ref = j.s('ref'),
      sum = j.n('sum'),
      wallet = j.n('wallet'),
      said = j.s('status') == 'said',
      until = j.t('until')!,
      sender = j.s('sender');
  final int id, sum, wallet;
  final String ref, sender;

  /// The buyer says it's been sent.
  final bool said;
  final DateTime until;
}

/// An account at a bank.
class Bank {
  Bank.of(J j) : bank = j.s('bank'), number = j.s('number'), name = j.s('name');
  final String bank, number, name;
}

/// Money in or out of the wallet.
class WalletLine {
  WalletLine.of(J j) : sum = j.n('sum'), why = j.s('why'), at = j.t('at')!;
  final int sum;
  final String why;
  final DateTime at;
}

/// Money on its way from the wallet to a bank.
class Cashout {
  Cashout.of(J j)
    : sum = j.n('sum'),
      bank = Bank.of(j.j('bank')),
      status = j.s('status'),
      note = j.s('note'),
      at = j.t('at')!;
  final int sum;
  final Bank bank;

  /// waiting, sent or back.
  final String status, note;
  final DateTime at;
}

class Message {
  Message({required this.text, required this.mine, required this.at, this.auto = false, this.sending = false, this.failed = false, this.before = 0});
  Message.of(J j)
    : text = j.s('text'),
      mine = j.b('me'),
      auto = j.b('auto'),
      at = j.t('at')!,
      sending = false,
      failed = false,
      before = 0;
  final String text;

  /// [auto] ones were written for the sender.
  final bool mine, auto;
  final DateTime at;

  /// Still on its way, or it never left the phone.
  bool sending, failed;

  /// How many times they had already said the same in this chat. Once the server has more, this one arrived.
  final int before;
}

/// A conversation between a buyer and a shop.
class Chat {
  Chat.of(J j)
    : id = j.s('id'),
      shop = j.s('shop'),
      name = j.has('shopName') ? j.s('shopName') : j.s('buyer'),
      item = j.has('item') ? j.s('item') : null,
      order = j.has('order') ? j.s('order') : null,
      unread = j.n('unread'),
      messages = [for (final m in j.l('messages')) Message.of(m)];
  final String id, shop, name;
  final String? item, order;
  int unread;
  final List<Message> messages;
}

/// Something that happened, and the page it opens.
class Bell {
  Bell.of(J j)
    : id = j.n('id'),
      kind = j.s('kind'),
      title = j.s('title'),
      text = j.s('body'),
      url = j.s('url'),
      seen = j.b('seen'),
      at = j.t('at')!;
  final int id;
  final String kind, title, text, url;
  final bool seen;
  final DateTime at;
}

/// A delivery, as a biker sees it. The recording and its score are there from the start. The buyer's name and number
/// come once it's accepted.
class Job {
  Job.of(this.json)
    : id = json.s('id'),
      stage = json.n('stage'),
      lines = [for (final l in json.l('lines')) Line.of(l)];
  final J json;
  final String id;

  /// 1 on the way to the shop, 2 on the way to the buyer.
  final int stage;
  final List<Line> lines;
  String get shop => json.s('shop');
  String get area => json.s('area');
  String get place => json.s('place');
  String get shopPhone => json.s('shopPhone');
  String get buyer => json.s('buyer');
  String get buyerPhone => json.s('buyerPhone');
  String get note => json.s('note');
  String get photo => json.s('photo');
  String get video => json.s('video');
  int get pay => json.n('pay');
  int get count => json.n('count');
  bool get food => json.s('side') == 'food';
  bool get test => json.b('test');

  /// How well the recording matches the listing, out of 100, and what our check noticed in it.
  int? get score => json.has('score') ? json.n('score') : null;
  List<String> get noticed => json.words('look');

  /// Why it's going back to the shop, or empty.
  String get back => json.s('back');
  String get problem => json.s('problem');

  /// The biker has said they've arrived.
  bool get here => json.b('here');
}

/// A finished delivery.
class PastJob {
  PastJob.of(J j)
    : id = j.s('id'),
      shop = j.s('shop'),
      place = j.s('place'),
      at = j.t('at')!,
      pay = j.n('pay'),
      back = j.b('back'),
      paid = j.b('paid'),
      asked = j.b('asked'),
      ready = j.b('ready'),
      test = j.b('test');
  final String id, shop, place;
  final DateTime at;
  final int pay;
  final bool back, paid, test;

  /// They asked for this money, or they can.
  final bool asked, ready;
  String get state => paid ? 'Paid' : asked ? 'Requested' : ready ? 'Ready' : 'Coming';
}

/// How often a biker is paid.
enum PayEvery {
  day('Daily'),
  week('Weekly'),
  month('Monthly');

  const PayEvery(this.label);
  final String label;
}

/// What a biker earned, and when they can ask for it. The server works it all out.
class Earnings {
  Earnings.of(this.json)
    : every = PayEvery.values.where((e) => e.name == json.s('every')).firstOrNull,
      payouts = [for (final p in json.l('payouts')) Payout.of(p)];
  final J json;

  /// Null until they choose.
  final PayEvery? every;

  /// Newest first.
  final List<Payout> payouts;
  int get ready => json.n('ready');
  int get coming => json.n('coming');
  int get today => json.n('today');
  int get week => json.n('week');
  int get month => json.n('month');
  int get earned => json.n('earned');

  /// What they asked for that we haven't sent yet.
  int get asked => payouts.where((p) => p.status == 'waiting').fold(0, (n, p) => n + p.sum);

  /// When the button opens: a day ends at midnight, a week on Sunday night, and a month on its last night.
  String get opens {
    final at = json.t('opens');
    return switch (every) {
      PayEvery.week => 'Opens on Monday',
      // The server's days are Nigerian days, whatever the phone is set to.
      PayEvery.month when at != null => 'Opens on ${dayMonth(at.toUtc().add(const Duration(hours: 1)))}',
      PayEvery.day => 'Opens at midnight',
      _ => 'Request payout',
    };
  }
}

/// Money a biker asked for: waiting, sent, or back if we couldn't send it.
class Payout {
  Payout.of(J j)
    : sum = j.n('sum'),
      count = j.n('count'),
      status = j.s('status'),
      note = j.s('note'),
      at = j.t('done') ?? j.t('at')!;
  final int sum, count;
  final String status, note;
  final DateTime at;
  String get state => switch (status) { 'sent' => 'Sent', 'back' => 'Not sent', _ => 'Requested' };
}

/// How much pepper goes in.
enum Pepper {
  little('A little'),
  normal('Normal'),
  plenty('Plenty');

  const Pepper(this.label);
  final String label;
}

/// One line in a food order: a dish, and how it should be made.
class FoodLine {
  FoodLine({
    required this.dish,
    this.picks = const {},
    this.pepper = Pepper.normal,
    this.quantity = 1,
  });

  final String dish;

  /// What was chosen for it, by name.
  final Set<String> picks;
  final Pepper pepper;
  int quantity;

  bool sameAs(FoodLine o) =>
      dish == o.dish &&
      pepper == o.pepper &&
      picks.length == o.picks.length &&
      picks.containsAll(o.picks);
  FoodLine copy({int? quantity}) => FoodLine(
    dish: dish,
    picks: {...picks},
    pepper: pepper,
    quantity: quantity ?? this.quantity,
  );

  Map<String, dynamic> toJson() => {
    'id': dish,
    'p': [...picks],
    'h': pepper.name,
    'q': quantity,
  };
  static FoodLine fromJson(Map<String, dynamic> j) => FoodLine(
    dish: j['id'],
    picks: {...(j['p'] as List).cast<String>()},
    pepper: Pepper.values.byName(j['h']),
    quantity: j['q'],
  );
}
