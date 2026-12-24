import '../data/catalog.dart';
import '../data/models.dart';
import 'orders.dart';
import 'store.dart';
import 'text.dart';

extension ChatLogic on Store {
  bool get _sample => user?.sample ?? false;

  /// Newest first.
  List<Chat> get chats {
    DateTime at(Chat c) => c.messages.isEmpty ? DateTime(0) : c.messages.last.at;
    return [
        ...ownChats,
        if (_sample) ...sampleChats,
      ].where((c) => c.messages.isNotEmpty || isReading(c.id)).toList()
      ..sort((a, b) => at(b).compareTo(at(a)));
  }

  Chat? chatBy(String id) =>
      [...ownChats, if (_sample) ...sampleChats].where((c) => c.id == id).firstOrNull;
  int get unreadMessages => chats.fold(0, (n, c) => n + c.unread);

  List<Note> get notes => _sample
      ? sampleNotes
      : [
          for (final n in sampleNotes)
            if (n.id == 'n3' && saved.contains('head')) n,
        ];
  int get unreadNotes => notes.where((n) => n.unread).length;

  /// Opens or starts a chat about something.
  Chat startChat(ChatKind kind, String id, String name, [About? about]) {
    var c = chatBy(id);
    if (c == null) {
      c = Chat(id: id, kind: kind, name: name, about: about);
      ownChats.add(c);
    } else if (about != null && about != c.about) {
      c.about = about;
      if (c.messages.isNotEmpty && about.product != null) {
        c.messages.add(
          Message(
            at: now(),
            system: true,
            text: 'You’re now asking about ${products[about.product]!.name}',
          ),
        );
      }
    }
    changed();
    return c;
  }

  /// Returns the id of the chat to open.
  String startShopChat(String shop, [About? about]) =>
      startChat(ChatKind.shop, shop, shops[shop]!.name, about).id;

  void readChat(Chat c) {
    if (c.unread == 0) return;
    c.unread = 0;
    changed();
  }

  /// A large item can't go on a bike, so the chat opens by asking the shop to deliver it.
  void askToDeliver(Order o) {
    final to = contactOf(o).address;
    sendMessage(
      startChat(ChatKind.shop, o.shop, shops[o.shop]!.name, About.order(o.key)),
      text:
          'Hi, I’ve paid for ${orderName(o)}. It’s too big for a Malete bike. Can you deliver it to '
          '$to, and how much would that cost? Or should I come and pick it up?',
      auto: true,
    );
  }

  void sendMessage(Chat c, {String text = '', String? photo, bool auto = false}) {
    final m = Message(
      at: now(),
      text: text,
      photo: photo,
      mine: true,
      auto: auto,
      status: Sent.waiting,
    )..fresh = true;
    c.messages.add(m);
    changed();
    _deliver(c, m);
  }

  void retryMessage(Chat c, Message m) {
    m
      ..status = Sent.waiting
      ..at = now();
    changed();
    _deliver(c, m);
  }

  /// Sending, sent, seen, typing, reply: the timing from the design.
  void _deliver(Chat c, Message m) => after(const Duration(milliseconds: 450), () {
    if (offline) {
      m.status = Sent.failed;
      return changed();
    }
    m.status = Sent.sent;
    changed();
    if (c.kind == ChatKind.shop && !shops[c.id]!.open) return;
    after(const Duration(milliseconds: 900), () {
      m.status = Sent.seen;
      c.typing = true;
      changed();
      after(const Duration(milliseconds: 1500), () {
        c.typing = false;
        for (final r in replyTo(c, m)) {
          c.messages.add(Message(at: now(), text: r.text, photo: r.photo)..fresh = true);
        }
        if (!isReading(c.id)) c.unread++;
        changed();
      });
    });
  });

  /// Short questions to send with one tap.
  List<String> quickReplies(Chat c) {
    final p = products[c.about?.product];
    final asked = {
      for (final m in c.messages)
        if (m.mine) m.text,
    };
    final fresh = c.messages.isEmpty;
    return switch (c.kind) {
      ChatKind.rider => [
        'I’m coming out now',
        'Call me when you’re close',
        'Please wait 5 minutes',
      ],
      ChatKind.help => ['Where is my order?', 'I want my money back', 'I can’t pay'],
      ChatKind.shop when orderBy(c.about?.order ?? '')?.large ?? false => [
        'Can you bring it today?',
        'I’ll come and pick it up',
        'That’s fine. I’ll pay you when it arrives.',
      ],
      ChatKind.shop when c.about?.order != null => [
        'What time do you close?',
        'I’m on my way',
        'Can someone else collect it?',
      ],
      _ => [
        if (p?.sold ?? false)
          'When will you have it again?'
        else if (fresh)
          'Is it still available?',
        if (fresh && (p?.sizes.length ?? 0) > 1) 'Which sizes do you have?',
        'Can I collect it today?',
        'Can I see more photos?',
        'What’s your last price?',
      ],
    }.where((q) => !asked.contains(q)).toList();
  }

  String chatPreview(Chat c) {
    final m = c.messages.where((m) => !m.system).lastOrNull;
    if (m == null) return 'New chat';
    return (m.mine ? 'You: ' : '') +
        (m.photo != null
            ? 'Photo'
            : m.hidesAccount
            ? 'Account number hidden'
            : m.text);
  }

  void openNote(Note n) {
    n.unread = false;
    changed();
  }

  void readAllNotes() {
    for (final n in notes) {
      n.unread = false;
    }
    changed();
  }

  String chatSubject(Chat c) => switch (c.kind) {
    ChatKind.rider => 'Bringing your order',
    ChatKind.help => 'Help and support',
    _ =>
      c.about?.order != null ? 'Your order' : products[c.about?.product]?.name ?? shops[c.id]!.kind,
  };

  /// The item pictured beside a chat or notification.
  CartItem? itemFor(About? a) => a == null
      ? null
      : a.product != null
      ? CartItem(id: a.product!)
      : orderBy(a.order!)?.items.first;
}

typedef Reply = ({String text, String? photo});

/// Sample answers, so the chat can be tried before real shops are on it.
List<Reply> replyTo(Chat c, Message m) {
  final x = m.text.toLowerCase(), p = products[c.about?.product];
  bool has(String re) => RegExp(re).hasMatch(x);
  List<Reply> say(String t) => [(text: t, photo: null)];

  if (c.kind == ChatKind.rider) {
    return say(
      has('wait')
          ? 'No problem, I’ll wait.'
          : has('call|close')
          ? 'OK, I’ll call you when I reach the gate.'
          : 'OK, see you soon.',
    );
  }
  if (c.kind == ChatKind.help) {
    return say(
      has('order')
          ? 'You can see where it is in My orders. If it’s late, tell me the order number and I’ll call the shop.'
          : has('money|refund')
          ? 'Sorry about that. Which order is it? The number starts with MM.'
          : 'Thank you. Let me look into it.',
    );
  }
  final s = shops[c.id]!;
  if (c.about?.order != null) {
    if (has('bike|bring it|how much')) {
      return say('Yes, we can bring it this evening for ₦3,000. You pay us when it arrives.');
    }
    if (has('that’s fine')) return say('Thank you. We’ll call you before we set off.');
    if (has('pick it up')) return say('OK. Come with a car or a keke, and we’ll help you load it.');
  }
  if (has('close')) return say('${s.hours}.');
  if (has('someone else')) return say('Yes. They just need to show us the code.');
  if (has('on my way')) return say('OK, we’ll have it at the counter.');
  if (has('again') && (p?.sold ?? false)) {
    return say('More are coming on Friday. Tap “Tell me when it’s back” and you’ll know first.');
  }
  if (p != null) {
    final size = p.sizes
        .where((z) => RegExp('\\b${RegExp.escape(z)}\\b', caseSensitive: false).hasMatch(x))
        .firstOrNull;
    if (size != null && has('size|have')) {
      return say(
        p.out.contains(size) ? 'Sorry, size $size is sold out.' : 'Yes, we have size $size.',
      );
    }
    if (has('size') && p.sizes.isNotEmpty) {
      return say('We have ${p.sizes.where((z) => !p.out.contains(z)).join(', ')}.');
    }
    if (has('available')) {
      return say(p.left != null ? 'Yes, we have ${p.left} left.' : 'Yes, it’s available.');
    }
  }
  if (has('collect|pick')) {
    return say(
      'Yes. We’re at ${s.area.replaceFirstMapped(RegExp('^[MNB]'), (l) => l[0]!.toLowerCase())}. ${s.hours}.',
    );
  }
  if (p != null && has('photo|picture|see')) {
    final l = p.photos();
    return [(text: '', photo: l.length > 2 ? l[2] : l.last), (text: 'Here you go.', photo: null)];
  }
  if (p != null && has('price|₦|naira')) {
    return say(
      '${naira(p.price)} is our last price, but you won’t pay for delivery if you collect it.',
    );
  }
  return say('Thank you for your message. Let me check and tell you.');
}
