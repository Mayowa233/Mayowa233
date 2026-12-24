import 'dart:ui' show Color;

/// The five background colours used behind products. See [lamp] in theme.dart.
enum Tone {
  lilac(Color(0xFF413A5E)),
  sand(Color(0xFF4D4133)),
  sage(Color(0xFF33493F)),
  sky(Color(0xFF2F4555)),
  blush(Color(0xFF503A3C));

  const Tone(this.color);
  final Color color;
}

class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.kind,
    required this.rating,
    required this.count,
    required this.area,
    required this.hours,
    required this.open,
    required this.verified,
    required this.replies,
    required this.since,
    required this.display,
    required this.tone,
    required this.about,
  });

  final String id, name, kind, area, hours, replies, since, about;
  final double rating;
  final int count;
  final bool open, verified;

  /// Three product ids shown in the shop window.
  final List<String> display;
  final Tone tone;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.shop,
    required this.cat,
    required this.images,
    required this.width,
    required this.tone,
    required this.rating,
    required this.count,
    required this.colours,
    required this.keywords,
    required this.rank,
    this.sizes = const [],
    this.out = const [],
    this.condition = 'New',
    this.codes = const [],
    this.variants = const [],
    this.left,
    this.sold = false,
    this.mixed = false,
    this.full = false,
    this.large = false,
    this.about,
  });

  final String id, name, shop, cat, keywords, condition;
  final int price, width, count;

  /// Lower is newer.
  final int rank;
  final List<String> images, colours, sizes, out, codes, variants;
  final Tone tone;
  final double rating;
  final int? left;

  /// [mixed] items come in several colours that cannot be chosen.
  /// [full] photos fill their tile edge to edge.
  /// [large] items are too big for a bike.
  final bool sold, mixed, full, large;
  final String? about;

  bool get choosesColour => colours.length > 1 && !mixed;
  bool get needsChoice => sizes.length > 1 || choosesColour;
  int get maxQuantity => left ?? 5;
  String get searchText => '$keywords ${name.toLowerCase()}';

  /// Photos for the colour at [c].
  List<String> photos([int c = 0]) => codes.isNotEmpty
      ? [
          for (final i in const [3, 1, 2, 4]) 'slip-${codes[c]}$i',
        ]
      : variants.isNotEmpty
      ? [variants[c]]
      : images;
}

class Category {
  const Category(this.name, this.image, this.width, this.tone, this.note, this.subs);
  final String name, image, note;
  final int width;
  final Tone tone;
  final List<String> subs;
}

class Review {
  const Review({
    required this.name,
    required this.stars,
    required this.date,
    required this.bought,
    required this.text,
    this.photos = const [],
    this.reply,
  });
  final String name, date, bought, text;
  final int stars;
  final List<String> photos;
  final String? reply;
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
  CartItem({required this.id, this.colour = 0, this.size, this.quantity = 1, this.gone = false});

  final String id;
  final int colour;
  final String? size;
  int quantity;

  /// Sold out after it was added.
  bool gone;

  /// 'removed' or 'saved' while Undo is still offered.
  String? undo;

  bool sameAs(CartItem o) => id == o.id && colour == o.colour && size == o.size;
  CartItem copy() => CartItem(id: id, colour: colour, size: size, quantity: quantity);

  Map<String, dynamic> toJson() => {
    'id': id,
    'c': colour,
    'z': size,
    'q': quantity,
    if (gone) 'gone': true,
  };
  static CartItem fromJson(Map<String, dynamic> j) => CartItem(
    id: j['id'],
    colour: j['c'],
    size: j['z'],
    quantity: j['q'],
    gone: j['gone'] ?? false,
  );
}

/// How an order gets to the buyer. With [seller], the item is too big for a bike,
/// so the shop delivers it or the buyer picks it up, and they agree on that in their chat.
enum Way { delivery, pickup, seller }

/// Who an order is for and where it goes.
class Contact {
  const Contact({required this.name, required this.phone, this.address = '', this.landmark = ''});
  final String name, phone, address, landmark;

  Map<String, dynamic> toJson() => {'n': name, 'p': phone, 'a': address, 'm': landmark};
  static Contact fromJson(Map<String, dynamic> j) =>
      Contact(name: j['n'], phone: j['p'], address: j['a'], landmark: j['m']);
}

/// One shop's part of an order. It's paid for before the shop hears about it, and each shop
/// films, sends and cancels its own part.
class Order {
  Order({
    required this.key,
    required this.number,
    required this.shop,
    required this.way,
    required this.items,
    required this.times,
    this.stage = 0,
    this.due,
    this.wasDue,
    this.code = '',
    this.rider,
    this.cancelledAt,
    this.refundedAt,
    this.reportedAt,
    this.report = '',
    this.contact,
    this.owner = '',
  });

  final String key, number, shop;
  final Way way;
  final List<CartItem> items;

  /// When each stage was reached: paid, filmed, on the way or ready, done.
  final List<DateTime> times;
  int stage;

  /// Shown to whoever hands it over, once the buyer has checked it.
  final String code;
  String? rider;

  /// When it should arrive or be ready. [wasDue] is the first promise, kept while it is late.
  DateTime? due, wasDue;
  DateTime? cancelledAt, refundedAt, reportedAt;

  /// What was wrong with it. The shop isn't paid until that's sorted out.
  String report;
  Contact? contact;

  /// Phone number of the account this belongs to, or empty for a guest order.
  String owner;

  /// Brought by one of our drivers.
  bool get delivery => way == Way.delivery;
  bool get large => way == Way.seller;
  bool get cancelled => cancelledAt != null;
  bool get open => !cancelled && stage < 3;
  bool get done => !cancelled && stage == 3;
  /// The shop is paid this long after the buyer gets it.
  static const hold = Duration(days: 2);
  DateTime? get reportBy => done ? times[3].add(hold) : null;
  bool get late => wasDue != null;
  bool get canCancel => open && (stage == 0 || late);

  Map<String, dynamic> toJson() => {
    'key': key,
    'no': number,
    'k': shop,
    'w': way.name,
    'items': [for (final i in items) i.toJson()],
    't': [for (final t in times) t.millisecondsSinceEpoch],
    'st': stage,
    'due': due?.millisecondsSinceEpoch,
    'was': wasDue?.millisecondsSinceEpoch,
    'code': code,
    'rider': rider,
    'off': cancelledAt?.millisecondsSinceEpoch,
    'back': refundedAt?.millisecondsSinceEpoch,
    'bad': reportedAt?.millisecondsSinceEpoch,
    'why': report,
    'to': contact?.toJson(),
    'u': owner,
  };

  static Order fromJson(Map<String, dynamic> j) {
    DateTime? at(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
    return Order(
      key: j['key'],
      number: j['no'],
      shop: j['k'],
      way: Way.values.byName(j['w']),
      items: [for (final i in j['items']) CartItem.fromJson(i)],
      times: [for (final t in j['t']) at(t)!],
      stage: j['st'],
      due: at(j['due']),
      wasDue: at(j['was']),
      code: j['code'],
      rider: j['rider'],
      cancelledAt: at(j['off']),
      refundedAt: at(j['back']),
      reportedAt: at(j['bad']),
      report: j['why'] ?? '',
      contact: j['to'] == null ? null : Contact.fromJson(j['to']),
      owner: j['u'],
    );
  }
}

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

class User {
  User({
    required this.name,
    required this.phone,
    this.passwordHash = '',
    this.email = '',
    this.address = '',
    this.landmark = '',
    this.sample = false,
    this.addresses,
  });
  String name, phone, passwordHash, email, address, landmark;

  /// Sample accounts come with sample orders, chats and notifications.
  bool sample;
  List<Address>? addresses;

  Map<String, dynamic> toJson() => {
    'n': name,
    'p': phone,
    'h': passwordHash,
    'e': email,
    'a': address,
    'm': landmark,
    's': sample,
    'ad': addresses == null ? null : [for (final a in addresses!) a.toJson()],
  };
  static User fromJson(Map<String, dynamic> j) => User(
    name: j['n'],
    phone: j['p'],
    passwordHash: j['h'],
    email: j['e'],
    address: j['a'],
    landmark: j['m'],
    sample: j['s'],
    addresses: j['ad'] == null ? null : [for (final a in j['ad']) Address.fromJson(a)],
  );
}

enum ChatKind { shop, rider, help }

enum Sent { waiting, sent, seen, failed }

/// What a chat is about: a product or an order.
class About {
  const About.product(String this.product) : order = null;
  const About.order(String this.order) : product = null;
  final String? product, order;

  @override
  bool operator ==(Object other) =>
      other is About && other.product == product && other.order == order;
  @override
  int get hashCode => Object.hash(product, order);
}

class Message {
  Message({
    required this.at,
    this.text = '',
    this.mine = false,
    this.photo,
    this.system = false,
    this.hidesAccount = false,
    this.auto = false,
    this.status,
  });
  DateTime at;
  final String text;
  final bool mine, system;

  /// Written by the app, not typed by the buyer.
  final bool auto;

  /// The sender tried to share an account number. It is hidden and a warning shows.
  final bool hidesAccount;
  final String? photo;
  Sent? status;

  /// True until its entrance animation has played.
  bool fresh = false;

  Map<String, dynamic> toJson() => {
    't': at.millisecondsSinceEpoch,
    'x': text,
    'me': mine,
    'ph': photo,
    'sys': system,
    'warn': hidesAccount,
    'au': auto,
    'st': status?.name,
  };
  static Message fromJson(Map<String, dynamic> j) {
    final st = j['st'] == null ? null : Sent.values.byName(j['st']);
    return Message(
      at: DateTime.fromMillisecondsSinceEpoch(j['t']),
      text: j['x'],
      mine: j['me'],
      photo: j['ph'],
      system: j['sys'],
      hidesAccount: j['warn'],
      auto: j['au'] ?? false,
      // A message still sending when the app closed never left the phone.
      status: st == Sent.waiting ? Sent.failed : st,
    );
  }
}

class Chat {
  Chat({
    required this.id,
    required this.kind,
    required this.name,
    this.about,
    this.unread = 0,
    List<Message>? messages,
  }) : messages = messages ?? [];

  /// The shop's id for shop chats, otherwise 'musa' or 'help'.
  final String id, name;
  final ChatKind kind;
  About? about;
  int unread;
  bool muted = false, typing = false;
  final List<Message> messages;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'n': name,
    'p': about?.product,
    'o': about?.order,
    'un': unread,
    'mu': muted,
    'm': [for (final m in messages) m.toJson()],
  };
  static Chat fromJson(Map<String, dynamic> j) => Chat(
    id: j['id'],
    kind: ChatKind.values.byName(j['kind']),
    name: j['n'],
    about: j['p'] != null
        ? About.product(j['p'])
        : j['o'] != null
        ? About.order(j['o'])
        : null,
    unread: j['un'],
    messages: [for (final m in j['m']) Message.fromJson(m)],
  )..muted = j['mu'];
}

class Note {
  Note({
    required this.id,
    required this.icon,
    required this.at,
    required this.title,
    required this.text,
    required this.page,
    required this.arg,
    this.about,
    this.unread = false,
  });
  final String id, icon, title, page, arg;
  final DateTime at;
  final String Function() text;
  final About? about;
  bool unread;
}
