import '../data/catalog.dart';
import '../data/menu.dart';
import '../data/models.dart';
import 'api.dart';
import 'desk.dart';
import 'server.dart';
import 'store.dart';

/// Messages between buyers and shops, and notifications. A seller sees their shop's chats here, and
/// everyone else their own.
extension ChatLogic on Store {
  bool get _selling => side == Side.shop;

  List<Chat> get chats => [
    for (final c in (_selling ? desk?.chats : mine?.chats) ?? const <Chat>[])
      if (wordsIn(c).isNotEmpty || isReading(c.id)) c,
  ];
  Chat? chatBy(String id) =>
      [if (_selling) for (final d in desks.values) ...d.chats else ...?mine?.chats].where((c) => c.id == id).firstOrNull;
  int get unreadMessages => chats.fold(0, (n, c) => n + (isReading(c.id) ? 0 : c.unread));

  List<Bell> get bells => mine?.bells ?? const [];
  int get unreadBells => bells.where((b) => !b.seen).length;

  Future<void> readBells() async {
    if (unreadBells == 0) return;
    await send('bells/read', {'last': bells.first.id});
    await pull();
  }

  /// Opens the chat about this item or this order. Returns its id.
  Future<String> startChat(String shop, {String? item, String? order}) async {
    final r = await send('buyer/chat', {
      'shop': int.parse(shop),
      if (item != null) 'item': int.parse(item),
      'order': ?order,
    });
    return r.s('chat');
  }

  /// The same from the shop's side.
  Future<String> writeToBuyer(Order o) async => (await send('seller/chat/start', {'id': o.id})).s('chat');

  void readChat(Chat c) {
    if (c.unread == 0) return;
    c.unread = 0;
    changed();
    send(_selling ? 'seller/chat/read' : 'buyer/chat/read', {'id': int.parse(c.id)}).ignore();
  }

  /// Shows at once, and is marked if it doesn't arrive. True if an account number was hidden in it.
  Future<bool> sendMessage(Chat c, String text, {Message? again}) async {
    final mine = unsent.putIfAbsent(c.id, () => []);
    final m = again ?? Message(text: text, mine: true, at: now(), sending: true, before: wordsIn(c).where((m) => m.mine && m.text == text).length);
    if (again == null) mine.add(m);
    m
      ..sending = true
      ..failed = false;
    changed();
    try {
      final r = await send(_selling ? 'seller/chat/send' : 'buyer/chat/send', {
        'id': int.parse(c.id),
        'text': m.text,
      });
      mine.remove(m);
      changed();
      // The network is back, so the ones before it can go too.
      sendUnsent().ignore();
      return r.b('hid');
    } on Exception {
      m
        ..sending = false
        ..failed = true;
      changed();
      rethrow;
    }
  }

  /// The order it's about, if there is one.
  Order? chatOrder(Chat c) => c.order == null
      ? null
      : _selling
      ? saleBy(c.order!)
      : mine?.orders.where((o) => o.id == c.order).firstOrNull;

  /// What a seller is asked about, from whichever shop it's in.
  J? itemOf(Chat c) => [for (final d in desks.values) ...d.items].where((i) => i.s('id') == c.item).firstOrNull;

  /// Everything said, and what's still on its way.
  List<Message> wordsIn(Chat c) => [
    ...c.messages,
    for (final m in unsent[c.id] ?? const <Message>[])
      if (!_arrived(c, m)) m,
  ];

  /// The answer got lost on the way back, but the message is there.
  static bool _arrived(Chat c, Message m) => c.messages.where((x) => x.mine && x.text == m.text).length > m.before;

  /// Sends what didn't go, in the order it was written. It stops at the first one that still can't.
  Future<void> sendUnsent() async {
    if (sendingUnsent || offline) return;
    sendingUnsent = true;
    try {
      for (final id in unsent.keys.toList()) {
        // A chat from the other side waits until they're there.
        while (chatBy(id) != null) {
          final c = chatBy(id)!, all = unsent[id] ?? [];
          final m = all.where((m) => m.failed && !_arrived(c, m)).firstOrNull;
          all.removeWhere((m) => !m.sending && _arrived(c, m));
          if (m == null || closed) break;
          await sendMessage(c, m.text, again: m);
        }
      }
      unsent.removeWhere((_, all) => all.isEmpty);
    } on Problem {
      // Still no network, or the server won't take it. They can see which, and try it themselves.
    } finally {
      sendingUnsent = false;
    }
  }

  /// Short questions to send with one tap.
  List<String> quickReplies(Chat c) {
    final asked = {
      for (final m in c.messages)
        if (m.mine) m.text,
    };
    if (_selling) {
      return [
        'Yes, it’s available',
        'Sorry, it’s finished',
        'It’s ready',
      ].where((q) => !asked.contains(q)).toList();
    }
    final p = products[c.item], o = c.order == null ? null : mine?.orders.where((o) => o.id == c.order).firstOrNull;
    return [
      if (o != null && o.large) ...['Can you bring it today?', 'I’ll come and pick it up'],
      if (o != null && !o.large) ...['Is it ready?', if (!o.delivery) 'I’m on my way'],
      if (o == null) ...[
        if (p?.sold ?? false) 'When will you have it again?' else if (c.messages.isEmpty) 'Is it still available?',
        if (c.messages.isEmpty && (p?.sizes.length ?? 0) > 1) 'Which sizes do you have?',
        'What time do you close?',
      ],
    ].where((q) => !asked.contains(q)).toList();
  }

  String chatPreview(Chat c) {
    final m = wordsIn(c).lastOrNull;
    return m == null ? 'New chat' : (m.mine ? 'You: ' : '') + m.text;
  }

  /// What it's about: the order, the item, or nothing in particular.
  String chatSubject(Chat c) => c.order != null
      ? 'Order ${c.order}'
      : _selling
      ? itemOf(c)?.s('name') ?? 'Your shop'
      : products[c.item]?.name ?? dishes[c.item]?.name ?? 'The shop';
}
