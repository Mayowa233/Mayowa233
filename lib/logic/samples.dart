/// Sample orders, chats and notifications, seen after logging in with any number.
/// Times are worked out from today, so they always make sense.
library;

import '../data/models.dart';
import 'orders.dart';
import 'store.dart';

/// Price before it dropped.
const oldPrices = {'head': 18000};

DateTime _at(Store s, int daysAgo, int h, int m) {
  final t = s.opened;
  return DateTime(t.year, t.month, t.day - daysAgo, h, m);
}

DateTime _ago(Store s, int minutes) => s.opened.subtract(Duration(minutes: minutes));

List<Order> makeSampleOrders(Store s) {
  DateTime at(int d, int h, int m) => _at(s, d, h, m);
  return [
    Order(
      key: 'a',
      number: 'MM-20397',
      shop: 'fola',
      way: Way.delivery,
      pay: PayBy.later,
      stage: 2,
      items: [CartItem(id: 'hoodo', size: 'L')],
      times: [at(1, 16, 12), at(1, 17, 40), _ago(s, 12)],
      due: s.soon(35),
      rider: 'Musa',
    ),
    Order(
      key: 'b',
      number: 'MM-20401',
      shop: 'campus',
      way: Way.pickup,
      pay: PayBy.bank,
      stage: 2,
      items: [CartItem(id: 'purse')],
      times: [at(1, 18, 5), at(1, 18, 50), _ago(s, 50)],
      code: '4821',
    ),
    Order(
      key: 'c',
      number: 'MM-20385',
      shop: 'step',
      way: Way.delivery,
      pay: PayBy.bank,
      stage: 1,
      items: [CartItem(id: 'runner', size: '42')],
      times: [at(2, 10, 20), at(2, 15, 5)],
      due: s.soon(200, 60),
      wasDue: at(1, 18, 0),
    ),
    Order(
      key: 'd',
      number: 'MM-20266',
      shop: 'fola',
      way: Way.delivery,
      pay: PayBy.bank,
      stage: 3,
      confirmed: true,
      items: [
        CartItem(id: 'teal', size: 'M'),
        CartItem(id: 'hat'),
      ],
      times: [at(9, 9, 30), at(9, 11, 10), at(9, 13, 2), at(9, 13, 44)],
    ),
    Order(
      key: 'e',
      number: 'MM-20114',
      shop: 'tobi',
      way: Way.delivery,
      pay: PayBy.later,
      stage: 3,
      confirmed: true,
      items: [CartItem(id: 'head')],
      times: [at(23, 12, 15), at(23, 16, 0), at(22, 10, 20), at(22, 11, 5)],
    ),
    Order(
      key: 'f',
      number: 'MM-20093',
      shop: 'tobi',
      way: Way.delivery,
      pay: PayBy.bank,
      items: [CartItem(id: 'spk')],
      times: [at(30, 14, 8)],
      cancelledAt: at(30, 14, 30),
      refundedAt: at(29, 9, 15),
    ),
  ];
}

List<Chat> makeSampleChats(Store s) {
  DateTime at(int d, int h, int m) => _at(s, d, h, m);
  Message them(DateTime t, String x) => Message(at: t, text: x);
  Message me(DateTime t, String x, [Sent st = Sent.seen]) =>
      Message(at: t, text: x, mine: true, status: st);
  return [
    Chat(
      id: 'musa',
      kind: ChatKind.rider,
      name: 'Musa',
      about: const About.order('a'),
      unread: 1,
      messages: [
        them(_ago(s, 12), 'Good morning. I’ve picked up your hoodie from Fola Wears.'),
        them(_ago(s, 9), 'I’ll be at Unity Hostel in about 30 minutes.'),
      ],
    ),
    Chat(
      id: 'fola',
      kind: ChatKind.shop,
      name: 'Fola Wears',
      about: const About.product('slip'),
      unread: 2,
      messages: [
        me(at(1, 15, 2), 'Hello, do you have the blue one in size 41?'),
        them(at(1, 15, 20), 'Yes, we have 3 pairs left in 41.'),
        me(at(1, 15, 24), 'Can I see the bottom?'),
        Message(at: at(1, 15, 31), photo: 'slip-b2'),
        them(at(1, 15, 31), 'It’s rubber, so it won’t slip on tiles.'),
      ],
    ),
    Chat(
      id: 'campus',
      kind: ChatKind.shop,
      name: 'Campus Bags',
      about: const About.order('b'),
      messages: [
        them(_ago(s, 50), 'Your purse is ready. You can come any time before 6 pm.'),
        me(_ago(s, 41), 'Thank you, I’ll come after lectures.'),
      ],
    ),
    Chat(
      id: 'home',
      kind: ChatKind.shop,
      name: 'Home Corner',
      about: const About.product('mug'),
      messages: [me(at(1, 20, 15), 'Do you have this mug in black?', Sent.sent)],
    ),
    Chat(
      id: 'kike',
      kind: ChatKind.shop,
      name: 'Kike Thrift',
      about: const About.product('wine'),
      messages: [
        me(at(3, 11, 4), 'Is the wine pair still available?'),
        them(at(3, 12, 40), 'Yes it is. If you send the money to my own account I’ll remove ₦500.'),
        Message(at: at(3, 12, 41), text: 'It’s ', hidesAccount: true),
      ],
    ),
  ];
}

List<Note> makeSampleNotes(Store s) {
  DateTime at(int d, int h, int m) => _at(s, d, h, m);
  String eta(String key) => s.etaText(s.orderBy(key)!);
  return [
    Note(
      id: 'n1',
      icon: 'truck',
      about: const About.order('a'),
      at: _ago(s, 12),
      title: 'Musa is on the way',
      text: () => 'Your hoodie arrives ${eta('a')}. Have ₦14,500 ready.',
      page: 'order',
      arg: 'a',
      unread: true,
    ),
    Note(
      id: 'n2',
      icon: 'bag',
      about: const About.order('b'),
      at: _ago(s, 50),
      title: 'Your purse is ready to collect',
      text: () => 'Show the code 4821 at Campus Bags. They close at 6 pm.',
      page: 'order',
      arg: 'b',
      unread: true,
    ),
    Note(
      id: 'n3',
      icon: 'tag',
      about: const About.product('head'),
      at: at(0, 8, 0),
      title: 'Price dropped by ₦2,000',
      text: () => 'Over-ear headphones are now ₦16,000.',
      page: 'product',
      arg: 'head',
      unread: true,
    ),
    Note(
      id: 'n4',
      icon: 'clock',
      about: const About.order('c'),
      at: at(1, 18, 10),
      title: 'Your running shoes are late',
      text: () => 'We’re sorry. They should now arrive ${eta('c')}.',
      page: 'order',
      arg: 'c',
    ),
    Note(
      id: 'n5',
      icon: 'msg',
      about: const About.product('slip'),
      at: at(1, 15, 31),
      title: 'Fola Wears sent you a photo',
      text: () => 'About the Splash slip-ons',
      page: 'chat',
      arg: 'fola',
    ),
    Note(
      id: 'n6',
      icon: 'shop',
      about: const About.product('mini'),
      at: at(2, 10, 0),
      title: 'New at Campus Bags',
      text: () => 'Mini crossbody bag, ₦8,200',
      page: 'product',
      arg: 'mini',
    ),
    Note(
      id: 'n7',
      icon: 'chk',
      about: const About.order('d'),
      at: at(9, 13, 44),
      title: 'Delivered to your door',
      text: () => 'Teal round-neck tee and Straw hat',
      page: 'order',
      arg: 'd',
    ),
  ];
}
